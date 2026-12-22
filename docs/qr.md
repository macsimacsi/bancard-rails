---
title: Cobrar con Bancard QR
description: Generar un QR, mostrarlo y revertir el pago. Incluye lo que todavía falta.
---
Bancard QR usa otras credenciales y otro servidor que vPOS.

```yaml
# bin/rails credentials:edit
bancard:
  qr_public_key: "..."
  qr_private_key: "..."
  commerce_code: "..."
  commerce_branch: "..."
```

El inicializador que crea el generador ya lee estos cuatro valores.

## Generar

```ruby
qr = Bancard.qr.generate(amount: 50_000, description: "Mesa 4")["qr_express"]

qr["url"]        # imagen PNG
qr["qr_data"]    # contenido EMVCo, si preferís dibujarlo vos
qr["hook_alias"] # guardalo: hace falta para revertir
```

`amount` tiene que poder convertirse en entero, porque el guaraní no usa decimales.

## Revertir

```ruby
Bancard.qr.revert(hook_alias: payment.hook_alias)
```

## Lo que falta

> **El engine no recibe avisos de pagos QR.** Bancard acuerda esa notificación al habilitar el comercio y la gema todavía no la implementa. `/bancard/confirmations` es solo para vPOS. No des por pagado un QR porque se haya generado bien.

Bancard tampoco publica un servidor de pruebas para QR. Por defecto la gema usa el de producción, **incluso con `environment: :staging`**. Si te dan otro servidor, configuralo antes de probar:

```ruby
Bancard.configure do |config|
  config.qr_url = "https://servidor-que-te-dio-bancard.example"
end
```
