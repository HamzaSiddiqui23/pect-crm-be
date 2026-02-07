# frozen_string_literal: true

module ActiveStorageHelper
  def file_url(attachment)
    # Handle both association proxies and individual attachments
    return nil if attachment.respond_to?(:attached?) && !attachment.attached?
    return nil if attachment.nil?

    url_for(attachment)
  rescue StandardError
    # Fallback if url_for fails
    Rails.application.routes.url_helpers.rails_blob_path(attachment, only_path: false)
  end

  def file_url_for(attachment)
    # Handle both association proxies and individual attachments
    return nil if attachment.respond_to?(:attached?) && !attachment.attached?
    return nil if attachment.nil?

    url_for(attachment)
  end

  def file_info(attachment)
    # Handle both association proxies (has_one_attached) and individual attachments (has_many_attached)
    # Association proxies have attached? method, individual attachments don't
    return nil if attachment.respond_to?(:attached?) && !attachment.attached?
    return nil if attachment.nil?

    {
      id: attachment.id,
      filename: attachment.filename.to_s,
      content_type: attachment.content_type,
      byte_size: attachment.byte_size,
      created_at: attachment.created_at,
      url: file_url(attachment)
    }
  end

  def image_variant_url(attachment, variant_name = :thumbnail)
    # Handle both association proxies and individual attachments
    return nil if attachment.respond_to?(:attached?) && !attachment.attached?
    return nil if attachment.nil?
    return nil unless attachment.image?

    variant = case variant_name.to_sym
              when :thumbnail
                attachment.variant(resize_to_limit: [200, 200])
              when :small
                attachment.variant(resize_to_limit: [400, 400])
              when :medium
                attachment.variant(resize_to_limit: [800, 800])
              else
                attachment
              end

    url_for(variant)
  rescue StandardError
    # Fallback if url_for fails
    Rails.application.routes.url_helpers.rails_representation_path(variant, only_path: false)
  end

  def attachments_info(attachments)
    return [] unless attachments.attached?

    attachments.map { |attachment| file_info(attachment) }
  end
end
