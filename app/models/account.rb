# frozen_string_literal: true

class Account < ApplicationRecord
  include FileValidations

  # Enums
  enum :status, {
    new_account: 0,
    potential_customer: 1,
    customer: 2,
    churned: 3
  }

  # Active Storage attachments
  has_one_attached :logo
  has_many_attached :attachments

  # Associations
  belongs_to :owner, class_name: 'User', optional: true
  belongs_to :converted_from_lead, class_name: 'Lead', optional: true
  has_many :contacts, dependent: :destroy
  has_many :opportunities, dependent: :destroy
  has_many :activities, foreign_key: :account_id, dependent: :destroy
  has_many :comments, as: :commentable, dependent: :destroy

  # Validations
  validates :name, presence: true
  validates :email, format: { with: URI::MailTo::EMAIL_REGEXP }, allow_blank: true
  validates :website, format: { with: /\Ahttps?:\/\/.+\z/i }, allow_blank: true
  validates_image_attachment :logo
  validates_file_attachments :attachments
end
