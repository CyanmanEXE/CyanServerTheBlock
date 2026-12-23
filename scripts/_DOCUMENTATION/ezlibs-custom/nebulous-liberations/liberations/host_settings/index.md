# 📄 `scripts/ezlibs-custom/nebulous-liberations/liberations/host_settings.lua`

[🏠 Documentation home](../../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../../ezlibs-custom/nebulous-liberations/liberations/host_settings.lua) · [Versus guide](../../VERSUS_LIBERATIONS.md)

## Host setup

`open(player_id, opts, on_done)` opens the guarded four-row Liberation Setup menu. Its local draft is not a second lobby or party registry. In PvP, Left/Right adjusts Boss Max HP and Liberator Max HP in the selected increment (1, 10, 100 or 1000; initial increment 100). A on either HP row opens the [MenuAPI digit editor](../../../../net-games/menuAPI/number_editor/index.md). Manual values range from 1 to 9999; quick adjustments snap to the next or previous multiple of the selected increment and clamp at the two endpoints rather than wrap. For a 100 HP increment, increasing from 1 goes to 100, decreasing from 9999 goes to 9900, and an off-grid value of 155 goes to 200 or 100. Precise values entered with A remain unchanged until the host uses quick adjustment.

Map values are resolved from the mission's corresponding Versus HP properties, then the authored boss configuration/template or each liberator's individual effective maximum HP. `Map N` denotes an inherited map/authored value, `Map HP` an authored value that could not be resolved before launch, and `Own HP` individual player maximum HP. These are previews, not overrides. Editing from an inherited value starts from the resolved value; if no preview exists, the liberator editor uses the host's available effective max HP, or 100 as the numeric editing seed (not as an applied default). Reset Map Defaults clears both overrides. Cancel discards all draft changes.

| Option | Purpose |
|---|---|
| `mission` | Base mission area ID |
| `allow_pve`, `allow_pvp` | Available modes; only allowed modes may be selected |
| `initial` | Existing `mode`, `boss_hp`, `liberator_hp` |
| `edit_only` | Lock mode to PvP, show Apply Settings instead of Choose Teams |
| `parent` | Exact active MenuAPI state for a live lobby edit; omit for root setup |
| `is_current` | Validity predicate (area/party revision or exact waiting lobby) |
| `defaults` | Optional read-only result from `defaults(mission)` |
| `selection_memory` | Optional caller-owned MenuAPI bookmark for a closed/reopened setup list; the stacked digit editor already retains its parent |

Completion receives `(settings, reason)` after close; settings are nil unless confirmed and still valid. Only `mode` and optional numeric `boss_hp` and `liberator_hp` are returned, never the presentation labels or HP increment. PvE hides the versus-only fields and shows Ready Check instead of Choose Teams; it returns no HP overrides. The caller owns admission, publication and launch. In a live team lobby, only the host can open this editor. Applying changed HP uses ActivityAPI.set_settings and requires every member to ready again; unchanged settings or Cancel retain previous readiness.

`defaults(mission_area_id)` reads the same map/config/template max HP sources used at boss spawn without creating bots. `label(key, value, defaults)` formats either a manual override or its inherited source for UI.
