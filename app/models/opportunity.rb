# frozen_string_literal: true

class Opportunity < ApplicationRecord
  include FileValidations

  # Enums
  enum :stage, {
    new_opportunity: 0,
    prospecting: 1,
    analysis: 2,
    proposal_quote: 3,
    negotiation: 4,
    closed_won: 5,
    closed_lost: 6
  }

  enum :project_type, {
    electrical: 0,
    mechanical: 1,
    hvac: 2,
    full: 3
  }

  # Active Storage attachments
  has_many_attached :attachments

  # Associations
  belongs_to :account
  belongs_to :owner, class_name: 'User', optional: true
  belongs_to :main_contact, class_name: 'Contact', optional: true
  has_many :activities, foreign_key: :opportunity_id, dependent: :destroy
  has_many :comments, as: :commentable, dependent: :destroy

  # Validations
  validates :name, presence: true
  validates :account, presence: true
  validates :stage, presence: true
  validates :probability, inclusion: { in: 0..100 }, allow_nil: true
  validates :estimated_value, numericality: { greater_than_or_equal_to: 0 }, allow_nil: true
  validates :number_of_projects, numericality: { greater_than_or_equal_to: 0, only_integer: true }, allow_nil: true
  validates_file_attachments :attachments

  # Callbacks
  after_update :update_account_status_if_closed_won

  # Scopes
  scope :open, -> { where.not(stage: [:closed_won, :closed_lost]) }
  scope :closed, -> { where(stage: [:closed_won, :closed_lost]) }
  scope :by_stage, ->(stage) { where(stage: stage) }

  private

  def update_account_status_if_closed_won
    return unless saved_change_to_stage? && closed_won?

    account.update(status: :customer) if account.present?
  end
end
