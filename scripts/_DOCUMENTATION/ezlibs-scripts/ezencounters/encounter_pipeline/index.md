# 📄 EZEncounters — Encounter parsers and effects

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md)

## Shared battle pipeline

All eight retained battle ZIPs include the same Lua modules under
`core/`, `parsers/` and `effects/`. Their existing entry.lua dependency
lists, character IDs, music, obstacles and HP/scaling code are preserved.
The shared battlefield module contains the existing 3x6 terrain rules,
team/position normalization and defaults. The server remains authoritative
for Liberation HP/rank/scale and Runner progression/rewards.

An authored `parser` selects `standard`, `liberation`, `endless_runner`
or `random`. Liberation/Runner set their appropriate mode if none is
authored. The existing random scenario is still used only for no-data
previews. The modes currently preserve server input rather than inventing
new game mechanics. The client builder handles ordinary authored numeric
matrices (positions, player_positions, obstacle_positions, teams, tiles)
as before. Per-enemy facing accepts Auto, Left, Right, TowardPlayer,
TowardNearestOpponent (the last two use the existing nearest-player
horizontal facing behavior). Inline position and attack_direction are
logging-only placeholders; continue using positions matrices for placement.
Named panel strings and floor difficulty scaling are not implemented.

Authored rank uses 1–8 (V1, V2, V3, SP, EX, Rare1, Rare2, Nightmare).
rank_override uses native 0–7; a valid override takes precedence. Invalid
Liberation ranks are rejected before dispatch. The general client parser
logs an invalid ordinary rank and uses V1 if no valid override exists.
This does not guarantee every character has every version.

## Asset registration and battle-time module loading

The server reads the encounter entry script to register its package ID and
dependencies before a battle exists. Do not execute `include()` or index an
included module at the top level of entry.lua: a registration environment
can return nil. Load the shared battlefield and parser modules inside
`package_build(mob, data)`. Effects modules are loaded only when a battle
requests effects; the preview generator is loaded only for a no-data build.

The entry script contains inert, bundled Lua factories generated from the
standalone module sources. Runtime loading prefers the existing ONB
`include()` and validates the returned module. If that call fails or returns
an unsuitable value, the matching bundled factory is invoked. A message
beginning with `[EZMODULE][FALLBACK]` identifies the module and reason; it is
informational when the fallback succeeds. No new engine API or runtime
dependency is introduced by this loader. Existing obstacle includes still
use the encounter's established battle-time loading path.

## Effects

Effects are opt-in. A battle without effects creates no effect discovery
or update components. Use an array of prefixed names and/or tables:

```lua
{
    name = "EffectsTest",
    parser = "standard",
    path = "/server/assets/ezlibs-assets/ezencounters/ezencounters.zip",
    effects = {
        "PLAYER_INVINCIBLE_FIRST_TURN",
        "PLAYER_ATTACK_UP_2",
        { name = "PLAYER_HP_BUG", amount = 2, interval_frames = 60 },
        "FIELD_RANDOM_PANEL_CRACK", -- placeholder only
    },
    enemies = {
        {
            name = "Mettaur",
            rank = 1,
            max_hp = 240,
            starting_hp = 120,
            scale = 1.5,
            effects = {
                {name = "ENEMY_REGEN", amount = 4, interval_frames = 60},
                "ENEMY_DAMAGE_UP", -- placeholder only
            },
        },
    },
    positions = {
        {0,0,0,0,0,0},
        {0,0,0,0,1,0},
        {0,0,0,0,0,0},
    },
    player_positions = {
        {0,0,0,0,0,0},
        {0,1,0,0,0,0},
        {0,0,0,0,0,0},
    },
}
```

| Prefix | Target |
| --- | --- |
| PLAYER_ | Player characters, positively identified by Battle.Player.from |
| ENEMY_ | Spawned encounter enemies |
| ALL_ | Both sets at encounter scope; only the particular enemy in enemy.effects |
| FIELD_ | Battlefield; currently logging-only |

Each registered name carries explicit `scope` metadata in the effect
registry. The displayed prefix is an authoring convention; the runtime
resolves the exact registered name by table lookup, without the client
global `string` library or string methods. Individual enemy effects are
scoped to that enemy entry. Player/field effects in an enemy-local array
are rejected. Unknown names are logged as unregistered (unknown scope
unless an enemy-local label is available); registered placeholders retain
their intended scope. An explicit target field or index filter is not
supported; use the registered names and enemy-local list.

| Option | Description |
| --- | --- |
| name | Registered effect name |
| amount | Positive integer HP change; named numbered stat buffs have fixed amounts |
| interval_frames | Positive integer count of Local component updates; default 60, not a verified wall-clock second |
| duration | Positive number of battle turns (if the turn API works) or "battle"; absent means battle lifetime |

Same-name effects refresh duration instead of stacking. Charge, attack and
movement groups replace one another within their group; a previous group's
original value is restored when replaced or explicitly expired. Stat
effects use the supplied library's getter/setter methods behind protected
calls. Timing requires the supplied Battle.get_turn_count; if unavailable,
the timed effect is skipped. Unrecognized parameters including interval in
seconds, delay and per-index target filters are logged and not applied.

## Supported handlers and runtime status

| Names | Behavior | Evidence |
| --- | --- | --- |
| PLAYER_INVINCIBLE_FIRST_TURN, ENEMY_INVINCIBLE_FIRST_TURN, ALL_INVINCIBLE_FIRST_TURN | Block engine-mediated hit damage and pulse green during the first battle turn | Existing Runner obstacle defense rule, shipped enemy sprite APIs, ONB v2.1 turn counter |
| PLAYER_HP_BUG, ENEMY_HP_BUG, ALL_HP_BUG | Decrease HP; never reduce below 1 | HP getters/setter already used by shipped encounter code |
| PLAYER_REGEN, ENEMY_REGEN, ALL_REGEN | Increase HP up to native maximum; cannot revive a defeated actor | Same existing HP methods |
| PLAYER_ATTACK_UP_1 ... _4 | Clamp buster attack level to 5; same group replaces | Uploaded component methods; setter also present in DarkRockNM |
| PLAYER_CHARGE_UP_1 ... _4 | Clamp charge level to 5; same group replaces | Uploaded component methods; setter also present in DarkRockNM |
| PLAYER_MOVE_SPEED_LOW/MEDIUM/HIGH | Set supplied movement enum | Uploaded component methods; not confirmed in client runtime |

No live client test was performed. HP behavior, application/expiry,
group replacement and player discovery are verified with mocks only.
A missing method is caught and an EZFX PLACEHOLDER/ERROR/RESTORE_FAILED
message is emitted. Whole-battle effects are attached to battle entities;
no server persistence writes are added, and no unverified battle-end
callback is invoked. Restoration at an explicit expiry/group replacement
is implemented, while engine destruction/reset of battle-scoped stats
and movement getter semantics still need in-game verification.

Player discovery uses existing field:find_characters and Battle.Player.from
(the cast is found in DarkRockNM's DarkVulcan). Character IDs deduplicate
players. The manager tries after the spawn phase and retries through an
existing enemy's component when necessary. Ordinary effects use a
120-update discovery limit. First-turn invincibility continues through
turns 0 and 1 with bounded retries for persistent unavailable turn API
values (Scene component preferred; Local fallback). If players cannot be
resolved, it logs the unresolved effect names/targets instead of treating
friendly characters as players. This is
not a hook for direct PvP battles which bypass encounter ZIPs.

## First-turn invincibility

Use `effects = {"PLAYER_INVINCIBLE_FIRST_TURN"}` on any shared
encounter. `ENEMY_INVINCIBLE_FIRST_TURN` protects enemy characters; in
`enemy.effects` it protects only that entry. `ALL_INVINCIBLE_FIRST_TURN`
protects all applicable characters at encounter scope.

This named effect has fixed timing. A bare name or a table with
`name` and optional `duration = 1` is accepted. Other duration values,
amount and interval options are rejected. Multiple aliases on the same
actor do not stack or refresh the effect.

The ONB v2.1 `Battle.get_turn_count()` reports 0 before the first turn
and 1 during the first turn. Protection is installed only before turn 2
and blocks damage through `Battle.DefenseRule.new`, `DefenseOrder.Always`,
`judge:block_damage()` and `character:add_defense_rule()`. Reserve defense
priority 9171 for this effect; avoid assigning the same priority to another
rule on the actor. The rule checks the counter at hit time, not merely on
the next component update. The component removes the rule at turn 2,
then restores the previous sprite color mode. If the counter becomes
unavailable, the rule stops blocking; if removal fails it remains inert.

The green additive pulse uses six discrete intensities of six updates each
(36 updates total, approximately 0.6 seconds at 60 updates/s). It brightens
the existing sprite with increasing and decreasing green light, then
returns to a neutral black addition (normal sprite colors). It preserves
sprite opacity and does not darken the original palette.
The neutral phase does not expire or interrupt damage immunity.
A Battlestep component is preferred for tint and expiry, after ordinary
entity updates; Local then Scene are fallbacks. The effects manager uses Scene player-discovery
heartbeats when available. It retries discovery during turns 0 and 1
and transient unavailable turn counters, checking the documented
Field.find_characters / Field.find_entities and Battle.Player.from APIs.
A missing or persistently invalid turn counter has a bounded retry.
Tint initialization is retried for a temporarily unavailable sprite.
The rule additionally requests block_collision when the method is
available.
The tint uses the shipped `sprite:get_color_mode()`,
`sprite:set_color_mode(ColorMode.Additive)` and
`character:set_color(Color.new(r,g,b,a))` APIs. The frame-local color
naturally stops when updates cease. A tint failure is diagnosed independently
and does not disable the damage rule.

This is **damage protection**, not a guaranteed immunity to arbitrary
status effects or every scripted health write. Defense rules intercept
normal engine-mediated hits. The shared HP Bug effect explicitly skips
damage to protected actors. A custom mod calling `set_health()` directly
may bypass defense rules; terrain damage and other native HP-loss paths
must still be checked in the live client. No HP restoration loop, custom
native hook, or unverified invincibility method is used. The general
`*_INVINCIBLE` names remain logging-only placeholders.

In Nebulous Liberations the team reward automatically requests
`PLAYER_INVINCIBLE_FIRST_TURN` for the individual player's next supported
PvE encounter. See [Player Session](../../../ezlibs-custom/nebulous-liberations/liberations/player_session/index.md)
for overworld protection, phase expiry and native PvP limitations.

## Placeholders

The registry includes common offensive, defensive, visual, conditional
and status names for PLAYER_/ENEMY_/ALL_, plus FIELD_RANDOM_PANEL_CRACK,
FIELD_PANEL_REPAIR and FIELD_PANEL_POISON. These deliberately do not call
any unverified API or change the battle. Battle attack/defense multiplier
metadata is similarly logged without applying a fabricated damage hook.

Example diagnostic output:

```text
[EZFX][REQUEST] ENEMY_DAMAGE_UP target enemy:1:Mettaur encounter effect
[EZFX][PLACEHOLDER] ENEMY_DAMAGE_UP target enemy:1:Mettaur no verified engine implementation
```

## Tiled Liberation Bot Config

The Tiled generator exposes two additional optional properties:
- Battle Rank: 1–8, zero/unset inherits; server converts it to rank_override.
- Battle Effects: comma-, semicolon- or newline-separated ENEMY_ / ALL_ names,
  e.g. ENEMY_REGEN, ENEMY_DAMAGE_UP. Only the matched persistent bot
  encounter entry receives the list. Panel-only battles retain authored
  effects rather than inheriting unrelated bot effects.

No maps need to change to continue working. Regenerate the Tiled class
definitions using the existing generator before authoring the new fields.
For complex parameters use the area Lua encounter table.

## Runtime loading and diagnostics

Every individual PvE encounter request through [EzLobby](../../ezlobby/index.md)
is now provided to the participating player with the server's existing
`AssetType.DATA` and `PackageType.ENCOUNTER` enums before the native or
asynchronous battle starts. The dispatch validates ownership first, rejects
provision failures, and logs `BATTLE_ASSET_PLAYER_REQUESTED` with
`hint=DATA,ENCOUNTER`. This covers normal and named EZEncounters, Runner,
Liberation, and direct NPC/tournament encounters. Area preloads retain
their existing call signature; native PvP has no encounter ZIP to provide.
The hint identifies the selected encounter package; it does not change its
declared character dependencies or guarantee a particular download duration.

Obstacle constructors are included on demand, once per used obstacle
alias per battle. Empty obstacle matrices do not load any obstacle
scripts. Package IDs, dependency declarations, and spawn positions
are unchanged. The client console prints `[EZFX][PAYLOAD]` with the
effect name list after parser normalization and module revision 5.
The loader requires the registered scope fields and matching manager/component
revisions, falling back to the synchronized embedded factories if a
standalone module is stale or invalid.
It prints `PLAYER_FOUND`, `APPLIED`, `TINT_ACTIVE` and
`HIT_BLOCK_REQUEST` as each operation succeeds; warnings identify
unavailable APIs. These are client diagnostics, not server acknowledgements.

## Source maintenance

The shared Lua modules are also provided in
`tools/ezencounters_shared/` at the server root. Edit that source set
and keep the standalone modules and embedded factories synchronized in
all eight encounter ZIPs. The optional Windows PowerShell
`sync_modules.ps1` verifies packages and fallback markers on a dry run.
With `-Apply`, it backs up the eight archives and updates both forms,
including each package's separate random scenario fallback. Run it with
the server stopped. It is not used by the running server or client.
Do not use the earlier standalone-only sync script with these packages.
The packaging utility has not been executed on Windows in this test
environment.
