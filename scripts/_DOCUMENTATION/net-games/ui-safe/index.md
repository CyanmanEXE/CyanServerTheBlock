# 📄 `scripts/net-games/ui-safe.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../net-games/ui-safe.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 19 | `player_state(player_id)` |
| 24 | `confirmed_missing(path)` |
| 31 | `UISafe.asset_exists(path)` |
| 35 | `UISafe.safe_provide(player_id, path)` |
| 40 | `same_draw(a, b)` |
| 52 | `erase_entry(player_id, entry)` |
| 63 | `UISafe.retry_menu_cleanup()` |
| 79 | `allocate_entry(player_id, logical_id, texture_path, anim_path, anim_state)` |
| 104 | `virtual_to_screen(v, pixel_snap)` |
| 110 | `UISafe.draw(player_id, logical_id, texture_path, options)` |
| 160 | `UISafe.erase(player_id, logical_id)` |
| 171 | `UISafe.cleanup_player(player_id)` |
| 178 | `UISafe.invalidate(player_id, logical_id)` |

## 🔗 Dependencies and runtime integration

No literal `require` imports detected.

Net event subscriptions: `player_disconnect`

Net API references: `has_asset`, `is_player`, `on`, `player_alloc_sprite`, `player_dealloc_sprite`, `player_draw_sprite`, `player_erase_sprite`, `provide_asset_for_player`

> Static source scan: 188 lines, SHA-256 prefix `2a869bad2bcabeb1`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
