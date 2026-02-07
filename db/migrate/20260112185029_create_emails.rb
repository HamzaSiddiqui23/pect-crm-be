# frozen_string_literal: true

class CreateEmails < ActiveRecord::Migration[8.1]
  def change
    create_table :emails do |t|
      t.references :activity, null: false, foreign_key: true, index: { unique: true }
      t.string :message_id, null: false
      t.string :in_reply_to
      t.text :references
      t.string :thread_id
      t.string :from_email, null: false
      t.string :to_emails, array: true, default: []
      t.string :cc_emails, array: true, default: []
      t.string :bcc_emails, array: true, default: []
      t.string :subject
      t.text :html_body
      t.text :text_body
      t.datetime :received_at
      t.datetime :sent_at
      t.integer :direction, null: false, default: 0

      t.timestamps
    end

    add_index :emails, :message_id, unique: true
    add_index :emails, :thread_id
    add_index :emails, :in_reply_to
    add_index :emails, :direction
  end
end
