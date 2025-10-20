# frozen_string_literal: true

# Thread-safe storage for current request context
class Current < ActiveSupport::CurrentAttributes
  attribute :client, :user

  # Helper to check if a tenant is set
  def self.tenant_set?
    client.present?
  end

  # Helper to get tenant id safely
  def self.client_id
    client&.id
  end

  # Helper to check if user is authenticated
  def self.authenticated?
    user.present?
  end

  # Helper to check user role
  def self.admin?
    user&.admin_role?
  end

  def self.client_admin?
    user&.client_admin_role?
  end

  # Resets both client and user
  def self.reset
    self.client = nil
    self.user = nil
  end
end
