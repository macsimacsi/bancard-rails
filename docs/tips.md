---
title: Tips de implementación
description: Decisiones y errores que conviene resolver antes de que aparezcan con un cliente pagando.
---
## Diseño del pago

### Un `shop_process_id` por intento, no por pedido

Es el error más caro de corregir después. Si un pedido se rechaza y el cliente reintenta, necesitás otro identificador. Usá el id de una tabla `payments`. Si staging y producción comparten comercio, también tenés que evitar que los números se repitan entre los dos.

### La vuelta del navegador no confirma nada

El cliente puede cerrar la pestaña, volver atrás o escribir `?status=payment_success` a mano. Marcá el pedido como pagado solo desde la confirmación o desde una consulta con `Bancard.client.confirmation`. Mientras tanto mostrá "Estamos confirmando tu pago".

### Compará el monto con el tuyo

El token demuestra que el monto no se alteró en el camino, pero no que sea el que esperabas cobrar. Guardá el monto en `payments` al iniciar y comparalo al confirmar. Si el carrito cambió en el medio, el pago va a revisión.

### Hacé el callback idempotente

La misma confirmación puede llegar por el aviso y por tu conciliación al mismo tiempo. Usá `with_lock` y salí si el pago ya está cerrado, como hace `settle!` en el [primer pago](inicio-rapido.md).

## Rails

### CSP: habilitá el iframe

Si tu app define una Content Security Policy, el formulario queda en blanco hasta que agregues los servidores de Bancard. En staging el puerto forma parte del origen:

```ruby
# config/initializers/content_security_policy.rb
Rails.application.configure do
  config.content_security_policy do |policy|
    policy.frame_src :self, "https://vpos.infonet.com.py", "https://vpos.infonet.com.py:8888"
  end
end
```

Si ya tenés una política, sumá solamente `frame_src`.

### No desactives CSRF en tu app

El engine usa `ActionController::API`, que no exige el token CSRF. No hace falta un `skip_before_action` en tus controladores.

### Un servidor de pruebas con `RAILS_ENV=production` cobra de verdad

El inicializador elige producción cuando `Rails.env.production?` es verdadero. Muchos servidores de staging corren con ese valor. Definí el entorno de forma explícita:

```ruby
Bancard.configure do |config|
  config.environment = ENV.fetch("BANCARD_ENV", "staging").to_sym
end
```

### Montá el engine antes de las rutas comodín

Si tenés algo como `get "*path"` o un CMS que captura todo, `mount Bancard::Engine` tiene que ir arriba.

## Errores y red

### Un timeout no es un rechazo

`Bancard::ConnectionError` significa que no sabés qué pasó. En `single_buy` podés crear otro intento, porque todavía nadie cargó una tarjeta. En `charge` consultá primero, o podés cobrar dos veces.

### Decidí por la clave del error, no por el texto

`Bancard::ApiError#key` devuelve claves como `InvalidTokenError` o `PaymentNotFoundError`. El mensaje es para el log. Los casos habituales están en [Errores frecuentes](errores.md).

### El rollback tiene una ventana

Solo funciona mientras la operación no se cerró. Si Bancard responde `TransactionAlreadyConfirmed`, la devolución se pide a su área comercial. Mostrá esa situación en tu panel en vez de reintentar en silencio.

## Montos y textos

### Guaraníes enteros en tu base

Guardá el monto como entero. La gema lo manda como `"150000.00"`, el formato que exige el token. Evitá `Float` en tus cálculos.

### La descripción se corta en 20 caracteres

La gema recorta `description` sin avisar. Poné lo importante primero: `Pedido 1234` y no `Compra en Mi Tienda: pedido 1234`.

## Seguridad y soporte

### No registres las claves ni el cuerpo completo

La gema registra método, URL y código HTTP, nunca el cuerpo. Hacé lo mismo en tus propios logs.

### Guardá el número de autorización

`authorization_number` y `ticket_number` son lo que vas a necesitar para ubicar un pago ante un reclamo.
