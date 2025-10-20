# Preview all emails at http://localhost:3000/rails/mailers/client_mailer
class ClientMailerPreview < ActionMailer::Preview

  # Preview this email at http://localhost:3000/rails/mailers/client_mailer/quota_warning
  def quota_warning
    ClientMailer.quota_warning
  end

  # Preview this email at http://localhost:3000/rails/mailers/client_mailer/quota_exceeded
  def quota_exceeded
    ClientMailer.quota_exceeded
  end

end
