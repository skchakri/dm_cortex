# frozen_string_literal: true

# Require and register TenantMiddleware
require_dependency Rails.root.join("app/middleware/tenant_middleware")

Rails.application.config.middleware.use TenantMiddleware
