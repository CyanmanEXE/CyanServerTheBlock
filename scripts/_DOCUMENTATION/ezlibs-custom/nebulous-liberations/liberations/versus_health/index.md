# 📄 `scripts/ezlibs-custom/nebulous-liberations/liberations/versus_health.lua`

[🏠 Documentation home](../../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../../ezlibs-custom/nebulous-liberations/liberations/versus_health.lua)

Pure shared health validation. `MIN = 1`, `MAX = 9999`; `valid_hp(value)` returns a validated whole number (including a numeric string) or nil. The host settings and `versus_battle.valid_hp` use this same function. There are no imports, Net listeners, or persisted state.
