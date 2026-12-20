# 📄 `dark_hole_spawns.lua`

[🏠 Documentation home](../../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../../ezlibs-custom/nebulous-liberations/liberations/dark_hole_spawns.lua)

## Purpose

Pure Lua placement planner for Dark Holes and Dark Hole Buffed Viruses.
No ONB engine calls or asynchronous behavior. The mission supplies its
existing walkability and occupancy predicate.

## API

| Function | Description |
|---|---|
| `direction(value)` | Validates one of eight isometric directions; defaults to Down. |
| `tile_key(x, y, z)` | Returns a key for the floored tile and floor. |
| `candidates(position, direction, can_spawn)` | Returns legal adjacent destinations, starting with the preferred direction if legal, then alternating around the compass. |
| `plan(entries, can_spawn)` | Returns a table keyed by the input entries and an object-ID-ordered entry list. Allocates distinct legal tiles and searches for reassignment paths if holes compete for space. |

Each queue entry provides `source_object_id`, `position = {x, y, z}`,
and `direction`. Each candidate provides `x`, `y`, `z`, `key`,
`direction`, and `preferred`. An unassigned entry has no result; do not
force it onto the source hole or across floors.

`can_spawn(x, y, z)` is a function returning whether this location is
permitted by the current mission. During initialization the mission reserves
player Spawn Points and boss positions. At runtime it checks active
liberators as well as enemies.

The planner prefers the authored tile, but may move a flexible hole to
another legal neighbor if that is necessary to place more viruses.
The actual bot creation remains in `instance.lua`, using the original
template, source panel, HP, scale, rank, effects and encounter configuration.
