# frozen_string_literal: true

class CommentUserTag < ApplicationRecord
  # Associations
  belongs_to :comment
  belongs_to :user

  # Validations
  validates :comment, presence: true
  validates :user, presence: true
  validates :user_id, uniqueness: { scope: :comment_id }
end
