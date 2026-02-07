# frozen_string_literal: true

class EnhanceLeadsTable < ActiveRecord::Migration[8.1]
  def change
    # Change status from string to integer enum
    remove_column :leads, :status, :string
    add_column :leads, :status, :integer, default: 0, null: false
    
    # Add new fields
    add_column :leads, :website, :string
    add_column :leads, :street_address, :string
    add_column :leads, :city, :string
    add_column :leads, :state, :string
    add_column :leads, :postal_code, :string
    add_column :leads, :country, :string, default: 'Pakistan'
    add_column :leads, :company_size, :string
    add_column :leads, :industry, :string
    add_column :leads, :potential_projects, :integer
    add_column :leads, :potential_project_value, :decimal, precision: 15, scale: 2
    
    # Add indexes
    add_index :leads, :status
    add_index :leads, :city
    add_index :leads, :state
  end
end
