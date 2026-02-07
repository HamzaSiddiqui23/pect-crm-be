# frozen_string_literal: true

class AddOwnerToContacts < ActiveRecord::Migration[8.1]
  def change
    add_reference :contacts, :owner, null: true, foreign_key: { to_table: :users }
  end
end
