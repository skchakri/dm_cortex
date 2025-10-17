class CreateUserContexts < ActiveRecord::Migration[8.0]
  def change
    create_table :user_contexts, id: :uuid do |t|
      t.references :user, null: false, foreign_key: true, type: :uuid, index: { unique: true }
      t.jsonb :demographics, default: {}
      t.vector :embedding, limit: 1536
      t.string :embedding_model
      t.datetime :embedding_generated_at

      t.timestamps
    end

    add_index :user_contexts, :embedding, using: :ivfflat, opclass: :vector_cosine_ops
  end
end
