# frozen_string_literal: true

class AddOwnerToOpportunities < ActiveRecord::Migration[8.1]
  def change
    add_reference :opportunities, :owner, null: true, foreign_key: { to_table: :users }
  end
end
