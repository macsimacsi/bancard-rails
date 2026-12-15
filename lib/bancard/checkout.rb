# frozen_string_literal: true

require "erb"

module Bancard
  # URLs del formulario de pago (iframe) de vPOS.
  module Checkout
    PATHS = {
      checkout: "checkout/new",
      zimple: "checkout/zimple/new",
      preauthorization: "checkout/preauthorization/new",
      register_card: "checkout/register_card/new",
      alias_token_confirmation: "alias_token/confirmation/new"
    }.freeze

    module_function

    # Bancard.checkout_url("process-id")                        # pago normal
    # Bancard.checkout_url("process-id", type: :register_card)  # catastro de tarjeta
    def url(process_id = nil, type: :checkout, alias_token: nil, config: Bancard.configuration)
      path = PATHS.fetch(type) { raise ArgumentError, "Tipo de checkout desconocido: #{type.inspect}" }
      param = type == :alias_token_confirmation ? ["alias_token", alias_token] : ["process_id", process_id]
      raise ArgumentError, "Falta #{param[0]}" if param[1].to_s.empty?

      "#{config.vpos_base_url}/#{path}?#{param[0]}=#{ERB::Util.url_encode(param[1])}"
    end
  end
end
