# frozen_string_literal: true

class ChangeActivitiesToAccountOpportunityContact < ActiveRecord::Migration[8.1]
  def up
    # Add new association columns first
    add_reference :activities, :account, null: true, foreign_key: true
    add_reference :activities, :opportunity, null: true, foreign_key: true

    # Migrate existing data: set account_id or opportunity_id based on activityable
    execute <<-SQL
      UPDATE activities
      SET account_id = activityable_id
      WHERE activityable_type = 'Account';
    SQL

    execute <<-SQL
      UPDATE activities
      SET opportunity_id = activityable_id
      WHERE activityable_type = 'Opportunity';
    SQL

    # For activities without contact_id, delete them (can't have activities without contacts)
    execute <<-SQL
      DELETE FROM activities WHERE contact_id IS NULL;
    SQL

    # Remove polymorphic association
    remove_index :activities, name: :index_activities_on_activityable_type_and_activityable_id
    remove_column :activities, :activityable_type, :string
    remove_column :activities, :activityable_id, :bigint
    
    # Update contact_id to be required
    change_column_null :activities, :contact_id, false
    # Note: add_reference already creates indexes for account_id and opportunity_id
  end

  def down
    # Revert changes
    remove_index :activities, :contact_id if index_exists?(:activities, :contact_id)
    remove_index :activities, :opportunity_id if index_exists?(:activities, :opportunity_id)
    remove_index :activities, :account_id if index_exists?(:activities, :account_id)
    
    change_column_null :activities, :contact_id, true
    
    remove_reference :activities, :opportunity, foreign_key: true if column_exists?(:activities, :opportunity_id)
    remove_reference :activities, :account, foreign_key: true if column_exists?(:activities, :account_id)
    
    add_column :activities, :activityable_id, :bigint
    add_column :activities, :activityable_type, :string
    add_index :activities, [:activityable_type, :activityable_id], name: :index_activities_on_activityable_type_and_activityable_id
  end
end
