# 📄 `scripts/ezlibs-custom/nebulous-liberations/liberations/free_camera_palette.lua`

[🏠 Documentation home](../../../../index.md) · [⬆ Parent folder](../index.md) · [Free camera](../free_camera/index.md)

## Shared survey colors

| State | R | G | B |
|---|---:|---:|---:|
| Idle / hint trough | 235 | 185 | 35 |
| Active arrow trough | 250 | 210 | 45 |
| Peak | 255 | 245 | 140 |

`period=1.2` seconds, `color_mode=0`, opaque alpha. `pulse(phase)`
calculates the shared cosine curve. `channel(channel,active,pulse)`
interpolates active arrow channels in five-unit steps or returns the
idle color. The hint interpolates from idle to peak with the same period.

## Source-declared functions

| Line | Signature |
|---:|---|
| 3 | `P.pulse(phase)` |
| 6 | `P.channel(channel,active,pulse)` |

## 🔗 Dependencies and runtime integration

Literal imports: None

No literal Net event subscriptions detected.

Net API references: None

> Static source scan: 11 lines, SHA-256 prefix `05a421662f33be63`. Named declarations include internal helpers; they are not necessarily public exports.
