class ClientMarket < ApplicationRecord
  # Associations
  belongs_to :client
  belongs_to :country, foreign_key: :country_iso, primary_key: :iso_code
  has_many :client_products, dependent: :destroy

  # Validations
  validates :market_id, presence: true, uniqueness: { scope: :client_id }
  validates :name, presence: true
  validates :country_iso, presence: true

  # Scopes
  scope :for_client, ->(client) { where(client: client) }
  scope :for_country, ->(country_iso) { where(country_iso: country_iso) }
end
