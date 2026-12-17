# 📄 `scripts/ezlibs-custom/nebulous-liberations/liberations/guard_interception.lua`

[🏠 Documentation home](../../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../../ezlibs-custom/nebulous-liberations/liberations/guard_interception.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 21 | `get_position(player)` |
| 31 | `is_guard_session(session)` |
| 39 | `is_eligible_attacker(attacker)` |
| 44 | `face_attacker(guard_player, guard_position, attacker)` |
| 60 | `animate_interception(instance, guard_session, protected_session, attacker, impact_delay)` |
| 144 | `build_attack_records(event)` |
| 198 | `get_instance_bus(instance)` |
| 210 | `GuardInterception.prepare_attack(instance, attacker, target_sessions, impact_delay)` |
| 222 | `GuardInterception.apply_damage(records, amount, attacker)` |
| 242 | `GuardInterception.finish_attack(instance, records)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/ezlibs-scripts/ezbus`, `scripts/libs/direction`, `scripts/logger/logger`

No literal Net event subscriptions detected.

Net API references: `animate_player`, `animate_player_properties`, `get_player_position`

> Static source scan: 249 lines, SHA-256 prefix `5ace265eee6502d7`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
