# frozen_string_literal: true

require "test_helper"

class QRClientTest < Minitest::Test
  BASE = "https://comercios.bancard.com.py/external-commerce/api/0.1/commerces/123/branches/1"

  def test_generate_uses_basic_auth
    auth = "Basic #{Base64.strict_encode64('apps/qrpub:qrpriv')}"
    stub = stub_request(:post, "#{BASE}/selling/generate-qr-express")
           .with(headers: { "Authorization" => auth }, body: { amount: 5000, description: "Mesa 4" }.to_json)
           .to_return(json(status: "success", qr_express: { hook_alias: "AB1", qr_data: "000201" }))
    res = Bancard.qr.generate(amount: 5000, description: "Mesa 4")
    assert_requested stub
    assert_equal "AB1", res["qr_express"]["hook_alias"]
  end

  def test_revert
    stub = stub_request(:put, "#{BASE}/selling/payments/revert/AB1").to_return(json(status: "success"))
    Bancard.qr.revert(hook_alias: "AB1")
    assert_requested stub
  end

  def test_requires_commerce
    Bancard.configuration.commerce_code = nil
    assert_raises(Bancard::ConfigurationError) { Bancard.qr }
  end
end
