# frozen_string_literal: true

class EnhanceOpportunitiesTable < ActiveRecord::Migration[8.1]
  def change
    add_column :opportunities, :number_of_projects, :integer
    add_reference :opportunities, :main_contact, null: true, foreign_key: { to_table: :contacts }
    
    # Change project_type to integer enum
    remove_column :opportunities, :project_type, :string
    add_column :opportunities, :project_type, :integer, default: 0, null: false
    add_index :opportunities, :project_type
  end
end
