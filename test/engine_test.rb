# frozen_string_literal: true

require "test_helper"
require "rails"
require "action_controller/railtie"
require "bancard/engine"
require "rack/test"

class DummyApp < Rails::Application
  config.root = File.expand_path("dummy", __dir__)
  config.eager_load = false
  config.logger = Logger.new(nil)
  config.secret_key_base = "x" * 64
  config.hosts.clear
end
DummyApp.initialize!
DummyApp.routes.draw { mount Bancard::Engine => "/bancard" }

class EngineTest < Minitest::Test
  include Rack::Test::Methods

  def app = DummyApp

  def body(token)
    JSON.generate(operation: { token: token, shop_process_id: 9, amount: "500.00", currency: "PYG",
                               response: "S", response_code: "00" })
  end

  def test_valid_confirmation_runs_callback_and_instruments
    received = []
    Bancard.configuration.on_confirmation = ->(c) { received << c.shop_process_id }
    events = []
    sub = ActiveSupport::Notifications.subscribe("confirmation.bancard") { |*args| events << args }

    post "/bancard/confirmations", body(Bancard::Token.confirm("priv", 9, "500.00", "PYG")),
         "CONTENT_TYPE" => "application/json"

    assert_equal 200, last_response.status
    assert_equal({ "status" => "success" }, JSON.parse(last_response.body))
    assert_equal [9], received
    assert_equal 1, events.size
  ensure
    ActiveSupport::Notifications.unsubscribe(sub)
  end

  def test_invalid_token_is_rejected
    called = false
    Bancard.configuration.on_confirmation = ->(_) { called = true }
    post "/bancard/confirmations", body("bad"), "CONTENT_TYPE" => "application/json"
    assert_equal 401, last_response.status
    refute called
  end
end

class CheckoutHelperTest < Minitest::Test
  def test_iframe_helper
    view = ActionView::Base.empty
    html = view.bancard_checkout_iframe("p1", class: "pago")
    assert_includes html, 'src="https://vpos.infonet.com.py:8888/checkout/new?process_id=p1"'
    assert_includes html, 'class="pago"'
  end
end
