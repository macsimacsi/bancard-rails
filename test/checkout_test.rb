# frozen_string_literal: true

require "test_helper"

class CheckoutTest < Minitest::Test
  def test_checkout_url_staging
    assert_equal "https://vpos.infonet.com.py:8888/checkout/new?process_id=abc%20x", Bancard.checkout_url("abc x")
  end

  def test_register_card_production
    Bancard.configuration.environment = :production
    assert_equal "https://vpos.infonet.com.py/checkout/register_card/new?process_id=p1",
                 Bancard.checkout_url("p1", type: :register_card)
  end

  def test_alias_token_confirmation
    assert_match "alias_token/confirmation/new?alias_token=t1",
                 Bancard.checkout_url(type: :alias_token_confirmation, alias_token: "t1")
  end

  def test_requires_process_id
    assert_raises(ArgumentError) { Bancard.checkout_url(nil) }
  end
end
