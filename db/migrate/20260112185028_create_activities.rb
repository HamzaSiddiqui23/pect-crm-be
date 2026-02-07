# frozen_string_literal: true

class CreateActivities < ActiveRecord::Migration[8.1]
  def change
    create_table :activities do |t|
      t.integer :activity_type, null: false, default: 0
      t.string :subject
      t.text :body
      t.datetime :occurred_at, null: false
      t.references :user, null: false, foreign_key: true
      t.references :activityable, polymorphic: true, null: false
      t.references :contact, null: true, foreign_key: true

      t.timestamps
    end

    add_index :activities, [:activityable_type, :activityable_id]
    add_index :activities, :activity_type
    add_index :activities, :occurred_at
  end
end
