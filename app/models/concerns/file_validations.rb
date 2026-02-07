# frozen_string_literal: true

module FileValidations
  extend ActiveSupport::Concern

  IMAGE_CONTENT_TYPES = %w[image/jpeg image/png image/gif image/webp].freeze
  ATTACHMENT_CONTENT_TYPES = %w[
    application/pdf
    application/msword
    application/vnd.openxmlformats-officedocument.wordprocessingml.document
    application/vnd.ms-excel
    application/vnd.openxmlformats-officedocument.spreadsheetml.sheet
    text/plain
    image/jpeg
    image/png
    image/gif
    image/webp
  ].freeze

  IMAGE_MAX_SIZE = 5.megabytes
  ATTACHMENT_MAX_SIZE = 10.megabytes

  class_methods do
    def validates_image_attachment(attachment_name)
      validates attachment_name, content_type: {
        in: IMAGE_CONTENT_TYPES,
        message: 'must be an image (JPEG, PNG, GIF, or WebP)'
      }, size: {
        less_than: IMAGE_MAX_SIZE,
        message: "must be less than #{IMAGE_MAX_SIZE / 1.megabyte}MB"
      }
    end

    def validates_file_attachments(attachment_name)
      validates attachment_name, content_type: {
        in: ATTACHMENT_CONTENT_TYPES,
        message: 'must be a valid file type (PDF, DOC, DOCX, XLS, XLSX, TXT, or image)'
      }, size: {
        less_than: ATTACHMENT_MAX_SIZE,
        message: "must be less than #{ATTACHMENT_MAX_SIZE / 1.megabyte}MB"
      }
    end
  end
end
