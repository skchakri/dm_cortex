# frozen_string_literal: true

class CleanupOldAiRequestsJob < ApplicationJob
  queue_as :low

  # Clean up old AI requests (archive or delete based on retention policy)
  # This runs as a scheduled job (weekly)
  def perform(retention_days: 90)
    Rails.logger.info "Starting cleanup of AI requests older than #{retention_days} days"

    cutoff_date = retention_days.days.ago

    # Count old requests
    old_requests_count = AiRequest.where("created_at < ?", cutoff_date).count

    if old_requests_count.zero?
      Rails.logger.info "No old AI requests to clean up"
      return
    end

    Rails.logger.info "Found #{old_requests_count} old AI requests to clean up"

    # Option 1: Delete old requests and their responses
    # This is suitable if you don't need historical data
    deleted_count = 0
    AiRequest.where("created_at < ?", cutoff_date).find_in_batches(batch_size: 1000) do |batch|
      batch_ids = batch.map(&:id)

      # Delete associated responses first
      AiResponse.where(ai_request_id: batch_ids).delete_all

      # Delete requests
      AiRequest.where(id: batch_ids).delete_all

      deleted_count += batch.size
      Rails.logger.info "Deleted #{deleted_count}/#{old_requests_count} old AI requests"
    end

    # Option 2: Archive to a separate table or export to S3
    # Uncomment and implement if you need to retain historical data
    # archived_count = archive_old_requests(cutoff_date)
    # Rails.logger.info "Archived #{archived_count} old AI requests"

    Rails.logger.info "Completed cleanup: deleted #{deleted_count} AI requests"
  rescue StandardError => e
    Rails.logger.error "Failed to cleanup old AI requests: #{e.message}"
    raise
  end

  private

  # Placeholder for archiving functionality
  # def archive_old_requests(cutoff_date)
  #   # Implement archiving logic here
  #   # For example: export to S3, move to archive table, etc.
  #   0
  # end
end
