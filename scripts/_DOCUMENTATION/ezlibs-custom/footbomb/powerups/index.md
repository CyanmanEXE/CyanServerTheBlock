# 📄 `scripts/ezlibs-custom/footbomb/powerups.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../ezlibs-custom/footbomb/powerups.lua)

The round-rules module has no Net, PlayerControl, MenuAPI, lobby or map
dependencies. It reads default values from FootBomb constants. For all
abilities and scoring rules see [FootBomb](../README.md#-round-power-ups).

| API | Result |
|---|---|
| `catalog` | Ordered Kicker and Defender ability pools. Each record contains id, name, hint. |
| `normalize_rules(rules)` | Fresh table with powerups_enabled, small_bomb_points and big_bomb_points. Points are bounded to 1–99. |
| `standard(role)` | Standard ability ID for the specified role. |
| `get(role, id)` | Ability metadata, or nil. |
| `offer(role, rng)` | Three distinct records sampled without replacement. Optional RNG receives inclusive lower/upper bounds. |
| `choose_npc(role, rng)` | Independently generates three unique offers and randomly chooses one; returns its ID and the offers. |
| `is_offered(offers, id)` | True if the ID is in the three offered records. |
| `is_big(rules, kicker_power)` | True when an enabled Big Bomb was selected. |
| `resolve(rules, kicker_power, defender_power, kick, guard)` | Deterministic outcome, detailed below. |
| `menu_rows(offers, rules)` | Three MenuAPI row descriptors including the configured point values. |
| `collect_choices(pending, selected, current)` | Promise resolving true after all valid offered choices complete, or false on closure, subscription failure, an invalid choice or stale match. |

The outcome includes winner (Kicker/Defender), points, big_bomb,
kicker_power, defender_power, chosen_kick, chosen_guard, kick_direction and
defender_direction. The chosen directions remain the original input;
the effective directions drive the animation, including catch alignment
and Trick Shot redirection. Unknown ability IDs resolve as standard.
Disabled power-ups override both choices with standard abilities.

The promise barrier accepts already-opened selection promises in records
`{role, offers, promise, on_choice}`. The optional on_choice callback runs after a valid choice is recorded. The promise subscription uses the native ONB closure syntax `promise.and_then(listener)`, not a colon method. A forced menu close fulfills with nil. Each valid response is written to the private
selected table. The controller commits that table to match state only
after the barrier succeeds. A failed barrier must trigger match teardown.
No additional global Net listeners are registered.
