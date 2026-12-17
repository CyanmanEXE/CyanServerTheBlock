# 📄 `scripts/net-game-tourney/host-settings.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../net-game-tourney/host-settings.lua)

## API

- `field(key)`, `validate(key,value)` — read-only descriptors and validation. Best-of choices are 1,3,5,7,9. HP range constants define steps from 100 through 3000.
- `resolve(queue, overrides)` — builds the effective rules with match_format, effective best_of, series_best_of, first_to, pvp_hp, force_pvp_hp and a fresh allowed_npc_ids array. Nonhosted boards ignore overrides.
- `label(key,value)`, `rows(config,editable)`, `choice_rows(key,config,overrides)` — formatted values and scrollable menu rows.
- `npc_rows(config,player_count)` — live NPC toggles plus allow all/none/default actions and needed count.

Use the [manager API](../tournament-manager/index.md) for mutations; this module only validates and renders data. See [board menu](../BOARD_MENU.md).

## Source-declared functions

| Line | Signature |
|---:|---|
| 7 | `option(value, label)` |
| 47 | `M.field(key)` |
| 54 | `M.validate(key,value)` |
| 67 | `M.resolve(queue, overrides)` |
| 100 | `M.label(key,value)` |
| 113 | `M.rows(config,editable)` |
| 132 | `M.choice_rows(key,config,overrides)` |
| 150 | `M.npc_rows(config,player_count)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/net-game-tourney/tournament-constants`, `scripts/net-game-tourney/match-rules`, `scripts/net-game-tourney/tournament-npcs`

Net event subscriptions: None

Net API references: None

> Static source scan: 165 lines, SHA-256 prefix `c42526d45caa20e2`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
