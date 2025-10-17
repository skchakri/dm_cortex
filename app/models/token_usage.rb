class TokenUsage < ApplicationRecord
  # Associations
  belongs_to :client
  belongs_to :user, optional: true

  # Validations
  validates :period_start, :period_end, presence: true
  validates :prompt_tokens, :completion_tokens, :image_generations,
            numericality: { greater_than_or_equal_to: 0 }

  # Scopes
  scope :for_client, ->(client) { where(client: client) }
  scope :for_user, ->(user) { where(user: user) }
  scope :current_month, -> { where("period_start >= ?", Time.current.beginning_of_month) }
  scope :by_period, ->(start_date, end_date) { where("period_start >= ? AND period_end <= ?", start_date, end_date) }

  # Instance methods
  def total_tokens
    prompt_tokens + completion_tokens
  end
end
