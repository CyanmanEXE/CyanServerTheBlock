# 📄 `scripts/ezlibs-custom/nebulous-liberations/liberations/guard_interception.lua`

[🏠 Documentation home](../../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../../ezlibs-custom/nebulous-liberations/liberations/guard_interception.lua)

## Attack preparation and impact

Call `prepare_attack(instance, attacker, target_sessions, impact_delay)` before launching the attack visual. Boss and special-encounter attacks use the existing two-tile Chebyshev Guard range on the same floor. A conscious, active Guard user protects themselves first; otherwise the nearest eligible, unused teammate intercepts. The barrier is created before interception movement is queued; the same approach, hold, recoil and return keyframes animate its bot. At impact, `apply_damage(records, amount, attacker)` uses the impact position and applies damage to each recipient once. `finish_attack(instance, records)` emits the existing impact event. Ordinary attacks and traps do not gain new Guard immunity.

## Source-declared functions

| Line | Signature |
|---:|---|
| 24 | `is_guard_session(session)` |
| 32 | `GuardInterception.is_eligible_attacker(attacker)` |
| 39 | `GuardInterception.find_guard(instance,target_session,used_guards)` |
| 61 | `face_attacker(guard_player, guard_position, attacker)` |
| 77 | `animate_interception(instance, guard_session, protected_session, attacker, impact_delay, barrier)` |
| 164 | `build_attack_records(event)` |
| 214 | `get_instance_bus(instance)` |
| 226 | `GuardInterception.prepare_attack(instance, attacker, target_sessions, impact_delay)` |
| 238 | `GuardInterception.apply_damage(records, amount, attacker)` |
| 263 | `GuardInterception.finish_attack(instance, records)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/ezlibs-custom/nebulous-liberations/liberations/guard_effect`, `scripts/ezlibs-scripts/ezbus`, `scripts/libs/direction`, `scripts/logger/logger`

No literal Net event subscriptions detected.

Net API references: `animate_player`, `animate_player_properties`

> Static source scan: 270 lines, SHA-256 prefix `9906d3806eef0798`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
