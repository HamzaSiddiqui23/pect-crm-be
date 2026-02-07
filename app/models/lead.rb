# frozen_string_literal: true

class Lead < ApplicationRecord
  include FileValidations

  # Enums
  enum :status, {
    pending: 0,
    discussing: 1,
    converted: 2,
    lost: 3
  }

  # Active Storage attachments
  has_many_attached :attachments

  # Associations
  belongs_to :created_by, class_name: 'User'
  belongs_to :owner, class_name: 'User', optional: true
  belongs_to :converted_to_account, class_name: 'Account', optional: true
  has_many :activities, as: :activityable, dependent: :destroy
  has_many :comments, as: :commentable, dependent: :destroy

  # Validations
  validates :email, format: { with: URI::MailTo::EMAIL_REGEXP }, allow_blank: true
  validates :website, format: { with: /\Ahttps?:\/\/.+\z/i }, allow_blank: true
  validates :potential_projects, numericality: { greater_than_or_equal_to: 0, only_integer: true }, allow_nil: true
  validates :potential_project_value, numericality: { greater_than_or_equal_to: 0 }, allow_nil: true
  validate :name_or_company_present
  validates_file_attachments :attachments

  # Callbacks
  after_create_commit :send_new_lead_notification

  # Scopes
  scope :unconverted, -> { where(converted_to_account_id: nil) }
  scope :converted, -> { where.not(converted_to_account_id: nil) }
  scope :by_email, ->(email) { where(email: email) }

  # Class methods
  def self.find_or_create_by_email(email_address, name: nil, created_by: nil)
    return nil if email_address.blank?

    lead = by_email(email_address).first
    return lead if lead.present?

    # Parse name if provided
    first_name, last_name = parse_name(name) if name.present?

    # Create new lead
    new(
      email: email_address,
      first_name: first_name,
      last_name: last_name,
      created_by: created_by
    )
  end

  def self.parse_name(full_name)
    return [nil, nil] if full_name.blank?

    parts = full_name.strip.split(/\s+/, 2)
    if parts.length == 1
      [parts[0], nil]
    else
      [parts[0], parts[1]]
    end
  end

  private

  def name_or_company_present
    return if first_name.present? || last_name.present? || company_name.present?

    errors.add(:base, 'Either name (first_name/last_name) or company_name must be present')
  end

  def send_new_lead_notification
    LeadNotificationMailer.new_lead_notification(self).deliver_later
  end
end
