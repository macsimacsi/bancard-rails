# frozen_string_literal: true

require "test_helper"

class ClientTest < Minitest::Test
  def test_single_buy_sends_signed_operation
    stub = stub_request(:post, "#{STAGING}/single_buy").with do |req|
      body = JSON.parse(req.body)
      op = body["operation"]
      body["public_key"] == "pub" &&
        op["token"] == Bancard::Token.single_buy("priv", 10, 25_000, "PYG") &&
        op["amount"] == "25000.00" && op["currency"] == "PYG" &&
        op["return_url"] == "https://x.py/ok" && !op.key?("zimple")
    end.to_return(json(status: "success", process_id: "abc123"))

    res = Bancard::Client.new.single_buy(shop_process_id: 10, amount: 25_000, description: "Pedido 10",
                                         return_url: "https://x.py/ok", cancel_url: "https://x.py/no")

    assert_requested stub
    assert_predicate res, :success?
    assert_equal "abc123", res["process_id"]
  end

  def test_production_url
    Bancard.configuration.environment = :production
    stub = stub_request(:post, "https://vpos.infonet.com.py/vpos/api/0.3/single_buy/rollback")
           .to_return(json(status: "success"))
    Bancard::Client.new.rollback(shop_process_id: 1)
    assert_requested stub
  end

  def test_api_error_is_raised_with_bancard_key
    stub_request(:post, "#{STAGING}/single_buy/confirmations")
      .to_return(status: 400, body: JSON.generate(status: "error",
                                                  messages: [{ key: "PaymentNotFoundError", dsc: "No existe" }]))
    error = assert_raises(Bancard::ApiError) { Bancard::Client.new.confirmation(shop_process_id: 5) }
    assert_equal "PaymentNotFoundError", error.key
    assert_match "No existe", error.message
  end

  def test_connection_errors_are_wrapped
    stub_request(:post, "#{STAGING}/single_buy/rollback").to_timeout
    assert_raises(Bancard::ConnectionError) { Bancard::Client.new.rollback(shop_process_id: 1) }
  end

  def test_missing_keys
    Bancard.configuration.private_key = nil
    error = assert_raises(Bancard::ConfigurationError) { Bancard::Client.new }
    assert_match "private_key", error.message
  end

  def test_overrides_do_not_touch_global_config
    stub = stub_request(:post, "#{STAGING}/users/7/cards")
           .with { |req| JSON.parse(req.body)["public_key"] == "other" }
           .to_return(json(status: "success", cards: []))
    Bancard::Client.new(public_key: "other").users_cards(user_id: 7)
    assert_requested stub
    assert_equal "pub", Bancard.configuration.public_key
  end

  def test_delete_card_uses_delete
    stub = stub_request(:delete, "#{STAGING}/users/7/cards")
           .with { |req| JSON.parse(req.body)["operation"]["alias_token"] == "tok" }
           .to_return(json(status: "success"))
    Bancard::Client.new.delete_card(user_id: 7, alias_token: "tok")
    assert_requested stub
  end

  def test_charge
    stub = stub_request(:post, "#{STAGING}/charge").with do |req|
      op = JSON.parse(req.body)["operation"]
      op["token"] == Bancard::Token.charge("priv", 3, 1000, "PYG", "tok") && op["preauthorization"] == "S"
    end.to_return(json(status: "success", confirmation: { response: "S" }))
    Bancard::Client.new.charge(shop_process_id: 3, amount: 1000, alias_token: "tok",
                               description: "x", preauthorization: true)
    assert_requested stub
  end

  def test_charge_with_3ds_return_url
    stub = stub_request(:post, "#{STAGING}/charge").with do |req|
      op = JSON.parse(req.body)["operation"]
      op["return_url"] == "https://tienda.com.py/3ds" &&
        op["extra_response_attributes"] == ["confirmation.process_id"] && !op.key?("preauthorization")
    end.to_return(json(status: "success", operation: { process_id: "abc" }))
    response = Bancard::Client.new.charge(shop_process_id: 4, amount: 1000, alias_token: "tok", description: "x",
                                          return_url: "https://tienda.com.py/3ds",
                                          extra_response_attributes: ["confirmation.process_id"])
    assert_requested stub
    assert_equal "abc", response["operation"]["process_id"]
  end

  def test_charge_without_return_url_omits_it
    stub = stub_request(:post, "#{STAGING}/charge").with do |req|
      op = JSON.parse(req.body)["operation"]
      !op.key?("return_url") && !op.key?("extra_response_attributes")
    end.to_return(json(status: "success"))
    Bancard::Client.new.charge(shop_process_id: 5, amount: 1000, alias_token: "tok", description: "x")
    assert_requested stub
  end

  def test_charge_answer_without_status_is_not_an_error
    stub_request(:post, "#{STAGING}/charge")
      .to_return(json(operation: { response: "N", response_code: "51", response_description: "Fondos insuficientes" }))
    response = Bancard::Client.new.charge(shop_process_id: 6, amount: 1000, alias_token: "tok", description: "x")
    assert_equal "N", response["operation"]["response"]
  end

  def test_charge_error_without_operation_still_raises
    stub_request(:post, "#{STAGING}/charge")
      .to_return(json(status: "error", messages: [{ key: "InvalidTokenError", dsc: "x" }]))
    assert_raises(Bancard::ApiError) do
      Bancard::Client.new.charge(shop_process_id: 7, amount: 1000, alias_token: "tok", description: "x")
    end
  end
end
