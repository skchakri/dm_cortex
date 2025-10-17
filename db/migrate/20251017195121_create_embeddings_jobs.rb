class CreateEmbeddingsJobs < ActiveRecord::Migration[8.0]
  def change
    create_table :embeddings_jobs, id: :uuid do |t|
      t.string :source_type, null: false
      t.uuid :source_id, null: false
      t.string :status, null: false, default: "pending"
      t.text :error_details
      t.integer :attempts, default: 0
      t.datetime :completed_at

      t.timestamps
    end

    add_index :embeddings_jobs, [:source_type, :source_id]
    add_index :embeddings_jobs, :status
    add_index :embeddings_jobs, :created_at
  end
end
