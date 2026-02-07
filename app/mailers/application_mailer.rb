class ApplicationMailer < ActionMailer::Base
  # TODO: Replace with desired sender address on crmmail.pect.com.pk
  default from: "notifications@crmmail.pect.com.pk"
  layout "mailer"
end
