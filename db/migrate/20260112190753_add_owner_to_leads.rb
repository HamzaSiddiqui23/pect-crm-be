# frozen_string_literal: true

class AddOwnerToLeads < ActiveRecord::Migration[8.1]
  def change
    add_reference :leads, :owner, null: true, foreign_key: { to_table: :users }
  end
end
