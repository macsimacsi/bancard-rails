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
| `TransactionAlreadyConfirmed` | Pasó la ventana de reversa; hay que pedirla a Bancard |

## Síntomas

### El iframe aparece en blanco

Abrí la consola del navegador. Si menciona `frame-src`, falta habilitar el servidor en tu [CSP](tips.md). Si no hay errores, comprobá que `process_id` no esté vacío y que sea del mismo entorno que `config.environment`.

### El formulario no crece o no redirige al terminar

El iframe no tiene `data-controller="bancard"` o el controlador de Stimulus no se registró.

### Las confirmaciones dan 401

Si pasa cada 5 minutos y sin `shop_process_id`, es el [monitoreo de Bancard](confirmaciones.md). Si pasa con pagos reales, la clave privada de tu servidor no es la del entorno que manda el aviso.

### Las confirmaciones no llegan

Hacé el `curl` de [Pasar a producción](produccion.md). Revisá también que la URL del portal sea la correcta y que no redirija, por ejemplo de `http` a `https` o hacia `www`.

### `Se esperaba un entero, llegó "..."`

`shop_process_id`, `card_id` y `user_id` tienen que ser enteros. Si tu app usa UUID, agregá una columna numérica para Bancard.
