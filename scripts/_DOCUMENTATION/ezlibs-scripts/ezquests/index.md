# 📄 `scripts/ezlibs-scripts/ezquests.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../ezlibs-scripts/ezquests.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 9 | `ezquests.add_quest(quest)` |
| 28 | `ezquests.set_player_quest_flag(player_id,quest_name,flag_name,flag_state)` |
| 42 | `ezquests.get_player_quest_flag(player_id,quest_name,flag_name,flag_state)` |
| 54 | `ezquests.clear_player_quest_flags(player_id,quest_name)` |
| 65 | `ezquests.get_quest(quest_name)` |
| 74 | `ezquests.get_player_quest_state(player_id, quest_name)` |
| 83 | `ezquests.quest_event(player_id,quest_name,event_value)` |
| 98 | `handle_event_async(self,player_id,event_value)` |
| 110 | `determine_state(self,player_id)` |
| 124 | `register_hunter(name, completed)` |
| 127 | `determine_state(self, player_id)` |
| 132 | `handle_event_async(self, player_id, event_value)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/logger/logger`, `scripts/ezlibs-scripts/ezmemory`, `scripts/ezlibs-scripts/helpers`

No literal Net event subscriptions detected.

No direct Net API references detected.

> Static source scan: 149 lines, SHA-256 prefix `19af86815083c648`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
