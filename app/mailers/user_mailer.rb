class UserMailer < ApplicationMailer
  default from: "DM Cortex <noreply@dmcortex.com>"

  # Send invitation email when a new user is created
  def invitation(user, temporary_password)
    @user = user
    @client = user.client
    @temporary_password = temporary_password
    @login_url = user.client_admin_role? ? client_portal_dashboard_url : root_url

    mail(
      to: @user.email,
      subject: "Welcome to #{@client.name} - DM Cortex Platform"
    )
  end

  # Send notification when API token is generated
  def api_token_generated(user, api_token)
    @user = user
    @client = user.client
    @api_token = api_token # Plain text token (only shown once)
    @api_docs_url = "#{root_url}docs/api"

    mail(
      to: @user.email,
      subject: "Your API Token Has Been Generated"
    )
  end
end
