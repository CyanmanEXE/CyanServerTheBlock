# 📄 `scripts/ezlibs-scripts/ezusers.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../ezlibs-scripts/ezusers.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 65 | `async(p)` |
| 70 | `await(v)` |
| 75 | `deep_copy(orig)` |
| 91 | `get_safe_secret(player_id)` |
| 100 | `get_role(player_id)` |
| 115 | `assign_role(player_id, role)` |
| 135 | `get_user_permissions(player_id)` |
| 151 | `set_user_permission(player_id, permission_path, value)` |
| 187 | `reset_user_permissions(player_id)` |
| 201 | `has_permission(player_id, permission_path)` |
| 232 | `check_password_and_grant_admin(player_id, password_attempt)` |
| 245 | `add_role(role_name, permission_table)` |
| 252 | `update_permissions(role_name, permission_updates)` |
| 270 | `handle_player_join(player_id)` |
| 295 | `handle_player_disconnect(player_id)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/logger/logger`, `scripts/ezlibs-scripts/helpers`, `scripts/ezlibs-scripts/ezmemory`, `scripts/ezlibs-scripts/sha256`, `scripts/ezlibs-scripts/ezconfig`, `scripts/ezlibs-scripts/object_registry`, `scripts/ezlibs-scripts/eztriggers/eztriggers`

No literal Net event subscriptions detected.

No direct Net API references detected.

> Static source scan: 346 lines, SHA-256 prefix `a99532b17326369c`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
