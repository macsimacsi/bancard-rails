# frozen_string_literal: true

module Bancard
  # Respuesta de Bancard. `body` es el JSON tal cual llega.
  class Response
    attr_reader :http_status, :body

    def initialize(http_status, body)
      @http_status = http_status
      @body = body
    end

    def success?
      body["status"] == "success" && http_status < 400
    end

    def [](key)
      body[key.to_s]
    end

    def messages
      Array(body["messages"])
    end

    def error_key
      messages.first&.fetch("key", nil)
    end

    def error_message
      first = messages.first
      return unless first

      [first["key"], first["dsc"]].compact.join(": ")
    end

    def to_h
      body
    end
  end
end
