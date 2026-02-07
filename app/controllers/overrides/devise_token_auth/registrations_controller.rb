# frozen_string_literal: true

module Overrides
  module DeviseTokenAuth
    class RegistrationsController < ::DeviseTokenAuth::RegistrationsController
      # API-only mode already disables CSRF, but ensuring JSON format handling
      before_action :set_request_format
      
      private

      def set_request_format
        request.format = :json unless request.format
      end
    end
  end
end
