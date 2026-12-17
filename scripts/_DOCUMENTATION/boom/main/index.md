# 📄 `scripts/boom/main.lua`

[🏠 Documentation home](../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../boom/main.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 10 | `warn(message)` |
| 16 | `cleanstr(value)` |
| 25 | `parse_attributes(line, convert_numbers, frame_rate)` |
| 71 | `valid_state(animation, state_name, operation)` |
| 81 | `make_animation(version)` |
| 83 | `animation.get_state(self, name)` |
| 89 | `animation.get_frame(self, name, frame_index)` |
| 97 | `animation.get_point(self, name, frame_index, label)` |
| 105 | `animation.duration(self, name)` |
| 115 | `animation.get_duration(self, name)` |
| 116 | `animation.refresh(self, name)` |
| 122 | `animation.update(self, name, seconds)` |
| 143 | `read_lines(path)` |
| 161 | `parse_v20(lines, path)` |
| 196 | `parse_v25(lines, path)` |
| 236 | `boom.load(path)` |

## 🔗 Dependencies and runtime integration

No literal `require` imports detected.

No literal Net event subscriptions detected.

No direct Net API references detected.

> Static source scan: 252 lines, SHA-256 prefix `17ef6279a1af153d`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
