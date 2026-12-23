# 📄 `scripts/net-game-tourney/tournament-constants.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../net-game-tourney/tournament-constants.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 125 | `constants.bracket_default(style)` |
| 132 | `constants.reveal_enabled(config)` |
| 136 | `constants.bracket_color(config)` |
| 144 | `constants.is_banner(key)` |
| 148 | `constants.grid_for(config)` |

## 🔗 Dependencies and runtime integration

No literal `require` imports detected.

No literal Net event subscriptions detected.

No direct Net API references detected.

> Static source scan: 154 lines, SHA-256 prefix `25de9684fb4cbb42`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.

## Board appearance registry

Backgrounds and grids are stored in `/server/assets/tourney/bgs/`, and the NPC catalog uses `/server/assets/tourney/npc-navis/`. The constants table enumerates selectable backgrounds, grids, original title banners, grayscale custom banner pieces, frame variants and canonical bracket/fill/outline/concealment atlas definitions. See [asset paths](../readme.md#10-constants-and-asset-paths--tournament-constantslua).

The path registry contains one bracket and three sets of independent fill, outline and mask sheets. `bracket_color(config)` resolves the single authoritative RGB for the bracket, mask and outline; `reveal_enabled(config)` checks whether the temporary mask is enabled. `progress_reveal_seconds` describes the time until each mask is completely transparent.
