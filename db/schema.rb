# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_02_02_163530) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "accounts", force: :cascade do |t|
    t.string "city"
    t.string "company_size"
    t.bigint "converted_from_lead_id"
    t.string "country"
    t.datetime "created_at", null: false
    t.string "email"
    t.string "industry"
    t.string "name", null: false
    t.text "notes"
    t.bigint "owner_id"
    t.string "phone"
    t.string "postal_code"
    t.decimal "potential_project_value", precision: 15, scale: 2
    t.integer "potential_projects"
    t.string "state"
    t.integer "status", default: 0, null: false
    t.string "street_address"
    t.datetime "updated_at", null: false
    t.string "website"
    t.index ["converted_from_lead_id"], name: "index_accounts_on_converted_from_lead_id"
    t.index ["email"], name: "index_accounts_on_email"
    t.index ["name"], name: "index_accounts_on_name"
    t.index ["owner_id"], name: "index_accounts_on_owner_id"
    t.index ["status"], name: "index_accounts_on_status"
  end

  create_table "active_storage_attachments", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.bigint "record_id", null: false
    t.string "record_type", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.string "content_type"
    t.datetime "created_at", null: false
    t.string "filename", null: false
    t.string "key", null: false
    t.text "metadata"
    t.string "service_name", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "activities", force: :cascade do |t|
    t.bigint "account_id"
    t.integer "activity_type", default: 0, null: false
    t.bigint "activityable_id"
    t.string "activityable_type"
    t.text "body"
    t.bigint "contact_id"
    t.datetime "created_at", null: false
    t.bigint "lead_id"
    t.datetime "occurred_at", null: false
    t.bigint "opportunity_id"
    t.string "subject"
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["account_id"], name: "index_activities_on_account_id"
    t.index ["activity_type"], name: "index_activities_on_activity_type"
    t.index ["activityable_type", "activityable_id"], name: "index_activities_on_activityable"
    t.index ["contact_id"], name: "index_activities_on_contact_id"
    t.index ["lead_id"], name: "index_activities_on_lead_id"
    t.index ["occurred_at"], name: "index_activities_on_occurred_at"
    t.index ["opportunity_id"], name: "index_activities_on_opportunity_id"
    t.index ["user_id"], name: "index_activities_on_user_id"
  end

  create_table "comment_user_tags", force: :cascade do |t|
    t.bigint "comment_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["comment_id", "user_id"], name: "index_comment_user_tags_on_comment_id_and_user_id", unique: true
    t.index ["comment_id"], name: "index_comment_user_tags_on_comment_id"
    t.index ["user_id"], name: "index_comment_user_tags_on_user_id"
  end

  create_table "comments", force: :cascade do |t|
    t.text "body", null: false
    t.bigint "commentable_id", null: false
    t.string "commentable_type", null: false
    t.datetime "created_at", null: false
    t.bigint "parent_comment_id"
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["commentable_type", "commentable_id"], name: "index_comments_on_commentable"
    t.index ["commentable_type", "commentable_id"], name: "index_comments_on_commentable_type_and_commentable_id"
    t.index ["created_at"], name: "index_comments_on_created_at"
    t.index ["parent_comment_id"], name: "index_comments_on_parent_comment_id"
    t.index ["user_id"], name: "index_comments_on_user_id"
  end

  create_table "contacts", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.datetime "created_at", null: false
    t.string "email"
    t.string "first_name", null: false
    t.string "job_title"
    t.string "last_name", null: false
    t.text "notes"
    t.bigint "owner_id"
    t.string "phone"
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_contacts_on_account_id"
    t.index ["email"], name: "index_contacts_on_email"
    t.index ["first_name", "last_name"], name: "index_contacts_on_first_name_and_last_name"
    t.index ["owner_id"], name: "index_contacts_on_owner_id"
  end

  create_table "emails", force: :cascade do |t|
    t.bigint "activity_id", null: false
    t.string "bcc_emails", default: [], array: true
    t.string "cc_emails", default: [], array: true
    t.datetime "created_at", null: false
    t.integer "direction", default: 0, null: false
    t.string "from_email", null: false
    t.text "html_body"
    t.string "in_reply_to"
    t.string "message_id", null: false
    t.datetime "received_at"
    t.text "references"
    t.datetime "sent_at"
    t.string "subject"
    t.text "text_body"
    t.string "thread_id"
    t.string "to_emails", default: [], array: true
    t.datetime "updated_at", null: false
    t.index ["activity_id"], name: "index_emails_on_activity_id", unique: true
    t.index ["direction"], name: "index_emails_on_direction"
    t.index ["in_reply_to"], name: "index_emails_on_in_reply_to"
    t.index ["message_id"], name: "index_emails_on_message_id", unique: true
    t.index ["thread_id"], name: "index_emails_on_thread_id"
  end

  create_table "leads", force: :cascade do |t|
    t.string "city"
    t.string "company_name"
    t.string "company_size"
    t.datetime "converted_at"
    t.bigint "converted_to_account_id"
    t.string "country", default: "Pakistan"
    t.datetime "created_at", null: false
    t.bigint "created_by_id", null: false
    t.string "email"
    t.string "first_name"
    t.string "industry"
    t.string "last_name"
    t.text "notes"
    t.bigint "owner_id"
    t.string "phone"
    t.string "postal_code"
    t.decimal "potential_project_value", precision: 15, scale: 2
    t.integer "potential_projects"
    t.string "source"
    t.string "state"
    t.integer "status", default: 0, null: false
    t.string "street_address"
    t.datetime "updated_at", null: false
    t.string "website"
    t.index ["city"], name: "index_leads_on_city"
    t.index ["converted_to_account_id"], name: "index_leads_on_converted_to_account_id"
    t.index ["created_by_id"], name: "index_leads_on_created_by_id"
    t.index ["email"], name: "index_leads_on_email"
    t.index ["owner_id"], name: "index_leads_on_owner_id"
    t.index ["state"], name: "index_leads_on_state"
    t.index ["status"], name: "index_leads_on_status"
  end

  create_table "opportunities", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.date "close_date"
    t.datetime "created_at", null: false
    t.text "description"
    t.decimal "estimated_value", precision: 15, scale: 2
    t.datetime "last_contacted_at"
    t.string "location"
    t.bigint "main_contact_id"
    t.string "name", null: false
    t.text "notes"
    t.integer "number_of_projects"
    t.bigint "owner_id"
    t.integer "probability"
    t.integer "project_type", default: 0, null: false
    t.integer "stage", default: 0, null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_opportunities_on_account_id"
    t.index ["close_date"], name: "index_opportunities_on_close_date"
    t.index ["last_contacted_at"], name: "index_opportunities_on_last_contacted_at"
    t.index ["main_contact_id"], name: "index_opportunities_on_main_contact_id"
    t.index ["owner_id"], name: "index_opportunities_on_owner_id"
    t.index ["project_type"], name: "index_opportunities_on_project_type"
    t.index ["stage"], name: "index_opportunities_on_stage"
  end

  create_table "users", force: :cascade do |t|
    t.boolean "allow_password_change", default: false
    t.datetime "confirmation_sent_at"
    t.string "confirmation_token"
    t.datetime "confirmed_at"
    t.datetime "created_at", null: false
    t.string "email", null: false
    t.string "encrypted_password", default: "", null: false
    t.integer "failed_attempts", default: 0, null: false
    t.string "job_title"
    t.datetime "locked_at"
    t.string "name", null: false
    t.string "provider", default: "email", null: false
    t.datetime "remember_created_at"
    t.datetime "reset_password_sent_at"
    t.string "reset_password_token"
    t.json "tokens"
    t.string "uid", default: "", null: false
    t.string "unconfirmed_email"
    t.string "unlock_token"
    t.datetime "updated_at", null: false
    t.index ["confirmation_token"], name: "index_users_on_confirmation_token", unique: true
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
    t.index ["uid", "provider"], name: "index_users_on_uid_and_provider", unique: true
    t.index ["unlock_token"], name: "index_users_on_unlock_token", unique: true
  end

  add_foreign_key "accounts", "leads", column: "converted_from_lead_id"
  add_foreign_key "accounts", "users", column: "owner_id"
  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "activities", "accounts"
  add_foreign_key "activities", "contacts"
  add_foreign_key "activities", "leads"
  add_foreign_key "activities", "opportunities"
  add_foreign_key "activities", "users"
  add_foreign_key "comment_user_tags", "comments"
  add_foreign_key "comment_user_tags", "users"
  add_foreign_key "comments", "comments", column: "parent_comment_id"
  add_foreign_key "comments", "users"
  add_foreign_key "contacts", "accounts"
  add_foreign_key "contacts", "users", column: "owner_id"
  add_foreign_key "emails", "activities"
  add_foreign_key "leads", "accounts", column: "converted_to_account_id"
  add_foreign_key "leads", "users", column: "created_by_id"
  add_foreign_key "leads", "users", column: "owner_id"
  add_foreign_key "opportunities", "accounts"
  add_foreign_key "opportunities", "contacts", column: "main_contact_id"
  add_foreign_key "opportunities", "users", column: "owner_id"
end
