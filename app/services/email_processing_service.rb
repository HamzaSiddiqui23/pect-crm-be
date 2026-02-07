# frozen_string_literal: true

class EmailProcessingService
  attr_reader :parsed_email, :errors

  # TODO: Replace with your actual company domains to exclude from lead creation
  INTERNAL_DOMAINS = %w[
    pect.com.pk
    crmmail.pect.com.pk
  ].freeze

  def initialize(parsed_email)
    @parsed_email = parsed_email
    @errors = []
  end

  # Main entry point: find or create records for external participants in the email.
  # If the sender is external, use them. If the sender is internal (pect.com.pk),
  # look at to/cc for external (customer) addresses instead.
  def find_or_create_record_for_email
    from_address = extract_email_address
    from_name = extract_sender_name

    if from_address.present? && !internal_email?(from_address)
      # Sender is external — treat them as the lead/contact (original behaviour)
      record = find_existing_record(from_address)
      return record if record.present?

      return create_lead_from_email(from_address, from_name)
    end

    # Sender is internal (company email) — look for external addresses in to/cc
    find_or_create_record_from_recipients
  end

  # Returns all external records found/created from to and cc fields.
  # Used by the job when the sender is internal and we need to attach
  # the email activity to the correct customer record(s).
  def find_or_create_records_for_external_recipients
    external_addresses = external_recipient_addresses
    return [] if external_addresses.empty?

    records = external_addresses.filter_map do |addr|
      email_address = addr[:address]
      name = addr[:name]

      record = find_existing_record(email_address)
      record || create_lead_from_email(email_address, name)
    end

    records.compact
  end

  # Extract email metadata from parsed Mail object
  def extract_email_metadata
    {
      from_email: extract_email_address,
      from_name: extract_sender_name,
      to_emails: extract_to_addresses,
      cc_emails: extract_cc_addresses,
      bcc_emails: extract_bcc_addresses,
      subject: parsed_email.subject,
      text_body: extract_text_body,
      html_body: extract_html_body,
      message_id: extract_message_id,
      in_reply_to: parsed_email.in_reply_to,
      references: parsed_email.references,
      sent_at: parsed_email.date,
      received_at: Time.current
    }
  end

  # Identify email thread from headers
  def identify_email_thread
    in_reply_to = parsed_email.in_reply_to
    references = parsed_email.references
    message_id = extract_message_id

    # Try to find parent email
    parent_email = Email.find_by_thread_headers(
      in_reply_to: in_reply_to,
      references: references
    )

    if parent_email&.thread_id.present?
      parent_email.thread_id
    elsif in_reply_to.present? || references.present?
      # This is a reply but we can't find the parent, use in_reply_to or first reference
      in_reply_to.presence || references.to_s.split(/\s+/).first
    else
      # New thread, use message_id
      message_id
    end
  end

  private

  def extract_email_address
    return nil if parsed_email.from.blank?

    # Use [:from].addrs to get Mail::Address objects with both name and address
    addr = parsed_email[:from]&.addrs&.first
    addr ? addr.address : parsed_email.from.first.to_s
  end

  def extract_sender_name
    return nil if parsed_email.from.blank?

    # Use [:from].addrs to get Mail::Address objects which have display_name
    addr = parsed_email[:from]&.addrs&.first
    if addr
      addr.display_name.presence || addr.address
    else
      parsed_email.from.first.to_s
    end
  end

  def extract_to_addresses
    return [] if parsed_email.to.blank?

    Array(parsed_email.to).map do |addr|
      addr.is_a?(Mail::Address) ? addr.address : addr.to_s
    end
  end

  def extract_cc_addresses
    return [] if parsed_email.cc.blank?

    Array(parsed_email.cc).map do |addr|
      addr.is_a?(Mail::Address) ? addr.address : addr.to_s
    end
  end

  def extract_bcc_addresses
    return [] if parsed_email.bcc.blank?

    Array(parsed_email.bcc).map do |addr|
      addr.is_a?(Mail::Address) ? addr.address : addr.to_s
    end
  end

  def extract_text_body
    if parsed_email.text_part
      parsed_email.text_part.decoded
    elsif parsed_email.multipart?
      nil
    else
      parsed_email.body.decoded
    end
  end

  def extract_html_body
    if parsed_email.html_part
      parsed_email.html_part.decoded
    else
      nil
    end
  end

  def extract_message_id
    parsed_email.message_id&.gsub(/[<>]/, '') || SecureRandom.uuid
  end

  def find_existing_record(email_address)
    # Skip internal company emails and system users
    return nil if internal_email?(email_address)
    return nil if User.where(email: email_address).exists?

    # Check Leads first
    lead = Lead.by_email(email_address).first
    return lead if lead.present?

    # Check Contacts
    contact = Contact.where(email: email_address).first
    return contact if contact.present?

    # Check Accounts
    account = Account.where(email: email_address).first
    return account if account.present?

    nil
  end

  def create_lead_from_email(email_address, name)
    # Find a default user to assign as created_by (e.g., first admin user)
    default_user = User.first
    return nil unless default_user

    first_name, last_name = Lead.parse_name(name)

    Lead.new(
      email: email_address,
      first_name: first_name,
      last_name: last_name,
      created_by: default_user,
      source: 'Email'
    )
  end

  # Check if an email address belongs to an internal company domain
  def internal_email?(email_address)
    return false if email_address.blank?

    domain = email_address.to_s.split('@').last&.downcase
    return false if domain.blank?

    INTERNAL_DOMAINS.any? { |internal| domain == internal || domain.end_with?(".#{internal}") }
  end

  # Find the first matching external record from to/cc recipients
  def find_or_create_record_from_recipients
    external_addresses = external_recipient_addresses
    return nil if external_addresses.empty?

    # Try to find an existing record first (prefer known customers)
    external_addresses.each do |addr|
      record = find_existing_record(addr[:address])
      return record if record.present?
    end

    # No existing record found — create a lead from the first external address
    first = external_addresses.first
    create_lead_from_email(first[:address], first[:name])
  end

  # Extract all external (non-company) email addresses from to and cc fields
  def external_recipient_addresses
    addresses = []

    # Collect to addresses with names
    if parsed_email[:to]&.addrs.present?
      parsed_email[:to].addrs.each do |addr|
        next if internal_email?(addr.address)

        addresses << { address: addr.address, name: addr.display_name }
      end
    end

    # Collect cc addresses with names
    if parsed_email[:cc]&.addrs.present?
      parsed_email[:cc].addrs.each do |addr|
        next if internal_email?(addr.address)

        addresses << { address: addr.address, name: addr.display_name }
      end
    end

    addresses.uniq { |a| a[:address]&.downcase }
  end
end
