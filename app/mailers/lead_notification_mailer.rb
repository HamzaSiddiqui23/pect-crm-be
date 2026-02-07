# frozen_string_literal: true

class LeadNotificationMailer < ApplicationMailer
  # TODO: Replace these email addresses with the final recipient list
  NOTIFICATION_RECIPIENTS = [
    'support@pect.com.pk',
    'hamza_siddiqui_2@hotmail.com'
  ].freeze

  def new_lead_notification(lead)
    @lead = lead
    @lead_url = "#{frontend_base_url}/leads/#{lead.id}"

    mail(
      to: NOTIFICATION_RECIPIENTS,
      subject: "New Lead Created: #{lead_display_name}"
    )
  end

  private

  def lead_display_name
    name_parts = [@lead.first_name, @lead.last_name].compact_blank.join(' ')
    return name_parts if name_parts.present?

    @lead.company_name.presence || @lead.email.presence || "Lead ##{@lead.id}"
  end

  def frontend_base_url
    # TODO: Replace with actual frontend URL from environment/config
    ENV.fetch('FRONTEND_URL', 'http://localhost:3000')
  end
end
