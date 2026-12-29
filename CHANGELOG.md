# Changelog

## Sin publicar

- `charge` acepta `return_url` y `extra_response_attributes` para cobros con 3D Secure.
- `charge` ya no lanza `ApiError` cuando la respuesta trae `operation` sin `status` (rechazos y 3DS).
- `Confirmation#rejected?`: verdadero con `"N"`, o con `"S"` y un código distinto de `"00"`. Sin resultado da falso.
- Documentación: `response` `"S"` significa procesado, no aprobado. También se explican `DuplicatePaymentError` y la tarjeta ya catastrada.

## 0.1.0 (sin publicar)

- Cliente vPOS 0.3: single_buy, confirmations, rollback, preauthorizations/confirm,
  cards/new, users/:id/cards (listar y borrar), charge.
- Cliente Bancard QR: generate-qr-express y revert.
- Validación de confirmaciones (webhook) y Rails engine con `POST /bancard/confirmations`.
- Helper `bancard_checkout_iframe` y `Bancard.checkout_url`.
- Generador `rails g bancard:install`.
- Documentación AI-first: guías en `docs/`, `AGENTS.md`, `llms.txt` y web generada desde la misma fuente.
