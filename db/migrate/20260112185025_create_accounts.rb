# frozen_string_literal: true

class CreateAccounts < ActiveRecord::Migration[8.1]
  def change
    create_table :accounts do |t|
      t.string :name, null: false
      t.string :industry
      t.string :website
      t.string :email
      t.string :phone
      t.string :street_address
      t.string :city
      t.string :state
      t.string :postal_code
      t.string :country
      t.text :notes
      t.references :converted_from_lead, null: true, foreign_key: { to_table: :leads }

      t.timestamps
    end

    add_index :accounts, :name
    add_index :accounts, :email
  end
end
