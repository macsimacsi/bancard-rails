# frozen_string_literal: true

require "openssl"

module Bancard
  # Confirmación que Bancard envía por POST a la URL configurada en el portal de comercios.
  #
  #   confirmation = Bancard::Confirmation.new(JSON.parse(request.raw_post))
  #   confirmation.valid?    # token correcto
  #   confirmation.approved? # response "S" y response_code "00"
  #   confirmation.rejected? # hay resultado y no es una aprobación
  #
  # `response` "S" solo dice que Bancard procesó el pago, no que lo aprobó.
  class Confirmation
    attr_reader :operation

    def initialize(payload, private_key: Bancard.configuration.private_key)
      payload = payload.to_unsafe_h if payload.respond_to?(:to_unsafe_h)
      payload = payload.to_h.transform_keys(&:to_s)
      @operation = (payload["operation"] || {}).to_h.transform_keys(&:to_s)
      @private_key = private_key
    end

    def valid?
      return false if @private_key.to_s.empty? || token.to_s.empty?

      expected = Token.confirm(@private_key, shop_process_id, amount, currency)
      OpenSSL.fixed_length_secure_compare(expected, token.to_s.downcase)
    rescue ArgumentError
      false
    end

    def approved?
      operation["response"] == "S" && operation["response_code"].to_s == "00"
    end

    # Verdadero con "N", o con "S" y un código distinto de "00" (por ejemplo "51",
    # fondos insuficientes). Sin resultado o con datos incompletos es falso: el pago
    # sigue pendiente, así que `rejected?` no es lo contrario de `approved?`.
    def rejected?
      case operation["response"]
      when "N" then true
      when "S" then !["", "00"].include?(operation["response_code"].to_s.strip)
      else false
      end
    end

    %w[token shop_process_id amount currency response response_details response_code
       response_description extended_response_description authorization_number
       ticket_number].each do |field|
      define_method(field) { operation[field] }
    end

    def security_information
      operation["security_information"] || {}
    end

    def to_h
      operation
    end
  end
end
