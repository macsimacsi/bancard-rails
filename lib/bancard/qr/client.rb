# frozen_string_literal: true

require "base64"

module Bancard
  module QR
    # Cliente de Bancard QR (VentasQR).
    #
    #   qr = Bancard.qr.generate(amount: 50_000, description: "Mesa 4")
    #   qr["qr_express"]["qr_data"]    # EMVCo, para dibujar el QR
    #   qr["qr_express"]["hook_alias"] # guardalo para revertir
    class Client
      attr_reader :config

      def initialize(config = Bancard.configuration, **overrides)
        @config = config.dup
        overrides.each { |k, v| @config.public_send("#{k}=", v) }
        @config.require!(:qr_public_key, :qr_private_key, :commerce_code, :commerce_branch)
      end

      def generate(amount:, description:)
        request(:post, "#{base_path}/selling/generate-qr-express",
                amount: Integer(amount), description: description)
      end

      def revert(hook_alias:)
        request(:put, "#{base_path}/selling/payments/revert/#{hook_alias}")
      end

      private

      def base_path
        "external-commerce/api/0.1/commerces/#{config.commerce_code}/branches/#{config.commerce_branch}"
      end

      def request(method, path, body = nil)
        response = http.request(method, path, body)
        raise ApiError, response unless response.success?

        response
      end

      def http
        credentials = Base64.strict_encode64("apps/#{config.qr_public_key}:#{config.qr_private_key}")
        @http ||= HTTP.new(config.qr_base_url, config, headers: { "Authorization" => "Basic #{credentials}" })
      end
    end
  end
end
