# frozen_string_literal: true

module Bancard
  # Recibe la confirmación de vPOS, valida el token y publica el evento
  # "confirmation.bancard" vía ActiveSupport::Notifications.
  # La app decide qué hacer: suscribirse al evento o configurar `on_confirmation`.
  class ConfirmationsController < ActionController::API
    def create
      confirmation = Bancard::Confirmation.new(payload)

      unless confirmation.valid?
        Bancard.configuration.logger&.warn("[bancard] token inválido en #{confirmation.shop_process_id}")
        return render json: { status: "error", messages: [{ key: "InvalidTokenError" }] }, status: :unauthorized
      end

      ActiveSupport::Notifications.instrument("confirmation.bancard", confirmation: confirmation) do
        Bancard.configuration.on_confirmation&.call(confirmation)
      end

      render json: { status: "success" }
    end

    private

    def payload
      JSON.parse(request.raw_post)
    rescue JSON::ParserError
      {}
    end
  end
end
