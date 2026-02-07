# frozen_string_literal: true

class ActiveStorage::DirectUploadsController < ApplicationController
  include DeviseTokenAuth::Concerns::SetUserByToken

  before_action :authenticate_user!

  def create
    blob = ActiveStorage::Blob.create_before_direct_upload!(
      filename: blob_args[:filename],
      byte_size: blob_args[:byte_size],
      checksum: blob_args[:checksum],
      content_type: blob_args[:content_type]
    )

    render json: direct_upload_json(blob)
  end

  private

  def blob_args
    params.require(:blob).permit(:filename, :byte_size, :checksum, :content_type).to_h.symbolize_keys
  end

  def direct_upload_json(blob)
    service = blob.service
    
    # Temporarily set default URL options for this request
    original_defaults = Rails.application.routes.default_url_options.dup
    Rails.application.routes.default_url_options.merge!(host: request.host_with_port)
    
    begin
      # Get the direct upload URL and headers from the service
      # Both S3 and Disk services support direct uploads in Rails 8
      if service.respond_to?(:url_for_direct_upload)
        url = service.url_for_direct_upload(
          blob.key,
          expires_in: 5.minutes,
          content_type: blob.content_type,
          content_length: blob.byte_size,
          checksum: blob.checksum
        )
        headers = if service.respond_to?(:headers_for_direct_upload)
          service.headers_for_direct_upload(
            blob.key,
            filename: blob.filename,
            content_type: blob.content_type,
            content_length: blob.byte_size,
            checksum: blob.checksum
          )
        else
          {}
        end
      else
        # Fallback for other services
        url = service.url(blob.key, expires_in: 5.minutes) if service.respond_to?(:url)
        url ||= "#{request.protocol}#{request.host_with_port}/rails/active_storage/blobs/#{blob.signed_id}/#{blob.filename}"
        headers = {}
      end

      blob.as_json(root: false, methods: :signed_id).merge(
        direct_upload: {
          url: url,
          headers: headers
        }
      )
    ensure
      # Restore original defaults
      Rails.application.routes.default_url_options = original_defaults
    end
  end
end
