# 📄 `scripts/ezlibs-scripts/eznpcs/eznpcs.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../ezlibs-scripts/eznpcs/eznpcs.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 56 | `valid_ref(value)` |
| 59 | `nonblank(value)` |
| 62 | `exclusive_key(area_id, object_id)` |
| 65 | `is_dialogue(object)` |
| 68 | `is_npc_object(object)` |
| 73 | `legacy_dialogue(object)` |
| 112 | `set_npc_animation(npc, animation, loop, source)` |
| 129 | `printd(...)` |
| 136 | `validate_npc_object(area_id, object)` |
| 152 | `get_all_players()` |
| 165 | `exclude_except_for(owner_id, bot_id)` |
| 176 | `include_for_all(bot_id)` |
| 186 | `emit_bot_created(bot_id, area_id, extra)` |
| 195 | `emit_bot_removed(bot_id)` |
| 200 | `emit_bot_moved(bot_id, area_id, x, y, z)` |
| 212 | `eznpcs.get_dialogue_mugshot(npc,player_id,dialogue)` |
| 236 | `do_dialogue(npc, player_id, dialogue, relay_object)` |
| 280 | `create_bot_from_object(area_id, object, player_id, options)` |
| 398 | `create_npc(area_id,asset_name,x,y,z,direction,bot_name,animation_name,mug_animation_name,npc_turns_to_talk)` |
| 467 | `add_behaviour(npc,behaviour)` |
| 476 | `clear_player_conversation(player_id)` |
| 494 | `chat_behaviour()` |
| 497 | `action(npc, player_id, relay_object)` |
| 534 | `waypoint_follow_behaviour(first_waypoint_id, options)` |
| 538 | `initialize(npc)` |
| 558 | `action(npc,delta_time)` |
| 565 | `do_actor_interaction(player_id,actor_id,relay_object)` |
| 573 | `is_anyone_talking_to_npc(npc_id)` |
| 597 | `start_scripted_waypoint_move(npc, waypoint, move_anim, move_loop, move_duration)` |
| 690 | `move_npc(npc,delta_time)` |
| 758 | `on_npc_reached_waypoint(npc,waypoint)` |
| 880 | `count_and_prune_live_bots(spawner)` |
| 900 | `warp_out_spawner_npc(spawner, npc)` |
| 942 | `make_spawner_path_complete_cb(spawner)` |
| 965 | `spawn_from_spawner(spawner)` |
| 1014 | `register_npc_spawner(area_id, object)` |
| 1154 | `update_spawner_triggers(delta_time)` |
| 1235 | `update_quest_exclusive_for_player(player_id)` |
| 1260 | `register_npc_object(area_id, object)` |
| 1304 | `eznpcs.get_bot_for_placeholder(area_id, object_id)` |
| 1310 | `eznpcs.load_npcs()` |
| 1321 | `eznpcs.add_npcs_to_area(area_id)` |
| 1330 | `eznpcs.add_event(event_object)` |
| 1342 | `eznpcs.create_npc_from_object(area_id,object_id)` |
| 1347 | `eznpcs.handle_actor_interaction(player_id,actor_id,button)` |
| 1352 | `eznpcs.on_tick(delta_time)` |
| 1365 | `eznpcs.create_npc(area_id,asset_name,x,y,z,direction,bot_name,animation_name,mug_animation_name,dont_face_player)` |
| 1374 | `eznpcs.handle_player_transfer(player_id)` |
| 1378 | `eznpcs.handle_player_join(player_id)` |
| 1413 | `eznpcs.handle_player_disconnect(player_id)` |
| 1442 | `eznpcs.handle_object_interaction(player_id, object_id, button)` |
| 1470 | `eznpcs.remove_exclusive_npc(player_id, placeholder_id, area_id)` |
| 1486 | `eznpcs.prepare_battle_exit_wait(player_id)` |
| 1491 | `eznpcs.cancel_battle_exit_wait(player_id)` |
| 1498 | `eznpcs.handle_battle_exit(player_id, battle_results, exit_event)` |
| 1512 | `eznpcs.wait_for_battle_exit(player_id)` |
| 1527 | `eznpcs.handle_battle_results(player_id, stats)` |
| 1533 | `eznpcs.remove_quest_exclusive_npc(player_id, placeholder_id, area_id)` |
| 1550 | `eznpcs.get_bot_id_for_placeholder(area_id, placeholder_id)` |
| 1574 | `_resolve_bot_id(bot_or_npc)` |
| 1585 | `_apply_bot_animation(bot_id, state, loop)` |
| 1592 | `_apply_bot_direction(bot_id, direction)` |
| 1601 | `_bump_hold_generation(bot_id)` |
| 1615 | `_claim_pose(bot_id)` |
| 1627 | `_release_pose(bot_id)` |
| 1637 | `eznpcs.get_bot_record(bot_id)` |
| 1644 | `eznpcs.resolve_bot(area_id, object_id, player_id)` |
| 1666 | `eznpcs.cancel_bot_hold(bot_or_npc)` |
| 1676 | `_apply_pose_with_reassert(bot_id, animation, loop, reassert_interval)` |
| 1717 | `eznpcs.move_bot_to_spot(bot_or_npc, target, options)` |
| 1812 | `eznpcs.set_bot_pose(bot_or_npc, options)` |
| 1942 | `eznpcs.attach_waypoint_follow(npc, first_waypoint_id, options)` |
| 1956 | `eznpcs.attach_chat(npc, first_dialogue)` |
| 1968 | `eznpcs.remove_npc(npc_or_bot_id)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/player-interface/main`, `scripts/logger/logger`, `scripts/ezlibs-scripts/direction`, `scripts/ezlibs-scripts/helpers`, `scripts/ezlibs-scripts/ezmemory`, `scripts/ezlibs-scripts/ezcache`, `scripts/ezlibs-scripts/object_registry`, `math`, `scripts/ezlibs-scripts/ezbus`, `scripts/ezlibs-scripts/ezquests`, `scripts/ezlibs-scripts/utils/eztiledutils`, `scripts/ezlibs-scripts/eznpcs/dialogue_types`, `scripts/ezlibs-scripts/ezcutscenes/ezcutscenes`

No literal Net event subscriptions detected.

Net API references: `animate_bot`, `animate_bot_properties`, `create_bot`, `exclude_actor_for_player`, `get_bot_area`, `get_bot_position`, `get_player_area`, `get_player_mugshot`, `get_player_position`, `include_actor_for_player`, `list_areas`, `list_objects`, `list_players`, `move_bot`, `remove_bot`, `set_bot_direction`

> Static source scan: 1978 lines, SHA-256 prefix `642191abec48713e`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
