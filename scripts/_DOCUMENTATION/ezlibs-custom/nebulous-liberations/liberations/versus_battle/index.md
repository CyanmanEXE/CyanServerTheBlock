# 📄 `scripts/ezlibs-custom/nebulous-liberations/liberations/versus_battle.lua`

[🏠 Documentation home](../../../../index.md) · [⬆ Parent folder](../index.md) · [Versus guide](../../VERSUS_LIBERATIONS.md)

Native PvP through shared ActivityAPI and existing Liberation Player results/exit processing.

## API

`valid_hp(value)`, `snapshot(m,p)`, `restore(m,id,allow_outside)`, `sync_boss(m)`, `outcome(a,b)`, `apply(m,s,e,a,b)`, `challenge(m,s,e)`, `tick(m,dt)`. `valid_hp` delegates to [versus_health](../versus_health/index.md), shared with the setup UI. Uses temporary, nonpersistent health and exact lobby reservation. No direct Net listener; no duplicate PvP dispatch.

A pending boss spectator camera is closed before native PvP dispatch. On return, the commander root recenters on the boss and discards stale input. Zero-HP liberators use PlayerSession paralysis and its normal pass-equivalent recovery rule; the single boss does not revive.
