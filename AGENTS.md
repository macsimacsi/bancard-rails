# AGENTS.md

Instrucciones para agentes de código. bancard-rails es una gema de Ruby on Rails para cobrar con Bancard en Paraguay. No es un producto oficial de Bancard.

## Si estás integrando la gema en una app

Leé en este orden: [inicio-rapido](docs/inicio-rapido.md), [confirmaciones](docs/confirmaciones.md), [tips](docs/tips.md). Para nombres y parámetros exactos, [referencia](docs/referencia.md). Todo está también dentro de la gema instalada: `bundle show bancard-rails`.

### Reglas

- Marcá un pedido como pagado solo desde una `Bancard::Confirmation` válida o desde `Bancard.client.confirmation`. Los parámetros que vuelven en `return_url` no prueban nada.
- Usá un `shop_process_id` entero y único **por intento de pago**, no por pedido. No uses UUID.
- Compará `confirmation.amount` con el monto que guardaste al iniciar el pago.
- Hacé idempotente `on_confirmation`: puede llegar junto con la conciliación. Usá `with_lock`.
- Programá un job que consulte los pagos pendientes de más de 10 minutos.
- Ante `Bancard::ConnectionError` en `charge`, consultá antes de volver a cobrar.
- No guardes `alias_token` en la base: pedí `users_cards` justo antes de usarlo.
- Si la app tiene CSP, agregá los servidores de Bancard a `frame_src` (el de staging lleva `:8888`).

### Sin verificar o sin implementar

- La gema se probó con respuestas simuladas. En el staging de Bancard solo se verificó la consulta de un cobro con tarjeta guardada.
- El engine no recibe avisos de pagos QR. No inventes un endpoint para eso.
- `config.environment = :staging` no cambia el servidor de QR, que por defecto es el de producción.
- No está confirmado qué respuesta espera Bancard a su `POST` vacío de monitoreo; hoy el engine responde `401`.

Si la tarea depende de uno de estos puntos, decíselo a la persona. No lo des por resuelto.

### Lo decide una persona

Cargar claves, usar el entorno de producción, reversar pagos reales y la certificación con Bancard. No escribas claves en el código, en los tests ni en los logs. No llames a los servidores de Bancard para probar: usá los ejemplos de [pruebas](docs/pruebas.md).

## Si estás cambiando la gema

```sh
bundle install
bundle exec rake test       # incluye los tests de la documentación
bundle exec rubocop
bundle exec ruby site/build.rb  # genera la web en _site/
```

- `token.rb`: firmas MD5. El orden y el formato del monto los fija Bancard; no los cambies sin una fuente.
- `client.rb` y `qr/client.rb`: una operación por método, sin reglas de negocio.
- `confirmation.rb` y `app/controllers/bancard/confirmations_controller.rb`: validación y entrega del aviso.

- Sin dependencias HTTP: el cliente usa `Net::HTTP`.
- La gema no toca la base ni decide qué es un pedido. Eso es de la app.
- Las otras gemas de la familia no comparten código a propósito. No agregues un núcleo común.
- Un cambio de comportamiento necesita test, una línea en `CHANGELOG.md` y la página de `docs/` que corresponda.
- Citá la fuente de cualquier dato nuevo sobre la API de Bancard. Si no se verificó, escribilo así.

## Documentación

- `docs/*.md` es la única fuente. La web, `llms.txt` y `llms-full.txt` se generan; no los edites.
- Las páginas nuevas necesitan `title` y `description`, y un lugar en `nav` de `site/site.yml`.
- `test/docs_test.rb` revisa la sintaxis de los bloques Ruby, que los métodos existan y los enlaces internos.
- Escribí en español rioplatense, con voseo. No prometas soporte oficial ni inventes usuarios, métricas o testimonios.
