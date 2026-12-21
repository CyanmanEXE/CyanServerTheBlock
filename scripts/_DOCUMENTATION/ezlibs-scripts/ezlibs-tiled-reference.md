# Tiled Reference

Auto-generated from `generate-ezlibs-tiled.lua`. Do not edit by hand.

## Enums

### BossRequirementType

- `All`
- `Any`

### BossSpawnMode

- `Immediate`
- `On Dark Hole Cleared`
- `Manual`
- `After Boss Defeated`

### ButtonBehavior

- `Pressure Plate`
- `One-Time`
- `Toggle`
- `Custom`
- `Timed`

### ButtonChainType

- `Any`
- `Exclusive`

### ButtonComboMode

- `Inclusive`
- `Exclusive`

### ButtonEffectAction

- `activate`
- `deactivate`
- `toggle`
- `reset`

### ButtonEffectEvent

- `activated`
- `deactivated`

### ButtonGroupEvent

- `completed`
- `incomplete`

### ButtonGroupMode

- `all_active`
- `any_active`
- `combination`

### CompressionMode

- `Compress`
- `Normalize`
- `Enlarge`

### CurrencyType

- `money`
- `fragments`
- `tokens`

### CutsceneStepType

- `Wait`
- `Move Actor`
- `Set Pose`
- `Show Message`
- `Ask Quiz`
- `Prompt Player`
- `Play Sound`
- `Fade Camera`
- `Move Camera`
- `Emit Event`

### DialogueType

- `first`
- `question`
- `quiz`
- `random`
- `itemcheck`
- `before`
- `after`
- `shop`
- `password`
- `quest_switch`
- `quest_event`
- `item`
- `email`
- `questcheck`
- `battle_npc`
- `encounter_chain`

### Direction

- `Up`
- `Down`
- `Left`
- `Right`
- `Up Left`
- `Up Right`
- `Down Left`
- `Down Right`

### ItemType

- `item`
- `keyitem`
- `money`
- `fragments`
- `tokens`

### KeyType

- `money`
- `fragments`
- `tokens`
- `item`
- `bossgate`
- `navi_name`
- `navi_element`
- `navi_list`

### LiberationAIType

- `Auto`
- `simple_charge`
- `ranged`
- `shockwave_line`
- `patterned_attack`
- `roll_heart_whip`
- `shademan_ambush`
- `bladia_strike`

### LiberationAttackShape

- `Auto`
- `line`
- `arc`
- `cone`
- `cross`
- `diamond`

### LiberationBattleScaleScope

- `Auto`
- `Matching`
- `All`

### LiberationEncounterCategory

- `Auto`
- `encounters`
- `special_encounters`
- `bosses`

### LiberationEncounterMode

- `Auto`
- `Fixed`
- `Pool`
- `Category`

### LiberationEnemyCategory

- `All`
- `Dark Hole`
- `Buffed Virus`
- `Boss`

### LiberationMovementMode

- `Auto`
- `stationary`
- `approach`
- `reposition`

### LiberationMovementStyle

- `Auto`
- `Warp`

### MysteryType

- `keyitem`
- `item`
- `money`
- `random`
- `quiz`
- `fragments`
- `tokens`
- `encounter`

### NPCSpawnMode

- `Once`
- `Interval`

### NaviElement

- `None`
- `Fire`
- `Aqua`
- `Elec`
- `Wood`
- `Sword`
- `Break`
- `Cursor`
- `Wind`
- `Summon`
- `Plus`

### QuizFailAction

- `retry`
- `hide_once`
- `hide_temp`
- `explode`

### SizeModeScope

- `Player`
- `Area Wide`

### TriggerShape

- `rect`
- `ellipse`

### WaypointType

- `first`
- `random`
- `before`
- `after`

## Classes

### Checkpoint
**Category:** gameplay
Lockable Security Cube that gates progression.

| Property | Type | Required | Default | Category | Description |
|---|---|---|---|---|---|
| `Unlocking Animation Time` | number |  | 0 | appearance | Seconds to play the unlock animation; 0 skips it. |
| `Unlocking Asset Name` | string |  | `bn5cubegreen` | appearance | Asset played during the unlock animation. |
| `Unlocking Sound Path` | string |  | `/server/assets/ezlibs-assets/sfx/panel_change.ogg` | appearance | Sound asset to play when the checkpoint unlocks. |
| `Consume` | bool |  | false | gameplay | Whether to consume the key on unlock. |
| `Description` | string |  | `It's a Security Cube` | gameplay | Shown to the player before the unlock check. |
| `Key Item Name` | string |  | `""` | gameplay | Item name required when Key Type == 'item'. |
| `Key Type` | string (KeyType) |  | `money` | gameplay | How to unlock when Password is empty. Ignored when Password is set. |
| `Navi 1` | string |  | `""` | gameplay | First entry in the approved-Navi list (any match unlocks). |
| `Navi 10` | string |  | `""` | gameplay |  |
| `Navi 2` | string |  | `""` | gameplay |  |
| `Navi 3` | string |  | `""` | gameplay |  |
| `Navi 4` | string |  | `""` | gameplay |  |
| `Navi 5` | string |  | `""` | gameplay |  |
| `Navi 6` | string |  | `""` | gameplay |  |
| `Navi 7` | string |  | `""` | gameplay |  |
| `Navi 8` | string |  | `""` | gameplay |  |
| `Navi 9` | string |  | `""` | gameplay |  |
| `Navi Element` | string (NaviElement) |  | `""` | gameplay | Navi element required to unlock (case-insensitive). |
| `Navi Name` | string |  | `""` | gameplay | Exact Navi name required to unlock (case-insensitive). |
| `Once` | bool |  | false | gameplay | If true, stays hidden permanently; else hidden till disconnect. |
| `Password` | string |  | `""` | gameplay | If set, requires typing this password to unlock. Overrides Key Type. |
| `Required Keys` | number |  | 1 | gameplay | Amount required for money / fragments / tokens / item. |
| `Skip Prompt` | bool |  | false | gameplay | If true, attempts the unlock without asking the player. |
| `Unlock Failed Message` | string |  | `You were unable to unlock the Security Cube` | gameplay | Shown when the unlock check fails. |
| `Unlocked Message` | string |  | `The Security Cube was unlocked!` | gameplay | Shown on successful unlock. |

**Template properties:** `Navi N` — add additional numbered instances manually in Tiled.

**Conditional properties**

- `Key Item Name`: Only used when Key Type == 'item'. Only meaningful when `Key Type` == `item`.
- `Navi 1`: Only used when Key Type == 'navi_list'. Only meaningful when `Key Type` == `navi_list`.
- `Navi Element`: Only used when Key Type == 'navi_element'. Only meaningful when `Key Type` == `navi_element`.
- `Navi Name`: Only used when Key Type == 'navi_name'. Only meaningful when `Key Type` == `navi_name`.

### Mystery Data
**Category:** gameplay
Pickup or event; behaviour branches on `Type`.

| Property | Type | Required | Default | Category | Description |
|---|---|---|---|---|---|
| `Quiz List` | object |  | `""` | dialogue | Root Quiz List object. |
| `Amount` | number |  | 1 | gameplay |  |
| `Cost Amount` | number |  | 1 | gameplay |  |
| `Cost Failure Message` | string |  | `""` | gameplay |  |
| `Cost Type` | string (CurrencyType) |  | `""` | gameplay | If non-empty, the object charges this currency on use. |
| `Description` | string |  | `""` | gameplay |  |
| `Explosion Count` | number |  | 3 | gameplay |  |
| `Failure Message` | string |  | `""` | gameplay |  |
| `Locked` | bool |  | false | gameplay |  |
| `Name` | string |  | `""` | gameplay |  |
| `Next 1` | object |  | `""` | gameplay |  |
| `Next 10` | object |  | `""` | gameplay |  |
| `Next 2` | object |  | `""` | gameplay |  |
| `Next 3` | object |  | `""` | gameplay |  |
| `Next 4` | object |  | `""` | gameplay |  |
| `Next 5` | object |  | `""` | gameplay |  |
| `Next 6` | object |  | `""` | gameplay |  |
| `Next 7` | object |  | `""` | gameplay |  |
| `Next 8` | object |  | `""` | gameplay |  |
| `Next 9` | object |  | `""` | gameplay |  |
| `On Fail` | string (QuizFailAction) |  | `retry` | gameplay |  |
| `Once` | bool |  | false | gameplay |  |
| `Password Locked` | string |  | `""` | gameplay |  |
| `Reward Amount` | number |  | 1 | gameplay |  |
| `Reward Description` | string |  | `""` | gameplay |  |
| `Reward Name` | string |  | `""` | gameplay |  |
| `Reward Type` | string (ItemType) |  | `item` | gameplay |  |
| `Type` | string (MysteryType) |  | `item` | gameplay | Selects the event flow. |

**Conditional properties**

- `Quiz List`: Only used when Type == 'quiz'. Only meaningful when `Type` == `quiz`.
- `Cost Amount`: Only used when Cost Type is set. Only meaningful when `Cost Type` is set.
- `Cost Failure Message`: Only used when Cost Type is set. Only meaningful when `Cost Type` is set.
- `Reward Amount`: Only used when Type == 'quiz'. Only meaningful when `Type` == `quiz`.
- `Reward Description`: Only used when Type == 'quiz'. Only meaningful when `Type` == `quiz`.
- `Reward Name`: Only used when Type == 'quiz'. Only meaningful when `Type` == `quiz`.
- `Reward Type`: Only used when Type == 'quiz'. Only meaningful when `Type` == `quiz`.

### Quiz List
**Category:** dialogue
Ordered chain of Quiz Question objects.

| Property | Type | Required | Default | Category | Description |
|---|---|---|---|---|---|
| `Next 1` | object |  | `""` | dialogue |  |
| `Next 10` | object |  | `""` | dialogue |  |
| `Next 2` | object |  | `""` | dialogue |  |
| `Next 3` | object |  | `""` | dialogue |  |
| `Next 4` | object |  | `""` | dialogue |  |
| `Next 5` | object |  | `""` | dialogue |  |
| `Next 6` | object |  | `""` | dialogue |  |
| `Next 7` | object |  | `""` | dialogue |  |
| `Next 8` | object |  | `""` | dialogue |  |
| `Next 9` | object |  | `""` | dialogue |  |

**Template properties:** `Next N` — add additional numbered instances manually in Tiled.

### Quiz Question
**Category:** dialogue
Single quiz entry.

| Property | Type | Required | Default | Category | Description |
|---|---|---|---|---|---|
| `Correct Answer` | number |  | 1 | dialogue |  |
| `Option 1` | string |  | `""` | dialogue |  |
| `Option 2` | string |  | `""` | dialogue |  |
| `Option 3` | string |  | `""` | dialogue |  |
| `Question` | string |  | `""` | dialogue |  |

### Location Trigger

| Property | Type | Required | Default | Category | Description |
|---|---|---|---|---|---|
| `Event Name` | string |  | `""` |  |  |
| `Name` | string |  | `""` |  |  |

### Server Warp

| Property | Type | Required | Default | Category | Description |
|---|---|---|---|---|---|
| `Address` | string |  | `""` |  |  |
| `Arrival Animation` | string |  | `""` |  |  |
| `Data` | string |  | `""` |  |  |
| `Direction` | string (Direction) |  | `Down` |  |  |
| `Dont Teleport` | bool |  | false |  |  |
| `Incoming Data` | string |  | `""` |  |  |
| `Port` | number |  | 0 |  |  |
| `Warp In` | bool |  | false |  |  |
| `Warp Out` | bool |  | false |  |  |

### Custom Warp

| Property | Type | Required | Default | Category | Description |
|---|---|---|---|---|---|
| `Arrival Animation` | string |  | `""` |  |  |
| `Direction` | string (Direction) |  | `Down` |  |  |
| `Dont Teleport` | bool |  | false |  |  |
| `Incoming Data` | string |  | `""` |  |  |
| `Leave Animation` | string |  | `""` |  |  |
| `Target Area` | string |  | `""` |  |  |
| `Target Object` | string |  | `""` |  |  |
| `Warp In` | bool |  | false |  |  |

### Interact Warp

| Property | Type | Required | Default | Category | Description |
|---|---|---|---|---|---|
| `Arrival Animation` | string |  | `""` |  |  |
| `Direction` | string (Direction) |  | `Down` |  |  |
| `Dont Teleport` | bool |  | false |  |  |
| `Incoming Data` | string |  | `""` |  |  |
| `Leave Animation` | string |  | `""` |  |  |
| `Target Area` | string |  | `""` |  |  |
| `Target Object` | string |  | `""` |  |  |
| `Warp In` | bool |  | false |  |  |

### Radius Warp

| Property | Type | Required | Default | Category | Description |
|---|---|---|---|---|---|
| `Activation Radius` | number |  | 1 |  |  |
| `Arrival Animation` | string |  | `""` |  |  |
| `Direction` | string (Direction) |  | `Down` |  |  |
| `Dont Teleport` | bool |  | false |  |  |
| `Incoming Data` | string |  | `""` |  |  |
| `Leave Animation` | string |  | `""` |  |  |
| `Target Area` | string |  | `""` |  |  |
| `Target Object` | string |  | `""` |  |  |
| `Warp In` | bool |  | false |  |  |

### NPC
**Category:** gameplay
Placed non-player character. Set `Template Only` to use an NPC purely as a reference target for NPC Spawners without spawning it as a standalone NPC.

| Property | Type | Required | Default | Category | Description |
|---|---|---|---|---|---|
| `Animation Name` | string |  | `""` | appearance | Idle animation; uses asset default if empty. |
| `Asset Name` | string | yes | `""` | appearance | Sprite asset name (no extension). |
| `Direction` | string (Direction) | yes | `Down` | appearance | Initial facing (Tiled default populates it). |
| `Dont Face Player` | bool |  | false | appearance | If true, the NPC does not turn to face the player. |
| `Mug Animation Name` | string |  | `""` | appearance | Portrait animation used while talking. |
| `First Dialogue` | object |  | `""` | dialogue | Reference to the root Dialogue object. |
| `Cutscene` | string |  | `""` | gameplay | Optional cutscene name. Plays before First Dialogue on the first interaction; subsequent interactions go straight to dialogue. |
| `Date` | string |  | `""` | gameplay |  |
| `Next Waypoint 1` | object |  | `""` | gameplay | First waypoint in the NPC's path. |
| `Party Area` | bool |  | false | gameplay | Enable whole-map recruitment for this NPC unless a region is linked. |
| `Party Area Trigger` | object |  | 0 | gameplay | Link a same-layer Party Area Trigger rectangle; standard Liberation Mission Prog region is 3x3 tiles. |
| `Wait Time` | number |  | 0 | gameplay |  |
| `Waypoint Type` | string (WaypointType) |  | `first` | gameplay |  |
| `Player Exclusive` | bool |  | false | advanced | Only spawned for the owning player. |
| `Quest Exclusive` | string |  | `""` | advanced | Quest name; when set, the NPC is created per-player for that quest. |
| `Quest NPC` | bool |  | false | advanced | NPC is tied to quest state (see Quest Exclusive / Quest State). |
| `Quest State` | string |  | `active` | advanced | Required quest state for the NPC to appear. |
| `Template Only` | bool |  | false | advanced | If true, this NPC is used only as a reference target for NPC Spawners and does not spawn as a regular NPC on its own. Properties (Asset Name, Direction, Next Waypoint 1, First Dialogue, Cutscene, etc.) are still read by the spawner when it creates a bot from this template. |

**Conditional properties**

- `Cutscene`: Only used if a Cutscene with this Name exists in the area.
- `Quest State`: Only used when Quest Exclusive is set. Only meaningful when `Quest Exclusive` is set.

### Liberation Ability Prog
**Category:** gameplay
Gold Prog offering a selectable Liberation ability inventory. Uses MenuAPI gold shop, optionally displays Cost N, and marks currently owned ability Owned.

| Property | Type | Required | Default | Category | Description |
|---|---|---|---|---|---|
| `Asset Name` | string | yes | `prog-gold` | appearance | Gold Prog OW asset name; use prog-gold. |
| `Direction` | string (Direction) | yes | `Down` | appearance | Facing direction in the overworld. |
| `Welcome Text` | string |  | `""` | dialogue | Optional Gold Prog greeting in a gold-tinted BNTextbox, dismissed before the gold shop opens. |
| `Ability 1` | string | yes | `""` | gameplay | Canonical Liberation ability ID (for example HeroSwrd). Add Ability 2 through Ability 13 for all 13 choices. |
| `Ability 10` | string |  | `""` | gameplay |  |
| `Ability 11` | string |  | `""` | gameplay |  |
| `Ability 12` | string |  | `""` | gameplay |  |
| `Ability 13` | string |  | `""` | gameplay | Final optional slot for a canonical Liberation ability ID. The Gold Prog catalog currently contains 13 abilities. |
| `Ability 2` | string |  | `""` | gameplay |  |
| `Ability 3` | string |  | `""` | gameplay |  |
| `Ability 4` | string |  | `""` | gameplay |  |
| `Ability 5` | string |  | `""` | gameplay |  |
| `Ability 6` | string |  | `""` | gameplay |  |
| `Ability 7` | string |  | `""` | gameplay |  |
| `Ability 8` | string |  | `""` | gameplay |  |
| `Ability 9` | string |  | `""` | gameplay |  |
| `Animation Name` | string |  | `""` | gameplay |  |
| `Cost 1` | int |  | 0 | gameplay | Optional nonnegative Zenny price for Ability 1. Zero shows Free when costs enabled. |
| `Cost 10` | int |  | 0 | gameplay |  |
| `Cost 11` | int |  | 0 | gameplay |  |
| `Cost 12` | int |  | 0 | gameplay |  |
| `Cost 13` | int |  | 0 | gameplay | Optional nonnegative Zenny price for Ability 13. Zero shows Free when costs are enabled. |
| `Cost 2` | int |  | 0 | gameplay |  |
| `Cost 3` | int |  | 0 | gameplay |  |
| `Cost 4` | int |  | 0 | gameplay |  |
| `Cost 5` | int |  | 0 | gameplay |  |
| `Cost 6` | int |  | 0 | gameplay |  |
| `Cost 7` | int |  | 0 | gameplay |  |
| `Cost 8` | int |  | 0 | gameplay |  |
| `Cost 9` | int |  | 0 | gameplay |  |
| `Dont Face Player` | bool |  | false | gameplay |  |
| `Enable Costs` | bool |  | false | gameplay | If false (default), the cost column is blank except Owned. If true, Cost N is displayed and charged. |
| `Mug Animation Name` | string |  | `""` | gameplay |  |
| `Requires Unlock 1` | bool |  | false | gameplay | If true, this slot is locked until a quest awards its ability with AbilityShop.unlock(player_id, ability_id). Previously unlocked abilities can be re-equipped for free. |
| `Requires Unlock 10` | bool |  | false | gameplay |  |
| `Requires Unlock 11` | bool |  | false | gameplay |  |
| `Requires Unlock 12` | bool |  | false | gameplay |  |
| `Requires Unlock 13` | bool |  | false | gameplay | Optional quest-gated acquisition for Ability 13; requires an external unlock event. |
| `Requires Unlock 2` | bool |  | false | gameplay |  |
| `Requires Unlock 3` | bool |  | false | gameplay |  |
| `Requires Unlock 4` | bool |  | false | gameplay |  |
| `Requires Unlock 5` | bool |  | false | gameplay |  |
| `Requires Unlock 6` | bool |  | false | gameplay |  |
| `Requires Unlock 7` | bool |  | false | gameplay |  |
| `Requires Unlock 8` | bool |  | false | gameplay |  |
| `Requires Unlock 9` | bool |  | false | gameplay |  |
| `Player Exclusive` | bool |  | false | advanced | NPC visible to its owning player. |
| `Quest Exclusive` | string |  | `""` | advanced | Quest name for quest-gated spawning. |
| `Quest NPC` | bool |  | false | advanced | NPC quest visibility flag. |
| `Quest State` | string |  | `active` | advanced | Required quest state. |
| `Template Only` | bool |  | false | advanced | NPC spawner template; do not create this NPC directly. |

**Template properties:** `Ability N`, `Cost N` — add additional numbered instances manually in Tiled.

**Conditional properties**

- `Cost 1`: Used only when Enable Costs is true. Only meaningful when `Enable Costs` == `true`.
- `Cost 13`: Used only when Enable Costs is true. Only meaningful when `Enable Costs` == `true`.

### Pushback NPC
**Category:** gameplay
NPC with a moving collision zone that pushes the player.

| Property | Type | Required | Default | Category | Description |
|---|---|---|---|---|---|
| `Move Animation State` | string |  | `MOVE` | appearance | Bot animation state played during the push. |
| `Animation Name` | string |  | `""` | gameplay |  |
| `Asset Name` | string |  | `male-navi-exe6_teal` | gameplay |  |
| `Collision Enabled` | bool |  | true | gameplay | Enables the push collision zone. |
| `Collision Height` | number |  | 1.5 | gameplay | Collision rectangle height. |
| `Collision Width` | number |  | 1.5 | gameplay | Collision rectangle width. |
| `Direction` | string (Direction) |  | `Down` | gameplay |  |
| `Dont Face Player` | bool |  | false | gameplay |  |
| `First Dialogue` | object |  | `""` | gameplay |  |
| `Mug Animation Name` | string |  | `""` | gameplay |  |
| `Next Waypoint 1` | object |  | `""` | gameplay |  |
| `Player Exclusive` | bool |  | false | gameplay |  |
| `Push Cooldown` | number |  | 0.75 | gameplay | Seconds before the same player can be pushed again. |
| `Push Distance` | number |  | 1.0 | gameplay | Distance the player is pushed beyond the rectangle edge. |
| `Push Duration` | number |  | 0.28 | gameplay | Seconds the push animation lasts. |
| `Quest Exclusive` | string |  | `""` | gameplay |  |
| `Quest NPC` | bool |  | false | gameplay |  |
| `Quest State` | string |  | `active` | gameplay |  |
| `Template Only` | bool |  | false | advanced | If true, this NPC is used only as a reference target for NPC Spawners and does not spawn as a regular NPC on its own. |

**Conditional properties**

- `Template Only`: Only meaningful if the referenced spawner does not also need collision push behaviour on the spawned bot.

### NPC Behavior

| Property | Type | Required | Default | Category | Description |
|---|---|---|---|---|---|
| `Move Animation State` | string |  | `MOVE` | appearance | Animation state played during pushback. |
| `Attached NPC` | object | yes | `""` | gameplay | Object reference to an NPC or NPC template that receives this behavior. |
| `Behavior` | string |  | `Pushback` | gameplay | Registered behavior implementation to attach. Currently supported: Pushback. |
| `Collision Height` | number |  | 1.5 | gameplay | Pushback behavior collision rectangle height in tiles. |
| `Collision Width` | number |  | 1.5 | gameplay | Pushback behavior collision rectangle width in tiles. |
| `Enabled` | bool |  | true | gameplay | Allows this behavior to be disabled without deleting the behavior object. |
| `Push Cooldown` | number |  | 0.75 | gameplay | Seconds before this NPC can push the same player again. |
| `Push Distance` | number |  | 1.0 | gameplay | Distance to push a player beyond the collision rectangle. |
| `Push Duration` | number |  | 0.28 | gameplay | Duration of the push movement in seconds. |

**Conditional properties**

- `Move Animation State`: Used by Pushback behavior.
- `Collision Height`: Used by Pushback behavior.
- `Collision Width`: Used by Pushback behavior.
- `Push Cooldown`: Used by Pushback behavior.
- `Push Distance`: Used by Pushback behavior.
- `Push Duration`: Used by Pushback behavior.

### NPC Spawner
**Category:** gameplay
Spawns NPCs from a template object, lets them follow a waypoint path, and optionally warps them out when the path completes. Supports one-per-entry spawning (Once mode) and continuous spawning at an interval while a player stays inside (Interval mode).

| Property | Type | Required | Default | Category | Description |
|---|---|---|---|---|---|
| `Warp Out Animation` | string |  | `""` | appearance | Optional animation state to play before the NPC is removed (e.g. WARP_OUT). Empty = remove immediately after the delay with no animation. |
| `Warp Out Animation Duration` | number |  | 0.5 | appearance | Seconds the Warp Out Animation plays before the NPC is removed. Should match the animation's total duration. |
| `Max Alive` | number |  | 0 | gameplay | Cap on concurrently live NPCs. 0 = unlimited. While at cap, spawning pauses; when a slot frees (warp-out, external removal), the next spawn fires immediately rather than waiting for another interval. |
| `NPC Template` | object | yes | `""` | gameplay | Reference to an NPC object to spawn. The referenced NPC should have `Template Only` enabled so it doesn't also spawn as a regular NPC on map load. |
| `Once` | bool |  | false | gameplay | If true, spawn at most one NPC per session. If false, Once-mode spawners re-arm when the player leaves and can spawn again on the next entry (immediate-mode spawners are always one-shot regardless of this flag). Ignored in Interval mode. |
| `Spawn Interval` | number |  | 3 | gameplay | Seconds between spawns in Interval mode. The first NPC spawns immediately on entry; subsequent NPCs follow at this interval, subject to Max Alive. If Max Alive pauses spawning, the next spawn fires as soon as a slot opens. |
| `Spawn Mode` | string (NPCSpawnMode) |  | `Once` | gameplay | How the spawner triggers:<br>• Once — spawn one NPC per trigger entry (see Once).<br>• Interval — spawn a new NPC every Spawn Interval seconds while a player stays inside Trigger Radius, up to Max Alive concurrent NPCs. |
| `Trigger Radius` | number |  | 0 | gameplay | If > 0, spawning is gated on a player being within this radius (in tiles) around the spawner. 0 = spawn immediately on area load (Once mode only; Interval falls back to Once with a warning). |
| `Warp Out At End` | bool |  | false | gameplay | If true, each spawned NPC is removed after reaching the final waypoint in its path. If false, spawned NPCs stay at the last waypoint indefinitely (and, in Interval mode, count toward Max Alive). |
| `Warp Out Delay` | number |  | 0 | gameplay | Seconds to wait after the path completes before starting the warp-out animation. |

**Conditional properties**

- `Warp Out Animation`: Only used when Warp Out At End is true. Only meaningful when `Warp Out At End` is set.
- `Warp Out Animation Duration`: Only used when Warp Out At End and Warp Out Animation are both set. Only meaningful when `Warp Out At End` is set.
- `Max Alive`: Only used when Spawn Mode == 'Interval'; Once mode is implicitly limited to one NPC at a time. Only meaningful when `Spawn Mode` == `Interval`.
- `Once`: Only affects Once mode; Interval mode ignores it. Only meaningful when `Spawn Mode` == `Once`.
- `Spawn Interval`: Only used when Spawn Mode == 'Interval'. Only meaningful when `Spawn Mode` == `Interval`.
- `Warp Out Delay`: Only used when Warp Out At End is true. Only meaningful when `Warp Out At End` is set.

### FootBomb Controller
**Category:** gameplay
Interaction actor for the FootBomb minigame.

| Property | Type | Required | Default | Category | Description |
|---|---|---|---|---|---|
| `Animation Name` | string |  | `""` | gameplay |  |
| `Asset Name` | string |  | `male-navi-exe6_teal` | gameplay |  |
| `Direction` | string (Direction) |  | `Down` | gameplay |  |
| `Dont Face Player` | bool |  | false | gameplay |  |
| `Instance Map` | string |  | `footbomb` | gameplay | Map loaded for a match. |
| `Mug Animation Name` | string |  | `""` | gameplay |  |
| `Mugshot` | string |  | `""` | gameplay |  |
| `Points to Win` | number | yes | 10 | gameplay | Match target score. |

### Waypoint
**Category:** gameplay
Navigation node for NPCs. Move Animation handles travel; Wait Animation handles the arrival hold. Set Move Duration > 0 for scripted (jump-style) movement where the animation has intrinsic timing.

| Property | Type | Required | Default | Category | Description |
|---|---|---|---|---|---|
| `Direction` | string (Direction) |  | `""` | appearance | Facing applied when the NPC arrives at this waypoint (and during Wait Time). |
| `Move Animation` | string |  | `""` | appearance | Animation state played while travelling toward this waypoint (e.g. WALK_UR, RUN, FOOTBOMB_JUMP_LEFT). When set, the animation itself encodes facing; Move Direction is ignored during travel. |
| `Move Direction` | string (Direction) |  | `""` | appearance | Direction to face while travelling toward this waypoint. Empty = keep whatever direction the NPC was already facing. |
| `Move Duration` | number |  | 0 | appearance | If > 0, switches to scripted movement: the NPC's position is animated over exactly this many seconds via keyframes, matching the animation's intrinsic timing. Required for jump-style animations to stay in sync with the sprite. Leave at 0 for normal walking. |
| `Move Loop` | bool |  | true | appearance | Whether Move Animation loops. Set false for one-shot animations like jump arcs; the final frame holds until movement completes. |
| `Wait Animation` | string |  | `""` | appearance | Animation state held while the NPC waits at this waypoint during Wait Time. Use for END/hold poses (e.g. FOOTBOMB_JUMP_LEFT_END) that should persist after arrival. Empty = keep whatever the Move Animation ended on. |
| `Wait Loop` | bool |  | true | appearance | Whether Wait Animation loops. Keep true for single-frame holds so the engine doesn't revert to the default idle. |
| `Date` | string |  | `""` | gameplay |  |
| `Next Waypoint 1` | object |  | `""` | gameplay |  |
| `Next Waypoint 2` | object |  | `""` | gameplay |  |
| `Next Waypoint 3` | object |  | `""` | gameplay |  |
| `Next Waypoint 4` | object |  | `""` | gameplay |  |
| `Next Waypoint 5` | object |  | `""` | gameplay |  |
| `Wait Time` | number |  | 0 | gameplay |  |
| `Waypoint Type` | string (WaypointType) |  | `first` | gameplay | How the next waypoint is selected. |

**Template properties:** `Next Waypoint N` — add additional numbered instances manually in Tiled.

**Conditional properties**

- `Move Animation`: Move Loop controls whether it restarts each cycle. For animations with intrinsic timing (jumps), also set Move Duration > 0 to sync position with the animation.
- `Move Direction`: Ignored when Move Animation is set; the animation's encoded facing wins.
- `Move Duration`: Only meaningful when Move Animation is set. Leave 0 for walk cycles; set to the animation's total duration for one-shot arcs. Only meaningful when `Move Animation` is set.
- `Move Loop`: Only meaningful when Move Animation is set. Only meaningful when `Move Animation` is set.
- `Wait Animation`: Only visible when Wait Time > 0 (the pose is applied on arrival and immediately overridden once travel resumes).
- `Wait Loop`: Only used when Wait Animation is set. Only meaningful when `Wait Animation` is set.
- `Date`: Only used when Waypoint Type is 'before' or 'after'. Only meaningful when `Waypoint Type` in {`before`, `after`}.

### Radius Encounter

| Property | Type | Required | Default | Category | Description |
|---|---|---|---|---|---|
| `Name` | string |  | `""` |  |  |
| `Once` | bool |  | false |  |  |
| `Path` | file |  | `""` |  |  |
| `Radius` | number |  | 1 |  |  |

### Water Refill

| Property | Type | Required | Default | Category | Description |
|---|---|---|---|---|---|

### Item
**Category:** gameplay
Inventory or shop item reference.

| Property | Type | Required | Default | Category | Description |
|---|---|---|---|---|---|
| `Amount` | number |  | 1 | gameplay |  |
| `Description` | string |  | `""` | gameplay |  |
| `Name` | string |  | `""` | gameplay |  |
| `Price` | number |  | 999999 | gameplay |  |
| `Type` | string (ItemType) |  | `item` | gameplay |  |

### Dialogue
**Category:** dialogue
Dialogue node. Many properties are type-specific; see the Conditional section.

| Property | Type | Required | Default | Category | Description |
|---|---|---|---|---|---|
| `Mug Animation Path` | string |  | `""` | appearance |  |
| `Mug Texture Path` | string |  | `""` | appearance |  |
| `Battle Lost` | object |  | `""` | dialogue | Dialogue node to follow after an encounter_chain loss or retreat. |
| `Battle Won` | object |  | `""` | dialogue | Dialogue node to follow after a repeatable encounter_chain victory. |
| `Body 1` | string |  | `""` | dialogue |  |
| `Body 10` | string |  | `""` | dialogue |  |
| `Body 2` | string |  | `""` | dialogue |  |
| `Body 3` | string |  | `""` | dialogue |  |
| `Body 4` | string |  | `""` | dialogue |  |
| `Body 5` | string |  | `""` | dialogue |  |
| `Body 6` | string |  | `""` | dialogue |  |
| `Body 7` | string |  | `""` | dialogue |  |
| `Body 8` | string |  | `""` | dialogue |  |
| `Body 9` | string |  | `""` | dialogue |  |
| `Date` | string |  | `""` | dialogue |  |
| `Dialogue Type` | string (DialogueType) |  | `first` | dialogue |  |
| `Dont Notify` | bool |  | false | dialogue |  |
| `Email From` | string |  | `???` | dialogue |  |
| `Email Icon` | number |  | 1 | dialogue |  |
| `Email Id` | string |  | `""` | dialogue |  |
| `Email Title` | string |  | `Mail` | dialogue |  |
| `Encounter Name` | string |  | `""` | dialogue |  |
| `Event Name` | string |  | `""` | dialogue |  |
| `Event Value` | string |  | `""` | dialogue |  |
| `Failure Message` | string |  | `""` | dialogue |  |
| `Item 1` | object |  | `""` | dialogue | Item reference used by item / itemcheck / shop types. |
| `Item 2` | object |  | `""` | dialogue |  |
| `Mugshot` | string |  | `""` | dialogue |  |
| `Next 1` | object |  | `""` | dialogue | Primary next-Dialogue reference. |
| `Next 2` | object |  | `""` | dialogue |  |
| `Next 3` | object |  | `""` | dialogue |  |
| `Next 4` | object |  | `""` | dialogue |  |
| `Next 5` | object |  | `""` | dialogue |  |
| `Notify Delay` | number |  | 1.5 | dialogue |  |
| `Notify Message` | string |  | `Looks like you got an e-mail.` | dialogue |  |
| `Persist` | bool |  | true | dialogue |  |
| `Quest Name` | string |  | `""` | dialogue |  |
| `Take Item` | bool |  | false | dialogue |  |
| `Text 1` | string |  | `""` | dialogue | Primary text; meaning varies by Dialogue Type. |
| `Text 2` | string |  | `""` | dialogue |  |
| `Text 3` | string |  | `""` | dialogue |  |
| `Kick On Loss` | bool |  | true | gameplay | If true, kick the player when they lose. If false, leave them in place with input unlocked (useful for scripted losses where the player stays in the map). |

**Template properties:** `Text N`, `Next N`, `Item N`, `Body N` — add additional numbered instances manually in Tiled.

**Conditional properties**

- `Mug Animation Path`: Only used when Dialogue Type == 'email'. Only meaningful when `Dialogue Type` == `email`.
- `Mug Texture Path`: Only used when Dialogue Type == 'email'. Only meaningful when `Dialogue Type` == `email`.
- `Battle Lost`: Only meaningful when `Dialogue Type` == `encounter_chain`.
- `Battle Won`: Only meaningful when `Dialogue Type` == `encounter_chain`.
- `Date`: Only used by Dialogue Type 'before' or 'after'. Only meaningful when `Dialogue Type` in {`before`, `after`}.
- `Dont Notify`: Only used by Dialogue Type 'item' or 'email'. Only meaningful when `Dialogue Type` in {`item`, `email`}.
- `Email From`: Only used when Dialogue Type == 'email'. Only meaningful when `Dialogue Type` == `email`.
- `Email Icon`: Only used when Dialogue Type == 'email'. Only meaningful when `Dialogue Type` == `email`.
- `Email Id`: Only used when Dialogue Type == 'email'. Only meaningful when `Dialogue Type` == `email`.
- `Email Title`: Only used when Dialogue Type == 'email'. Only meaningful when `Dialogue Type` == `email`.
- `Encounter Name`: Used by battle_npc and encounter_chain. Only meaningful when `Dialogue Type` in {`battle_npc`, `encounter_chain`}.
- `Event Value`: Only used by Dialogue Type 'quest_event'. Only meaningful when `Dialogue Type` == `quest_event`.
- `Failure Message`: Only used when Dialogue Type == 'battle_npc'. Only meaningful when `Dialogue Type` == `battle_npc`.
- `Item 1`: Only used by Dialogue Type 'item', 'itemcheck', or 'shop'. Only meaningful when `Dialogue Type` in {`item`, `itemcheck`, `shop`}.
- `Persist`: Only used when Dialogue Type == 'email'. Only meaningful when `Dialogue Type` == `email`.
- `Quest Name`: Only used by quest-related Dialogue Types. Only meaningful when `Dialogue Type` in {`quest_switch`, `quest_event`, `questcheck`}.
- `Take Item`: Only used when Dialogue Type == 'itemcheck'. Only meaningful when `Dialogue Type` == `itemcheck`.
- `Kick On Loss`: Only used when Dialogue Type == 'battle_npc'. Only meaningful when `Dialogue Type` == `battle_npc`.

### Explosion Trigger

| Property | Type | Required | Default | Category | Description |
|---|---|---|---|---|---|
| `Follow` | bool |  | false |  |  |
| `Once` | bool |  | false |  |  |
| `Target` | string |  | `""` |  |  |

### Rush Road
**Category:** advanced
ezrushroads interaction object.

| Property | Type | Required | Default | Category | Description |
|---|---|---|---|---|---|
| `Direction` | string (Direction) |  | `Down Left` | advanced |  |
| `Rush Object` | object |  | `""` | advanced |  |

### Compression Tile
**Category:** advanced
Changes player or area scale while standing inside.

| Property | Type | Required | Default | Category | Description |
|---|---|---|---|---|---|
| `Mode` | string (CompressionMode) |  | `Compress` | advanced |  |

### Admin Console

| Property | Type | Required | Default | Category | Description |
|---|---|---|---|---|---|

### Button Bot Details
**Category:** appearance
Visual and animation configuration for an OW Button.

| Property | Type | Required | Default | Category | Description |
|---|---|---|---|---|---|
| `Activated Animation` | string |  | `""` | appearance | One-shot animation played when the button activates. Empty = snap straight to Active Animation. |
| `Activation Animation Duration` | number |  | 0.5 | appearance | Seconds the Activated Animation plays before the button state changes. |
| `Active Animation` | string |  | `ACTIVE` | appearance | Looped animation while the button is active. |
| `Animation Name` | string |  | `""` | appearance | Optional idle animation; falls back to the asset default. |
| `Asset Name` | string | yes | `""` | appearance | Sprite asset name (no extension). |
| `Deactivated Animation` | string |  | `""` | appearance | One-shot animation played when the button deactivates. Empty = snap straight to Inactive Animation. |
| `Deactivation Animation Duration` | number |  | 0.5 | appearance | Seconds the Deactivated Animation plays before the button state changes. |
| `Direction` | string (Direction) | yes | `Down` | appearance | Facing direction. |
| `Inactive Animation` | string |  | `INACTIVE` | appearance | Looped animation while the button is inactive. |
| `Mug Animation Name` | string |  | `""` | appearance | Optional portrait animation used while talking. |

**Conditional properties**

- `Activation Animation Duration`: Only used when Activated Animation is set.
- `Deactivation Animation Duration`: Only used when Deactivated Animation is set.

### OW Button
**Category:** gameplay
A pressable button. Unlocks checkpoints through a referenced Unlock Behavior. Optionally plays a cinematic camera pan on player-triggered unlocks via `Cinematic Unlock`.

| Property | Type | Required | Default | Category | Description |
|---|---|---|---|---|---|
| `Bot Details` | object | yes | `""` | appearance | Reference to the Button Bot Details object that configures this button's appearance. |
| `Activated Time` | number |  | 1 | gameplay | Seconds the button stays active before auto-deactivating. |
| `Bots Can Trigger` | bool |  | false | gameplay | If true, NPCs (bots) entering or leaving this button's trigger also affect its state, using the same Pressure Plate / One-Time / Toggle / Timed rules as players. Ignored for Custom behavior. |
| `Button Activated Behavior` | object |  | `""` | gameplay | Optional reference to an Unlock Behavior object that defines which checkpoint this button unlocks. |
| `Button Behavior` | string (ButtonBehavior) |  | `One-Time` | gameplay | How the button reacts to player presence:<br>• Pressure Plate — active while anyone stands on it.<br>• One-Time — activates once and stays active.<br>• Toggle — flips active/inactive each press.<br>• Custom — runs a map-specific Lua script.<br>• Timed — activates, then auto-deactivates after Activated Time. |
| `Button Deactivated Behavior` | object |  | `""` | gameplay | Optional reference to a Relock Behavior object that defines which checkpoint this button re-locks when it deactivates. |
| `Cinematic Duration` | number |  | 1.0 | gameplay | Seconds the camera holds on the checkpoint after the unlock animation completes, before snapping back to the player. Values below 0.3 are clamped to 0.3. |
| `Cinematic Unlock` | bool |  | false | gameplay | If true, player-triggered unlocks lock input, smoothly pan the player's camera to the checkpoint, hold for the unlock animation, then snap the camera back to the player and release input. Requires Button Activated Behavior to reference a valid Unlock Behavior. Bot-triggered activations skip the cinematic unless `Cinematic on Bot Trigger` is also true. |
| `Cinematic on Bot Trigger` | bool |  | false | gameplay | If true, bot (NPC) activations also play the cinematic — the camera pans for every live player in the area. Default false suppresses the cinematic on bot activations while still performing the unlock normally. Note: only meaningful when the referenced Unlock Behavior has `Area Wide = true`; a bot triggering a non-area-wide button cannot target a specific player's checkpoint state, so there is nothing for the cinematic to reveal. |
| `Next 1` | object |  | `""` | gameplay |  |
| `Script Path` | file |  | `""` | gameplay | Lua module path providing on_enter / on_exit handlers. |
| `Trigger Height` | number |  | 4 | gameplay | Trigger rectangle height in map tiles. |
| `Trigger Object` | object |  | `""` | gameplay | Optional separate trigger object. When set, its bounds override the button's own rectangle and Trigger Type/Width/Height are ignored. |
| `Trigger Type` | string (TriggerShape) |  | `rect` | gameplay | Rectangle vs ellipse detection shape. |
| `Trigger Width` | number |  | 4 | gameplay | Trigger rectangle width in map tiles. |
| `Button Chain Type` | string (ButtonChainType) |  | `Any` | advanced | Reserved for future use. Currently not consulted by the runtime. |

**Template properties:** `Next N` — add additional numbered instances manually in Tiled.

**Conditional properties**

- `Activated Time`: Only used when Button Behavior == 'Timed'. Only meaningful when `Button Behavior` == `Timed`.
- `Bots Can Trigger`: Ignored when Button Behavior == 'Custom'. Only meaningful when `Button Behavior` in {`Pressure Plate`, `One-Time`, `Toggle`, `Timed`}.
- `Cinematic Duration`: Only used when Cinematic Unlock is true. Only meaningful when `Cinematic Unlock` is set.
- `Cinematic Unlock`: Only affects player-triggered unlocks. Ignored when Button Activated Behavior is empty or refers to a missing object. Only meaningful when `Button Activated Behavior` is set.
- `Cinematic on Bot Trigger`: Only used when Cinematic Unlock is true. Only meaningful when `Cinematic Unlock` is set.
- `Script Path`: Only used when Button Behavior == 'Custom'. Only meaningful when `Button Behavior` == `Custom`.
- `Trigger Height`: Only used when Trigger Object is empty.
- `Trigger Type`: Only used when Trigger Object is empty.
- `Trigger Width`: Only used when Trigger Object is empty.

### OW Button Group Member
**Category:** gameplay
Button that participates in a Button Group or Button Combo but never unlocks checkpoints on its own.

| Property | Type | Required | Default | Category | Description |
|---|---|---|---|---|---|
| `Bot Details` | object | yes | `""` | appearance | Reference to the Button Bot Details object that configures this button's appearance. |
| `Activated Time` | number |  | 1 | gameplay | Seconds the button stays active before auto-deactivating. |
| `Bots Can Trigger` | bool |  | false | gameplay | If true, NPCs (bots) entering or leaving this member's trigger also affect its state, which propagates to the parent group. |
| `Button Behavior` | string (ButtonBehavior) |  | `One-Time` | gameplay | Same modes as OW Button. Group members never run their own checkpoint actions; their state feeds the parent group. |
| `Script Path` | file |  | `""` | gameplay |  |
| `Trigger Height` | number |  | 4 | gameplay | Trigger rectangle height in map tiles. |
| `Trigger Object` | object |  | `""` | gameplay | Optional separate trigger object. When set, its bounds override the button's own rectangle. |
| `Trigger Type` | string (TriggerShape) |  | `rect` | gameplay | Rectangle vs ellipse detection shape. |
| `Trigger Width` | number |  | 4 | gameplay | Trigger rectangle width in map tiles. |

**Conditional properties**

- `Activated Time`: Only used when Button Behavior == 'Timed'. Only meaningful when `Button Behavior` == `Timed`.
- `Bots Can Trigger`: Ignored when Button Behavior == 'Custom'. Only meaningful when `Button Behavior` in {`Pressure Plate`, `One-Time`, `Toggle`, `Timed`}.
- `Script Path`: Only used when Button Behavior == 'Custom'. Only meaningful when `Button Behavior` == `Custom`.
- `Trigger Height`: Only used when Trigger Object is empty.
- `Trigger Type`: Only used when Trigger Object is empty.
- `Trigger Width`: Only used when Trigger Object is empty.

### Unlock Behavior
**Category:** gameplay
Defines which checkpoint a button unlocks when it becomes active.

| Property | Type | Required | Default | Category | Description |
|---|---|---|---|---|---|
| `Area Wide` | bool |  | false | gameplay | If true, unlocks for every player currently in the area, and for players who enter later (while active). |
| `Unlock Permanently` | bool |  | false | gameplay | true = stays hidden across disconnects; false = re-locks automatically when the button deactivates (or on reconnect). |
| `Unlock This` | object | yes | `""` | gameplay | Checkpoint reference this behavior unlocks. |

### Relock Behavior
**Category:** gameplay
Defines which checkpoint a button re-locks when it becomes inactive.

| Property | Type | Required | Default | Category | Description |
|---|---|---|---|---|---|
| `Area Wide` | bool |  | false | gameplay | If true, re-locks for every player currently in the area. |
| `Relock This` | object | yes | `""` | gameplay | Checkpoint reference this behavior re-locks. |

### Button Trigger
**Category:** gameplay
Optional standalone trigger rectangle referenced by an OW Button.

| Property | Type | Required | Default | Category | Description |
|---|---|---|---|---|---|
| `Trigger Type` | string (TriggerShape) |  | `rect` | gameplay | Rectangle vs ellipse detection shape for the referenced trigger object. |

### Button Group
**Category:** gameplay
Group of OW Button Group Members that share a satisfaction rule; owns its own checkpoint unlocks. Optionally plays a cinematic camera pan on player-triggered unlocks via `Cinematic Unlock`.

| Property | Type | Required | Default | Category | Description |
|---|---|---|---|---|---|
| `Button 1` | object | yes | `""` | gameplay | Reference to a required OW Button Group Member. Add Button 2..N as needed in Tiled. |
| `Cinematic Duration` | number |  | 1.0 | gameplay | Seconds the camera holds on the checkpoint after the unlock animation completes, before snapping back to the player. Values below 0.3 are clamped to 0.3. |
| `Cinematic Unlock` | bool |  | false | gameplay | If true, player-triggered unlocks lock input, smoothly pan the player's camera to the first Unlock Checkpoint, hold for the unlock animation, then snap the camera back to the player and release input. Requires at least one Unlock Checkpoint. Bot-triggered transitions skip the cinematic unless `Cinematic on Bot Trigger` is also true. |
| `Cinematic on Bot Trigger` | bool |  | false | gameplay | If true, bot (NPC) transitions to the satisfied state also play the cinematic — the camera pans for every live player in the area. Default false suppresses the cinematic on bot triggers while still performing the unlock normally (via the group's `Unlock Area Wide` setting, or via area-wide fallback when no live contributor is present). |
| `Forbidden Button 1` | object |  | `""` | gameplay | Reference to a member that must be inactive for the group to satisfy. |
| `Group ID` | string |  | `""` | gameplay | Optional stable identifier. Falls back to the object's Tiled ID. |
| `Group Mode` | string (ButtonGroupMode) |  | `all_active` | gameplay | How members combine:<br>• all_active — every referenced Button is active.<br>• any_active — at least one is active.<br>• combination — every Button is active AND every Forbidden Button is inactive. |
| `Relock Area Wide` | bool |  | false | gameplay | If true, relock applies to every player in the area. |
| `Relock Checkpoint 1` | object |  | `""` | gameplay | Checkpoint to re-lock when the group becomes unsatisfied. Add Relock Checkpoint 2..N as needed. |
| `Unlock Area Wide` | bool |  | false | gameplay | If true, unlock applies to every player in the area. |
| `Unlock Checkpoint 1` | object |  | `""` | gameplay | Checkpoint to unlock when the group transitions to satisfied. Add Unlock Checkpoint 2..N as needed. |
| `Unlock Permanently` | bool |  | true | gameplay | Whether the group's unlocks are permanent or should be re-locked on group dissolution. |

**Template properties:** `Button N`, `Forbidden Button N`, `Unlock Checkpoint N`, `Relock Checkpoint N` — add additional numbered instances manually in Tiled.

**Conditional properties**

- `Cinematic Duration`: Only used when Cinematic Unlock is true. Only meaningful when `Cinematic Unlock` is set.
- `Cinematic Unlock`: Only affects player-triggered unlocks on the satisfied transition. Not used on the relock (incomplete) path. Only meaningful when `Unlock Checkpoint 1` is set.
- `Cinematic on Bot Trigger`: Only used when Cinematic Unlock is true. Only meaningful when `Cinematic Unlock` is set.
- `Forbidden Button 1`: Only meaningful when Group Mode == 'combination'. Only meaningful when `Group Mode` == `combination`.
- `Relock Checkpoint 1`: Only meaningful when at least one Unlock Checkpoint is configured.

### Button Combo
**Category:** gameplay
One specific button pattern; owns its own checkpoint unlocks.

| Property | Type | Required | Default | Category | Description |
|---|---|---|---|---|---|
| `Button 1` | object | yes | `""` | gameplay | Reference to a required OW Button Group Member. Add Button 2..N as needed. |
| `Forbidden Button 1` | object |  | `""` | gameplay | Reference to a member that must be inactive for this combo to satisfy. |
| `Relock Area Wide` | bool |  | false | gameplay | If true, relock applies to every player in the area. |
| `Relock Checkpoint 1` | object |  | `""` | gameplay | Checkpoint to re-lock when this combo becomes unsatisfied. Add Relock Checkpoint 2..N as needed. |
| `Unlock Area Wide` | bool |  | false | gameplay | If true, unlock applies to every player in the area. |
| `Unlock Checkpoint 1` | object |  | `""` | gameplay | Checkpoint to unlock when this combo becomes satisfied. Add Unlock Checkpoint 2..N as needed. |
| `Unlock Permanently` | bool |  | true | gameplay | Whether this combo's unlocks are permanent or should be re-locked when the combo breaks. |

**Template properties:** `Button N`, `Forbidden Button N`, `Unlock Checkpoint N`, `Relock Checkpoint N` — add additional numbered instances manually in Tiled.

**Conditional properties**

- `Relock Checkpoint 1`: Only meaningful when at least one Unlock Checkpoint is configured.

### Combo Button Group
**Category:** gameplay
A set of Button Combos; satisfying any one fires that combo's actions. Optionally plays a cinematic camera pan on player-triggered unlocks via `Cinematic Unlock`.

| Property | Type | Required | Default | Category | Description |
|---|---|---|---|---|---|
| `Button Combo 1` | object | yes | `""` | gameplay | Reference to a Button Combo. Add Button Combo 2..N as needed — satisfying ANY one fires its actions. |
| `Cinematic Duration` | number |  | 1.0 | gameplay | Seconds the camera holds on the checkpoint after the unlock animation completes, before snapping back to the player. Values below 0.3 are clamped to 0.3. |
| `Cinematic Unlock` | bool |  | false | gameplay | If true, player-triggered unlocks across any of this group's combos lock input, smoothly pan the player's camera to the first checkpoint in the matching combo, hold for the unlock animation, then snap the camera back and release input. Applies to every combo the group manages. Bot-triggered transitions skip the cinematic unless `Cinematic on Bot Trigger` is also true. |
| `Cinematic on Bot Trigger` | bool |  | false | gameplay | If true, bot (NPC) transitions to the satisfied state also play the cinematic — the camera pans for every live player in the area. Default false suppresses the cinematic on bot triggers while still performing the unlock normally. |
| `Combo Mode` | string (ButtonComboMode) |  | `Inclusive` | gameplay | How each referenced combo's button matches are evaluated:<br>• Inclusive — required buttons active and forbidden inactive; other group-members may be active too.<br>• Exclusive — same, but no other group-member button may be active. |
| `Group ID` | string |  | `""` | gameplay | Optional stable identifier. Falls back to the object's Tiled ID. |

**Template properties:** `Button Combo N` — add additional numbered instances manually in Tiled.

**Conditional properties**

- `Cinematic Duration`: Only used when Cinematic Unlock is true. Only meaningful when `Cinematic Unlock` is set.
- `Cinematic Unlock`: Only affects player-triggered unlocks on the satisfied transition. Only meaningful when `Button Combo 1` is set.
- `Cinematic on Bot Trigger`: Only used when Cinematic Unlock is true. Only meaningful when `Cinematic Unlock` is set.

### Button Effect
**Category:** gameplay
One button's state transition drives another button's action.

| Property | Type | Required | Default | Category | Description |
|---|---|---|---|---|---|
| `Action` | string (ButtonEffectAction) |  | `activate` | gameplay | What to do to the Target Button when the effect fires. |
| `Event` | string (ButtonEffectEvent) |  | `activated` | gameplay | Which transition on Source Button triggers the effect. |
| `Source Button` | object | yes | `""` | gameplay | Button whose state transition triggers this effect. |
| `Target Button` | object | yes | `""` | gameplay | Button this effect acts on. |

### Button Group Effect
**Category:** gameplay
A group's completion transition drives another button's action.

| Property | Type | Required | Default | Category | Description |
|---|---|---|---|---|---|
| `Action` | string (ButtonEffectAction) |  | `activate` | gameplay | What to do to the Target Button when the effect fires. |
| `Button Group` | object | yes | `""` | gameplay | Button Group (or Combo Button Group) whose completion transition triggers this effect. |
| `Event` | string (ButtonGroupEvent) |  | `completed` | gameplay | Which group transition triggers the effect. |
| `Target Button` | object | yes | `""` | gameplay | Button this effect acts on. |

### Cutscene
**Category:** gameplay
Named cutscene definition. Trigger via radius or script.

| Property | Type | Required | Default | Category | Description |
|---|---|---|---|---|---|
| `Name` | string | yes | `""` | gameplay | Unique cutscene identifier within the area. |
| `Once` | bool |  | false | gameplay | If true, plays at most once per player per session. |
| `Start Step` | object | yes | `""` | gameplay | First step in the chain (Cutscene Step object). |
| `Trigger Radius` | number |  | 0 | gameplay | If > 0, auto-starts when a player enters a circle of this radius (in map pixels) centered on this Cutscene object's own position. Ignored when the Cutscene object is a rectangle. Small values (32–200) match the tile scale; larger values cover a wider area. |

### Cutscene Step
**Category:** gameplay
One action in a cutscene chain. Chain via Next Step; branch via Next N / Fail Next.

| Property | Type | Required | Default | Category | Description |
|---|---|---|---|---|---|
| `Color A` | number |  | 255 | appearance |  |
| `Color B` | number |  | 0 | appearance |  |
| `Color G` | number |  | 0 | appearance |  |
| `Color R` | number |  | 0 | appearance |  |
| `Mugshot Override` | string |  | `""` | appearance | 'player' for the current player's mug, or a mug asset name to override the speaker's mug. |
| `Sound Path` | string |  | `""` | appearance |  |
| `Expected` | string |  | `""` | dialogue | If set, the input must match to route via Next Step; otherwise Fail Next runs. Empty accepts any input. |
| `Message` | string |  | `""` | dialogue | Text shown before the input field appears. |
| `Option 1` | string |  | `""` | dialogue |  |
| `Option 2` | string |  | `""` | dialogue |  |
| `Option 3` | string |  | `""` | dialogue | Optional third option; leave empty for a 2-option quiz. |
| `Question` | string |  | `""` | dialogue |  |
| `Speaker` | object |  | `""` | dialogue | NPC whose mugshot appears with the message. Empty = the NPC that started the cutscene. |
| `Text` | string |  | `""` | dialogue |  |
| `Actor` | object |  | `""` | gameplay | NPC placeholder whose bot moves or poses. Use 'trigger_npc' to reference the NPC that started the cutscene. |
| `Animation` | string |  | `""` | gameplay | Pose animation to set (without moving). |
| `Direction` | string (Direction) |  | `""` | gameplay |  |
| `Duration` | number |  | 0.8 | gameplay |  |
| `End Animation` | string |  | `""` | gameplay | Pose held after reaching the target. Leave empty to keep the move animation. |
| `End Direction` | string (Direction) |  | `""` | gameplay |  |
| `End Hold Seconds` | number |  | 0 | gameplay | 0 = hold indefinitely (until the next pose step). >0 = hold for that many seconds before the next step runs. |
| `End Loop` | bool |  | true | gameplay |  |
| `Fail Next` | object |  | `""` | gameplay | Step to run when the prompt fails to match Expected. |
| `Hold Seconds` | number |  | 0 | gameplay | 0 = indefinite; >0 = await that long before continuing. |
| `Loop` | bool |  | true | gameplay |  |
| `Move Animation` | string |  | `""` | gameplay | Animation played while moving (e.g. WALK_UR). |
| `Move Direction` | string (Direction) |  | `""` | gameplay | Facing direction during movement. |
| `Move Speed` | number |  | 3 | gameplay | Map units per second during movement. |
| `Next 1` | object |  | `""` | gameplay | On Ask Quiz: step to run when option 1 is chosen. |
| `Next 2` | object |  | `""` | gameplay |  |
| `Next 3` | object |  | `""` | gameplay |  |
| `Next Step` | object |  | `""` | gameplay | Step to run after this one. Empty ends the cutscene (for branch types, this is the fallback). |
| `Target` | object |  | `""` | gameplay | Point object to move to. When set, Target X/Y/Z are ignored. If Target, Target X/Y/Z, and the step's own placement are all empty, the step falls back to its own Tiled (x, y, z) as the destination. |
| `Target X` | number |  | 0 | gameplay |  |
| `Target Y` | number |  | 0 | gameplay |  |
| `Target Z` | number |  | 0 | gameplay |  |
| `Type` | string (CutsceneStepType) | yes | `Wait` | gameplay | Which action this step performs. |
| `Wait Seconds` | number |  | 1 | gameplay |  |
| `Event Name` | string |  | `""` | advanced | ezbus event name to emit. Payload includes player_id, area_id, cutscene_name. |

**Conditional properties**

- `Color A`: Only used by Fade Camera. Only meaningful when `Type` == `Fade Camera`.
- `Color B`: Only used by Fade Camera. Only meaningful when `Type` == `Fade Camera`.
- `Color G`: Only used by Fade Camera. Only meaningful when `Type` == `Fade Camera`.
- `Color R`: Only used by Fade Camera. Only meaningful when `Type` == `Fade Camera`.
- `Mugshot Override`: Only used by Show Message, Ask Quiz, and Prompt Player. Only meaningful when `Type` in {`Show Message`, `Ask Quiz`, `Prompt Player`}.
- `Sound Path`: Only used by Play Sound. Only meaningful when `Type` == `Play Sound`.
- `Expected`: Only used by Prompt Player. Only meaningful when `Type` == `Prompt Player`.
- `Message`: Only used by Prompt Player. Only meaningful when `Type` == `Prompt Player`.
- `Option 1`: Only used by Ask Quiz. Only meaningful when `Type` == `Ask Quiz`.
- `Option 2`: Only used by Ask Quiz. Only meaningful when `Type` == `Ask Quiz`.
- `Option 3`: Only used by Ask Quiz. Only meaningful when `Type` == `Ask Quiz`.
- `Question`: Only used by Ask Quiz. Only meaningful when `Type` == `Ask Quiz`.
- `Speaker`: Only used by Show Message, Ask Quiz, and Prompt Player. Only meaningful when `Type` in {`Show Message`, `Ask Quiz`, `Prompt Player`}.
- `Text`: Only used by Show Message. Only meaningful when `Type` == `Show Message`.
- `Actor`: Only used by Move Actor and Set Pose. Only meaningful when `Type` in {`Move Actor`, `Set Pose`}.
- `Animation`: Only used by Set Pose. Only meaningful when `Type` == `Set Pose`.
- `Direction`: Only used by Set Pose. Only meaningful when `Type` == `Set Pose`.
- `Duration`: Only used by Fade Camera and Move Camera. Only meaningful when `Type` in {`Fade Camera`, `Move Camera`}.
- `End Animation`: Only used by Move Actor. Only meaningful when `Type` == `Move Actor`.
- `End Direction`: Only used by Move Actor. Only meaningful when `Type` == `Move Actor`.
- `End Hold Seconds`: Only used by Move Actor. Only meaningful when `Type` == `Move Actor`.
- `End Loop`: Only used by Move Actor. Only meaningful when `Type` == `Move Actor`.
- `Fail Next`: Only used when Type == 'Prompt Player' with Expected set. Only meaningful when `Type` == `Prompt Player`.
- `Hold Seconds`: Only used by Set Pose. Only meaningful when `Type` == `Set Pose`.
- `Loop`: Only used by Set Pose. Only meaningful when `Type` == `Set Pose`.
- `Move Animation`: Only used by Move Actor. Only meaningful when `Type` == `Move Actor`.
- `Move Direction`: Only used by Move Actor. Only meaningful when `Type` == `Move Actor`.
- `Move Speed`: Only used by Move Actor. Only meaningful when `Type` == `Move Actor`.
- `Next 1`: Only used when Type == 'Ask Quiz'. Only meaningful when `Type` == `Ask Quiz`.
- `Next 2`: Only used when Type == 'Ask Quiz'. Only meaningful when `Type` == `Ask Quiz`.
- `Next 3`: Only used when Type == 'Ask Quiz'. Only meaningful when `Type` == `Ask Quiz`.
- `Target`: Only used by Move Actor and Move Camera. Only meaningful when `Type` in {`Move Actor`, `Move Camera`}.
- `Target X`: Only used when Target is empty and Type is Move Actor or Move Camera. If Target X/Y/Z are all empty, the step node's own Tiled position is used. Only meaningful when `Type` in {`Move Actor`, `Move Camera`}.
- `Target Y`: Only used when Target is empty and Type is Move Actor or Move Camera. If Target X/Y/Z are all empty, the step node's own Tiled position is used. Only meaningful when `Type` in {`Move Actor`, `Move Camera`}.
- `Target Z`: Only used when Target is empty and Type is Move Actor or Move Camera. If Target X/Y/Z are all empty, the step node's own Tiled position is used. Only meaningful when `Type` in {`Move Actor`, `Move Camera`}.
- `Wait Seconds`: Only used when Type == 'Wait'. Only meaningful when `Type` == `Wait`.
- `Event Name`: Only used by Emit Event. Only meaningful when `Type` == `Emit Event`.

### Music Definition
**Category:** gameplay
Reusable encounter music settings. Path is a song name relative to the encounter package's music directory, without the .mid extension. Empty Path disables the music override.

| Property | Type | Required | Default | Category | Description |
|---|---|---|---|---|---|
| `Loop End` | number |  | 0 | appearance | Music loop end value passed to mob:stream_music(). Defaults to 0. |
| `Loop Start` | number |  | 0 | appearance | Music loop start value passed to mob:stream_music(). Defaults to 0. |
| `Path` | string |  | `""` | appearance | Song filename without extension, resolved under the encounter package's music directory with the .mid extension. Empty disables music playback. |

### Liberation Config
**Category:** gameplay
Configuration object for a liberation mission. Liberation Tileset, Max Order Points, and Encounter Music are read from this object. Target phase/player counts, background, and other legacy settings are still read from area custom properties.

| Property | Type | Required | Default | Category | Description |
|---|---|---|---|---|---|
| `Encounter Music` | object |  | `""` | appearance | Tiled Object reference to a Music Definition used for every encounter in this liberation mission. |
| `Honor HPMem` | bool |  | false | gameplay |  |
| `Liberation Tileset` | string |  | `""` | gameplay |  |
| `Max Order Points` | number |  | 9 | gameplay | Maximum order points available in this liberation mission. Defaults to 9 when omitted; values below 1 are clamped to 1. |
| `Minimum Target Phase Count` | number |  | 1 | gameplay |  |
| `Respawn Area` | string |  | `""` | gameplay | Mission return/respawn destination; does not enable map-wide party recruitment. |
| `Target Phase Count` | number |  | 13 | gameplay |  |
| `Target Player Count` | number |  | 3 | gameplay |  |
| `Victory Lap Song` | string |  | `""` | gameplay |  |
| `Waiting Area` | string |  | `""` | gameplay | Waiting destination map. Recruitment is configured independently by Liberation Gate or explicit map properties. |

### Liberation Gate
**Category:** gameplay
Interactive gate that starts the liberation mission named by `Liberation Map File Name`.

| Property | Type | Required | Default | Category | Description |
|---|---|---|---|---|---|
| `Liberation Map File Name` | string |  | `""` | gameplay | Area ID of the liberation mission this gate starts. Must match the mission map's area ID. |
| `Party Area` | bool |  | false | gameplay | Enable party recruitment throughout the gate's source map, unless an object reference is set. Explicit map flags can override whole-area defaults. |
| `Party Area Trigger` | object |  | 0 | gameplay | Reference a Party Area Trigger rectangle in this same map. Takes precedence over Party Area; invalid references do not enable whole-map recruitment. |

### Spawn Point
**Category:** gameplay
Player arrival point for Liberation missions. The assigned player faces this direction after transfer; Next Spawn links to the next player's Spawn Point.

| Property | Type | Required | Default | Category | Description |
|---|---|---|---|---|---|
| `Facing Direction` | string (Direction) |  | `Down` | appearance | Direction the player assigned to this Spawn Point faces immediately after transferring into the Liberation instance. Supports all eight directions; defaults to Down. |
| `Next Spawn` | object |  | `""` | gameplay | Optional Tiled Object reference to the next Spawn Point in the player assignment order. If empty, the mission returns to the default object named Spawn. |

### Boss Dark Panel
**Category:** gameplay
Placed Liberation boss. Uses Bot Config for template/stats/healing and OW Encounter Config for battle selection.

| Property | Type | Required | Default | Category | Description |
|---|---|---|---|---|---|
| `Auto Face Player` | bool |  | false | gameplay |  |
| `Boss Display Name` | string |  | `""` | gameplay |  |
| `Boss ID` | string |  | `""` | gameplay | Unique boss group ID. Defaults to this object's Tiled ID. |
| `Bot Config` | object |  | 0 | gameplay | Required reference to Bot Config containing Spawns, HP, scale, attack, and healing. |
| `Direction` | string (Direction) |  | `Down` | gameplay | Tiled Direction enum; Auto Face Player may override it. |
| `OW Encounter Config` | object |  | 0 | gameplay | Optional reference to an Encounter Config for the boss battle. |
| `Spawn Enabled` | bool |  | true | gameplay |  |
| `Spawn Mode` | string (BossSpawnMode) |  | `Immediate` | gameplay | BossSpawnMode enum. |
| `Spawn Offset X` | number |  | 0 | gameplay |  |
| `Spawn Offset Y` | number |  | 0 | gameplay |  |
| `Spawn Offset Z` | number |  | 0 | gameplay |  |
| `Trigger Boss` | object |  | 0 | gameplay | Another Boss Dark Panel, used when Spawn Mode == After Boss Defeated. |

### Dark Hole Encounter List
**Category:** gameplay
Reusable list of named encounters from this area's special_encounters section, used only when liberating a linked Dark Hole. Leave entries blank to ignore them.

| Property | Type | Required | Default | Category | Description |
|---|---|---|---|---|---|

**Template properties:** `Name N` — add additional numbered instances manually in Tiled.

### Dark Hole
**Category:** gameplay
Placed Liberation panel. Bot Config defines the overworld enemy, OW Encounter Config selects its battle, and Liberation Encounter Config selects panel liberation battles. Add optional Boss ID 2..9 manually.

| Property | Type | Required | Default | Category | Description |
|---|---|---|---|---|---|
| `Boss ID 1` | string |  | `""` | gameplay | Optional boss dependency. Add Boss ID 2 through Boss ID 9 manually when needed. |
| `Bot Config` | object |  | 0 | gameplay | Reference to Bot Config. Required for a spawned enemy unless legacy Spawns is present. |
| `Direction` | string (Direction) |  | `Down` | gameplay | Preferred adjacent virus spawn direction and initial facing (all eight directions). Defaults Down; if unavailable, another free enemy panel next to the source is selected. |
| `Liberation Encounter Config` | object |  | 0 | gameplay | Optional panel-liberation encounter list (separate from the bot encounter). |
| `OW Encounter Config` | object |  | 0 | gameplay | Optional battle selector for the spawned bot. |

### Dark Hole Buffed Virus
**Category:** gameplay
Buffed panel with external Bot Config and Encounter Config references. Only Direction and optional Boss ID 1..9 remain local.

| Property | Type | Required | Default | Category | Description |
|---|---|---|---|---|---|
| `Boss ID 1` | string |  | `""` | gameplay | Optional boss dependency. Add Boss ID 2 through Boss ID 9 manually. |
| `Bot Config` | object |  | 0 | gameplay | Reference to Bot Config, including buffs and scaling. |
| `Direction` | string (Direction) |  | `Down` | gameplay | Preferred adjacent virus spawn direction and initial facing (all eight directions). Defaults Down; if unavailable, another free enemy panel next to the source is selected. |
| `Liberation Encounter Config` | object |  | 0 | gameplay | Optional panel-liberation battle list. |
| `OW Encounter Config` | object |  | 0 | gameplay | Optional spawned-bot battle selector. |

### Indestructible Panel
**Category:** gameplay
Panel boss links use Boss ID 1 through optional Boss ID 9. Type selects All or Any, Shared waits for every Dark Hole.

| Property | Type | Required | Default | Category | Description |
|---|---|---|---|---|---|
| `Boss ID 1` | string |  | `""` | gameplay | Optional boss association; add Boss ID 2..9 manually. |
| `Shared` | bool |  | false | gameplay | Wait for all mission Dark Holes. |
| `Type` | string (BossRequirementType) |  | `All` | gameplay | BossRequirementType enum: All or Any. |

### Bot Config
**Category:** gameplay
Reusable OW bot template, native/persistent HP and scale, AI, damage and per-turn healing. Boss defaults to 10% healing; regular enemies default to zero.

| Property | Type | Required | Default | Category | Description |
|---|---|---|---|---|---|
| `Battle Scale` | float |  | 0 | appearance | Battle scale, inherits OW Scale unless explicitly set. |
| `Battle Scale Scope` | string (LiberationBattleScaleScope) |  | `Auto` | appearance | Matching or All; Matching is safer for multi-enemy battles. |
| `OW Scale` | float |  | 0 | appearance | OW scale; unset/zero uses default. |
| `AI Type` | string (LiberationAIType) |  | `Auto` | gameplay | Existing LiberationAIType enum. |
| `Battle Attack Multiplier` | float |  | 0 | gameplay |  |
| `Battle Defense Multiplier` | float |  | 0 | gameplay |  |
| `Battle Effects` | string |  | `""` | gameplay | Comma-separated ENEMY_ or ALL_ effect names, applied only to the matching persistent enemy in battle. |
| `Battle Rank` | int |  | 0 | gameplay | 1-8 selects V1 through Nightmare; zero inherits encounter rank. |
| `Heal Flat Per Turn` | float |  | -1 | gameplay | Flat HP restored per enemy turn in addition to percentage; -1/unset inherits 0. |
| `Heal Percent Per Turn` | float |  | -1 | gameplay | Percentage of max HP to heal on each enemy turn; -1/unset inherits Boss=10% or other=0%, and explicit 0 disables. |
| `Max HP` | int |  | 0 | gameplay | Zero/unset inherits template HP; explicit positive overrides persistent OW maximum and matching battle HP where character supports it. |
| `OW Attack Damage` | int |  | 0 | gameplay |  |
| `OW Attack Range` | int |  | 0 | gameplay |  |
| `OW Attack Shape` | string (LiberationAttackShape) |  | `Auto` | gameplay |  |
| `OW Damage Multiplier` | float |  | 0 | gameplay |  |
| `OW Defense Multiplier` | float |  | 0 | gameplay |  |
| `OW Movement Mode` | string (LiberationMovementMode) |  | `Auto` | gameplay |  |
| `OW Movement Style` | string (LiberationMovementStyle) |  | `Warp` | gameplay |  |
| `OW Movement Tiles` | int |  | -1 | gameplay |  |
| `OW Step Seconds` | float |  | 0 | gameplay |  |
| `OW Telegraph Seconds` | float |  | 0 | gameplay |  |
| `OW Windup Seconds` | float |  | 0 | gameplay |  |
| `Spawns` | string |  | `""` | gameplay | Enemy template registered in Liberation enemy_templates.lua. |
| `Starting HP` | int |  | 0 | gameplay | Positive value starts the OW bot partially damaged. |

### Encounter Config
**Category:** gameplay
Reusable battle selection. Fixed name, category, or optional numbered Name 1..9 / Weight 1..9; numbered fields are not prepopulated in the class.

| Property | Type | Required | Default | Category | Description |
|---|---|---|---|---|---|
| `Encounter Category` | string (LiberationEncounterCategory) |  | `Auto` | gameplay | Area encounter section enum. |
| `Encounter Mode` | string (LiberationEncounterMode) |  | `Auto` | gameplay | Auto / Fixed / Pool / Category enum. |
| `Encounter Name` | string |  | `""` | gameplay | Fixed encounter name in the chosen category. |
| `Encounter Pool` | object |  | 0 | gameplay | Optional reference to another Encounter Config with Name # / Weight # entries. |

**Template properties:** `Name N`, `Weight N` — add additional numbered instances manually in Tiled.

### Liberation Enemy Config

| Property | Type | Required | Default | Category | Description |
|---|---|---|---|---|---|
| `AI Type` | string (LiberationAIType) |  | `Auto` |  |  |
| `Battle Attack Multiplier` | float |  | 0 |  |  |
| `Battle Defense Multiplier` | float |  | 0 |  |  |
| `Battle Effects` | string |  | `""` |  |  |
| `Battle Rank` | int |  | 0 |  |  |
| `Battle Scale` | float |  | 0 |  |  |
| `Battle Scale Scope` | string (LiberationBattleScaleScope) |  | `Auto` |  |  |
| `Heal Flat Per Turn` | float |  | -1 |  |  |
| `Heal Percent Per Turn` | float |  | -1 |  |  |
| `Max HP` | int |  | 0 |  |  |
| `OW Attack Damage` | int |  | 0 |  |  |
| `OW Attack Range` | int |  | 0 |  |  |
| `OW Attack Shape` | string (LiberationAttackShape) |  | `Auto` |  |  |
| `OW Damage Multiplier` | float |  | 0 |  |  |
| `OW Defense Multiplier` | float |  | 0 |  |  |
| `OW Movement Mode` | string (LiberationMovementMode) |  | `Auto` |  |  |
| `OW Movement Style` | string (LiberationMovementStyle) |  | `Warp` |  |  |
| `OW Movement Tiles` | int |  | -1 |  |  |
| `OW Scale` | float |  | 0 |  |  |
| `OW Step Seconds` | float |  | 0 |  |  |
| `OW Telegraph Seconds` | float |  | 0 |  |  |
| `OW Windup Seconds` | float |  | 0 |  |  |
| `Spawns` | string |  | `""` |  |  |
| `Starting HP` | int |  | 0 |  |  |

### Liberation Enemy Defaults

| Property | Type | Required | Default | Category | Description |
|---|---|---|---|---|---|
| `Bot Config` | object |  | 0 |  |  |
| `Category` | string (LiberationEnemyCategory) |  | `All` |  |  |

### Liberation Encounter Pool

| Property | Type | Required | Default | Category | Description |
|---|---|---|---|---|---|

### Party Area
**Category:** gameplay
Optional map class. Both map flags default off. Explicit map properties override automatic Liberation waiting-area registration.

| Property | Type | Required | Default | Category | Description |
|---|---|---|---|---|---|
| `Party Area` | bool |  | false | gameplay | Enable A-button player-to-player recruitment across the map. |
| `Party Tile Prompt` | bool |  | false | gameplay | Enable recruitment on all otherwise unclaimed A-button tile interactions; prefer a dedicated Party Recruitment Trigger in maps with other tile actions. |

### Party Recruitment Trigger
**Category:** gameplay
Rectangle or ellipse: stand inside on the same floor and press A for local party recruitment. Does not activate on entry or movement. No Party Area property required.

| Property | Type | Required | Default | Category | Description |
|---|---|---|---|---|---|

### Party Recruitment Board
**Category:** gameplay
A-interactable map object for local party recruitment, kept in the map like a Tournament Board. No Party Area property required.

| Property | Type | Required | Default | Category | Description |
|---|---|---|---|---|---|

### Party Area Trigger
**Category:** gameplay
Gate- or NPC-linked rectangle for regional player recruitment (standard Liberation size: 3x3 tiles). Both actors must share a region on its floor. A tile A prompt is optional; register via a Liberation Gate or NPC reference or the shared runtime API.

| Property | Type | Required | Default | Category | Description |
|---|---|---|---|---|---|
| `Party Tile Prompt` | bool |  | true | gameplay | Allow A on the ground within the rectangle to join/create/manage a social party. Default true; false permits only player-to-player recruitment. |

