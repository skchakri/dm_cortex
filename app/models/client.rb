class Client < ApplicationRecord
  # Associations
  has_many :users, dependent: :restrict_with_error
  has_many :client_markets, dependent: :destroy
  has_many :client_products, dependent: :destroy
  has_many :orders, dependent: :destroy
  has_many :ai_requests, dependent: :destroy
  has_many :token_usages, dependent: :destroy

  # Validations
  validates :name, presence: true
  validates :email, presence: true, uniqueness: { case_sensitive: false },
                    format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :slug, presence: true, uniqueness: { case_sensitive: false },
                   format: { with: /\A[a-z0-9\-]+\z/, message: "only allows lowercase letters, numbers, and hyphens" }
  validates :status, presence: true, inclusion: { in: %w[active inactive suspended] }
  validates :monthly_token_quota, numericality: { greater_than_or_equal_to: 0 }, allow_nil: true
  validates :image_quota, numericality: { greater_than_or_equal_to: 0 }, allow_nil: true
  validates :time_zone, inclusion: { in: ActiveSupport::TimeZone.all.map(&:name) }, allow_nil: true

  # Callbacks
  before_validation :generate_slug, if: :new_record?
  before_validation :normalize_email

  # Scopes
  scope :active, -> { where(status: "active") }
  scope :inactive, -> { where(status: "inactive") }
  scope :suspended, -> { where(status: "suspended") }

  # Instance methods
  def active?
    status == "active"
  end

  def suspended?
    status == "suspended"
  end

  def token_quota_remaining
    return Float::INFINITY if monthly_token_quota.nil?

    used = token_usages.where("period_start >= ?", Time.current.beginning_of_month)
                       .sum("prompt_tokens + completion_tokens")
    monthly_token_quota - used
  end

  def image_quota_remaining
    return Float::INFINITY if image_quota.nil?

    used = token_usages.where("period_start >= ?", Time.current.beginning_of_month).sum(:image_generations)
    image_quota - used
  end

  private

  def generate_slug
    return if slug.present?

    self.slug = name&.parameterize
  end

  def normalize_email
    self.email = email&.downcase&.strip
  end
end
