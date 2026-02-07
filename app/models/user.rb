# frozen_string_literal: true

class User < ApplicationRecord
  include FileValidations

  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable

  include DeviseTokenAuth::Concerns::User

  # Active Storage for profile picture
  has_one_attached :picture

  # Associations
  has_many :leads, foreign_key: :created_by_id, dependent: :destroy
  has_many :owned_leads, class_name: 'Lead', foreign_key: :owner_id, dependent: :nullify
  has_many :owned_accounts, class_name: 'Account', foreign_key: :owner_id, dependent: :nullify
  has_many :owned_contacts, class_name: 'Contact', foreign_key: :owner_id, dependent: :nullify
  has_many :owned_opportunities, class_name: 'Opportunity', foreign_key: :owner_id, dependent: :nullify
  has_many :activities, dependent: :destroy
  has_many :comments, dependent: :destroy
  has_many :comment_user_tags, dependent: :destroy

  # Validations
  validates :name, presence: true
  validates :email, presence: true, uniqueness: { case_sensitive: false }
  validates :job_title, length: { maximum: 255 }, allow_nil: true
  validates_image_attachment :picture
end
