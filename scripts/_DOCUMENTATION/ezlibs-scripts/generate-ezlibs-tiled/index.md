# 📄 `scripts/ezlibs-scripts/generate-ezlibs-tiled.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../ezlibs-scripts/generate-ezlibs-tiled.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 155 | `prop(name, typ, default, enumName)` |
| 168 | `dark_hole_members()` |
| 178 | `bot_config_members()` |
| 207 | `encounter_config_members()` |
| 1952 | `validate_schema()` |
| 1954 | `err(fmt, ...)` |
| 2021 | `strip_member(p)` |
| 2029 | `strip_class_members(members)` |
| 2037 | `build_tiled_types()` |
| 2075 | `lua_quote(s)` |
| 2079 | `serialize_value(v, indent)` |
| 2119 | `merge_member_meta(ot, p)` |
| 2129 | `build_schema_lua()` |
| 2131 | `w(s)` |
| 2172 | `md_escape(s)` |
| 2178 | `fmt_default(v)` |
| 2190 | `fmt_type(p)` |
| 2198 | `category_of(ot_name, p)` |
| 2205 | `required_of(ot_name, p)` |
| 2210 | `description_of(ot_name, p)` |
| 2215 | `conditional_of(ot_name, p)` |
| 2237 | `build_reference_md()` |
| 2239 | `w(s)` |
| 2322 | `dirname(p)` |
| 2326 | `script_dirname()` |
| 2338 | `main(output_path, pretty)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/ezlibs-scripts/json`

No literal Net event subscriptions detected.

No literal Net API references detected.

> Static source scan: 2396 lines, SHA-256 prefix `057719ef017ed898`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
