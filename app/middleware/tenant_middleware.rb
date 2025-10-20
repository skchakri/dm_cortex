# frozen_string_literal: true

# Middleware to set current tenant (client) based on various authentication methods
class TenantMiddleware
  def initialize(app)
    @app = app
  end

  def call(env)
    request = ActionDispatch::Request.new(env)

    # Set current tenant based on authentication
    set_current_tenant(request)

    @app.call(env)
  ensure
    # Always clear the tenant after the request
    Current.client = nil
    Current.user = nil
  end

  private

  def set_current_tenant(request)
    # Priority order:
    # 1. Authenticated session user (Devise)
    # 2. API token authentication
    # 3. X-Client-ID header (for admin access)

    if session_authenticated?(request)
      set_tenant_from_session(request)
    elsif api_token_present?(request)
      set_tenant_from_api_token(request)
    elsif client_id_header_present?(request)
      set_tenant_from_header(request)
    end
  end

  def session_authenticated?(request)
    request.session[:user_id].present?
  end

  def set_tenant_from_session(request)
    user = User.find_by(id: request.session[:user_id])
    return unless user

    Current.user = user
    Current.client = user.client if user.client
  end

  def api_token_present?(request)
    request.headers["Authorization"].present?
  end

  def set_tenant_from_api_token(request)
    token = extract_bearer_token(request)
    return unless token

    # Hash the token and find user
    token_digest = Digest::SHA256.hexdigest(token)
    user = User.find_by(api_token_digest: token_digest)

    if user
      Current.user = user
      Current.client = user.client if user.client
    end
  end

  def client_id_header_present?(request)
    request.headers["X-Client-ID"].present?
  end

  def set_tenant_from_header(request)
    client_id = request.headers["X-Client-ID"]
    client = Client.find_by(id: client_id)

    Current.client = client if client
  end

  def extract_bearer_token(request)
    auth_header = request.headers["Authorization"]
    return nil unless auth_header

    # Extract token from "Bearer <token>"
    match = auth_header.match(/^Bearer\s+(.+)$/i)
    match[1] if match
  end
end
