# frozen_string_literal: true

$LOAD_PATH.unshift File.expand_path("../lib", __dir__)

require "minitest/autorun"
require "webmock/minitest"
require "json"
require "bancard"

module BancardTestHelper
  STAGING = "https://vpos.infonet.com.py:8888/vpos/api/0.3"

  def setup
    super
    Bancard.reset_configuration!
    Bancard.configure do |c|
      c.public_key = "pub"
      c.private_key = "priv"
      c.qr_public_key = "qrpub"
      c.qr_private_key = "qrpriv"
      c.commerce_code = "123"
      c.commerce_branch = "1"
    end
  end

  def json(body)
    { status: 200, body: JSON.generate(body), headers: { "Content-Type" => "application/json" } }
  end
end

Minitest::Test.include(BancardTestHelper)
