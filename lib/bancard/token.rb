# frozen_string_literal: true

require "bigdecimal"
require "digest/md5"

module Bancard
  # Firmas MD5 de vPOS 0.3. El orden de concatenación y el formato del monto
  # ("%.2f") son los que exige Bancard; cualquier diferencia da "InvalidTokenError".
  module Token
    module_function

    def single_buy(private_key, shop_process_id, amount, currency)
      md5(private_key, int(shop_process_id), amount(amount), currency)
    end

    def get_confirmation(private_key, shop_process_id)
      md5(private_key, int(shop_process_id), "get_confirmation")
    end

    # Token que Bancard envía en la confirmación (webhook).
    def confirm(private_key, shop_process_id, amount, currency)
      md5(private_key, int(shop_process_id), "confirm", amount(amount), currency)
    end

    def rollback(private_key, shop_process_id)
      md5(private_key, int(shop_process_id), "rollback", "0.00")
    end

    def preauthorization_confirm(private_key, shop_process_id)
      md5(private_key, int(shop_process_id), "pre-authorization-confirm")
    end

    def cards_new(private_key, card_id, user_id)
      md5(private_key, int(card_id), int(user_id), "request_new_card")
    end

    def users_cards(private_key, user_id)
      md5(private_key, int(user_id), "request_user_cards")
    end

    def delete_card(private_key, user_id, alias_token)
      md5(private_key, "delete_card", int(user_id), alias_token)
    end

    def charge(private_key, shop_process_id, amount, currency, alias_token)
      md5(private_key, int(shop_process_id), "charge", amount(amount), currency, alias_token)
    end

    def amount(value)
      format("%.2f", BigDecimal(value.to_s))
    end

    def int(value)
      Integer(value.to_s, 10).to_s
    rescue ArgumentError, TypeError
      raise ArgumentError, "Se esperaba un entero, llegó #{value.inspect}"
    end

    def md5(*parts)
      Digest::MD5.hexdigest(parts.join)
    end
  end
end
