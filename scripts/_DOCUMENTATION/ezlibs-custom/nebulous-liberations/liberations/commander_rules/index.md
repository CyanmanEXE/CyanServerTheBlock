# 📄 `scripts/ezlibs-custom/nebulous-liberations/liberations/commander_rules.lua`

[🏠 Documentation home](../../../../index.md) · [⬆ Parent folder](../index.md) · [Versus guide](../../VERSUS_LIBERATIONS.md)

Pure server-side command eligibility, legal movement through contiguous dark tiles and attack shape evaluation.

## API

`live(m,e)`, `controlled(m,e)`, `target_live(m,s)`, `vacant(m,e,x,y,z)`, `moves(m,e)` → destinations and BFS paths, `move_limit(e)`, `find_move(moves,position)` → matching legal destination, `navigate(moves,current,direction)` → next legal destination in screen-space, `preview(m,e,plan)` → cells, hittable sessions, `attacks(m,e)`, `valid_attack(m,e,plan)`. The attack runner accepts the same plan and revalidates before acting.
