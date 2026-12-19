# 📄 `scripts/ezlibs-scripts/generate-ezlibs-tiled.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../ezlibs-scripts/generate-ezlibs-tiled.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 155 | `prop(name, typ, default, enumName)` |
| 168 | `dark_hole_members()` |
| 178 | `bot_config_members()` |
| 205 | `encounter_config_members()` |
| 1948 | `validate_schema()` |
| 1950 | `err(fmt, ...)` |
| 2017 | `strip_member(p)` |
| 2025 | `strip_class_members(members)` |
| 2033 | `build_tiled_types()` |
| 2071 | `lua_quote(s)` |
| 2075 | `serialize_value(v, indent)` |
| 2115 | `merge_member_meta(ot, p)` |
| 2125 | `build_schema_lua()` |
| 2127 | `w(s)` |
| 2168 | `md_escape(s)` |
| 2174 | `fmt_default(v)` |
| 2186 | `fmt_type(p)` |
| 2194 | `category_of(ot_name, p)` |
| 2201 | `required_of(ot_name, p)` |
| 2206 | `description_of(ot_name, p)` |
| 2211 | `conditional_of(ot_name, p)` |
| 2233 | `build_reference_md()` |
| 2235 | `w(s)` |
| 2318 | `dirname(p)` |
| 2322 | `script_dirname()` |
| 2334 | `main(output_path, pretty)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/ezlibs-scripts/json`

No literal Net event subscriptions detected.

No literal Net API references detected.

> Static source scan: 2392 lines, SHA-256 prefix `afb0740a3627759c`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
