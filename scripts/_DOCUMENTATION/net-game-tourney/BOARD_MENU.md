# 🏆 Tournament board menu

[🏠 Documentation home](../index.md) · [Tournament guide](readme.md)

The board menu is a live MenuAPI view of tournament registration, not a social party browser. `board-menu.lua` polls every 0.2 seconds and refreshes changed rows while preserving selection. Registration and launch remain owned by `tournament-manager.lua` and EzLobby. The roster appears above actions, is nonselectable, uses one column for up to four members and two columns for larger rosters. Host names carry ` *`. The menu uses 180 virtual-pixel width, up to nine visible rows, `fit_all_rows=true`, and scrollbar-backed art; roster rows do not scroll independently. Confirm revalidates the selected action against the current roster and scope. Cancel or invalid scope closes the view.

[Board menu source](board-menu/index.md) · [Manager source](tournament-manager/index.md) · [Activity API](../PARTY_API.md)
