# Cómo colaborar

Gracias por ayudar. Un reporte, una prueba o una corrección en la documentación valen tanto como el código.

## Lo que más falta

- Hacer un pago, una consulta y una reversa en el staging de Bancard.
- Averiguar qué respuesta espera Bancard a su POST vacío de monitoreo.
- Compartir el formato del aviso de pagos QR para sumarlo al engine.

## Contar una prueba

Abrí un [issue](https://github.com/macsimacsi/bancard-rails/issues/new/choose) con la plantilla de prueba. **Nunca pegues claves, tokens, datos de tarjetas ni datos de clientes**: los issues son públicos. Si encontrás un problema de seguridad, usá el [reporte privado](https://github.com/macsimacsi/bancard-rails/security/advisories/new) si está habilitado; si no, abrí un issue que solo pida un contacto, sin detalles.

## Mandar un cambio

1. Hacé un fork y creá una rama.
2. Corré `bundle exec rake test` y `bundle exec rubocop`.
3. Si cambia el comportamiento, sumá un test, una línea en `CHANGELOG.md` y actualizá `docs/`.
4. Citá la fuente de cualquier dato sobre la API de Bancard. Si no lo verificaste, decilo.

Podés trabajar con un agente de código: las reglas están en [AGENTS.md](AGENTS.md). Revisá y entendé lo que mandás; la responsabilidad del cambio es tuya.

## Publicar una versión

Solo para quien mantiene la gema. Se publica desde GitHub con [Trusted Publishing](https://guides.rubygems.org/trusted-publishing/), sin claves guardadas en el repositorio.

1. En un pull request, cambiá `lib/bancard/version.rb` y el título de la sección en `CHANGELOG.md`. Mergealo.
2. En Actions, abrí **Publicar en RubyGems**, elegí `main` y escribí la versión. Si no coincide con la del código, no se publica.

El workflow corre los tests, publica la gema y crea el tag. Un número de versión publicado no se puede volver a usar. El campo `owner` solo hace falta la primera vez.

## Agregarte a la lista de colaboradores

En tu mismo pull request sumá tu usuario de GitHub en `contributors`, dentro de `site/site.yml`, y tu foto en la sección "Sumate" del README. Si ayudaste sin mandar código, pedilo en el issue y te agregamos.
