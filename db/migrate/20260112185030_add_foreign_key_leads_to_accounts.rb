# frozen_string_literal: true

class AddForeignKeyLeadsToAccounts < ActiveRecord::Migration[8.1]
  def change
    add_foreign_key :leads, :accounts, column: :converted_to_account_id
  end
end
