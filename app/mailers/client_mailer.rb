class ClientMailer < ApplicationMailer
  default from: "DM Cortex <noreply@dmcortex.com>"

  # Send warning when token usage reaches 90%
  def quota_warning(client, percentage_used)
    @client = client
    @percentage_used = percentage_used
    @usage = client.current_month_token_usage
    @quota = client.monthly_token_quota
    @remaining = @quota - @usage
    @dashboard_url = client_portal_dashboard_url

    # Send to all client admins
    client_admins = client.users.where(role: "client_admin", status: "active")

    client_admins.each do |admin|
      mail(
        to: admin.email,
        subject: "⚠️ Token Quota Warning: #{percentage_used}% Used"
      )
    end
  end

  # Send notification when quota is exceeded
  def quota_exceeded(client)
    @client = client
    @usage = client.current_month_token_usage
    @quota = client.monthly_token_quota
    @overage = @usage - @quota
    @dashboard_url = client_portal_dashboard_url

    # Send to all client admins
    client_admins = client.users.where(role: "client_admin", status: "active")

    client_admins.each do |admin|
      mail(
        to: admin.email,
        subject: "🚨 Token Quota Exceeded - Immediate Action Required"
      )
    end
  end
end
