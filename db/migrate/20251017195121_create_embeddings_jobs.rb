class CreateEmbeddingsJobs < ActiveRecord::Migration[8.0]
  def change
    create_table :embeddings_jobs, id: :uuid do |t|
      t.string :source_type
      t.uuid :source_id
      t.string :status
      t.text :error_details
      t.integer :attempts

      t.timestamps
    end
  end
end
