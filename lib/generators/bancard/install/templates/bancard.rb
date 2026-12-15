# frozen_string_literal: true

Bancard.configure do |config|
  bancard = Rails.application.credentials.bancard || {}

  # vPOS
  config.public_key  = bancard[:public_key]
  config.private_key = bancard[:private_key]
  config.environment = Rails.env.production? ? :production : :staging

  # QR (opcional)
  config.qr_public_key   = bancard[:qr_public_key]
  config.qr_private_key  = bancard[:qr_private_key]
  config.commerce_code   = bancard[:commerce_code]
  config.commerce_branch = bancard[:commerce_branch]

  config.logger = Rails.logger

  # Se llama con cada confirmación válida (token correcto).
  # config.on_confirmation = ->(confirmation) { Order.confirm_from_bancard!(confirmation) }
end
