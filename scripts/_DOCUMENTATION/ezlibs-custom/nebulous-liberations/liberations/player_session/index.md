# 📄 `scripts/ezlibs-custom/nebulous-liberations/liberations/player_session.lua`

[🏠 Documentation home](../../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../../ezlibs-custom/nebulous-liberations/liberations/player_session.lua)

## Turn recovery

`heal_pass_amount()` is the common recovery operation for Pass and returning from defeat. At the end of the existing paralysis counter, a 0-HP player heals 50% of their maximum HP (rounded up) if a different active liberator is alive. Traps alone do not heal; if no ally survives or synchronization fails, the player stays down. This applies in both cooperative and versus, using the existing mode-specific HP persistence and indicator path.

## Source-declared functions

| Line | Signature |
|---:|---|
| 32 | `is_enabled(value)` |
| 36 | `normalize_identifier(value)` |
| 45 | `stats_indicate_panic(results)` |
| 53 | `settled(value)` |
| 59 | `PlayerSession:is_active()` |
| 68 | `cancelled_battle(session)` |
| 73 | `sync_hp(session)` |
| 82 | `PlayerSession:new(instance, player)` |
| 104 | `PlayerSession:emote_state()` |
| 117 | `PlayerSession:get_ability_permission()` |
| 155 | `PlayerSession:get_pass_turn_permission()` |
| 172 | `PlayerSession:initiate_encounter(encounter_path, data)` |
| 248 | `PlayerSession:heal(amount)` |
| 271 | `is_guardable_attacker(attacker)` |
| 276 | `guard_is_covering_target(instance, target_session)` |
| 301 | `PlayerSession:hurt(amount, attacker)` |
| 345 | `PlayerSession:paralyze()` |
| 361 | `PlayerSession:heal_pass_amount()` |
| 365 | `PlayerSession:pass_turn()` |
| 380 | `PlayerSession:complete_turn()` |
| 401 | `PlayerSession:give_turn()` |
| 457 | `PlayerSession:find_matching_gates()` |
| 478 | `PlayerSession:find_gate_points(id)` |
| 492 | `PlayerSession:find_closest_guardian()` |
| 507 | `PlayerSession:liberate_panels(panels, results)` |
| 538 | `PlayerSession:get_cash(panel, destroy_items)` |
| 567 | `PlayerSession:loot_panels(panels, remove_traps, destroy_items)` |
| 648 | `PlayerSession:liberate_and_loot_panels(panels, results, remove_traps, destroy_items)` |
| 657 | `PlayerSession:handle_disconnect()` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/player-interface/main`, `scripts/logger/logger`, `scripts/ezlibs-custom/nebulous-liberations/liberations/ability`, `scripts/ezlibs-custom/nebulous-liberations/liberations/player_selection`, `scripts/ezlibs-custom/nebulous-liberations/liberations/loot`, `scripts/ezlibs-custom/nebulous-liberations/liberations/enemy_helpers`, `scripts/ezlibs-custom/nebulous-liberations/utils/paralyze_effect`, `scripts/ezlibs-custom/nebulous-liberations/utils/recover_effect`, `scripts/ezlibs-custom/nebulous-liberations/liberations/constants`, `scripts/ezlibs-scripts/ezmemory`, `scripts/libs/emotes`, `scripts/ezlibs-custom/nebulous-liberations/liberations/hp_indicators`

No literal Net event subscriptions detected.

Net API references: `get_player_area`, `get_player_money`, `is_player`, `play_sound_for_player`, `set_player_emote`, `set_player_emotion`, `set_player_money`, `slide_player_camera`, `unlock_player_camera`

> Static source scan: 679 lines, SHA-256 prefix `a6aed7721e4c14fd`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
