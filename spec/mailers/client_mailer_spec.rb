require "rails_helper"

RSpec.describe ClientMailer, type: :mailer do
  describe "quota_warning" do
    let(:mail) { ClientMailer.quota_warning }

    it "renders the headers" do
      expect(mail.subject).to eq("Quota warning")
      expect(mail.to).to eq(["to@example.org"])
      expect(mail.from).to eq(["from@example.com"])
    end

    it "renders the body" do
      expect(mail.body.encoded).to match("Hi")
    end
  end

  describe "quota_exceeded" do
    let(:mail) { ClientMailer.quota_exceeded }

    it "renders the headers" do
      expect(mail.subject).to eq("Quota exceeded")
      expect(mail.to).to eq(["to@example.org"])
      expect(mail.from).to eq(["from@example.com"])
    end

    it "renders the body" do
      expect(mail.body.encoded).to match("Hi")
    end
  end

end
