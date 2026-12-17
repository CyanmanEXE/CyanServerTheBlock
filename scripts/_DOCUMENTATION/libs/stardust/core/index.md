# 📄 `scripts/libs/stardust/core.lua`

[🏠 Documentation home](../../../index.md) · [⬆ Parent folder](../index.md) · [Source](../../../../libs/stardust/core.lua)

## Source-declared functions

| Line | Signature |
|---:|---|
| 37 | `linear(x)` |
| 38 | `square(x)` |
| 39 | `cubic(x)` |
| 42 | `vec_one()` |
| 49 | `vec_zero()` |
| 56 | `ensure_val_or(c, val)` |
| 64 | `ensure_vector_or(v, val)` |
| 80 | `ensure_config(c)` |
| 102 | `resolve_mode(m)` |
| 110 | `system(opts)` |
| 133 | `lerp_scalar(w, s1, s2)` |
| 139 | `lerp_integer(w, s1, s2)` |
| 143 | `lerp_vec(w1, w2, v1, v2)` |
| 150 | `rand_scalar(s1, s2)` |
| 154 | `rand_vec(v1, v2)` |
| 158 | `respawn(sys, p)` |
| 253 | `tick_ani(sys, p)` |
| 317 | `t.config(self, opts)` |
| 336 | `t.spawn(self, a, b)` |
| 343 | `t.frames(self, a, b)` |
| 350 | `t.start_x(self, a, b)` |
| 357 | `t.start_y(self, a, b)` |
| 364 | `t.vel_x(self, a, b, mode)` |
| 373 | `t.vel_y(self, a, b, mode)` |
| 382 | `t.acc_x(self, a, b, mode)` |
| 391 | `t.acc_y(self, a, b, mode)` |
| 400 | `t.scl_x(self, a, b, mode)` |
| 409 | `t.scl_y(self, a, b, mode)` |
| 418 | `t.ach(self, a, b, mode)` |
| 427 | `t.rch(self, a, b, mode)` |
| 436 | `t.gch(self, a, b, mode)` |
| 445 | `t.bch(self, a, b, mode)` |
| 454 | `t.fco_x(self, a, b)` |
| 461 | `t.fco_y(self, a, b)` |
| 468 | `t.delay(self, a, b)` |
| 476 | `t.limit(self, limit)` |
| 481 | `t.rand_fco(self)` |
| 485 | `t.rand_acc(self)` |
| 489 | `t.rand_vel(self)` |
| 493 | `t.rand_pos(self)` |
| 497 | `t.rand_scl(self)` |
| 501 | `t.rand_cnt(self)` |
| 505 | `t.rand_rot(self)` |
| 510 | `t.rand_ach(self)` |
| 514 | `t.rand_rch(self)` |
| 518 | `t.rand_gch(self)` |
| 522 | `t.rand_bch(self)` |
| 526 | `t.rand_spn(self)` |
| 530 | `t.rand_del(self)` |
| 534 | `t.tick(self)` |
| 566 | `t.apply(self, force)` |
| 576 | `t.build(self)` |
| 584 | `t.destroy(self)` |
| 588 | `t.gen(self, count)` |
| 606 | `t.for_each(self, fn)` |

## 🔗 Dependencies and runtime integration

No literal `require` imports detected.

Net event subscriptions: `tick`

Net API references: `on`

> Static source scan: 625 lines, SHA-256 prefix `6c40813631039890`. Named declarations include internal helpers; they are not necessarily public exports. Dynamic imports and multiline declarations may not be captured.
