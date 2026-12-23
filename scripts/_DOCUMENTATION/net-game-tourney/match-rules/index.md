# 📄 `scripts/net-game-tourney/match-rules.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../net-game-tourney/match-rules.lua)

## API

- `odd_best_of(value)` — clamp to at least one and round even integers down to odd.
- `normalize(config)` — resolve single, best_of, first_to and maximum battle count.
- `max_battles(match)` — odd maximum including a possible deciding fight.
- `initial_battles(match)` — max(1, best_of−1), used for fixed-count best-of.
- `winning_side(match)` — returns 1 or 2 only when format criteria are satisfied; first-to may finish early, best-of waits for the full initial batch.
- `can_clinch(match, side)` — predicts whether a win in the upcoming fight would decide the match for that side without mutating the score. Returns false for completed matches.
- `cleanup_age(config)` — default tournament lifetime budget: max(1800, 3×max battles×per-battle timeout+600), in seconds.

The module is shared by state, flow and settings; it performs no Net or UI calls.

## Source-declared functions

| Line | Signature |
|---:|---|
| 4 | `M.odd_best_of(value)` |
| 14 | `M.normalize(config)` |
| 29 | `M.max_battles(match)` |
| 33 | `M.initial_battles(match)` |
| 38 | `M.winning_side(match)` |
| 51 | `M.can_clinch(match, side)` |
| 65 | `M.cleanup_age(config)` |

## 🔗 Dependencies and runtime integration

Literal imports: None

Net event subscriptions: None

Net API references: None

> Static source scan: 71 lines, SHA-256 prefix `77246d5f1a515ee6`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
