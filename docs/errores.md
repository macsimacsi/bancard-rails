---
title: Errores frecuentes
description: Del síntoma a la causa, con el arreglo para cada caso.
---
## Tres clases de error

```ruby
begin
  payment.start_checkout!(return_url: return_url, cancel_url: cancel_url)
rescue Bancard::ApiError => e
  e.key      # "InvalidTokenError"
  e.response # respuesta completa, con http_status y body
rescue Bancard::ConnectionError
  # Timeout, DNS o TLS: no se sabe si Bancard procesó el pedido.
end
```

`Bancard::ConfigurationError` indica que falta una clave. Las tres heredan de `Bancard::Error`.

## Claves de Bancard

| Clave | Qué revisar |
|---|---|
| `InvalidPublicKeyError` | Clave pública de otro entorno o mal copiada |
| `InvalidTokenError` | Clave privada de otro entorno o mal copiada. La gema arma la firma, así que no la calcules a mano |
| `BuyNotFoundError` | El `shop_process_id` no existe en ese entorno |
| `PaymentNotFoundError` | El pago se inició pero el cliente no pagó |
| `AlreadyRollbackedError` | Ya estaba reversado; no hace falta repetirlo |
| `DuplicatePaymentError` | Se repitió el mismo pago antes de 5 minutos. [No es un rechazo](#duplicatepaymenterror-al-cobrar) |
| `TransactionAlreadyConfirmed` | Pasó la ventana de reversa; hay que pedirla a Bancard |

## Síntomas

### El iframe aparece en blanco

Abrí la consola del navegador. Si menciona `frame-src`, falta habilitar el servidor en tu [CSP](tips.md). Si no hay errores, comprobá que `process_id` no esté vacío y que sea del mismo entorno que `config.environment`.

### El formulario no crece o no redirige al terminar

El iframe no tiene `data-controller="bancard"` o el controlador de Stimulus no se registró.

### `DuplicatePaymentError` al cobrar

El mensaje completo es `You should wait 5 minutes to make the same payment.` Bancard no deja repetir el mismo pago antes de 5 minutos. No es un rechazo de la tarjeta: no le digas al cliente que su banco lo rechazó ni le pidas otra tarjeta por esto. Consultá primero cómo terminó el intento anterior con `Bancard.client.confirmation` y, si hace falta cobrar de nuevo, esperá los 5 minutos.

Visto en staging el 28/12/2026. No está verificado qué datos compara Bancard para decidir que es el mismo pago.

### `La tarjeta ya ha sido catastrada en este comercio`

Cada tarjeta se puede registrar una sola vez por comercio, entre todos los usuarios, no una vez por usuario. Si la persona no la ve en su lista, puede estar registrada en otra cuenta de tu app. No muestres de quién es esa cuenta.

Visto en staging el 28/12/2026. No está verificado si [borrarla](tarjetas.md) desde la otra cuenta permite registrarla de nuevo.

### Las confirmaciones dan 401

Si pasa cada 5 minutos y sin `shop_process_id`, es el [monitoreo de Bancard](confirmaciones.md). Si pasa con pagos reales, la clave privada de tu servidor no es la del entorno que manda el aviso.

### Las confirmaciones no llegan

Hacé el `curl` de [Pasar a producción](produccion.md). Revisá también que la URL del portal sea la correcta y que no redirija, por ejemplo de `http` a `https` o hacia `www`.

### `Se esperaba un entero, llegó "..."`

`shop_process_id`, `card_id` y `user_id` tienen que ser enteros. Si tu app usa UUID, agregá una columna numérica para Bancard.
