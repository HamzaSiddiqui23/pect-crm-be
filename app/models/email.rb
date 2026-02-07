# frozen_string_literal: true

class Email < ApplicationRecord
  # Enums
  enum :direction, {
    inbound: 0,
    outbound: 1
  }

  # Associations
  belongs_to :activity
  has_many_attached :attachments

  # Validations
  validates :message_id, presence: true, uniqueness: true
  validates :from_email, presence: true
  validates :direction, presence: true

  # Scopes
  scope :by_thread, ->(thread_id) { where(thread_id: thread_id) }
  scope :inbound, -> { where(direction: :inbound) }
  scope :outbound, -> { where(direction: :outbound) }
  scope :by_message_id, ->(msg_id) { where(message_id: msg_id) }
  scope :by_in_reply_to, ->(reply_to) { where(message_id: reply_to) }

  # Class methods
  def self.find_by_thread_headers(in_reply_to:, references: nil, message_id: nil)
    return nil if in_reply_to.blank? && references.blank?

    # Try to find by In-Reply-To first
    email = by_message_id(in_reply_to).first if in_reply_to.present?
    return email if email.present?

    # Try to find by References header (contains parent message IDs)
    if references.present?
      # References can be an Array (from Mail gem) or a space-separated String
      ref_message_ids = references.is_a?(Array) ? references.map(&:to_s).reject(&:blank?) : references.split(/\s+/).map(&:strip).reject(&:blank?)
      ref_message_ids.each do |ref_id|
        email = by_message_id(ref_id).first
        return email if email.present?
      end
    end

    nil
  end

  # Instance methods
  def set_thread_id_from_headers(in_reply_to:, references: nil)
    return if thread_id.present?

    # If this is a reply, find the parent email and use its thread_id
    parent_email = self.class.find_by_thread_headers(
      in_reply_to: in_reply_to,
      references: references
    )

    if parent_email&.thread_id.present?
      self.thread_id = parent_email.thread_id
    else
      # This is a new thread, use message_id as thread_id
      self.thread_id = message_id
    end
  end
end
