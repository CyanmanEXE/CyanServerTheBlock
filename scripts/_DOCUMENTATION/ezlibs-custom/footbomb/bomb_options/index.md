# 📄 `scripts/ezlibs-custom/footbomb/bomb_options.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../ezlibs-custom/footbomb/bomb_options.lua)

Each entry names a selectable ball skin and its asset basename under
`/server/assets/net-game-footbomb/bombs/`. The same texture and animation
files provide Preview, Small-Bomb and Big-Bomb states. The kicker's skin
is used for both bomb sizes; an NPC kicker uses the human participant's
selected skin. The controller selects the state before actor spawn and
preserves it throughout flight and catch. Existing animation assets need
no modification.
