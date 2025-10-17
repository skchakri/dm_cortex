class AiRequest < ApplicationRecord
  # Associations
  belongs_to :client
  belongs_to :user, optional: true
  has_one :ai_response, dependent: :destroy

  # Enums
  enum :request_type, {
    text_generation: "text_generation",
    translation: "translation",
    image_generation: "image_generation",
    recommendation: "recommendation",
    embedding: "embedding"
  }, suffix: true

  enum :status, {
    pending: "pending",
    processing: "processing",
    completed: "completed",
    failed: "failed"
  }, prefix: true

  # Validations
  validates :request_type, presence: true
  validates :ai_model, presence: true
  validates :provider, presence: true
  validates :status, presence: true

  # Scopes
  scope :for_client, ->(client) { where(client: client) }
  scope :for_user, ->(user) { where(user: user) }
  scope :by_type, ->(type) { where(request_type: type) }
  scope :recent, -> { order(created_at: :desc) }
  scope :this_month, -> { where("created_at >= ?", Time.current.beginning_of_month) }

  # Instance methods
  def mark_completed!(response_data = {})
    transaction do
      update!(status: "completed")
      create_ai_response!(response_data) unless ai_response
    end
  end

  def mark_failed!(error_message)
    transaction do
      update!(status: "failed")
      create_ai_response!(error_details: error_message) unless ai_response
    end
  end

  def total_tokens
    input_tokens.to_i + (ai_response&.output_tokens || 0)
  end
end
