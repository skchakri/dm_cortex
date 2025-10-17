class CreateAiResponses < ActiveRecord::Migration[8.0]
  def change
    create_table :ai_responses, id: :uuid do |t|
      t.references :ai_request, null: false, foreign_key: true, type: :uuid, index: { unique: true }
      t.integer :output_tokens, default: 0
      t.jsonb :response_metadata, default: {}
      t.text :error_details
      t.integer :latency_ms

      t.timestamps
    end
  end
end
