# Preview all emails at http://localhost:3000/rails/mailers/user_mailer
class UserMailerPreview < ActionMailer::Preview

  # Preview this email at http://localhost:3000/rails/mailers/user_mailer/invitation
  def invitation
    UserMailer.invitation
  end

  # Preview this email at http://localhost:3000/rails/mailers/user_mailer/api_token_generated
  def api_token_generated
    UserMailer.api_token_generated
  end

end
