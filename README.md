# bancard-rails

Cobrá con **Bancard** desde Ruby on Rails: vPOS 0.3 (formulario embebido, tarjetas guardadas, preautorizaciones) y Bancard QR.

- Cliente en Ruby puro, sin dependencias HTTP. Se puede usar fuera de Rails.
- Engine opcional que recibe las confirmaciones de vPOS, valida el token y llama a tu código.
- Helper de vista para el formulario de pago y generador de instalación.
- Tests con Ruby 3.2 a 3.4 y Rails 7.1 a 8.1.

> Proyecto independiente y de código abierto. No es un producto oficial de Bancard ni tiene su respaldo. Bancard es una marca de su titular.

## Un proyecto AI-first

La documentación está escrita para que la siga una persona o un agente de código:

- [AGENTS.md](AGENTS.md) tiene las reglas de integración y lo que tiene que decidir una persona.
- [docs/](docs/) es la única fuente. De ahí salen la web, `llms.txt` y `llms-full.txt`, y viaja dentro de la gema.
- Los ejemplos se revisan en CI: sintaxis, métodos del cliente y enlaces.
- Lo que no se verificó está marcado como tal.

Si trabajás con un agente, empezá por [este pedido para copiar](docs/agentes.md).

## Instalación

```ruby
gem "bancard-rails"
```

```sh
bundle install
bin/rails generate bancard:install
```

## Cómo se ve

```ruby
# Al apretar "Pagar"
response = Bancard.client.single_buy(
  shop_process_id: payment.id, amount: payment.amount, description: "Pedido #{order.id}",
  return_url: order_url(order), cancel_url: order_url(order)
)
payment.update!(process_id: response["process_id"])
```

```erb
<%= bancard_checkout_iframe(@payment.process_id, data: { controller: "bancard" }) %>
```

```ruby
# config/initializers/bancard.rb
Bancard.configure do |config|
  config.on_confirmation = ->(confirmation) do
    Payment.find(confirmation.shop_process_id).settle!(confirmation)
  end
end
```

El recorrido completo, con modelo, rutas, vistas y JavaScript, está en [Primer pago](docs/inicio-rapido.md).

## Documentación

| Página | Contenido |
|---|---|
| [Primer pago](docs/inicio-rapido.md) | De cero a un pago de prueba, archivo por archivo |
| [Confirmaciones y conciliación](docs/confirmaciones.md) | Cómo llega el resultado de un pago, qué valida la gema y cómo recuperarte si el aviso se pierde |
| [Tarjetas guardadas](docs/tarjetas.md) | Catastrar una tarjeta, listarla, cobrar con ella y borrarla |
| [Bancard QR](docs/qr.md) | Generar un QR, mostrarlo y revertir el pago. Incluye lo que todavía falta |
| [Tips de implementación](docs/tips.md) | Errores que conviene resolver antes de cobrar |
| [Pruebas](docs/pruebas.md) | Tests listos para copiar |
| [Pasar a producción](docs/produccion.md) | Lista de control |
| [Errores frecuentes](docs/errores.md) | Del síntoma a la causa |
| [Referencia](docs/referencia.md) | Métodos, parámetros y configuración |

## Estado

- **Probada en parte contra Bancard.** El 28/12/2026 una app que usa la gema consultó en staging un cobro con tarjeta guardada. El resto del recorrido no está verificado y los tests automáticos usan respuestas simuladas.
- **QR incompleto.** Genera y revierte, pero el engine todavía no recibe avisos de pagos QR.
- **Primera versión.** Hasta la 1.0 puede haber cambios incompatibles; se avisan en el [CHANGELOG](CHANGELOG.md).

## Sumate

Lo que más ayuda hoy es probar la gema en un entorno de pruebas real y [contar qué pasó](https://github.com/macsimacsi/bancard-rails/issues/new/choose). No hace falta escribir código. En [CONTRIBUTING.md](CONTRIBUTING.md) está la lista de lo que falta y cómo agregarte acá:

<a href="https://github.com/macsimacsi"><img src="https://github.com/macsimacsi.png?size=96" width="48" height="48" alt="macsimacsi"></a>

## Desarrollo

```sh
bundle install
bundle exec rake test
bundle exec rubocop
bundle exec ruby site/build.rb # genera la web en _site/
```
