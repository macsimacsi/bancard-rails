# frozen_string_literal: true

require "bancard/version"
require "bancard/errors"
require "bancard/configuration"
require "bancard/token"
require "bancard/http"
require "bancard/response"
require "bancard/client"
require "bancard/confirmation"
require "bancard/checkout"
require "bancard/qr/client"
require "bancard/engine" if defined?(Rails::Engine)

# Integración con Bancard vPOS 0.3 y Bancard QR.
module Bancard
  class << self
    def configuration
      @configuration ||= Configuration.new
    end

    def configure
      yield configuration
    end

    def reset_configuration!
      @configuration = Configuration.new
    end

    # Cliente vPOS con la configuración global.
    def client
      Client.new
    end

    # URL del iframe de pago. Ver Bancard::Checkout.url.
    def checkout_url(...)
      Checkout.url(...)
    end

    # Cliente QR con la configuración global.
    def qr
      QR::Client.new
    end
  end
end
