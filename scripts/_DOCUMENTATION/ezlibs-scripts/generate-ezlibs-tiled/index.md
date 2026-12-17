# 📄 `scripts/ezlibs-scripts/generate-ezlibs-tiled.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../ezlibs-scripts/generate-ezlibs-tiled.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 152 | `prop(name, typ, default, enumName)` |
| 165 | `dark_hole_members()` |
| 175 | `bot_config_members()` |
| 201 | `encounter_config_members()` |
| 1944 | `validate_schema()` |
| 1946 | `err(fmt, ...)` |
| 2013 | `strip_member(p)` |
| 2021 | `strip_class_members(members)` |
| 2029 | `build_tiled_types()` |
| 2067 | `lua_quote(s)` |
| 2071 | `serialize_value(v, indent)` |
| 2111 | `merge_member_meta(ot, p)` |
| 2121 | `build_schema_lua()` |
| 2123 | `w(s)` |
| 2164 | `md_escape(s)` |
| 2170 | `fmt_default(v)` |
| 2182 | `fmt_type(p)` |
| 2190 | `category_of(ot_name, p)` |
| 2197 | `required_of(ot_name, p)` |
| 2202 | `description_of(ot_name, p)` |
| 2207 | `conditional_of(ot_name, p)` |
| 2229 | `build_reference_md()` |
| 2231 | `w(s)` |
| 2314 | `dirname(p)` |
| 2318 | `script_dirname()` |
| 2330 | `main(output_path, pretty)` |

## 🔗 Dependencies and runtime integration

Literal imports: `scripts/ezlibs-scripts/json`

No literal Net event subscriptions detected.

No direct Net API references detected.

> Static source scan: 2388 lines, SHA-256 prefix `6339370af800c035`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
