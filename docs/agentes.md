---
title: Integrar con un agente de código
description: Qué leer, qué pedirle y qué decisiones no delegar si integrás la gema con un agente.
---
bancard-rails es un proyecto **AI-first**: la documentación está pensada para que la use una persona o un agente de código, sin una versión de menor calidad para ninguno de los dos.

## Qué leer

| Recurso | Cuándo usarlo |
|---|---|
| [AGENTS.md](../AGENTS.md) | Siempre. Son las reglas de integración y de contribución |
| `llms.txt` | Índice corto con un enlace a cada página en Markdown |
| `llms-full.txt` | Toda la documentación en un archivo, para agentes sin navegación |
| La carpeta `docs/` de la gema | Sin internet y en la versión exacta que tenés instalada |

Con la gema instalada, los archivos están en tu máquina:

```sh
ls "$(bundle show bancard-rails)/docs"
```

## Pedido para copiar

```text
Integrá Bancard vPOS en esta app Rails con la gema bancard-rails.

1. Agregá la gema al Gemfile desde github: "macsimacsi/bancard-rails" y corré bundle install.
2. Leé AGENTS.md y docs/inicio-rapido.md, docs/confirmaciones.md y docs/tips.md
   dentro de la carpeta que devuelve `bundle show bancard-rails`.
3. Mostrame un plan corto antes de tocar código: qué modelo representa el pedido,
   dónde va el botón de pago y qué migraciones hacen falta.
4. Implementalo con tests, siguiendo docs/pruebas.md.
5. No escribas claves en el código ni llames a los servidores de Bancard.
   Al final decime qué tengo que cargar yo en las credenciales y en el portal.
```

Sumá un archivo de reglas en tu app si vas a trabajar seguido con el agente. Alcanza con una línea en tu `AGENTS.md`: "Para pagos, seguí el AGENTS.md de la gema bancard-rails".

## Qué revisar en lo que te entrega

- El pedido se marca como pagado solo desde la confirmación o desde una consulta, nunca desde `return_url`.
- Hay un registro por intento de pago y se compara el monto.
- El callback se puede llamar dos veces sin efectos duplicados.
- Existe el job de conciliación y está programado.
- No hay claves en el código, en los tests ni en los logs.

## Qué no delegar

Cargar claves de producción, cambiar `config.environment`, hacer reversas reales y dar por buena la certificación son decisiones de una persona.
