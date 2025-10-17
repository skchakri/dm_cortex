class CreateAiRequests < ActiveRecord::Migration[8.0]
  def change
    create_table :ai_requests, id: :uuid do |t|
      t.references :client, null: false, foreign_key: true, type: :uuid
      t.references :user, null: true, foreign_key: true, type: :uuid
      t.string :request_type, null: false
      t.string :ai_model, null: false
      t.string :provider, null: false
      t.integer :input_tokens, default: 0
      t.text :payload_summary
      t.string :context_hash
      t.string :status, null: false, default: "pending"

      t.timestamps
    end

    add_index :ai_requests, :client_id
    add_index :ai_requests, :user_id
    add_index :ai_requests, :request_type
    add_index :ai_requests, :status
    add_index :ai_requests, :context_hash
    add_index :ai_requests, :created_at
  end
end
