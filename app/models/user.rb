class User < ApplicationRecord
  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable, :trackable

  # Associations
  belongs_to :client, optional: true
  has_one :user_context, dependent: :destroy
  has_one :purchase_profile, dependent: :destroy
  has_many :ai_requests, dependent: :destroy
  has_many :token_usages, dependent: :destroy
  has_many :orders, dependent: :destroy

  # Enums
  enum :role, { user: "user", client_admin: "client", admin: "admin" }, default: :user, suffix: true
  enum :status, { active: "active", inactive: "inactive", suspended: "suspended" }, default: :active, prefix: true

  # Validations
  validates :email, presence: true, uniqueness: { scope: :client_id, case_sensitive: false }
  validates :role, presence: true
  validates :status, presence: true
  validates :monthly_limit, numericality: { greater_than_or_equal_to: 0 }, allow_nil: true
  validates :user_type, inclusion: { in: %w[individual business partner], allow_nil: true }
  validate :admin_cannot_belong_to_client
  validate :non_admin_must_belong_to_client, unless: :admin_role?

  # Callbacks
  before_create :generate_api_token, if: -> { api_token_digest.blank? }

  # Scopes
  scope :admins, -> { where(role: "admin") }
  scope :client_admins, -> { where(role: "client") }
  scope :regular_users, -> { where(role: "user") }
  scope :for_client, ->(client) { where(client: client) }

  # Instance methods
  def generate_api_token
    loop do
      token = SecureRandom.urlsafe_base64(32)
      self.api_token_digest = Digest::SHA256.hexdigest(token)
      break unless self.class.exists?(api_token_digest: api_token_digest)
    end
  end

  def regenerate_api_token!
    generate_api_token
    save!
  end

  def token_quota_remaining
    return client.token_quota_remaining if client && monthly_limit.nil?
    return Float::INFINITY if monthly_limit.nil?

    used = token_usages.where("period_start >= ?", Time.current.beginning_of_month)
                       .sum("prompt_tokens + completion_tokens")
    monthly_limit - used
  end

  def current_month_usage
    ai_requests.where("created_at >= ?", Time.current.beginning_of_month).count
  end

  def suspended?
    status_suspended?
  end

  def client_name
    client&.name || "System"
  end

  private

  def admin_cannot_belong_to_client
    return unless admin_role? && client_id.present?

    errors.add(:client_id, "cannot be set for admin users")
  end

  def non_admin_must_belong_to_client
    return if client_id.present?

    errors.add(:client_id, "must be present for non-admin users")
  end
end
