# frozen_string_literal: true

class Activity < ApplicationRecord
  # Enums
  enum :activity_type, {
    email: 0,
    phone_call: 1,
    note: 2
  }

  # Associations
  belongs_to :user
  belongs_to :account, optional: true
  belongs_to :opportunity, optional: true
  belongs_to :contact, optional: true
  belongs_to :lead, optional: true
  belongs_to :activityable, polymorphic: true, optional: true
  has_one :email, dependent: :destroy

  # Validations
  validates :activity_type, presence: true
  validates :occurred_at, presence: true
  validate :contact_required_unless_lead
  validate :activityable_or_legacy_associations_present

  # Callbacks
  after_create :update_opportunity_last_contacted_at

  # Scopes
  scope :recent, -> { order(occurred_at: :desc) }
  scope :for_account, ->(account) { where(account: account).or(where(activityable: account)) }
  scope :for_opportunity, ->(opportunity) { where(opportunity: opportunity).or(where(activityable: opportunity)) }
  scope :for_contact, ->(contact) { where(contact: contact).or(where(activityable: contact)) }
  scope :for_lead, ->(lead) { where(lead: lead).or(where(activityable: lead)) }

  private

  def contact_required_unless_lead
    return if contact_id.present? || activityable_type == 'Lead' || lead_id.present?

    errors.add(:contact, 'is required unless activity is associated with a Lead')
  end

  def activityable_or_legacy_associations_present
    return if activityable_id.present? || account_id.present? || opportunity_id.present? || lead_id.present?

    errors.add(:base, 'Activity must be associated with an account, opportunity, lead, or activityable record')
  end

  def update_opportunity_last_contacted_at
    opp = opportunity || (activityable.is_a?(Opportunity) ? activityable : nil)
    return unless opp.present?

    opp.update_column(:last_contacted_at, occurred_at)
  end
end
