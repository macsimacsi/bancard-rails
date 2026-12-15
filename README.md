# bancard-rails

Integración de [Bancard](https://www.bancard.com.py) para Ruby on Rails: **vPOS 0.3** (checkout con iframe,
catastro de tarjetas, cobros con token, preautorizaciones) y **Bancard QR**.

- Cliente en Ruby puro, sin dependencias HTTP (usa `Net::HTTP`). Se puede usar fuera de Rails.
- Rails engine opcional que recibe las confirmaciones de vPOS, valida el token y te avisa.
- Probado con Ruby 3.2 a 3.4 y Rails 7.1 a 8.1.

## Instalación

```ruby
# Gemfile
gem "bancard-rails", github: "macsimacsi/bancard-rails"
```

```sh
bin/rails generate bancard:install
```

El generador crea `config/initializers/bancard.rb` y monta el engine en `/bancard`.
Guardá las claves en las credenciales:

```yaml
# bin/rails credentials:edit
bancard:
  public_key: "..."
  private_key: "..."
  # Solo si usás QR
  qr_public_key: "..."
  qr_private_key: "..."
  commerce_code: "..."
  commerce_branch: "..."
```

`config.environment` es `:staging` por defecto (`https://vpos.infonet.com.py:8888`). En producción usá `:production`.

## Flujo de pago con vPOS

1. **Iniciar el pago** desde tu controlador:

   ```ruby
   response = Bancard.client.single_buy(
     shop_process_id: order.id,          # entero único por intento de pago
     amount: order.total,                # en guaraníes; se envía como "150000.00"
     description: "Pedido #{order.id}",  # Bancard acepta hasta 20 caracteres; se recorta
     return_url: order_payment_url(order),
     cancel_url: cart_url
   )
   order.update!(bancard_process_id: response["process_id"])
   ```

2. **Mostrar el formulario** de Bancard en la vista:

   ```erb
   <%= bancard_checkout_iframe(order.bancard_process_id) %>
   ```

   El iframe se comunica por `postMessage`: manda `iframeHeight` para ajustar el alto y, al terminar,
   `{ message, details, return_url }`. Un Stimulus mínimo para manejarlo:

   ```js
   // app/javascript/controllers/bancard_controller.js
   import { Controller } from "@hotwired/stimulus"

   export default class extends Controller {
     connect() {
       this.origin = this.element.dataset.bancardOrigin
       this.listener = (event) => {
         if (event.origin !== this.origin) return
         const { iframeHeight, message, details, return_url } = event.data
         if (iframeHeight) { this.element.style.height = `${Math.max(iframeHeight + 1, 328)}px`; return }
         if (return_url && message) {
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

   ```erb
   <%= bancard_checkout_iframe(order.bancard_process_id, data: { controller: "bancard" }) %>
   ```

3. **Recibir la confirmación.** En el portal de comercios de Bancard configurá la URL de confirmación
   como `https://tu-dominio.com.py/bancard/confirmations`. El engine valida el token y luego:

   ```ruby
   # config/initializers/bancard.rb
   config.on_confirmation = ->(confirmation) do
     order = Order.find(confirmation.shop_process_id)
     confirmation.approved? ? order.paid!(confirmation.authorization_number) : order.rejected!(confirmation.response_description)
   end
   ```

   O suscribite al evento:

   ```ruby
   ActiveSupport::Notifications.subscribe("confirmation.bancard") do |event|
     confirmation = event.payload[:confirmation]
   end
   ```

   Si el token no coincide, responde 401 y no llama a nada.

4. **Respaldo:** si la confirmación no llegó, consultá el estado:

   ```ruby
   Bancard.client.confirmation(shop_process_id: order.id)["confirmation"]
   ```

## Otras operaciones

```ruby
client = Bancard.client

client.rollback(shop_process_id: 123)                       # anular un pago
client.preauthorization_confirm(shop_process_id: 123)

# Catastro de tarjetas
res = client.cards_new(card_id: 1, user_id: user.id, user_cell_phone: "0981...", user_mail: user.email,
                       return_url: cards_url)
# => mostrar con bancard_checkout_iframe(res["process_id"], type: :register_card)
cards = client.users_cards(user_id: user.id)["cards"]
client.charge(shop_process_id: 124, amount: 50_000, alias_token: cards.first["alias_token"], description: "Cuota")
client.delete_card(user_id: user.id, alias_token: cards.first["alias_token"])
```

Errores: `Bancard::ApiError` cuando Bancard responde `status: "error"` (con `#key`, por ejemplo
`"InvalidTokenError"`, y `#response`), `Bancard::ConnectionError` para timeouts o fallas de red y
`Bancard::ConfigurationError` si falta una clave.

## Bancard QR

```ruby
qr = Bancard.qr.generate(amount: 50_000, description: "Mesa 4")
qr["qr_express"]["qr_data"]    # contenido EMVCo para dibujar el QR
qr["qr_express"]["url"]        # imagen PNG
qr["qr_express"]["hook_alias"] # guardalo para revertir

Bancard.qr.revert(hook_alias: "AB1234")
```

## Pendiente / a verificar con Bancard

- **QR en staging:** Bancard no publica un host de pruebas para QR. Si te dan uno, configurá `config.qr_url`.
- **Webhook de QR:** la notificación de pagos QR se acuerda con Bancard al habilitar el comercio y todavía no
  está implementada en el engine.
- **Certificación:** Bancard pide pasar un proceso de certificación en staging antes de habilitar producción.

## Desarrollo

```sh
bundle install
bundle exec rake test
bundle exec rubocop
```
