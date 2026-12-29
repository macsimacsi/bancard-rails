# Changelog

## 0.1.0

Primera versión publicada en RubyGems.

- Cliente vPOS 0.3: single_buy, confirmations, rollback, preauthorizations/confirm,
  cards/new, users/:id/cards (listar y borrar), charge.
- `charge` acepta `return_url` y `extra_response_attributes` para cobros con 3D Secure, y devuelve la respuesta sin lanzar `ApiError` cuando trae `operation` sin `status` (rechazos y 3DS).
- `Confirmation#approved?` y `Confirmation#rejected?`. `response` `"S"` significa procesado, no aprobado: es rechazo con `"N"`, o con `"S"` y un código distinto de `"00"`.
- Cliente Bancard QR: generate-qr-express y revert.
- Validación de confirmaciones (webhook) y Rails engine con `POST /bancard/confirmations`.
- Helper `bancard_checkout_iframe` y `Bancard.checkout_url`.
- Generador `rails g bancard:install`.
- Documentación AI-first: guías en `docs/`, `AGENTS.md`, `llms.txt` y web generada desde la misma fuente.
