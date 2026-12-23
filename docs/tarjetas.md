---
title: Tarjetas guardadas
description: Catastrar una tarjeta, listarla, cobrar con ella y borrarla.
---
Con el catastro, el cliente carga la tarjeta una vez en el formulario de Bancard y después paga sin volver a escribirla. Tu servidor nunca ve el número: solo recibe un `alias_token`.

## 1. Catastrar

`card_id` es un entero tuyo que identifica esa tarjeta dentro de tu sistema. `user_id` tiene que ser entero.

```ruby
response = Bancard.client.cards_new(
  card_id: card.id,
  user_id: user.id,
  user_cell_phone: user.phone,
  user_mail: user.email,
  return_url: cards_url
)
@process_id = response["process_id"]
```

```erb
<%= bancard_checkout_iframe(@process_id, type: :register_card, data: { controller: "bancard" }) %>
```

Al terminar, el controlador de Stimulus del [primer pago](inicio-rapido.md) redirige a `return_url` con el resultado en `status`. Confirmalo listando las tarjetas, no con ese parámetro.

## 2. Listar

```ruby
cards = Bancard.client.users_cards(user_id: user.id)["cards"]
```

Pedí la lista justo antes de cobrar o borrar y usá el `alias_token` de esa respuesta. **No lo guardes en tu base**: es temporal.

## 3. Cobrar

```ruby
payment = order.payments.create!(amount: order.total)
Bancard.client.charge(
  shop_process_id: payment.id,
  amount: payment.amount,
  alias_token: cards.first["alias_token"],
  description: "Pedido #{order.id}"
)
```

`charge` responde con `response["operation"]`: `response` `"S"` y `response_code` `"00"` es aprobado, `"N"` es rechazado (el motivo está en `response_description`). Un rechazo no lanza `Bancard::ApiError`, porque esa respuesta puede llegar sin `status`.

Dejá el pago pendiente hasta que la [confirmación](confirmaciones.md) lo resuelva. Si `charge` termina en `Bancard::ConnectionError`, no sabés si se cobró: consultá con `confirmation` antes de crear otro cobro.

Con tarjetas de débito, Bancard puede pedir que el cliente confirme con su PIN. Para eso está otro iframe, que recibe el `alias_token`:

```erb
<%= bancard_checkout_iframe(type: :alias_token_confirmation, alias_token: @alias_token, data: { controller: "bancard" }) %>
```

### 3D Secure

Si la tarjeta pide 3D Secure, `charge` no aprueba ni rechaza: devuelve una `operation` con todos los datos vacíos salvo `process_id`. Con ese `process_id` el titular completa la verificación en el iframe `Bancard.Charge3DS` del script de checkout, y el resultado llega a la [confirmación](confirmaciones.md). Para eso pasá `return_url` (a dónde vuelve el titular) y pedí el `process_id` en la respuesta:

```ruby
response = Bancard.client.charge(
  shop_process_id: payment.id,
  amount: payment.amount,
  alias_token: alias_token,
  description: "Plan mensual",
  return_url: verify_payment_url(payment),
  extra_response_attributes: ["confirmation.process_id"]
)
operation = response["operation"] || {}
needs_3ds = operation["response"].to_s.empty? && operation["process_id"]
```

Fuente: especificación vPOS 2.0 Single Buy v1.23 de Bancard (cobro con token y 3DS). La gema todavía no trae un helper para el iframe `Charge3DS`; hoy lo arma la app.

## 4. Borrar

```ruby
Bancard.client.delete_card(user_id: user.id, alias_token: alias_token)
```

Antes de borrar, comprobá que la tarjeta pertenezca a quien hace el pedido: tomá el `alias_token` de `users_cards(user_id: current_user.id)` y no de un parámetro del formulario.
