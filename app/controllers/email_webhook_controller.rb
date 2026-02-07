# frozen_string_literal: true

require 'aws-sdk-sns'

class EmailWebhookController < ApplicationController
  # No authentication needed - this is a public webhook for AWS SNS

  # Handle SNS subscription confirmation and notifications
  def receive
    # Read request body (SNS sends raw JSON)
    # We need to preserve the raw body for signature verification
    raw_body = request.body.read
    request.body.rewind

    # Parse SNS message
    message = JSON.parse(raw_body)
    message_type = message['Type']

    # Verify SNS message signature (skip for subscription confirmation)
    if message_type == 'Notification' && !verify_sns_message(raw_body)
      Rails.logger.warn 'Invalid SNS message signature'
      head :forbidden
      return
    end

    case message_type
    when 'SubscriptionConfirmation'
      handle_subscription_confirmation(message)
    when 'Notification'
      handle_notification(message)
    else
      Rails.logger.warn "Unknown SNS message type: #{message_type}"
      head :ok
    end
  rescue JSON::ParserError => e
    Rails.logger.error "Failed to parse SNS message: #{e.message}"
    head :bad_request
  rescue StandardError => e
    Rails.logger.error "Error processing SNS webhook: #{e.message}"
    Rails.logger.error e.backtrace.join("\n")
    head :internal_server_error
  end

  private

  def verify_sns_message(body = nil)
    # Verify SNS message signature using AWS SDK
    begin
      verifier = Aws::SNS::MessageVerifier.new
      message_body = body || request.body.read
      verifier.authentic?(message_body)
    rescue StandardError => e
      Rails.logger.error "SNS message verification failed: #{e.message}"
      # In development, allow unverified messages for testing
      # In production, this should return false
      Rails.env.development?
    end
  end

  def handle_subscription_confirmation(message)
    subscribe_url = message['SubscribeURL']
    return head :ok unless subscribe_url.present?

    # Visit the subscription URL to confirm
    require 'net/http'
    uri = URI(subscribe_url)
    response = Net::HTTP.get_response(uri)

    if response.code == '200'
      Rails.logger.info "SNS subscription confirmed: #{message['TopicArn']}"
      head :ok
    else
      Rails.logger.error "Failed to confirm SNS subscription: #{response.code}"
      head :internal_server_error
    end
  end

  def handle_notification(message)
    # Parse the SNS message body (which contains SES notification as a JSON string)
    message_body = message['Message']
    return head :ok if message_body.blank?

    body = JSON.parse(message_body)
    notification_type = body['notificationType']

    case notification_type
    when 'Received'
      handle_received_notification(body)
    else
      Rails.logger.info "Unhandled SES notification type: #{notification_type}"
    end

    head :ok
  end

  def handle_received_notification(body)
    mail = body['mail']
    receipt = body['receipt']

    # Extract S3 object key from receipt action
    receipt_action = receipt['action']
    return unless receipt_action && receipt_action['type'] == 'S3'

    bucket_name = receipt_action['bucketName']
    object_key = receipt_action['objectKey']

    return if bucket_name.blank? || object_key.blank?

    # Enqueue job to process the email
    ProcessInboundEmailJob.perform_later(object_key, bucket_name)

    Rails.logger.info "Enqueued email processing job for S3 object: #{object_key} in bucket: #{bucket_name}"
  end
end
