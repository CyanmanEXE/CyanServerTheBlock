# 📄 `scripts/ezlibs-scripts/ezencounters/main.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../ezlibs-scripts/ezencounters/main.lua)

## Activity reservation

Ordinary encounters require a player with no lobby or active map-instance reservation. The begin_encounter(player_id, encounter_info, trigger_object, runtime_data, activity_session) function accepts an optional server-only table with activity and lobby_id for a managed activity. The supplied session is validated before processing; EzLobby.initiate_encounter is the final shared battle-engine boundary. This context is never transmitted in battle data. A blocked dispatch returns a cancelled/missing result; callers must not interpret it as a victory or consume one-time triggers.

## Package delivery

The shared authority handles the selected encounter ZIP with the
`DATA, ENCOUNTER` hint. `encounter_started` is emitted only after
provisioning succeeds, before scale enrichment and the native dispatch.
If provisioning fails, the encounter context is cleared and the caller
receives a cancelled/missing result. This applies to ordinary encounters
and [Endless Runner](../../../ezlibs-custom/endless-runner/README.md).
See [Encounter pipeline](../encounter_pipeline/index.md) for effects and
diagnostics.

## External battle rewards

Other game modes may opt into normal native battle rewards by registering one player before a native battle is dispatched using `register_external_battle(player_id, {rewards=...}, options)`. It returns a token; use `clear_external_battle(player_id, token)` if dispatch fails or the battle is abandoned. The native result handler consumes the registration before awarding, and disconnect clears it.

Optional server-only fields for activity-owned battles:

- `activity_session = {activity=..., lobby_id=...}`: require that exact active player reservation at result time.
- `clear_on_exit = true`: discard an unconsumed registration on native battle exit or area transfer.
- `require_native_victory = true`: require an explicit native victory reason, rejecting cancelled/fled/escaped results.
- `disable_health_rewards = true`: keep HP under the activity's ownership. External battles cannot grant persistent HP.

The tournament system registers opted-in human fighters only when a native victory would also clinch the tournament match and clears their tokens if dispatch fails or times out. See the [Tournament battle rewards guide](../../../net-game-tourney/BATTLE_REWARDS.md). Ordinary encounters and unregistered liberation/runner battles are unaffected.

## Source-declared functions

| Line | Signature |
|---:|---|
| 33 | `load_encounters_for_areas()` |
| 98 | `ezencounters.get_encounter_by_name(encounter_name, area_id)` |
| 118 | `ezencounters.register_external_battle(player_id, encounter_data, options)` |
| 133 | `ezencounters.clear_external_battle(player_id, token)` |
| 144 | `ezencounters.resolve_encounter(encounter_reference, area_id)` |
| 157 | `should_record_step(player_id)` |
| 180 | `ezencounters.increment_steps_since_encounter(player_id)` |
| 199 | `ezencounters.handle_player_move(player_id, x, y, z)` |
| 221 | `ezencounters.pick_encounter_from_table(encounter_table)` |
| 245 | `ezencounters.try_random_encounter(player_id,encounter_table)` |
| 262 | `ezencounters.begin_encounter_by_name(player_id,encounter_name,trigger_object,runtime_data)` |
| 281 | `ezencounters.begin_encounter(player_id,encounter_info,trigger_object,runtime_data,activity_session)` |
| 345 | `ezencounters.clear_tiles_since_encounter(player_id)` |
| 349 | `ezencounters.clear_last_position(player_id)` |
| 411 | `append_callback(callback, info)` |
| 465 | `ezencounters.handle_player_transfer(player_id)` |
| 473 | `ezencounters.handle_player_disconnect(player_id)` |
| 479 | `on_radius_encounter_triggered(event)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/activityAPI/lobby`, `scripts/logger/logger`, `scripts/ezlibs-scripts/ezwarps/main`, `scripts/ezlibs-scripts/ezmemory`, `scripts/ezlibs-scripts/helpers`, `scripts/ezlibs-scripts/eztriggers/eztriggers`, `scripts/ezlibs-scripts/object_registry`, `scripts/ezlibs-scripts/ezbus`, `scripts/ezlibs-scripts/ezconfig`, `scripts/ezlibs-scripts/ezencounters/rewards`, `scripts/ezlibs-scripts/ezencounters/scale_registry`

Net event subscriptions: `battle_results`, `battle_exit`

Net API references: `get_player_area`, `get_tile`, `get_tileset_for_tile`, `is_player_battling`, `list_areas`, `on`, `provide_asset`

> Static source scan: 518 lines, SHA-256 prefix `e415fbe24bc4f551`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
