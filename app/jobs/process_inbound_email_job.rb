# frozen_string_literal: true

require 'stringio'
require 'aws-sdk-s3'
require 'mail'

class ProcessInboundEmailJob < ApplicationJob
  queue_as :default

  def perform(s3_object_key, bucket_name = nil)
    bucket_name ||= Rails.application.credentials.dig(:aws, :s3_bucket) || ENV.fetch('AWS_S3_BUCKET', nil)
    raise ArgumentError, 'S3 bucket name is required' if bucket_name.blank?

    # Download email from S3
    email_content = download_email_from_s3(s3_object_key, bucket_name)

    # Parse email
    parsed_email = Mail.read_from_string(email_content)

    # Process email
    process_email(parsed_email, s3_object_key)
  rescue StandardError => e
    Rails.logger.error "Failed to process inbound email from S3: #{e.message}"
    Rails.logger.error e.backtrace.join("\n")
    raise
  end

  private

  def download_email_from_s3(object_key, bucket_name)
    s3_client = Aws::S3::Client.new(
      access_key_id: Rails.application.credentials.dig(:aws, :access_key_id) || ENV.fetch('AWS_ACCESS_KEY_ID', nil),
      secret_access_key: Rails.application.credentials.dig(:aws, :secret_access_key) || ENV.fetch('AWS_SECRET_ACCESS_KEY', nil),
      region: Rails.application.credentials.dig(:aws, :region) || ENV.fetch('AWS_REGION', 'us-east-1')
    )

    response = s3_client.get_object(bucket: bucket_name, key: object_key)
    response.body.read
  end

  def process_email(parsed_email, s3_object_key)
    service = EmailProcessingService.new(parsed_email)

    # Extract email metadata first
    email_metadata = service.extract_email_metadata

    # Determine email direction: outbound if sender is internal, inbound otherwise
    from_internal = service.send(:internal_email?, email_metadata[:from_email])
    direction = from_internal ? :outbound : :inbound

    # Check if this is a reply to an existing email
    parent_email = Email.find_by_thread_headers(
      in_reply_to: email_metadata[:in_reply_to],
      references: email_metadata[:references]
    )

    # If this is a reply, use the parent email's activity to determine the record
    if parent_email&.activity&.activityable.present?
      record = parent_email.activity.activityable
      Rails.logger.info "Found reply to existing email thread, using #{record.class.name} ##{record.id}"
      process_record(record, service, email_metadata, parsed_email, direction)
    else
      # Find or create record (checks from first, falls back to to/cc if from is internal)
      record = service.find_or_create_record_for_email
      unless record
        Rails.logger.warn "Could not find or create record for email: #{parsed_email.from}"
        return
      end

      # Save record if it's new
      unless record.persisted?
        unless record.save
          Rails.logger.error "Failed to save record: #{record.errors.full_messages.join(', ')}"
          return
        end
      end

      process_record(record, service, email_metadata, parsed_email, direction)
    end
  end

  def process_record(record, service, email_metadata, parsed_email, direction)
    # Identify thread
    thread_id = service.identify_email_thread

    # Determine activityable type and contact
    activityable = nil
    contact = nil
    account = nil
    opportunity = nil

    # For outbound emails from internal staff, find the external contact email
    # to use when looking up/creating contacts on accounts
    external_email = if direction == :outbound
                       addrs = service.send(:external_recipient_addresses)
                       addrs.first&.dig(:address)
                     else
                       email_metadata[:from_email]
                     end

    case record
    when Lead
      activityable = record
      contact = nil # Leads don't require contacts
    when Contact
      activityable = record.account || record
      contact = record
      account = record.account
    when Account
      activityable = record
      account = record
      # Try to find a contact for this account, or create a placeholder
      contact = record.contacts.where(email: external_email).first ||
                create_placeholder_contact(record, external_email, email_metadata[:from_name])
    end

    # Create activity
    activity = create_activity(activityable, contact, account, opportunity, email_metadata, thread_id)

    # Create email record
    email_record = create_email_record(activity, email_metadata, thread_id, direction)

    # Store attachments
    store_attachments(parsed_email, email_record)

    Rails.logger.info "Successfully processed #{direction} email for #{activityable.class.name} ##{activityable.id} (from: #{email_metadata[:from_email]})"
  end

  def create_activity(activityable, contact, account, opportunity, email_metadata, thread_id)
    # Find a default user (or use system user)
    user = User.first
    raise 'No users found in system' unless user

    Activity.create!(
      activity_type: :email,
      activityable: activityable,
      contact: contact,
      account: account,
      opportunity: opportunity,
      lead: activityable.is_a?(Lead) ? activityable : nil,
      user: user,
      subject: email_metadata[:subject],
      body: email_metadata[:text_body] || email_metadata[:html_body],
      occurred_at: email_metadata[:sent_at] || email_metadata[:received_at] || Time.current
    )
  end

  def create_email_record(activity, email_metadata, thread_id, direction = :inbound)
    Email.create!(
      activity: activity,
      message_id: email_metadata[:message_id],
      from_email: email_metadata[:from_email],
      to_emails: email_metadata[:to_emails] || [],
      cc_emails: email_metadata[:cc_emails] || [],
      bcc_emails: email_metadata[:bcc_emails] || [],
      subject: email_metadata[:subject],
      text_body: email_metadata[:text_body],
      html_body: email_metadata[:html_body],
      direction: direction,
      thread_id: thread_id,
      in_reply_to: email_metadata[:in_reply_to],
      references: email_metadata[:references],
      sent_at: email_metadata[:sent_at],
      received_at: email_metadata[:received_at]
    )
  end

  def store_attachments(parsed_email, email_record)
    return unless parsed_email.attachments.any?

    parsed_email.attachments.each do |attachment|
      next unless attachment.body.present?

      email_record.attachments.attach(
        io: StringIO.new(attachment.body.decoded),
        filename: attachment.filename || 'attachment',
        content_type: attachment.content_type || 'application/octet-stream'
      )
    end
  end

  def create_placeholder_contact(account, email, name)
    first_name, last_name = Lead.parse_name(name)
    Contact.create!(
      account: account,
      first_name: first_name || 'Unknown',
      last_name: last_name || 'Contact',
      email: email
    )
  end
end
