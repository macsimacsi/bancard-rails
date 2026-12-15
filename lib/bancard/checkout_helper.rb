# frozen_string_literal: true

module Bancard
  # Helper de vista: <%= bancard_checkout_iframe(@payment.process_id) %>
  # El iframe avisa por postMessage (iframeHeight, return_url); ver README.
  module CheckoutHelper
    def bancard_checkout_iframe(process_id = nil, type: :checkout, alias_token: nil, **html_options)
      src = Bancard::Checkout.url(process_id, type: type, alias_token: alias_token)
      options = { src: src, title: "Bancard", style: "width: 100%; min-height: 380px; border: 0;",
                  data: { bancard_origin: Bancard.configuration.vpos_base_url } }
      tag.iframe(**options.deep_merge(html_options))
    end
  end
end
