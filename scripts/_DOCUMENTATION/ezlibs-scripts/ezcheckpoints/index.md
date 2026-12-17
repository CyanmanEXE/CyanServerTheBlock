# 📄 `scripts/ezlibs-scripts/ezcheckpoints.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../ezlibs-scripts/ezcheckpoints.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 34 | `is_player_alive(player_id)` |
| 45 | `safe_net(fn, ...)` |
| 86 | `ezcheckpoints.handle_player_disconnect(player_id)` |
| 94 | `ezcheckpoints.get_player_navi_info(player_id)` |
| 102 | `names_equal(a, b)` |
| 107 | `ezcheckpoints.player_has_navi(player_id, name)` |
| 112 | `ezcheckpoints.player_has_navi_element(player_id, element)` |
| 117 | `ezcheckpoints.player_has_any_navi(player_id, names)` |
| 126 | `evaluate_navi_check(player_id, navi_check)` |
| 180 | `ezcheckpoints.unlock_checkpoint_for_player(player_id, area_id, object_id, unlocking_asset_name, unlocking_sound_path, unlocking_animation_time, once, opts)` |
| 269 | `ezcheckpoints.force_unlock_checkpoint(player_id, area_id, object_id, once, opts)` |
| 291 | `ezcheckpoints.relock_checkpoint(player_id, area_id, object_id)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/player-interface/main`, `scripts/logger/logger`, `scripts/ezlibs-scripts/ezmemory`, `scripts/ezlibs-scripts/helpers`, `scripts/ezlibs-scripts/condition`, `scripts/ezlibs-scripts/ezbus`, `scripts/ezlibs-scripts/utils/eztiledutils`

Net event subscriptions: `player_avatar_change`, `player_disconnect`, `object_interaction`

Net API references: `create_bot`, `get_object_by_id`, `get_player_area`, `include_object_for_player`, `is_player`, `is_player_input_locked`, `on`, `play_sound_for_player`, `provide_asset`, `remove_bot`

> Static source scan: 534 lines, SHA-256 prefix `804cab0a87c0ae58`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
