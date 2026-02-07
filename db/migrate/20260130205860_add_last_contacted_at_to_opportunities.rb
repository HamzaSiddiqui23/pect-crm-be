# frozen_string_literal: true

class AddLastContactedAtToOpportunities < ActiveRecord::Migration[8.1]
  def change
    add_column :opportunities, :last_contacted_at, :datetime
    add_index :opportunities, :last_contacted_at
  end
end
