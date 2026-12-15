# frozen_string_literal: true

module Bancard
  class Error < StandardError; end

  # Falta un dato de configuración (claves, entorno, comercio).
  class ConfigurationError < Error; end

  # No se pudo hablar con Bancard (timeout, DNS, TLS).
  class ConnectionError < Error; end

  # Bancard respondió con status distinto de "success".
  class ApiError < Error
    attr_reader :response

    def initialize(response)
      @response = response
      super(response.error_message || "Bancard respondió con error (HTTP #{response.http_status})")
    end

    def key
      response.error_key
    end
  end
end
