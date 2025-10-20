# frozen_string_literal: true

# Concern for models that belong to a tenant (client)
module TenantScoped
  extend ActiveSupport::Concern

  included do
    belongs_to :client
    validates :client, presence: true

    # Default scope to current tenant
    default_scope { where(client: Current.client) if Current.tenant_set? }

    # Scope to explicitly bypass tenant scoping (use carefully!)
    scope :unscoped_by_tenant, -> { unscope(where: :client_id) }

    # Scope to specific client
    scope :for_client, ->(client) { unscope(where: :client_id).where(client: client) }

    # Callback to set client before validation
    before_validation :set_tenant, on: :create
  end

  private

  def set_tenant
    self.client ||= Current.client if Current.tenant_set?
  end
end
