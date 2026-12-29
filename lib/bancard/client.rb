# frozen_string_literal: true

module Bancard
  # Cliente de vPOS 0.3. Todos los métodos devuelven un Bancard::Response
  # o lanzan Bancard::ApiError si Bancard responde con status "error".
  #
  #   client = Bancard::Client.new
  #   res = client.single_buy(shop_process_id: 123, amount: 150_000, description: "Pedido 123",
  #                           return_url: "https://tienda.com.py/pago/ok",
  #                           cancel_url: "https://tienda.com.py/pago/cancelado")
  #   res["process_id"] # => se pasa al iframe de bancard-checkout.js
  class Client
    API_PREFIX = "vpos/api/0.3"

    attr_reader :config

    def initialize(config = Bancard.configuration, **overrides)
      @config = config.dup
      overrides.each { |k, v| @config.public_send("#{k}=", v) }
      @config.require!(:public_key, :private_key)
    end

    # Inicia un pago. Devuelve process_id para el checkout (iframe).
    def single_buy(shop_process_id:, amount:, description:, return_url:, cancel_url:,
                   currency: "PYG", additional_data: nil, zimple: false)
      operation = {
        token: Token.single_buy(private_key, shop_process_id, amount, currency),
        shop_process_id: shop_process_id,
        currency: currency,
        amount: Token.amount(amount),
        description: description.to_s[0, 20],
        additional_data: additional_data.to_s,
        return_url: return_url,
        cancel_url: cancel_url
      }
      operation[:zimple] = true if zimple
      post("single_buy", operation)
    end

    # Consulta si un pago fue confirmado. Sirve de respaldo si el webhook no llegó.
    def confirmation(shop_process_id:)
      post("single_buy/confirmations",
           token: Token.get_confirmation(private_key, shop_process_id),
           shop_process_id: shop_process_id)
    end

    # Anula un pago (antes del cierre del día).
    def rollback(shop_process_id:)
      post("single_buy/rollback",
           token: Token.rollback(private_key, shop_process_id),
           shop_process_id: shop_process_id)
    end

    def preauthorization_confirm(shop_process_id:)
      post("preauthorizations/confirm",
           token: Token.preauthorization_confirm(private_key, shop_process_id),
           shop_process_id: shop_process_id)
    end

    # Catastro de tarjetas: inicia el registro, devuelve process_id para el iframe.
    def cards_new(card_id:, user_id:, user_cell_phone:, user_mail:, return_url:)
      post("cards/new",
           token: Token.cards_new(private_key, card_id, user_id),
           card_id: card_id, user_id: user_id,
           user_cell_phone: user_cell_phone, user_mail: user_mail,
           return_url: return_url)
    end

    def users_cards(user_id:)
      post("users/#{Integer(user_id)}/cards", token: Token.users_cards(private_key, user_id))
    end

    def delete_card(user_id:, alias_token:)
      request(:delete, "users/#{Integer(user_id)}/cards",
              { token: Token.delete_card(private_key, user_id, alias_token), alias_token: alias_token })
    end

    # Cobro con una tarjeta catastrada (alias_token sale de users_cards).
    # Con 3D Secure, Bancard responde solo con un process_id para el iframe de
    # verificación y el titular vuelve a `return_url`. `extra_response_attributes`
    # pide campos extra en la respuesta, por ejemplo ["confirmation.process_id"].
    def charge(shop_process_id:, amount:, alias_token:, description:, currency: "PYG",
               number_of_payments: 1, additional_data: "", iva_amount: nil, preauthorization: false,
               return_url: nil, extra_response_attributes: nil)
      operation = {
        token: Token.charge(private_key, shop_process_id, amount, currency, alias_token),
        shop_process_id: shop_process_id,
        amount: Token.amount(amount),
        number_of_payments: number_of_payments,
        currency: currency,
        additional_data: additional_data.to_s,
        description: description.to_s[0, 20],
        alias_token: alias_token
      }
      operation[:iva_amount] = Token.amount(iva_amount) if iva_amount
      operation[:preauthorization] = "S" if preauthorization
      operation[:return_url] = return_url if return_url
      operation[:extra_response_attributes] = Array(extra_response_attributes) if extra_response_attributes
      # La respuesta de charge trae `operation` y puede no traer `status`: un
      # rechazado (response "N", o "S" con response_code distinto de "00") o un
      # pedido de 3DS no son errores de la API.
      request(:post, "charge", operation, accept_operation: true)
    end

    private

    def private_key
      config.private_key
    end

    def post(path, operation)
      request(:post, path, operation)
    end

    def request(method, path, operation, accept_operation: false)
      body = { public_key: config.public_key, operation: operation }
      response = http.request(method, "#{API_PREFIX}/#{path}", body)
      return response if response.success?
      return response if accept_operation && response.http_status < 400 && response["operation"].is_a?(Hash)

      raise ApiError, response
    end

    def http
      @http ||= HTTP.new(config.vpos_base_url, config)
    end
  end
end
