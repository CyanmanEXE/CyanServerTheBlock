# 📄 `scripts/net-game-tourney/host-settings.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../net-game-tourney/host-settings.lua)

## API

- `field(key)`, `validate(key,value)` — read-only descriptors and validation. Best-of choices are 1,3,5,7,9. HP range constants define steps from 100 through 3000.
- `resolve(queue, overrides)` — builds the effective rules with match_format, effective best_of, series_best_of, first_to, pvp_hp, force_pvp_hp and a fresh allowed_npc_ids array. Nonhosted boards ignore overrides.
- `label(key,value)`, `rows(config,editable)` — formatted values and read-only or adjustable menu rows. The adjustable list starts directly with Match format. Editable rows expose `value` and `adjust.kind="choice"`, with the settings input policy and width reserves. Settings and rules use the fixed-size viewport thumb; row counts control track visibility and progress, not sprite scale.
- `step(config,key,delta)` — returns `changed,value` for one Left (-1) or Right (+1) step. Categorical choices wrap; ordered choices clamp, including Current HP (`false`) and HP increments of 100. Numeric map defaults between presets step to the nearest value in the requested direction. The caller must check `changed` and send the typed value to the manager; no lobby mutation happens here.
- `npc_rows(config,player_count)` — live NPC toggles plus allow all/none/default actions and additional needed count. `npcs_needed(config,player_count)` returns the shortage shared with launch validation. The Battle HP row uses the existing pvp_hp key and applies to all human fighters. NPC rows use catalog mugshots, the bracket UI animation state, quarter-size scale and EZParty text alignment.

Read-only reward rows display the amount of Money or BugFrags per match-winning native victory, not per individual battle.

Use the [manager API](../tournament-manager/index.md) for mutations; this module only validates and renders data. See [board menu](../BOARD_MENU.md).

## Source-declared functions

| Line | Signature |
|---:|---|
| 8 | `option(value, label)` |
| 47 | `M.field(key)` |
| 54 | `M.validate(key,value)` |
| 67 | `M.resolve(queue, overrides)` |
| 102 | `M.label(key,value)` |
| 117 | `field_value(config,key)` |
| 125 | `M.step(config,key,delta)` |
| 155 | `M.rows(config,editable)` |
| 205 | `M.npcs_needed(config,player_count)` |
| 209 | `M.npc_rows(config,player_count)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/net-game-tourney/tournament-constants`, `scripts/net-game-tourney/match-rules`, `scripts/net-game-tourney/tournament-npcs`, `scripts/net-game-tourney/battle-rewards`

Net event subscriptions: None

Net API references: None

> Static source scan: 237 lines, SHA-256 prefix `84c2feefc0929979`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.

## Board appearance

See [Board menu — board appearance](../BOARD_MENU.md#board-appearance) for the editable background, independent grid, bracket, topper, frame, path overlay, banner color, and title keys. Title and color input are validated before committing to the waiting lobby.
