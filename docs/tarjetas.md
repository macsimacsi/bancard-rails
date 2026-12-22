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

Dejá el pago pendiente hasta que la [confirmación](confirmaciones.md) lo resuelva. Si `charge` termina en `Bancard::ConnectionError`, no sabés si se cobró: consultá con `confirmation` antes de crear otro cobro.

Con tarjetas de débito, Bancard puede pedir que el cliente confirme con su PIN. Para eso está otro iframe, que recibe el `alias_token`:

```erb
<%= bancard_checkout_iframe(type: :alias_token_confirmation, alias_token: @alias_token, data: { controller: "bancard" }) %>
```

## 4. Borrar

```ruby
Bancard.client.delete_card(user_id: user.id, alias_token: alias_token)
```

Antes de borrar, comprobá que la tarjeta pertenezca a quien hace el pedido: tomá el `alias_token` de `users_cards(user_id: current_user.id)` y no de un parámetro del formulario.
