# frozen_string_literal: true

class CreateCommentUserTags < ActiveRecord::Migration[8.1]
  def change
    create_table :comment_user_tags do |t|
      t.references :comment, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true

      t.timestamps
    end

    add_index :comment_user_tags, [:comment_id, :user_id], unique: true
  end
end
