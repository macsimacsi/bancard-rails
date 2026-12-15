# frozen_string_literal: true

require "test_helper"

class TokenTest < Minitest::Test
  def md5(str) = Digest::MD5.hexdigest(str)

  def test_single_buy_formats_amount_with_two_decimals
    assert_equal md5("priv12315000.00PYG"), Bancard::Token.single_buy("priv", 123, 15_000, "PYG")
    assert_equal md5("priv12315000.50PYG"), Bancard::Token.single_buy("priv", "123", "15000.5", "PYG")
  end

  def test_confirm_token
    assert_equal md5("priv123confirm15000.00PYG"), Bancard::Token.confirm("priv", 123, "15000.00", "PYG")
  end

  def test_other_tokens
    assert_equal md5("priv123get_confirmation"), Bancard::Token.get_confirmation("priv", 123)
    assert_equal md5("priv123rollback0.00"), Bancard::Token.rollback("priv", 123)
    assert_equal md5("priv123pre-authorization-confirm"), Bancard::Token.preauthorization_confirm("priv", 123)
    assert_equal md5("priv97request_new_card"), Bancard::Token.cards_new("priv", 9, 7)
    assert_equal md5("priv7request_user_cards"), Bancard::Token.users_cards("priv", 7)
    assert_equal md5("privdelete_card7abc"), Bancard::Token.delete_card("priv", 7, "abc")
    assert_equal md5("priv123charge100.00PYGabc"), Bancard::Token.charge("priv", 123, 100, "PYG", "abc")
  end

  def test_rejects_non_integer_ids
    assert_raises(ArgumentError) { Bancard::Token.rollback("priv", "12a") }
  end
end
