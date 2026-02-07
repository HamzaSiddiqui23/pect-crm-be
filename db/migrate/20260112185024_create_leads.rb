# frozen_string_literal: true

class CreateLeads < ActiveRecord::Migration[8.1]
  def change
    create_table :leads do |t|
      t.string :first_name
      t.string :last_name
      t.string :company_name
      t.string :email
      t.string :phone
      t.string :source
      t.string :status
      t.text :notes
      t.datetime :converted_at
      t.references :converted_to_account, null: true, foreign_key: false
      t.references :created_by, null: false, foreign_key: { to_table: :users }

      t.timestamps
    end

    add_index :leads, :email
    add_index :leads, :status
  end
end
