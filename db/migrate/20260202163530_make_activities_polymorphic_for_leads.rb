# frozen_string_literal: true

class MakeActivitiesPolymorphicForLeads < ActiveRecord::Migration[8.1]
  def up
    # Add polymorphic association columns
    add_column :activities, :activityable_type, :string
    add_column :activities, :activityable_id, :bigint
    add_index :activities, [:activityable_type, :activityable_id], name: :index_activities_on_activityable

    # Add lead_id foreign key for direct lead association
    add_reference :activities, :lead, null: true, foreign_key: true

    # Migrate existing data: set activityable based on account/opportunity/contact
    # For activities with account_id, set activityable to Account
    execute <<-SQL
      UPDATE activities
      SET activityable_type = 'Account', activityable_id = account_id
      WHERE account_id IS NOT NULL;
    SQL

    # For activities with opportunity_id (but no account), set activityable to Opportunity
    execute <<-SQL
      UPDATE activities
      SET activityable_type = 'Opportunity', activityable_id = opportunity_id
      WHERE opportunity_id IS NOT NULL AND account_id IS NULL;
    SQL

    # For activities with only contact_id, set activityable to the Contact's Account
    # (since Contact belongs_to Account, all contacts have an account)
    execute <<-SQL
      UPDATE activities
      SET activityable_type = 'Account', activityable_id = (
        SELECT account_id FROM contacts WHERE contacts.id = activities.contact_id
      )
      WHERE account_id IS NULL AND opportunity_id IS NULL;
    SQL

    # Make contact_id nullable (required for Lead activities)
    change_column_null :activities, :contact_id, true
  end

  def down
    # Revert polymorphic association
    remove_index :activities, name: :index_activities_on_activityable
    remove_column :activities, :activityable_type
    remove_column :activities, :activityable_id

    # Remove lead_id reference
    remove_reference :activities, :lead, foreign_key: true if column_exists?(:activities, :lead_id)

    # Migrate data back: set account_id/opportunity_id from activityable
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

    # Make contact_id required again
    # Set contact_id for any activities that don't have it
    execute <<-SQL
      UPDATE activities
      SET contact_id = activityable_id
      WHERE activityable_type = 'Contact' AND contact_id IS NULL;
    SQL

    change_column_null :activities, :contact_id, false
  end
end
