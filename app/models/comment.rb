# frozen_string_literal: true

class Comment < ApplicationRecord
  # Associations
  belongs_to :user
  belongs_to :commentable, polymorphic: true
  belongs_to :parent_comment, class_name: 'Comment', optional: true
  has_many :replies, class_name: 'Comment', foreign_key: :parent_comment_id, dependent: :destroy
  has_many :comment_user_tags, dependent: :destroy
  has_many :tagged_users, through: :comment_user_tags, source: :user

  # Validations
  validates :body, presence: true
  validates :user, presence: true
  validates :commentable, presence: true

  # Scopes
  scope :top_level, -> { where(parent_comment_id: nil) }
  scope :recent, -> { order(created_at: :desc) }
end
