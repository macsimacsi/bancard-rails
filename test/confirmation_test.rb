# frozen_string_literal: true

require "test_helper"

class ConfirmationTest < Minitest::Test
  def payload(token: nil, response: "S", code: "00")
    token ||= Bancard::Token.confirm("priv", 55, "1000.00", "PYG")
    { "operation" => { "token" => token, "shop_process_id" => 55, "amount" => "1000.00",
                       "currency" => "PYG", "response" => response, "response_code" => code,
                       "authorization_number" => "123456" } }
  end

  def test_valid_and_approved
    c = Bancard::Confirmation.new(payload)
    assert_predicate c, :valid?
    assert_predicate c, :approved?
    refute_predicate c, :rejected?
    assert_equal "123456", c.authorization_number
  end

  def test_rejected_payment_is_valid_but_not_approved
    c = Bancard::Confirmation.new(payload(response: "N", code: "05"))
    assert_predicate c, :valid?
    refute_predicate c, :approved?
    assert_predicate c, :rejected?
  end

  # Respuesta vista en staging: "S" es procesado, no aprobado.
  def test_processed_with_another_code_is_rejected
    c = Bancard::Confirmation.new(payload(response: "S", code: "51"))
    refute_predicate c, :approved?
    assert_predicate c, :rejected?
  end

  def test_without_result_is_neither_approved_nor_rejected
    [[nil, nil], ["", ""], ["S", nil], ["S", ""], [nil, "51"]].each do |response, code|
      c = Bancard::Confirmation.new(payload(response: response, code: code))
      refute c.approved?, "approved? con #{response.inspect} y #{code.inspect}"
      refute c.rejected?, "rejected? con #{response.inspect} y #{code.inspect}"
    end
    refute_predicate Bancard::Confirmation.new({}), :rejected?
    refute_predicate Bancard::Confirmation.new({ "operation" => nil }), :rejected?
  end

  def test_wrong_token
    refute_predicate Bancard::Confirmation.new(payload(token: "x" * 32)), :valid?
    refute_predicate Bancard::Confirmation.new({}), :valid?
  end
end
