# frozen_string_literal: true

class AddLeadFieldsToAccounts < ActiveRecord::Migration[8.1]
  def change
    add_column :accounts, :company_size, :string
    add_column :accounts, :potential_projects, :integer
    add_column :accounts, :potential_project_value, :decimal, precision: 15, scale: 2
  end
end
