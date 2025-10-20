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

ActiveRecord::Schema[8.0].define(version: 2025_10_18_173211) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "citext"
  enable_extension "pg_catalog.plpgsql"
  enable_extension "uuid-ossp"
  enable_extension "vector"

  create_table "ai_requests", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "client_id", null: false
    t.uuid "user_id"
    t.string "request_type", null: false
    t.string "ai_model", null: false
    t.string "provider", null: false
    t.integer "input_tokens", default: 0
    t.text "payload_summary"
    t.string "context_hash"
    t.string "status", default: "pending", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["client_id"], name: "index_ai_requests_on_client_id"
    t.index ["context_hash"], name: "index_ai_requests_on_context_hash"
    t.index ["created_at"], name: "index_ai_requests_on_created_at"
    t.index ["request_type"], name: "index_ai_requests_on_request_type"
    t.index ["status"], name: "index_ai_requests_on_status"
    t.index ["user_id"], name: "index_ai_requests_on_user_id"
  end

  create_table "ai_responses", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "ai_request_id", null: false
    t.integer "output_tokens", default: 0
    t.jsonb "response_metadata", default: {}
    t.text "error_details"
    t.integer "latency_ms"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["ai_request_id"], name: "index_ai_responses_on_ai_request_id", unique: true
  end

  create_table "client_markets", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "client_id", null: false
    t.string "market_id", null: false
    t.string "name", null: false
    t.string "country_iso", limit: 2, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["client_id", "market_id"], name: "index_client_markets_on_client_id_and_market_id", unique: true
    t.index ["client_id"], name: "index_client_markets_on_client_id"
    t.index ["country_iso"], name: "index_client_markets_on_country_iso"
  end

  create_table "client_products", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "client_id", null: false
    t.uuid "client_market_id", null: false
    t.string "sku", null: false
    t.string "name", null: false
    t.text "description"
    t.integer "price_cents", default: 0
    t.string "price_currency", default: "USD"
    t.jsonb "metadata", default: {}
    t.vector "embedding", limit: 1536
    t.string "embedding_model"
    t.datetime "embedding_generated_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["client_id", "sku"], name: "index_client_products_on_client_id_and_sku", unique: true
    t.index ["client_id"], name: "index_client_products_on_client_id"
    t.index ["client_market_id"], name: "index_client_products_on_client_market_id"
    t.index ["embedding"], name: "index_client_products_on_embedding", opclass: :vector_cosine_ops, using: :ivfflat
  end

  create_table "clients", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "name", null: false
    t.string "business_type"
    t.string "time_zone", default: "UTC"
    t.citext "email", null: false
    t.string "slug", null: false
    t.string "status", default: "active", null: false
    t.string "default_model", default: "gpt-4o-mini"
    t.integer "monthly_token_quota", default: 1000000
    t.integer "image_quota", default: 100
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_clients_on_email", unique: true
    t.index ["slug"], name: "index_clients_on_slug", unique: true
    t.index ["status"], name: "index_clients_on_status"
  end

  create_table "countries", primary_key: "iso_code", id: { type: :string, limit: 2 }, force: :cascade do |t|
    t.string "name", null: false
    t.string "currency_iso", limit: 3, null: false
    t.string "default_locale"
    t.string "region"
    t.jsonb "metadata", default: {}
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["currency_iso"], name: "index_countries_on_currency_iso"
    t.index ["iso_code"], name: "index_countries_on_iso_code", unique: true
    t.index ["region"], name: "index_countries_on_region"
  end

  create_table "embeddings_jobs", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.string "source_type", null: false
    t.uuid "source_id", null: false
    t.string "status", default: "pending", null: false
    t.text "error_details"
    t.integer "attempts", default: 0
    t.datetime "completed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["created_at"], name: "index_embeddings_jobs_on_created_at"
    t.index ["source_type", "source_id"], name: "index_embeddings_jobs_on_source_type_and_source_id"
    t.index ["status"], name: "index_embeddings_jobs_on_status"
  end

  create_table "order_items", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "order_id", null: false
    t.string "product_type"
    t.uuid "product_id"
    t.string "name", null: false
    t.string "sku"
    t.integer "quantity", default: 1
    t.integer "unit_price_cents", default: 0
    t.jsonb "metadata", default: {}
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["order_id"], name: "index_order_items_on_order_id"
    t.index ["product_type", "product_id"], name: "index_order_items_on_product"
    t.index ["product_type", "product_id"], name: "index_order_items_on_product_type_and_product_id"
  end

  create_table "orders", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "client_id", null: false
    t.uuid "user_id", null: false
    t.string "external_order_id"
    t.datetime "ordered_at", null: false
    t.integer "total_cents", default: 0
    t.string "currency", default: "USD"
    t.jsonb "raw_payload", default: {}
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["client_id", "external_order_id"], name: "index_orders_on_client_id_and_external_order_id", unique: true
    t.index ["client_id"], name: "index_orders_on_client_id"
    t.index ["ordered_at"], name: "index_orders_on_ordered_at"
    t.index ["user_id"], name: "index_orders_on_user_id"
  end

  create_table "purchase_profiles", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "user_id", null: false
    t.integer "order_count", default: 0
    t.datetime "last_order_at"
    t.integer "avg_order_value_cents", default: 0
    t.jsonb "favorite_categories", default: []
    t.integer "preferred_frequency_days"
    t.jsonb "metadata", default: {}
    t.vector "embedding", limit: 1536
    t.string "embedding_model"
    t.datetime "embedding_generated_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["embedding"], name: "index_purchase_profiles_on_embedding", opclass: :vector_cosine_ops, using: :ivfflat
    t.index ["last_order_at"], name: "index_purchase_profiles_on_last_order_at"
    t.index ["user_id"], name: "index_purchase_profiles_on_user_id", unique: true
  end

  create_table "token_usages", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "client_id", null: false
    t.uuid "user_id"
    t.datetime "period_start", null: false
    t.datetime "period_end", null: false
    t.integer "prompt_tokens", default: 0
    t.integer "completion_tokens", default: 0
    t.integer "image_generations", default: 0
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["client_id", "period_start"], name: "index_token_usages_on_client_id_and_period_start"
    t.index ["client_id"], name: "index_token_usages_on_client_id"
    t.index ["period_start"], name: "index_token_usages_on_period_start"
    t.index ["user_id"], name: "index_token_usages_on_user_id"
  end

  create_table "user_contexts", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.uuid "user_id", null: false
    t.jsonb "demographics", default: {}
    t.vector "embedding", limit: 1536
    t.string "embedding_model"
    t.datetime "embedding_generated_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["embedding"], name: "index_user_contexts_on_embedding", opclass: :vector_cosine_ops, using: :ivfflat
    t.index ["user_id"], name: "index_user_contexts_on_user_id", unique: true
  end

  create_table "users", id: :uuid, default: -> { "gen_random_uuid()" }, force: :cascade do |t|
    t.citext "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "reset_password_token"
    t.datetime "reset_password_sent_at"
    t.datetime "remember_created_at"
    t.integer "sign_in_count", default: 0, null: false
    t.datetime "current_sign_in_at"
    t.datetime "last_sign_in_at"
    t.string "current_sign_in_ip"
    t.string "last_sign_in_ip"
    t.uuid "client_id"
    t.string "role", default: "user", null: false
    t.string "status", default: "active", null: false
    t.string "api_token_digest"
    t.integer "monthly_limit"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "user_type"
    t.boolean "active", default: true, null: false
    t.index ["api_token_digest"], name: "index_users_on_api_token_digest", unique: true
    t.index ["client_id", "email"], name: "index_users_on_client_id_and_email", unique: true
    t.index ["client_id"], name: "index_users_on_client_id"
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
    t.index ["role"], name: "index_users_on_role"
    t.index ["status"], name: "index_users_on_status"
  end

  add_foreign_key "ai_requests", "clients"
  add_foreign_key "ai_requests", "users"
  add_foreign_key "ai_responses", "ai_requests"
  add_foreign_key "client_markets", "clients"
  add_foreign_key "client_markets", "countries", column: "country_iso", primary_key: "iso_code"
  add_foreign_key "client_products", "client_markets"
  add_foreign_key "client_products", "clients"
  add_foreign_key "order_items", "orders"
  add_foreign_key "orders", "clients"
  add_foreign_key "orders", "users"
  add_foreign_key "purchase_profiles", "users"
  add_foreign_key "token_usages", "clients"
  add_foreign_key "token_usages", "users"
  add_foreign_key "user_contexts", "users"
  add_foreign_key "users", "clients"
end
