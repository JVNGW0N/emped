# EMPED: Behavior Spec (`GAME.md`)

**Spec Style:** Inspired by the `rea-games` deterministic behavior-spec format (`GAME.md`) — written **100% clean-room** for **EMPED** (Godot 4.7, Forward+, Jolt Physics).
**Design Lineage:** Original 3D quarter-view brawler combining **classic arena-brawler combat** (14-slot move table, double-tap dash attacks, directional guard & counter, 5 core stats, accessory-driven movesets, ring-out & field-item chaos) with **hybrid tag-brawler mechanics** (tactical style tag-combos, charge strikes, down-attack/ukemi).
**IP & Clean-Room Boundary:** Zero third-party art, audio, names, binaries, or proprietary code are copied or vendored. All constants, formulas, scripts, and assets are original to `JVNGW0N/emped`.

---

## 1. What Is Specified & Verified

This document is the single source of truth for EMPED's combat rules, frame timings, input resolution, physics constants, and regression test cases.
Every combat change in `scripts/` must stay aligned with this spec and pass the headless Godot verification suite (`tests/verify_combat.gd`, planned in Phase 0/1).

### Target Architecture Mapping
- **Engine:** Godot 4.7 (`60 Hz` fixed physics tick, `dt = 1/60 ≈ 0.01667s`, Jolt Physics 3D)
- **Entry Scene:** `res://main.tscn` (`MainGame`)
- **Core Combatant:** `scripts/fighter_base.gd` (to be modularized into Movement / Combat / Stats / Visuals)
- **Data Tables:** `scripts/character_style_data.gd` (migrating to Godot `Resource` `.tres` files in Phase 2)

---

## 2. State That Is Compared (Deterministic Verification Schema)

For automated headless verification cases (`inputs` → step `dt = 1/60` → `trace`), each fighter snapshot compares:

| Field | Type / Unit | Description |
|---|---|---|
| `pos` | `Vector3` (`m`) | World position `(x, y, z)` |
| `vel` | `Vector3` (`m/s`) | Linear velocity `(vx, vy, vz)` |
| `kb_vel` | `Vector2` (`m/s`) | Residual horizontal knockback `(kx, kz)` |
| `facing` | `Vector2` (unit) | Normalized XZ facing vector |
| `state` | `enum` | Current FSM state (`IDLE`, `MOVE`, `DASH`, `BRAKE`, `ATTACK`, `CHASE_DASH`, `GUARD`, `COUNTER`, `STUNNED`, `DOWNED`, `DEAD`) |
| `status_bits` | `int` (bitmask) | Active context flags (`STAND`, `WALK`, `RUN`, `BRAKE`, `AIR`, `AIM`, `GUARD`, `DOWN`) |
| `active_slot` | `String` | Active technique slot ID (e.g. `W_s`, `D_b`, `A_x`, `J_x`, `COUNTER`, `""`) |
| `hp` / `mp` | `float` | Current HP (`0..max_hp`) and MP (`0..max_mp`) |
| `stocks` | `int` | Remaining match lives (`0..3`) |
| `hitstun_t` | `float` (`s`) | Remaining stun / downed timer |
| `invuln_t` | `float` (`s`) | Remaining invulnerability timer |
| `held_item` | `String` | Held field item ID + durability |

---

## 3. Constants

### 3.1 Arena & World Physics (Current Baseline + Target)
| Constant | Value | Unit | Notes |
|---|---|---|---|
| `PHYSICS_HZ` | `60` | `Hz` | Fixed `_physics_process` step (`dt = 1/60 s`) |
| `GRAVITY` | `22.0` | `m/s²` | Standard downward acceleration |
| `ARENA_HALF_X` | `11.0` | `m` | Main slab X bounds `[-11.0, +11.0]` (open East/West ring-out edges) |
| `ARENA_HALF_Z` | `8.0` | `m` | Main slab Z bounds `[-8.0, +8.0]` (North railed, South 11m open gap) |
| `RING_OUT_Y` | `-8.0` | `m` | Instant Ring-Out threshold (`pos.y < -8.0`) |
| `RESPAWN_DELAY` | `1.5` | `s` | Delay after KO/Ring-Out before center drop at `y = 6.5` |
| `RESPAWN_INVULN` | `2.0` | `s` | Blinking invulnerability after respawn |
| `MATCH_STOCKS` | `3` | count | Default lives per fighter |

### 3.2 Movement, Dash & Knockback
| Constant | Value | Unit | Notes |
|---|---|---|---|
| `BASE_WALK_SPEED` | `7.2` | `m/s` | Scaled by `SPD` stat multiplier |
| `BASE_DASH_SPEED` | `11.5` | `m/s` | Triggered via double-tap direction (`≤ 0.28s`) or hold `Shift` |
| `DOUBLE_TAP_WINDOW` | `0.28` | `s` | Max interval between two taps of same cardinal direction |
| `DASH_BRAKE_TIME` | `0.18` | `s` | Brief slide (`BRAKE` state) when releasing dash |
| `BASE_JUMP_VEL` | `11.2` | `m/s` | Scaled by `JMP` stat multiplier |
| `KB_FRICTION_GROUND` | `24.0` | `m/s²` | Ground horizontal knockback decay (`v = 12.0 m/s` → `3.0m` slide) |
| `KB_FRICTION_AIR` | `5.0` | `m/s²` | Reduced air drag so launchers & ring-out trajectories carry cleanly |
| `STANDARD_PUSH_KB` | `12.0` | `m/s` | Combo ender knockback (`~3.0m` ground slide) |
| `STANDARD_FINISHER_KB` | `16.0` | `m/s` | Heavy finisher knockback (`~5.3m` ground slide) |

### 3.3 Core 5-Stat System (`1..10`, Baseline `5`)
Accessories add signed stat deltas (`STR`, `TEC`, `SPD`, `JMP`, `DEF`) on top of the active Style's base stats (clamped `1..10`):

| Stat | Effect Formula (Baseline `5` = `1.00x`) |
|---|---|
| `STR` | Damage multiplier: `0.60 + 0.08 * STR` (`STR 5 = 1.00x`, `STR 10 = 1.40x`) |
| `TEC` | Soft lock-on / aim radius (`4.0 + 0.5 * TEC` m) + projectile accuracy/tracking |
| `SPD` | Walk/dash speed multiplier: `0.75 + 0.05 * SPD` (`SPD 5 = 1.00x`, `SPD 10 = 1.25x`) |
| `JMP` | Jump velocity multiplier: `0.85 + 0.03 * JMP` (`JMP 5 = 1.00x`, `JMP 10 = 1.15x`) |
| `DEF` | Incoming damage multiplier: `1.25 - 0.05 * DEF` (`DEF 5 = 1.00x`, `DEF 10 = 0.75x`) |

### 3.4 Combat Feel, Guard & Resources
| Constant | Value | Unit | Notes |
|---|---|---|---|
| `HITSTOP_LIGHT` | `0.04` | `s` | Freeze-frame hitstop on weak hits (~2–3 frames) |
| `HITSTOP_HEAVY` | `0.08` | `s` | Freeze-frame hitstop on strong/finisher/counter hits (~5 frames) |
| `GUARD_FRONT_COS` | `0.0` | dot | Front 180° cone (`dot(facing, to_attacker) >= 0.0`); back attacks bypass guard |
| `GUARD_DMG_MULT` | `0.20` | ratio | Chip damage taken through guard (never KOs on chip unless Guard Broken) |
| `GUARD_KB_H_MULT` | `0.15` | ratio | Horizontal knockback reduction on guard |
| `GUARD_COUNTER_WINDOW` | `0.22` | `s` | Post-block window where pressing `C` or `X` triggers invincible Guard Counter (`15 MP`) |
| `COMBO_CHAIN_WINDOW` | `0.72` | `s` | Max delay after move recovery to continue `C` / `X` chain |
| `INPUT_BUFFER_CANCEL` | `0.45` | ratio | Buffered `C`/`X` cancels recovery at `45%` completion |
| `CHASE_WINDOW` | `0.90` | `s` | Window after `opens_chase` hit to dash-chase (`C`) |
| `DOWNED_DURATION` | `1.10` | `s` | Floor knockdown duration; pressing `Space` at landing triggers Ukemi tech-roll |
| `MP_START_RATIO` | `0.50` | ratio | Match start MP (`50%`); respawn minimum MP (`35%`) |
| `MP_GAIN_WEAK` / `STRONG` | `+3` / `+6` | MP | MP restored per landed hit |
| `MP_COST_SPECIAL` | `25` | MP | Ground / Dash / Air Special (`Z` / `X+C`) |
| `MP_COST_COUNTER` | `15` | MP | Guard Counter cost |

---

## 4. 14-Slot Technique Architecture (GetAmped-Inspired Clean-Room Contract)

Every Style provides a complete base 14-slot move table. Equipping an **Accessory** overrides **only the slots it defines** (and falls back cleanly to the base Style if MP is insufficient for an MP-gated slot).

### 4.1 Status Bitmask & Lookup Priority
Technique resolution checks slots in strict priority order against the fighter's current `status_bits`:
- `STAND (1)`, `WALK (2)`, `RUN/DASH (4)`, `BRAKE (8)`, `AIR (16)`, `AIM (32)`, `GUARD (64)`, `DOWN (128)`

| Slot ID | Input | Required Status | Role & Target Power Budget |
|---|---|---|---|
| `W_s` → `W_ss` → `W_sss` | `C` → `C` → `C` | `STAND \| WALK` | Fast jab/hook chain (`4~8` per hit; ender `9~13`, `opens_chase`) |
| `W_b` → `W_bb` | `X` → `X` | `STAND \| WALK` | Heavy strike / launcher (`9~15`, `opens_chase` or heavy knockback) |
| `D_s` | `Dash + C` | `RUN` | Fast dash poke / shoulder check (`9~12`) |
| `D_b` | `Dash + X` | `RUN` | High-knockback dash tackle / ring-out kick (`11~15`) |
| `J_s` | `Air + C` | `AIR` | Quick air kick / kunai (`8~12`) |
| `J_b` | `Air + X` | `AIR` | Dive kick / downward slam with `on_land` trigger (`12~16`) |
| `A_s` | `Aim + C` | `AIM` (grounded) | Accessory signature light / projectile (`10~18`) |
| `A_b` | `Aim + X` | `AIM` (grounded) | Accessory signature heavy / AoE / beam (`14~24`) |
| `A_x` | `Z` (or `X+C`) | `STAND \| WALK \| AIM` | Ground Special (`20~30` total, `25 MP`, super-armor/invuln startup) |
| `D_x` | `Dash + Z` | `RUN` | Dash Special — rush/chase burst (`20~28`, `25 MP`) |
| `J_x` | `Air + Z` | `AIR` | Air Special — meteor drop / dive AoE (`20~28`, `25 MP`, `on_land`) |
| `COUNTER` | `Guard Hit + C/X` | `GUARD` (within `0.22s` of block) | Invincible knockback counter (`12~16`, `15 MP`) |
| `GRAB` *(Phase 1)* | `C + V` or `F` | `STAND \| WALK` (≤ `1.6m`) | Directional throw bypassing guard (`12`, strong ring-out KB) |
| `TAG_CANCEL` *(Hybrid)* | `F1 / F2 / F3` | Neutral or on-hit (`1.5s` CD) | Lost Saga-style live style switch combo extension (blocked while `STUNNED`/`DOWNED`) |

### 4.2 Hit Reaction Types (`HitReaction`)
- `LIGHT_STUN`: Short stagger (`0.30~0.40s`), comboable.
- `LAUNCH`: High vertical lift (`vy ≥ 9.5 m/s`), opens air juggle & chase window.
- `KNOCKBACK`: High horizontal slide (`kb_horiz ≥ 12.0 m/s`), ring-out threat.
- `KNOCKDOWN`: Floors target into `DOWNED` state on landing (`on_land` bounce + `ukemi` window).
- `BURN` / `FREEZE` / `SHOCK`: Elemental reactions (`FREEZE`/`SHOCK` grant brief anti-infinite hit immunity after trigger).

---

## 5. Order of Operations in One Physics Step (`dt = 1/60 s`)

Every `_physics_process(dt)` tick executes in deterministic order:

1. **Hitstop Freeze:** If `hitstop_timer > 0`, decrement timer and skip movement/animation/attack progression for this tick.
2. **Timers & Cooldowns:** Decrement `invuln_timer`, `combo_reset_timer`, `chase_window_timer`, `guard_counter_window`, `tag_cooldown`, `double_tap_timer`.
3. **Input Sampling & State Transitions:**
   - Check Guard hold / release (`V`) and Guard Counter (`C`/`X` during `guard_counter_window`).
   - Check Style/Accessory switch (only allowed in `IDLE`/`MOVE`/`DASH`, or on-hit cancel once hybrid tag is active — **never** while `STUNNED`/`DOWNED`/`DEAD`).
   - Check Attack priority on `C`: `(1) Pickup FieldItem ≤ 1.5m` → `(2) Throw Bomb` → `(3) Bat Swing` → `(4) Chase Follow-up` → `(5) 14-Slot Lookup`.
   - Check Attack priority on `X`: `(1) Throw Held Item` → `(2) 14-Slot Lookup`.
   - Check Jump (`Space`) — also checks Ukemi tech-roll if landing from `KNOCKDOWN`.
   - Update double-tap direction detector (`IDLE`/`MOVE` → `DASH`).
4. **Attack / Chase / Throw Phase Progression:**
   - Advance `windup` → `active` → `recovery` (scaled by `1 / atk_speed_mult`).
   - Trigger multi-hit stages evenly across `[0.0, 1.0)` (stage `i` fires when `active_progress >= float(i) / total_hits` — fixing the off-by-one bug).
   - Execute buffered input cancel at `recovery_progress >= 0.45`.
   - On `AIR` dive moves with `on_land`, fire landing shockwave & transition to recovery on `is_on_floor()`.
5. **Physics Integration & Collision (`move_and_slide`):**
   - Apply gravity (`GRAVITY`, or reduced hover gravity for Esper `air_c`, or `0` during `CHASE_DASH`).
   - Decay `knockback_vel` toward `0` using `KB_FRICTION_GROUND` or `KB_FRICTION_AIR`.
   - Blend movement + knockback velocity and call `move_and_slide()`.
6. **Hitbox Evaluation & Damage Resolution:**
   - Resolve melee/AoE hits against fighters outside `invuln_timer > 0`.
   - Apply directional guard check (`dot(victim.facing, to_attacker) >= 0.0`).
   - Apply stat-scaled damage, knockback vector, `HitReaction`, MP gain, hitstop, and camera shake.
7. **KO & Ring-Out Check:**
   - If `hp <= 0` → `KO!` (`reason = "K.O.!"`).
   - Else if `pos.y < RING_OUT_Y` → `RING OUT!` (`reason = "RING OUT!"`).
   - Deduct 1 stock, emit `ko_or_ringout`, schedule `1.5s` respawn or match end.

---

## 6. Known Prototype Bugs & Quirks to Fix First (Phase 0)

| # | Location | Current Bug | Required Spec Behavior |
|---|---|---|---|
| B1 | `scripts/fighter_base.gd:793-796` | `flame_rush` checks `floor(progress * 4) > stage` (starts at `0`), firing only 3 light hits and never triggering the 4th explosive finisher. | Fire stages `0, 1, 2, 3` cleanly across `active_progress` so hit #4 always lands the explosive knockback finisher. |
| B2 | `scripts/field_item.gd:89-91` | Items clamp `y` to hardcoded `0.45`, clipping straight through elevated side platforms (`y = 1.9`). | Raycast downward against arena static layer (`mask = 1`) and rest at `hit_y + 0.45`. |
| B3 | `scripts/fighter_base.gd:661-674` | Esper's `c_chase` zeros `_chase_window_timer` without clearing `_chase_target`. | Clear `_chase_target = null` immediately on chase consumption. |
| B4 | `scripts/player.gd:13-22` | `F1–F3` / `1–2` can swap mid-`ATTACK`, mid-`STUNNED`, or mid-`CHASE_DASH`. | Gate swaps to `IDLE`/`MOVE`/`DASH` (and later deliberate on-hit Tag Cancel with cooldown). |

---

## 7. Not Modelled Yet (Explicitly Deferred)

- **3D Skeletal Animations & Bone Hitboxes:** Currently primitive capsule/box visuals (`VisualRoot`); deferred to Phase 3 (`Skeleton3D + AnimationTree`).
- **Online Rollback / State-Sync Netcode:** Currently local single-process 1v1; deterministic tick design in §5 prepares for Phase 6 multiplayer.
- **Audio Assets:** SFX/BGM hooks will attach to hit/guard/dash/KO events in Phase 1/3.

---

## 8. Verification Cases (Planned Headless Test Suite: `tests/verify_combat.gd`)

1. `case_flame_rush_4hits`: Execute Flame Gauntlet `Z` against dummy at `1.8m` → assert **4 hits** including explosive finisher (`kb_horiz >= 15.0`).
2. `case_item_platform_landing`: Spawn `FieldItem` over elevated platform `(7.5, 4.0, 0.0)` → step 60 ticks → assert `pos.y ≈ 2.35` (rests on platform, does not clip to `0.45`).
3. `case_double_tap_dash_and_attacks`: Tap `Right` twice within `0.20s` → assert `state == DASH` → press `C` / `X` → assert `active_slot == "D_s"` / `"D_b"`.
4. `case_directional_guard_and_counter`: Victim guards facing East (`+X`); hit from East reduces dmg to `20%` and opens `guard_counter_window`; hit from West bypasses guard completely.
5. `case_ring_out_and_stock_decrement`: Knock dummy past `x > 11.0` until `pos.y < -8.0` → assert `stocks` decrements by `1` and `ko_or_ringout("RING OUT!")` fires.
6. `case_swap_blocked_during_stun`: Attempt `F2` swap while `STUNNED` → assert style remains unchanged.

