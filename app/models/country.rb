class Country < ApplicationRecord
  self.primary_key = "iso_code"

  # Associations
  has_many :client_markets, foreign_key: :country_iso, primary_key: :iso_code

  # Validations
  validates :iso_code, presence: true, uniqueness: true, length: { is: 2 },
                       format: { with: /\A[A-Z]{2}\z/, message: "must be 2 uppercase letters" }
  validates :name, presence: true
  validates :currency_iso, presence: true, length: { is: 3 },
                           format: { with: /\A[A-Z]{3}\z/, message: "must be 3 uppercase letters" }
  validates :default_locale, format: { with: /\A[a-z]{2}(-[A-Z]{2})?\z/, message: "must be in format: en or en-US" }, allow_nil: true

  # Scopes
  scope :by_region, ->(region) { where(region: region) }
  scope :by_currency, ->(currency) { where(currency_iso: currency) }
end
