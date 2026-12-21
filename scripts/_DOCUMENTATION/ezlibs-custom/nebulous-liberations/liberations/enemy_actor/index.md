# 📄 `scripts/ezlibs-custom/nebulous-liberations/liberations/enemy_actor.lua`

[🏠 Documentation home](../../../../index.md) · [⬆ Parent folder](../index.md) · [Versus guide](../../VERSUS_LIBERATIONS.md)

Actor-specific adapters for live player-backed boss and ordinary bots.

## API

`live(e)`, `direction(e)`, `face(e,d)`, `animate(e,state,loop)`, `warp_player(e,x,y,z,d)`. A player-backed enemy carries `player_id`, receives an instantaneous native position change (zero-duration keyframe fallback only) and keeps their equipped Navi; bot-only operations are never sent to that player.

Enemy travel never uses position interpolation; attack-effect bot movement is handled separately.
