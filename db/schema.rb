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

ActiveRecord::Schema[8.1].define(version: 2026_09_21_000010) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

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

  create_table "business_partners", force: :cascade do |t|
    t.string "address_line_1"
    t.string "address_line_2"
    t.string "city"
    t.string "country"
    t.datetime "created_at", null: false
    t.decimal "credit_limit"
    t.string "email"
    t.string "mobile"
    t.string "name"
    t.text "notes"
    t.integer "partner_type", default: 0
    t.integer "payment_terms", default: 0
    t.string "phone"
    t.string "postal_code"
    t.string "registration_number"
    t.string "state"
    t.integer "status", default: 0
    t.string "tax_number"
    t.datetime "updated_at", null: false
    t.string "website"
  end

  create_table "coupon_redemptions", force: :cascade do |t|
    t.decimal "amount", precision: 12, scale: 2, null: false
    t.bigint "business_partner_id"
    t.bigint "coupon_id", null: false
    t.datetime "created_at", null: false
    t.bigint "sale_id", null: false
    t.datetime "updated_at", null: false
    t.index ["business_partner_id"], name: "index_coupon_redemptions_on_business_partner_id"
    t.index ["coupon_id"], name: "index_coupon_redemptions_on_coupon_id"
    t.index ["sale_id"], name: "index_coupon_redemptions_on_sale_id"
  end

  create_table "coupons", force: :cascade do |t|
    t.boolean "active", default: true, null: false
    t.bigint "business_partner_id"
    t.string "code", null: false
    t.datetime "created_at", null: false
    t.string "discount_type", null: false
    t.datetime "expires_at"
    t.decimal "max_discount_amount", precision: 12, scale: 2
    t.decimal "min_order_amount", precision: 12, scale: 2
    t.integer "per_customer_limit"
    t.datetime "starts_at"
    t.datetime "updated_at", null: false
    t.integer "usage_limit"
    t.integer "used_count", default: 0, null: false
    t.decimal "value", precision: 12, scale: 2, null: false
    t.index ["business_partner_id"], name: "index_coupons_on_business_partner_id"
    t.index ["code"], name: "index_coupons_on_code", unique: true
  end

  create_table "delayed_jobs", force: :cascade do |t|
    t.integer "attempts", default: 0, null: false
    t.datetime "created_at"
    t.datetime "failed_at"
    t.text "handler", null: false
    t.text "last_error"
    t.datetime "locked_at"
    t.string "locked_by"
    t.integer "priority", default: 0, null: false
    t.string "queue"
    t.datetime "run_at"
    t.datetime "updated_at"
    t.index ["priority", "run_at"], name: "delayed_jobs_priority"
  end

  create_table "expenses", force: :cascade do |t|
    t.float "amount"
    t.datetime "created_at", null: false
    t.datetime "date_at"
    t.text "details"
    t.datetime "updated_at", null: false
  end

  create_table "inventories", force: :cascade do |t|
    t.integer "approve_by"
    t.string "barcode"
    t.string "batch_number"
    t.integer "business_partner_id"
    t.datetime "created_at", null: false
    t.text "description"
    t.date "expiry_date"
    t.bigint "item_id", null: false
    t.text "note"
    t.decimal "quantity", precision: 10, scale: 2, default: "0.0", null: false
    t.bigint "reference_id"
    t.string "reference_type"
    t.decimal "remaining_quantity", precision: 10, scale: 2, default: "0.0", null: false
    t.decimal "reorder_level", precision: 10, scale: 2, default: "0.0", null: false
    t.decimal "reorder_quantity", precision: 10, scale: 2, default: "0.0", null: false
    t.decimal "reserved_quantity", precision: 10, scale: 2, default: "0.0", null: false
    t.integer "status", default: 0, null: false
    t.date "transaction_date", null: false
    t.integer "transaction_type", default: 0, null: false
    t.integer "unit_of_measure", default: 0, null: false
    t.decimal "unit_purchase_cost", precision: 10, scale: 2, default: "0.0", null: false
    t.decimal "unit_sale_cost", precision: 10, scale: 2, default: "0.0", null: false
    t.datetime "updated_at", null: false
    t.bigint "warehouse_id", null: false
    t.index ["item_id", "warehouse_id", "transaction_date"], name: "index_inventories_on_item_warehouse_date"
    t.index ["item_id"], name: "index_inventories_on_item_id"
    t.index ["warehouse_id"], name: "index_inventories_on_warehouse_id"
  end

  create_table "inventory_transfers", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "destination_warehouse_id", null: false
    t.bigint "inventory_id", null: false
    t.string "note"
    t.decimal "quantity", precision: 12, scale: 2, null: false
    t.string "reference_no"
    t.bigint "source_warehouse_id", null: false
    t.integer "status", default: 0, null: false
    t.date "transfer_date", null: false
    t.datetime "updated_at", null: false
    t.index ["destination_warehouse_id"], name: "index_inventory_transfers_on_destination_warehouse_id"
    t.index ["inventory_id"], name: "index_inventory_transfers_on_inventory_id"
    t.index ["source_warehouse_id"], name: "index_inventory_transfers_on_source_warehouse_id"
  end

  create_table "items", force: :cascade do |t|
    t.string "brand"
    t.datetime "created_at", null: false
    t.string "model"
    t.string "name"
    t.integer "product_kind"
    t.string "sku"
    t.integer "status"
    t.integer "unit_of_measure"
    t.datetime "updated_at", null: false
    t.integer "valuation_method"
    t.index ["sku"], name: "index_items_on_sku"
  end

  create_table "partner_transactions", force: :cascade do |t|
    t.bigint "account_id"
    t.bigint "business_partner_id", null: false
    t.datetime "created_at", null: false
    t.decimal "credit", precision: 15, scale: 2, default: "0.0", null: false
    t.decimal "debit", precision: 15, scale: 2, default: "0.0", null: false
    t.text "note"
    t.bigint "reference_id"
    t.string "reference_type"
    t.date "transaction_date", null: false
    t.string "transaction_type", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_partner_transactions_on_account_id"
    t.index ["business_partner_id", "transaction_date"], name: "idx_on_business_partner_id_transaction_date_00b506320f"
    t.index ["business_partner_id"], name: "index_partner_transactions_on_business_partner_id"
    t.index ["reference_type", "reference_id"], name: "index_partner_transactions_on_reference_type_and_reference_id"
  end

  create_table "payments", force: :cascade do |t|
    t.decimal "amount", precision: 12, scale: 2, null: false
    t.datetime "created_at", null: false
    t.string "payment_method", null: false
    t.string "reference"
    t.bigint "sale_id", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id"
    t.index ["sale_id"], name: "index_payments_on_sale_id"
    t.index ["user_id"], name: "index_payments_on_user_id"
  end

  create_table "plutus_accounts", id: :serial, force: :cascade do |t|
    t.boolean "contra", default: false
    t.datetime "created_at", precision: nil
    t.string "name"
    t.string "type"
    t.datetime "updated_at", precision: nil
    t.index ["name", "type"], name: "index_plutus_accounts_on_name_and_type"
  end

  create_table "plutus_amounts", id: :serial, force: :cascade do |t|
    t.integer "account_id"
    t.decimal "amount", precision: 20, scale: 10
    t.integer "entry_id"
    t.string "type"
    t.index ["account_id", "entry_id"], name: "index_plutus_amounts_on_account_id_and_entry_id"
    t.index ["entry_id", "account_id"], name: "index_plutus_amounts_on_entry_id_and_account_id"
    t.index ["type"], name: "index_plutus_amounts_on_type"
  end

  create_table "plutus_entries", id: :serial, force: :cascade do |t|
    t.integer "commercial_document_id"
    t.string "commercial_document_type"
    t.datetime "created_at", precision: nil
    t.date "date"
    t.string "description"
    t.datetime "updated_at", precision: nil
    t.index ["commercial_document_id", "commercial_document_type"], name: "index_entries_on_commercial_doc"
    t.index ["date"], name: "index_plutus_entries_on_date"
  end

  create_table "pos_devices", force: :cascade do |t|
    t.string "code", null: false
    t.datetime "created_at", null: false
    t.integer "last_invoice_seq", default: 0, null: false
    t.datetime "last_seen_at"
    t.datetime "last_sync_at"
    t.string "name"
    t.integer "pending_count", default: 0, null: false
    t.datetime "updated_at", null: false
    t.index ["code"], name: "index_pos_devices_on_code", unique: true
  end

  create_table "pos_settings", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "key", null: false
    t.datetime "updated_at", null: false
    t.text "value"
    t.index ["key"], name: "index_pos_settings_on_key", unique: true
  end

  create_table "production_run_outputs", force: :cascade do |t|
    t.decimal "allocated_cost", precision: 12, scale: 2, null: false
    t.datetime "created_at", null: false
    t.bigint "item_id", null: false
    t.decimal "market_value_per_unit", precision: 12, scale: 2, null: false
    t.bigint "production_run_id", null: false
    t.decimal "quantity_produced", precision: 12, scale: 2, null: false
    t.integer "status", default: 0, null: false
    t.datetime "updated_at", null: false
    t.index ["item_id"], name: "index_production_run_outputs_on_item_id"
    t.index ["production_run_id"], name: "index_production_run_outputs_on_production_run_id"
  end

  create_table "production_runs", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "inventory_id", null: false
    t.date "production_date", null: false
    t.decimal "quantity_consumed", precision: 12, scale: 2, null: false
    t.string "reference_no"
    t.integer "status", default: 0, null: false
    t.datetime "updated_at", null: false
    t.index ["inventory_id"], name: "index_production_runs_on_inventory_id"
  end

  create_table "production_yield_rules", force: :cascade do |t|
    t.decimal "cost", precision: 12, scale: 2
    t.datetime "created_at", null: false
    t.decimal "expected_ratio", precision: 6, scale: 4, null: false
    t.bigint "input_item_id", null: false
    t.integer "output_category", default: 0, null: false
    t.bigint "output_item_id", null: false
    t.decimal "sale_price", precision: 12, scale: 2
    t.datetime "updated_at", null: false
    t.index ["input_item_id", "output_item_id"], name: "index_production_yield_rules_on_input_and_output", unique: true
    t.index ["input_item_id"], name: "index_production_yield_rules_on_input_item_id"
    t.index ["output_item_id"], name: "index_production_yield_rules_on_output_item_id"
  end

  create_table "promotions", force: :cascade do |t|
    t.boolean "active", default: true, null: false
    t.integer "buy_qty"
    t.bigint "category_id"
    t.datetime "created_at", null: false
    t.datetime "ends_at"
    t.integer "get_qty"
    t.decimal "min_order_amount", precision: 12, scale: 2
    t.string "name", null: false
    t.integer "priority", default: 0, null: false
    t.bigint "product_id"
    t.string "promo_type", null: false
    t.string "scope", null: false
    t.boolean "stackable", default: false, null: false
    t.datetime "starts_at"
    t.datetime "updated_at", null: false
    t.decimal "value", precision: 12, scale: 2
    t.index ["product_id"], name: "index_promotions_on_product_id"
  end

  create_table "sale_discounts", force: :cascade do |t|
    t.decimal "amount", precision: 12, scale: 2, null: false
    t.datetime "created_at", null: false
    t.string "kind", null: false
    t.string "label"
    t.bigint "sale_id", null: false
    t.bigint "sale_item_id"
    t.bigint "source_id"
    t.string "source_type"
    t.datetime "updated_at", null: false
    t.decimal "value", precision: 12, scale: 2
    t.string "value_type"
    t.index ["sale_id"], name: "index_sale_discounts_on_sale_id"
    t.index ["sale_item_id"], name: "index_sale_discounts_on_sale_item_id"
  end

  create_table "sale_items", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.decimal "discount", precision: 12, scale: 2, default: "0.0", null: false
    t.decimal "gross_total", precision: 12, scale: 2, null: false
    t.decimal "line_total", precision: 12, scale: 2, null: false
    t.bigint "product_id", null: false
    t.integer "quantity", null: false
    t.bigint "sale_id", null: false
    t.decimal "tax_amount", precision: 12, scale: 2, default: "0.0", null: false
    t.decimal "tax_rate", precision: 5, scale: 2, default: "0.0", null: false
    t.decimal "unit_cost", precision: 12, scale: 2, default: "0.0", null: false
    t.decimal "unit_price", precision: 12, scale: 2, null: false
    t.datetime "updated_at", null: false
    t.index ["product_id"], name: "index_sale_items_on_product_id"
    t.index ["sale_id"], name: "index_sale_items_on_sale_id"
  end

  create_table "sales", force: :cascade do |t|
    t.integer "business_partner_id"
    t.text "cancel_reason"
    t.datetime "cancelled_at"
    t.bigint "cancelled_by_id"
    t.decimal "change_given", precision: 12, scale: 2, default: "0.0", null: false
    t.string "client_uuid", null: false
    t.string "coupon_code"
    t.datetime "created_at", null: false
    t.boolean "created_offline", default: false, null: false
    t.decimal "discount", precision: 12, scale: 2, default: "0.0", null: false
    t.string "invoice_no", null: false
    t.boolean "needs_review", default: false, null: false
    t.text "note"
    t.decimal "paid_amount", precision: 12, scale: 2, default: "0.0", null: false
    t.bigint "pos_device_id"
    t.boolean "prices_include_tax", default: false, null: false
    t.text "review_notes"
    t.datetime "reviewed_at"
    t.bigint "reviewed_by_id"
    t.datetime "sold_at", null: false
    t.integer "status", default: 0, null: false
    t.decimal "subtotal", precision: 12, scale: 2, default: "0.0", null: false
    t.datetime "synced_at"
    t.bigint "synced_by_id"
    t.decimal "tax", precision: 12, scale: 2, default: "0.0", null: false
    t.decimal "total", precision: 12, scale: 2, default: "0.0", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["cancelled_by_id"], name: "index_sales_on_cancelled_by_id"
    t.index ["client_uuid"], name: "index_sales_on_client_uuid", unique: true
    t.index ["invoice_no"], name: "index_sales_on_invoice_no", unique: true
    t.index ["needs_review"], name: "index_sales_on_needs_review"
    t.index ["pos_device_id"], name: "index_sales_on_pos_device_id"
    t.index ["reviewed_by_id"], name: "index_sales_on_reviewed_by_id"
    t.index ["sold_at"], name: "index_sales_on_sold_at"
    t.index ["status"], name: "index_sales_on_status"
    t.index ["synced_by_id"], name: "index_sales_on_synced_by_id"
    t.index ["user_id"], name: "index_sales_on_user_id"
  end

  create_table "tax_rates", force: :cascade do |t|
    t.string "code"
    t.datetime "created_at", null: false
    t.text "detail"
    t.string "name"
    t.float "rate"
    t.integer "status", default: 0
    t.integer "tax_type", default: 0
    t.datetime "updated_at", null: false
  end

  create_table "users", force: :cascade do |t|
    t.datetime "confirmation_sent_at", precision: nil
    t.string "confirmation_token"
    t.datetime "confirmed_at", precision: nil
    t.datetime "created_at", precision: nil, null: false
    t.datetime "current_sign_in_at", precision: nil
    t.inet "current_sign_in_ip"
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.integer "failed_attempts", default: 0, null: false
    t.datetime "last_sign_in_at", precision: nil
    t.inet "last_sign_in_ip"
    t.datetime "locked_at", precision: nil
    t.datetime "remember_created_at", precision: nil
    t.datetime "reset_password_sent_at", precision: nil
    t.string "reset_password_token"
    t.integer "role", default: 0
    t.integer "sign_in_count", default: 0, null: false
    t.string "unconfirmed_email"
    t.string "unlock_token"
    t.datetime "updated_at", precision: nil, null: false
    t.index ["confirmation_token"], name: "index_users_on_confirmation_token", unique: true
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
    t.index ["unlock_token"], name: "index_users_on_unlock_token", unique: true
  end

  create_table "vouchers", force: :cascade do |t|
    t.float "amount"
    t.datetime "created_at", null: false
    t.date "date_at"
    t.text "detail"
    t.integer "status"
    t.datetime "updated_at", null: false
    t.string "voucher_code"
    t.integer "voucher_type"
    t.bigint "voucherable_id"
    t.string "voucherable_type"
    t.index ["voucherable_type", "voucherable_id"], name: "index_vouchers_on_voucherable"
  end

  create_table "warehouses", force: :cascade do |t|
    t.string "code"
    t.datetime "created_at", null: false
    t.string "name"
    t.integer "status"
    t.datetime "updated_at", null: false
    t.integer "warehouse_type"
    t.index ["code"], name: "index_warehouses_on_code"
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "coupon_redemptions", "business_partners"
  add_foreign_key "coupon_redemptions", "coupons"
  add_foreign_key "coupon_redemptions", "sales"
  add_foreign_key "coupons", "business_partners"
  add_foreign_key "inventories", "items"
  add_foreign_key "inventories", "warehouses"
  add_foreign_key "inventory_transfers", "inventories"
  add_foreign_key "inventory_transfers", "warehouses", column: "destination_warehouse_id"
  add_foreign_key "inventory_transfers", "warehouses", column: "source_warehouse_id"
  add_foreign_key "partner_transactions", "business_partners"
  add_foreign_key "partner_transactions", "plutus_accounts", column: "account_id"
  add_foreign_key "payments", "sales"
  add_foreign_key "payments", "users"
  add_foreign_key "production_run_outputs", "items"
  add_foreign_key "production_run_outputs", "production_runs"
  add_foreign_key "production_runs", "inventories"
  add_foreign_key "production_yield_rules", "items", column: "input_item_id"
  add_foreign_key "production_yield_rules", "items", column: "output_item_id"
  add_foreign_key "promotions", "items", column: "product_id"
  add_foreign_key "sale_discounts", "sale_items"
  add_foreign_key "sale_discounts", "sales"
  add_foreign_key "sale_items", "items", column: "product_id"
  add_foreign_key "sale_items", "sales"
  add_foreign_key "sales", "pos_devices"
  add_foreign_key "sales", "users"
  add_foreign_key "sales", "users", column: "cancelled_by_id"
  add_foreign_key "sales", "users", column: "reviewed_by_id"
  add_foreign_key "sales", "users", column: "synced_by_id"
end
