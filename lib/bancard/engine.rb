# frozen_string_literal: true

module Bancard
  # Montalo en config/routes.rb:  mount Bancard::Engine => "/bancard"
  # Expone POST /bancard/confirmations para las confirmaciones de vPOS.
  class Engine < ::Rails::Engine
    isolate_namespace Bancard

    initializer "bancard.checkout_helper" do
      require "bancard/checkout_helper"
      ActiveSupport.on_load(:action_view) { include Bancard::CheckoutHelper }
    end
  end
end
