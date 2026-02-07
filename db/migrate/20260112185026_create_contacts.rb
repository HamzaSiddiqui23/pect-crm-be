# frozen_string_literal: true

class CreateContacts < ActiveRecord::Migration[8.1]
  def change
    create_table :contacts do |t|
      t.string :first_name, null: false
      t.string :last_name, null: false
      t.string :email
      t.string :phone
      t.string :job_title
      t.text :notes
      t.references :account, null: false, foreign_key: true

      t.timestamps
    end

    add_index :contacts, :email
    add_index :contacts, [:first_name, :last_name]
  end
end
