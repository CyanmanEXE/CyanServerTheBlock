# 📄 `scripts/ezlibs-custom/nebulous-liberations/liberations/player_session.lua`

[🏠 Documentation home](../../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../../ezlibs-custom/nebulous-liberations/liberations/player_session.lua)

## Completed-turn survey

`complete_turn()` marks readiness, maintains the named `liberation:turn` capture, and arms a fresh L gesture for the [waiting free camera](../free_camera/index.md). A survey adds its own capture without changing readiness, so leaving it does not grant movement or another action. The normal enemy phase and `give_turn()` retain ownership of turn progression.

## Turn recovery

`heal_pass_amount()` is the common recovery operation for Pass and returning from defeat. At the end of the existing paralysis counter, a 0-HP player heals 50% of their maximum HP (rounded up) if a different active liberator is alive. Traps alone do not heal; if no ally survives or synchronization fails, the player stays down. This applies in both cooperative and versus, using the existing mode-specific HP persistence and indicator path.

## Team invincibility reward

`grant_invincibility()` activates the existing session-local flag and
updates the player's GG emote. The overworld `hurt()` method blocks
damage while the flag is active (including boss/virus attacks and traps);
Guard's separate range-based logic remains unchanged.

`prepare_invincibility(path, data)` copies the encounter table and its
effects array, after ScaleRegistry enrichment and immediately before native dispatch, before injecting `PLAYER_INVINCIBLE_FIRST_TURN` into any of
the eight shared encounter packages. Existing effects, enemies, scaling,
and health data are preserved. Unsupported/legacy packages or malformed
data retain the reward instead of claiming protection.

`consume_invincibility(generation, results)` clears only that player's
current reward after a supported PvE battle returns a non-cancelled,
non-missing result with a recognized reason and at least one turn.
The generation protects newly granted loot from stale results. The
server cannot receive a separate effect-application ACK; it consumes
the reward based on the actual battle result. The GG emote is replaced by crossed swords while battling independently of reward state. The client clears its own
protection at turn 2, independently of the OW flag.

If the player passes or never completes a supported battle, `give_turn()`
expires the unused reward at the start of the next liberator phase.
Native player-vs-player boss battles do not apply or consume the effect;
it remains available for a supported PvE fight only until that phase
boundary. No new persistent player save fields are written. See the
[shared effects pipeline](../../../../ezlibs-scripts/ezencounters/encounter_pipeline/index.md).

The server console and shared logger now trace GRANT, PREPARE, final
DISPATCH_PAYLOAD, CONSUMED and EXPIRED. These distinguish a missing
dispatch, an expired reward, and a received battle result. Use the
client effect logs to verify actual activation.

## Overworld damage

`PlayerSession:hurt(amount, attacker, impact_position)` returns actual synchronized HP loss, 0 for invincibility or Guard protection, or nil for an ignored/failed hit. The optional world-position table is used to place the damage display at impact (including an interception tile). A guarded hit uses the same eligibility/range rules as attack preparation. Direct protected hits request a barrier if none is active. The usual sound, HP synchronization and defeat/paralysis timing remain in use.

## Source-declared functions

| Line | Signature |
|---:|---|
| 35 | `is_enabled(value)` |
| 39 | `normalize_identifier(value)` |
| 44 | `stats_indicate_panic(results)` |
| 52 | `settled(value)` |
| 58 | `PlayerSession:is_active()` |
| 67 | `cancelled_battle(session)` |
| 72 | `sync_hp(session)` |
| 81 | `PlayerSession:new(instance, player)` |
| 104 | `PlayerSession:emote_state()` |
| 118 | `PlayerSession:grant_invincibility()` |
| 143 | `PlayerSession:prepare_invincibility(encounter_path, data)` |
| 175 | `PlayerSession:consume_invincibility(generation, results)` |
| 192 | `PlayerSession:get_ability_permission()` |
| 230 | `PlayerSession:get_pass_turn_permission()` |
| 247 | `PlayerSession:initiate_encounter(encounter_path, data)` |
| 329 | `PlayerSession:heal(amount)` |
| 352 | `PlayerSession:hurt(amount, attacker, impact_position)` |
| 356 | `show_damage(value)` |
| 409 | `PlayerSession:paralyze()` |
| 425 | `PlayerSession:heal_pass_amount()` |
| 429 | `PlayerSession:pass_turn()` |
| 444 | `PlayerSession:complete_turn()` |
| 466 | `PlayerSession:give_turn()` |
| 532 | `PlayerSession:find_matching_gates()` |
| 553 | `PlayerSession:find_gate_points(id)` |
| 567 | `PlayerSession:find_closest_guardian()` |
| 582 | `PlayerSession:liberate_panels(panels, results)` |
| 613 | `PlayerSession:get_cash(panel, destroy_items)` |
| 642 | `PlayerSession:loot_panels(panels, remove_traps, destroy_items)` |
| 723 | `PlayerSession:liberate_and_loot_panels(panels, results, remove_traps, destroy_items)` |
| 732 | `PlayerSession:handle_disconnect()` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/player-interface/main`, `scripts/logger/logger`, `scripts/ezlibs-custom/nebulous-liberations/liberations/ability`, `scripts/ezlibs-custom/nebulous-liberations/liberations/player_selection`, `scripts/ezlibs-custom/nebulous-liberations/liberations/loot`, `scripts/ezlibs-custom/nebulous-liberations/liberations/enemy_helpers`, `scripts/ezlibs-custom/nebulous-liberations/utils/paralyze_effect`, `scripts/ezlibs-custom/nebulous-liberations/utils/recover_effect`, `scripts/ezlibs-custom/nebulous-liberations/liberations/constants`, `scripts/ezlibs-scripts/ezmemory`, `scripts/libs/emotes`, `scripts/ezlibs-custom/nebulous-liberations/liberations/hp_indicators`, `scripts/ezlibs-custom/nebulous-liberations/liberations/guard_interception`, `scripts/ezlibs-custom/nebulous-liberations/liberations/guard_effect`, `scripts/ezlibs-custom/nebulous-liberations/liberations/free_camera`

No literal Net event subscriptions detected.

Net API references: `get_player_area`, `get_player_money`, `is_player`, `play_sound_for_player`, `set_player_emote`, `set_player_emotion`, `set_player_money`, `slide_player_camera`, `unlock_player_camera`

> Static source scan: 754 lines, SHA-256 prefix `950b8de2f5a5f365`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
