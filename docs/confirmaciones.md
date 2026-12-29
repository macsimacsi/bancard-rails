---
title: Confirmaciones y conciliación
description: Cómo llega el resultado de un pago, qué valida la gema y cómo recuperarte si el aviso se pierde.
---
El resultado de un pago llega de servidor a servidor. Bancard hace un `POST` a `/bancard/confirmations`, el engine valida el token y recién entonces llama a tu código.

## Qué hace el engine

1. Lee el JSON y calcula el token esperado con tu clave privada, el `shop_process_id`, el monto y la moneda.
2. Si no coincide, responde `401`, lo registra en el log y no llama a nada.
3. Si coincide, publica `confirmation.bancard` en `ActiveSupport::Notifications` y llama a `on_confirmation`.
4. Responde `200` con `{"status":"success"}`.

Si tu callback lanza una excepción, la respuesta es `500` y Bancard no recibe el `200`. Bancard cierra la conexión si no contestás en 60 segundos, así que guardá el resultado y dejá correos, facturas y stock para un job.

## Datos disponibles

| Método | Contenido |
|---|---|
| `approved?` | `true` solo si `response` es `"S"` y `response_code` es `"00"` |
| `rejected?` | `true` si Bancard dio un resultado y no es una aprobación: `"N"`, o `"S"` con un código distinto de `"00"` |
| `response`, `response_code` | Los dos datos con los que se decide el resultado |
| `shop_process_id` | El identificador que mandaste al iniciar el pago |
| `amount`, `currency` | Monto y moneda; el monto es texto, por ejemplo `"150000.00"` |
| `authorization_number`, `ticket_number` | Datos para el comprobante y para reclamos |
| `response_description`, `extended_response_description` | Motivo informado, útil ante un rechazo |
| `security_information` | Datos de seguridad de la tarjeta, si vinieron |

## Rechazo con "S"

`response` `"S"` significa que Bancard procesó el pago, no que lo aprobó. Este es el resultado de una consulta por un cobro con tarjeta guardada sin fondos, visto en el staging de Bancard (vPOS 2.0) el 28/12/2026:

```json
{
  "response": "S",
  "response_code": "51",
  "response_details": "Procesado Satisfactoriamente",
  "response_description": "Transaccion denegada",
  "extended_response_description": "FONDOS INSUFICIENTES"
}
```

Si tratás como rechazo solo `"N"`, ese pago queda esperando para siempre. Usá `rejected?`, que cubre las dos formas.

`rejected?` no es lo contrario de `approved?`: si todavía no hay resultado o faltan datos, los dos dan `false` y el pago sigue pendiente.

## Con eventos en lugar de callback

Usá `ActiveSupport::Notifications` si más de una parte de la app necesita enterarse:

```ruby
ActiveSupport::Notifications.subscribe("confirmation.bancard") do |event|
  confirmation = event.payload[:confirmation]
  Rails.logger.info("Pago #{confirmation.shop_process_id}: #{confirmation.response_code}")
end
```

## Si la confirmación no llega

Puede fallar tu servidor, la red o el despliegue de ese momento. Consultá a Bancard los pagos que siguen pendientes. Su documentación recomienda esperar 10 minutos y, si el pago no se hizo, reversarlo para no dejarlo abierto.

```ruby
# app/jobs/reconcile_payments_job.rb
class ReconcilePaymentsJob < ApplicationJob
  def perform
    Payment.pending.where(created_at: ..10.minutes.ago).find_each do |payment|
      reconcile(payment)
    rescue Bancard::Error => e
      # Un pago con problemas no frena al resto; se vuelve a intentar en la próxima pasada.
      Rails.error.report(e, handled: true, context: { payment_id: payment.id })
    end
  end

  private

  def reconcile(payment)
    response = Bancard.client.confirmation(shop_process_id: payment.id)
    payment.settle!(Bancard::Confirmation.new({ "operation" => response["confirmation"] }))
  rescue Bancard::ApiError => e
    case e.key
    when "PaymentNotFoundError" then Bancard.client.rollback(shop_process_id: payment.id)
    when "BuyNotFoundError", "AlreadyRollbackedError" then nil # no hay nada que reversar
    else raise
    end
    payment.update!(status: "expired")
  end
end
```

Programalo cada pocos minutos. Con Solid Queue:

```yaml
# config/recurring.yml
production:
  reconcile_payments:
    class: ReconcilePaymentsJob
    schedule: every 5 minutes
```

`Confirmation.new` se usa acá solo para leer los campos: la respuesta vino de una consulta tuya a Bancard, así que no hace falta llamar a `valid?`.

## El POST vacío de monitoreo

La documentación de vPOS 0.3.1 dice que Bancard manda un `POST` con un JSON vacío a la URL de confirmación cada 5 minutos. Como no trae token, el engine responde `401` y deja `token inválido` en el log. No es un ataque ni un pago perdido. La documentación no aclara qué respuesta espera ese monitoreo; consultalo con Bancard durante la certificación.
