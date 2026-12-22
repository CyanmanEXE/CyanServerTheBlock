# 📄 `scripts/ezlibs-custom/nebulous-liberations/liberations/free_camera_hint.lua`

[🏠 Documentation home](../../../../index.md) · [⬆ Parent folder](../index.md) · [Free camera](../free_camera/index.md)

## Gold survey prompt

`Hint.new(player_id)` creates an owned text slot. `update(text,dt)`
renders/advances the shared 1.2-second gold pulse; `hide()` erases the
glyph IDs. All four title-cased messages share the same Displayer THICK
font scale: default 1.5, reduced only when the widest of the four
messages exceeds 106 virtual pixels. Switching context never resizes
the text. Left margin is 4 and bottom edge is 156 on the
240×160 screen. This leaves the center-bottom arrow and right-hand menu
clear. Color-only updates use existing glyph instances at most 5 Hz;
unchanged colors do not retransmit. Missing font assets log once and
retry after two seconds without blocking camera use.

`ACTIVATE`, `EXIT`, `TARGET` and `RETURN` define the hint lines.
`ACTIVE` combines Exit and Target into a single two-line block with the
same left alignment, font scale, pulse phase and bottom anchor; the
Target line sits below Exit.
Idle hints belong to the mission; survey hints belong to the
[arrow overlay](../free_camera_overlay/index.md).

## Source-declared functions

| Line | Signature |
|---:|---|
| 15 | `H.new(pid)` |
| 19 | `color(phase)` |
| 22 | `mix(k)` |
| 27 | `H:hide()` |
| 39 | `H:update(text,dt)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/ezlibs-custom/nebulous-liberations/liberations/free_camera_palette`, `scripts/displayer/font-system`, `scripts/displayer/text-layout`, `scripts/logger/logger`

No literal Net event subscriptions detected.

Net API references: `is_player`

> Static source scan: 98 lines, SHA-256 prefix `20637f25d263d9d0`. Named declarations include internal helpers; they are not necessarily public exports.
