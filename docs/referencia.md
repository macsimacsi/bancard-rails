---
title: Referencia
description: Todos los métodos públicos, sus parámetros y la configuración.
---
Los métodos de cliente devuelven un `Bancard::Response` o lanzan `Bancard::ApiError`. Los parámetros marcados con `?` son opcionales.

## vPOS: `Bancard.client`

| Método | Parámetros | Para qué |
|---|---|---|
| `single_buy` | `shop_process_id`, `amount`, `description`, `return_url`, `cancel_url`, `currency?`, `additional_data?`, `zimple?` | Iniciar un pago; devuelve `process_id` |
| `confirmation` | `shop_process_id` | Consultar el resultado |
| `rollback` | `shop_process_id` | Reversar |
| `preauthorization_confirm` | `shop_process_id` | Capturar una preautorización |
| `cards_new` | `card_id`, `user_id`, `user_cell_phone`, `user_mail`, `return_url` | Iniciar un catastro |
| `users_cards` | `user_id` | Listar tarjetas |
| `charge` | `shop_process_id`, `amount`, `alias_token`, `description`, `currency?`, `number_of_payments?`, `additional_data?`, `iva_amount?`, `preauthorization?`, `return_url?`, `extra_response_attributes?` | Cobrar con tarjeta guardada |
| `delete_card` | `user_id`, `alias_token` | Borrar una tarjeta |

## QR: `Bancard.qr`

| Método | Parámetros | Para qué |
|---|---|---|
| `generate` | `amount`, `description` | Crear un QR |
| `revert` | `hook_alias` | Revertir un pago |

## Respuesta

`response["process_id"]` lee el JSON con clave de texto. También están `body`, `http_status`, `messages`, `error_key`, `error_message` y `to_h`.

## Iframe

`bancard_checkout_iframe(process_id, type:, alias_token:, **html)` en las vistas y `Bancard.checkout_url(process_id, type:, alias_token:)` si solo querés la URL.

| `type` | Uso |
|---|---|
| `:checkout` | Pago normal (por defecto) |
| `:zimple` | Billetera Zimple |
| `:preauthorization` | Preautorización |
| `:register_card` | Catastro de tarjeta |
| `:alias_token_confirmation` | PIN de débito; usa `alias_token` en vez de `process_id` |

## Configuración

| Opción | Por defecto | Detalle |
|---|---|---|
| `public_key`, `private_key` | | Claves de vPOS |
| `environment` | `:staging` | `:staging` o `:production` |
| `on_confirmation` | `nil` | Se llama con cada confirmación válida |
| `logger` | `nil` | Registra método, URL y código HTTP |
| `open_timeout`, `read_timeout` | `10`, `30` | En segundos |
| `qr_public_key`, `qr_private_key`, `commerce_code`, `commerce_branch` | | Solo para QR |
| `vpos_url`, `qr_url` | | Para usar otro servidor |

## Más de un comercio

```ruby
client = Bancard::Client.new(public_key: store.public_key, private_key: store.private_key)
client.single_buy(shop_process_id: 1, amount: 50_000, description: "Pedido 1",
                  return_url: return_url, cancel_url: cancel_url)
```

El engine valida las confirmaciones con la clave global. Si cada comercio tiene la suya, recibilas en un controlador propio con `Bancard::Confirmation.new(payload, private_key: store.private_key)`.

## Sin Rails

```ruby
require "bancard"

Bancard.configure do |config|
  config.public_key = ENV.fetch("BANCARD_PUBLIC_KEY")
  config.private_key = ENV.fetch("BANCARD_PRIVATE_KEY")
end
```

El cliente y la validación funcionan en cualquier programa Ruby. El engine, el helper y el generador necesitan Rails.
