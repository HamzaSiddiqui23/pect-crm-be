# frozen_string_literal: true

class Contact < ApplicationRecord
  # Associations
  belongs_to :account
  belongs_to :owner, class_name: 'User', optional: true
  has_many :activities, foreign_key: :contact_id, dependent: :destroy
  has_many :comments, as: :commentable, dependent: :destroy

  # Validations
  validates :first_name, presence: true
  validates :last_name, presence: true
  validates :email, format: { with: URI::MailTo::EMAIL_REGEXP }, allow_blank: true

  # Scopes
  scope :for_account, ->(account) { where(account: account) }
end
