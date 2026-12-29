---
title: Probar la integración
description: Simular una confirmación con token válido y cubrir el flujo con tests, sin depender de Bancard.
---
## Simular una confirmación

En desarrollo podés firmar una confirmación con tu propia clave privada y mandársela a tu servidor local. No hace falta un túnel.

```ruby
# script/simular_confirmacion.rb
# Uso: bin/rails runner script/simular_confirmacion.rb 123
require "net/http"

abort "Solo para desarrollo" unless Rails.env.development?

payment = Payment.find(ARGV.fetch(0))
amount = Bancard::Token.amount(payment.amount)
token = Bancard::Token.confirm(Bancard.configuration.private_key, payment.id, amount, "PYG")

body = { operation: { token: token, shop_process_id: payment.id, amount: amount, currency: "PYG",
                      response: "S", response_code: "00", response_description: "Transacción aprobada",
                      authorization_number: "123456" } }
response = Net::HTTP.post(URI("http://localhost:3000/bancard/confirmations"), body.to_json,
                          "Content-Type" => "application/json")
puts "#{response.code} #{response.body}"
```

Para probar un rechazo, probá las dos formas en que puede llegar:

- `response: "S"` con `response_code: "51"` (fondos insuficientes). Es la que se vio en staging, y la que se escapa si tu código solo mira `"N"`.
- `response: "N"` con un `response_code` distinto de `"00"`.

En los dos casos `confirmation.rejected?` da `true` y `confirmation.approved?` da `false`.

## Test de la confirmación

```ruby
# test/integration/bancard_confirmation_test.rb
require "test_helper"

class BancardConfirmationTest < ActionDispatch::IntegrationTest
  setup do
    Bancard.configuration.private_key = "clave-de-test"
    @payment = Order.create!(total: 150_000).payments.create!(amount: 150_000)
  end

  test "una confirmación aprobada marca el pago" do
    confirm(@payment)

    assert_response :success
    assert_predicate @payment.reload, :paid?
  end

  test "la misma confirmación dos veces no cambia nada" do
    2.times { confirm(@payment) }

    assert_response :success
    assert_equal "123456", @payment.reload.authorization_number
  end

  test "un rechazo con S y código 51 no queda pendiente" do
    confirm(@payment, code: "51")

    assert_predicate @payment.reload, :rejected?
  end

  test "un monto distinto queda en revisión" do
    confirm(@payment, amount: "1000.00")

    assert_predicate @payment.reload, :review?
  end

  test "un token inválido se rechaza" do
    confirm(@payment, token: "0" * 32)

    assert_response :unauthorized
    assert_predicate @payment.reload, :pending?
  end

  private

  def confirm(payment, amount: "150000.00", token: nil, code: "00")
    token ||= Bancard::Token.confirm("clave-de-test", payment.id, amount, "PYG")
    post "/bancard/confirmations", as: :json, params: {
      operation: { token: token, shop_process_id: payment.id, amount: amount, currency: "PYG",
                   response: "S", response_code: code, authorization_number: "123456" }
    }
  end
end
```

## Test del inicio del pago

Con [WebMock](https://github.com/bblimke/webmock) en el grupo `test` podés comprobar qué se envía sin salir a la red:

```ruby
# test/models/payment_test.rb
require "test_helper"
require "webmock/minitest"

class PaymentTest < ActiveSupport::TestCase
  test "start_checkout! guarda el process_id" do
    Bancard.configuration.public_key = "publica"
    Bancard.configuration.private_key = "privada"
    request = stub_request(:post, "https://vpos.infonet.com.py:8888/vpos/api/0.3/single_buy")
              .to_return(body: { status: "success", process_id: "abc" }.to_json)

    payment = Order.create!(total: 150_000).payments.create!(amount: 150_000)
    payment.start_checkout!(return_url: "https://tienda.test/ok", cancel_url: "https://tienda.test/no")

    assert_requested request
    assert_equal "abc", payment.process_id
  end
end
```

## Qué no cubren estos tests

Comprueban tu código contra el formato documentado, no contra Bancard. Antes de producción hacé el recorrido completo en staging: un pago aprobado, uno rechazado, una consulta y una reversa.
