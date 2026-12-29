---
title: Primer pago con Bancard
description: De cero a un pago de prueba con vPOS en una app Rails, archivo por archivo.
---
Al terminar esta guía tu tienda crea un pago, muestra el formulario de Bancard dentro de tu página y marca el pedido como pagado cuando llega la confirmación.

**Necesitás:** Ruby 3.1 o superior, una app Rails 7.1 o superior con un modelo `Order` que tenga `total` en guaraníes, y las claves pública y privada de *staging* que da el [portal de comercios de Bancard](https://comercios.bancard.com.py).

## 1. Instalar

La gema todavía no está en RubyGems, así que se instala desde GitHub:

```ruby
gem "bancard-rails", github: "macsimacsi/bancard-rails"
```

```sh
bundle install
bin/rails generate bancard:install
```

El generador crea `config/initializers/bancard.rb` y monta el engine en `/bancard`. Guardá las claves en las credenciales de Rails, nunca en el repositorio en texto plano:

```yaml
# bin/rails credentials:edit
bancard:
  public_key: "..."
  private_key: "..."
```

## 2. Un registro por intento de pago

Bancard identifica cada intento con un `shop_process_id` entero. Si usás el id del pedido, el cliente no puede reintentar después de un rechazo. Por eso conviene una tabla `payments`:

```ruby
# db/migrate/20260101000001_create_payments.rb
class CreatePayments < ActiveRecord::Migration[7.1]
  def change
    create_table :payments do |t|
      t.references :order, null: false, foreign_key: true
      t.integer :amount, null: false
      t.string :status, null: false, default: "pending"
      t.string :process_id
      t.string :authorization_number
      t.string :failure_reason
      t.timestamps
    end
  end
end
```

```ruby
# app/models/payment.rb
class Payment < ApplicationRecord
  belongs_to :order

  enum :status, %w[pending paid rejected review expired].index_by(&:itself)

  # Pide a Bancard el process_id que necesita el iframe.
  def start_checkout!(return_url:, cancel_url:)
    response = Bancard.client.single_buy(
      shop_process_id: id,
      amount: amount,
      description: "Pedido #{order_id}",
      return_url: return_url,
      cancel_url: cancel_url
    )
    update!(process_id: response["process_id"])
  end

  # Aplica una confirmación. Se puede llamar más de una vez con la misma.
  def settle!(confirmation)
    with_lock do
      next unless pending? || rejected?

      if confirmation.rejected?
        update!(status: "rejected", failure_reason: confirmation.response_description)
      elsif !confirmation.approved?
        next # todavía sin resultado: sigue pendiente
      elsif BigDecimal(confirmation.amount.to_s) == amount
        update!(status: "paid", authorization_number: confirmation.authorization_number)
      else
        update!(status: "review", failure_reason: "Monto confirmado: #{confirmation.amount}")
      end
    end
  end
end
```

Agregá `has_many :payments` en `Order`.

## 3. Controlador y rutas

```ruby
# app/controllers/payments_controller.rb
class PaymentsController < ApplicationController
  # Buscá siempre dentro de los pedidos de quien compra (por ejemplo, current_user.orders).
  def create
    order = Order.find(params[:order_id])
    payment = order.payments.create!(amount: order.total)
    payment.start_checkout!(return_url: order_url(order), cancel_url: order_url(order))
    redirect_to payment_url(payment)
  rescue Bancard::ApiError, Bancard::ConnectionError => e
    Rails.error.report(e, handled: true)
    redirect_to order_url(order), alert: "No pudimos iniciar el pago. Probá de nuevo."
  end

  def show
    @payment = Payment.find(params[:id])
  end
end
```

En `config/routes.rb`, dejá la línea que agregó el generador y sumá los pagos:

```ruby
Rails.application.routes.draw do
  mount Bancard::Engine => "/bancard"

  resources :orders, only: :show do
    resources :payments, only: :create, shallow: true
  end
  resources :payments, only: :show
end
```

El botón va en la página del pedido:

```erb
<%= button_to "Pagar con tarjeta", order_payments_path(@order) %>
```

## 4. Mostrar el formulario

```erb
<%# app/views/payments/show.html.erb %>
<%= bancard_checkout_iframe(@payment.process_id, data: { controller: "bancard" }) %>
```

El iframe avisa por `postMessage` cuándo cambiar de alto y cuándo terminó. Este controlador de Stimulus atiende los dos casos:

```js
// app/javascript/controllers/bancard_controller.js
import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  connect() {
    this.origin = this.element.dataset.bancardOrigin
    this.listener = (event) => {
      if (event.origin !== this.origin) return
      const { iframeHeight, message, details, return_url } = event.data
      if (iframeHeight) {
        this.element.style.height = `${Math.max(iframeHeight + 1, 328)}px`
      } else if (return_url && message) {
        const url = new URL(return_url)
        url.searchParams.set("status", message)
        if (details) url.searchParams.set("description", details)
        window.location.replace(url)
      }
    }
    window.addEventListener("message", this.listener)
  }

  disconnect() { window.removeEventListener("message", this.listener) }
}
```

Los parámetros `status` y `description` vuelven por el navegador: sirven para mostrar un mensaje, **no para marcar el pedido como pagado**.

## 5. Recibir la confirmación

```ruby
# config/initializers/bancard.rb
Bancard.configure do |config|
  bancard = Rails.application.credentials.bancard || {}

  config.public_key  = bancard[:public_key]
  config.private_key = bancard[:private_key]
  config.environment = Rails.env.production? ? :production : :staging
  config.logger      = Rails.logger

  config.on_confirmation = ->(confirmation) do
    Payment.find(confirmation.shop_process_id).settle!(confirmation)
  end
end
```

En el portal de comercios cargá la URL de confirmación: `https://tu-dominio.com.py/bancard/confirmations`. Bancard tiene que poder llegar a ella, así que en desarrollo necesitás un túnel HTTPS hacia tu máquina. También podés [simular la confirmación](pruebas.md) sin túnel.

## Qué sigue

- [Confirmaciones y conciliación](confirmaciones.md): qué hacer cuando el aviso no llega.
- [Tips de implementación](tips.md): los errores más comunes y cómo evitarlos.
- [Pasar a producción](produccion.md): lista de control antes de cobrar de verdad.
