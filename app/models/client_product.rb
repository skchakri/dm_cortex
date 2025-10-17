class ClientProduct < ApplicationRecord
  # pgvector support
  has_neighbors :embedding

  # Associations
  belongs_to :client
  belongs_to :client_market
  has_many :order_items, dependent: :nullify

  # Monetize
  monetize :price_cents

  # Validations
  validates :sku, presence: true, uniqueness: { scope: :client_id }
  validates :name, presence: true
  validates :price_cents, numericality: { greater_than_or_equal_to: 0 }

  # Scopes
  scope :for_client, ->(client) { where(client: client) }
  scope :for_market, ->(market) { where(client_market: market) }
  scope :with_embeddings, -> { where.not(embedding: nil) }
  scope :without_embeddings, -> { where(embedding: nil) }
  scope :needs_embedding_refresh, -> { where("embedding_generated_at < updated_at OR embedding_generated_at IS NULL") }

  # Instance methods
  def embedding_stale?
    embedding_generated_at.nil? || (embedding_generated_at < updated_at)
  end

  def nearest_products(limit: 10)
    return self.class.none if embedding.nil?

    nearest_neighbors(:embedding, distance: "cosine")
      .where(client_id: client_id)
      .where.not(id: id)
      .limit(limit)
  end

  def similar_products(limit: 10, threshold: 0.8)
    return self.class.none if embedding.nil?

    nearest_neighbors(:embedding, distance: "cosine")
      .where(client_id: client_id)
      .where.not(id: id)
      .where("1 - (embedding <=> ?) > ?", embedding, threshold)
      .limit(limit)
  end
end
