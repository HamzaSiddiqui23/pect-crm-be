# frozen_string_literal: true

class CreateOpportunities < ActiveRecord::Migration[8.1]
  def change
    create_table :opportunities do |t|
      t.string :name, null: false
      t.references :account, null: false, foreign_key: true
      t.integer :stage, null: false, default: 0
      t.decimal :estimated_value, precision: 15, scale: 2
      t.integer :probability
      t.date :close_date
      t.string :location
      t.string :project_type
      t.text :description
      t.text :notes

      t.timestamps
    end

    add_index :opportunities, :stage
    add_index :opportunities, :close_date
  end
end
