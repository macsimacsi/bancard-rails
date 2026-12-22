---
title: Pasar a producción
description: Lista de control para certificar con Bancard y empezar a cobrar.
---
## Certificación en staging

Bancard pide completar una lista de pruebas en el portal antes de habilitar producción. Según su documentación de vPOS 0.3.1, incluye:

- [ ] Un `single_buy` completado.
- [ ] Una confirmación recibida y respondida con `200`.
- [ ] Una consulta con `Bancard.client.confirmation`.
- [ ] Una reversa con `Bancard.client.rollback` sobre un pago aprobado.

La lista vigente es la que muestra tu portal; seguí esa si difiere.

## Configuración

- [ ] Claves de producción cargadas en las credenciales de producción.
- [ ] `config.environment` en `:production`, solo en el servidor que cobra de verdad.
- [ ] URL de confirmación de producción cargada en el portal, con HTTPS.
- [ ] `frame_src` incluye `https://vpos.infonet.com.py` si usás CSP.
- [ ] El firewall o CDN deja pasar `POST /bancard/confirmations` sin captcha ni desafío.

Para revisar que la ruta responde:

```sh
curl -i -X POST https://tu-dominio.com.py/bancard/confirmations -H "Content-Type: application/json" -d '{}'
```

Lo correcto es `401`: la ruta existe y rechaza un aviso sin token. Un `404`, un `403` o una redirección significan que Bancard no va a llegar al engine.

## Operación

- [ ] El job de [conciliación](confirmaciones.md) está programado y corrió al menos una vez.
- [ ] Hay una alerta si quedan pagos pendientes por más de una hora o alguno en `review`.
- [ ] Soporte puede ver el estado, el motivo del rechazo y el número de autorización.
- [ ] Está definido quién puede hacer una reversa y qué hacer con `TransactionAlreadyConfirmed`.

## Primer cobro real

Hacé una compra por un monto chico con una tarjeta tuya, comprobá que el pedido quede pagado y reversala. Hasta donde sabemos, la gema no se probó todavía contra los servidores de Bancard, así que no saltees este paso.
