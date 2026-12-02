# EMPED VFX-Hitbox 1:1 Synchronization & 6-Element Battle VFX Specification

## 1. Hitbox <-> VFX Single Source of Truth (`FighterBase._get_move_hitbox_metrics`)

All windup telegraphs, active hit detection queries (`_perform_melee_check`, `_perform_aoe_at`, `_perform_line_pierce`), and 3D combat VFX derive from a single authoritative metric table and formula in `scripts/fighter_base.gd`.

### Exact Mathematical Alignment Formulas

1. **Melee Circle (`_perform_melee_check(radius)`)**
   - Ground truth hit check (`fighter_base.gd`):
     - `center_offset = raw_radius * 0.55`
     - `hit_origin = attacker.global_position + (0, 0.9, 0) + facing_dir * center_offset`
     - Hit condition: `hit_origin.distance_to(target_torso) <= eff_radius`, where `eff_radius = raw_radius * 0.72 + 0.5`
     - Forward reach boundary from attacker origin: `reach_len = center_offset + eff_radius = raw_radius * 1.27 + 0.5`
     - Lateral half-width: `half_width = eff_radius`
   - Exact VFX Geometry Match (`VfxHelper.spawn_elemental_attack_vfx` / `spawn_slash_arc_exact` / `spawn_shockwave_ring_exact`):
     - `_get_slash_ribbon_mesh()` outer blade radius is `outer_r = 1.34`.
     - Placing slash root at `hit_center = waist_origin + dir * center_offset` with final XZ scale `arc_end_s = eff_radius / 1.34` puts the outer crescent edge **strictly on the `eff_radius` circle** (front tip = `reach_len`, lateral envelope = `±eff_radius`).
     - Ground shockwave torus (`_get_unit_torus()`, `outer_radius = 1.0`) terminates at exact `eff_radius` at `hit_center` floor projection.
     - Directional shock cone (`_get_unit_shock_cone()`, `height = 1.0`) spans `[+center_offset .. -eff_radius]` (total length = `reach_len`).

2. **AoE / Radial Slam (`_perform_aoe_at(center, radius)`)**
   - Ground truth: spherical/radial hit radius `R = eff_radius` around `center` (`aim`, `front_offset`, or `self`).
   - Exact VFX Calibration:
     - `spawn_ground_telegraph`: `diam = 2.0 * R`.
     - `spawn_shockwave_ring_exact`: `start_radius * end_scale == R`.
     - `spawn_flame_pillar`: `_get_helix_ribbon_mesh()` outer radius is `1.24`; calibrated scale `R / 1.24` keeps helix flames flush at `R`, and internal base shockwave uses `spawn_shockwave_ring_exact(..., R)`.
     - `spawn_haki_lightning`: bolt scales clamped to `(0.72..0.94) * R / 1.08` so peak bolt reach `<= R`, with `spawn_shockwave_ring_exact(..., R)`.
     - `spawn_dragon_twister`: multi-tier torus expansion peaks at `1.62 * param_r`, so callers pass `R * 0.62`.
     - `spawn_ice_spikes`: spike scatter clamped to `[0.65 .. max(0.85, R - 0.32)]` + exact ring `R`.

3. **Line-Pierce Beams & Stretching Limbs (`_perform_line_pierce(length, half_width)`)**
   - Ground truth: `along in [-0.3, length]` from `global_position`, `perp <= half_width`.
   - Exact VFX Calibration:
     - Compute forward emit offset `fwd_off = clamp((emit_origin - global_position).dot(dir), 0.0, length * 0.5)`.
     - Visual beam length `vis_len = max(0.8, length - fwd_off)` so beam tip terminates strictly at `global_position + dir * length`.
     - `spawn_energy_beam`: outer cylinder radius peaks at `1.15 * 1.05 * rad = 1.207 * rad` -> caller passes `half_width / 1.20`. Burn decals scaled to `rad * 1.15`.
     - `spawn_final_spark_beam`: outer cylinder peaks at `1.066 * rad` -> caller passes `half_width / 1.07`.
     - `spawn_rubber_arm`: extending cylinder stops at `max(0.35, vis_len - fist_radius)` so the fist sphere tip stops flush at `length`.
     - `spawn_magma_fist`: fist sphere stops at `vis_len - fist_radius` so front edge terminates flush at `length`.

---

## 2. Before vs. After Hitbox Sync Audit Summary

| Move / Effect | Before Mismatch | After 1:1 Fix |
|---|---|---|
| Melee Slashes (`c1..c5`, `x1..x2`, `d_x`) | `slash_ribbon (1.34)` scaled via `size.x * 0.76 * 1.28 = 1.3035 * size.x` from weapon tip (up to `10.5m` vs `~6.0m` reach; fist thrust stopped short at `2.69m` vs `3.23m`) | Anchored at `hit_center`, scaled `eff_radius / 1.34`, cone spans exact `reach_len` |
| `shanks_kamusari` | Crescent `6.78m` vs `5.33m` melee reach | `eff_r = 3.24m`, `c_off = 2.09m`, exact arc/haki/ring |
| `zoro_sanzen_sekai` | Crescent `5.87m` vs `4.82m` melee reach | `eff_r = 2.95m`, `c_off = 1.87m`, exact arc/haki/ring |
| `rubber_gatling` | Fists `5.2m` vs `6.09m` melee reach (`raw=4.4`) | Fists/rubber arm/ring reach exact `6.09m` |
| `aim_zed_e` / `aim_leesin_e` / `aim_itachi_amaterasu` | Rings undersized (`2.07m` vs `3.5m`, `2.60m` vs `3.8m`, `2.40m` vs `3.5m`) | `spawn_shockwave_ring_exact` matches `3.5m`, `3.8m`, `3.5m` |
| `guard_counter` | `1.52m` ring vs `~2.94m` AoE radius | Both read `_active_move["radius"]` identically |
| `law_gamma_knife` | Windup telegraph `5.4m` vs `5.2m` AoE | Unified `5.2m` telegraph, ROOM dome, ring, AoE |
| `aim_gravity_smash` | Windup telegraph `3.8m` vs `4.2m` AoE | Unified `4.2m` at `front_offset = 1.8m` |
| `aim_flame_storm` / `flame_eruption` | Flame pillar expanded `1.83x` passed radius (`3.66m` vs `3.2m`) | Pillar helix calibrated to `radius / 1.24` + exact ring |
| `kaido_flaming_dragon` | Telegraph `3.8m/5.0m`, beam `10.5m`, actual AoE `cx=1.1m / R=4.6m` | Breath stream trimmed to `1.1 + 4.6 = 5.7m`, telegraph `1.1m / R=4.6m` |
| `aim_lux_q` / `aim_fireball` / `kaido_bolo_breath` / `lux_final_spark` | Beam visual radius much thinner than line width (`0.30 vs 1.55`, `0.44 vs 1.65`) & started forward without trimming length | Tightened line widths (`1.15..2.05`), trimmed `vis_len = length - fwd_off`, calibrated beam thickness |

---

## 3. 6-Element Multi-Layer Battle VFX Catalog (`VfxHelper` + Shaders)

All elemental attacks share two pooled, zero-shadow (`SHADOW_CASTING_SETTING_OFF`), zero-`OmniLight3D`, zero-extra-`GPUParticles3D` hierarchies (`_pool_elem_atk`, `_pool_elem_hit`) with `BLEND_MODE_MIX` and bounded shader intensities (`<= 1.68` on slashes, `<= 1.82` on starbursts) to eliminate HDR white washout on both `Forward+` and `gl_compatibility` (WebGL2).

| Element ID | Mapped Mercenaries / Overrides | Attack Layers (`spawn_elemental_attack_vfx`) | Hit Burst (`spawn_elemental_hit_burst`) | Shader Modes (`slash` / `element` / `starburst`) |
|---|---|---|---|---|
| `flame` | `FLAME_GAUNTLET`, `ADMIRAL_MAGMA`, awakened Yasuo (`nightbringer`), awakened Naruto (`kurama`), Kaido fire moves, Luffy finishers | Twin wavy flame arcs (`#FF6114` / `#CC1A06`), flame heat cone, rising ember blocks, dark scorch cel smoke | Flame lotus starburst + scorch ring + rising embers + soot smoke | `pattern_mode = 1.0`, `style_mode = 1.0` |
| `lightning_haki` | `LIGHTNING_CLAW`, `OP_KAIDO`, `OP_SHANKS`, `GRAVITY_HAMMER` (awk), `LOL_LEESIN` (`storm_dragon`), Law `radio`, `charge_break` | High-contrast jagged black-ink Haki/plasma arcs (`#F52E57`+ink or `#38CCFF`+gold), jagged shock streaks, ink perimeter ring | Jagged lightning/haki flare + ink shock ring + bolt spikes | `pattern_mode = 2.0`, `style_mode = 2.0` |
| `wind_blade` | `LOL_YASUO`, `WIND_KATANA`, `OP_LAW`, Kaido `demolition_gust` | Opposing twin crescent gale arcs (`#29E6AD` / `#0F7561` or Law cyan), supersonic striation cone, razor wind blades, jade cel wind clouds | Twin spiral gale flare + teal ring + cyclone blade shards + wind mist | `pattern_mode = 3.0`, `style_mode = 3.0` |
| `ice_prism` | `ADMIRAL_ICE`, `ADMIRAL_LIGHT`, `LOL_LUX`, `GRAVITY_HAMMER` (base) | Faceted crystal dual arcs (`#3DD6FF`+`#7A57F5` frost or Lux/Kizaru gold+violet prism), refraction cone, tumbling 6-sided hex crystals (`_get_unit_hex_prism`) | 6-point hexagonal crystal starburst + dual spin prism + hex shards + frost mist | `pattern_mode = 4.0`, `style_mode = 4.0` |
| `shadow_cyber` | `LOL_ZED`, `CYBER_BLADE`, `NARUTO_ITACHI` | Twin X-crossed (`+28° / -28°`) stepped digital/shadow arcs (`#24E0FF`+`#E02494` or `#F22970`+abyss), circuit scan cone, flat cyber knives, dark shadow puffs | X-diagonal tactical cyber flare + diamond pulse ring + shadow shards + ink smoke | `pattern_mode = 5.0`, `style_mode = 5.0` |
| `martial_impact` | `LOL_LEESIN` (base), `RUBBER_FIST` (base), `NARUTO_PAIN` (base), `RASENGAN_SCROLL` (base) | Sumi-e dry-brush dual arcs (`#FFAD33` / `#C24714`), hollow sonic blast cone, kinetic shock streaks, fluffy anime dust clouds | Classic cross-needle starburst + crisp shock ring + kinetic needles + cel cloud puff | `pattern_mode = 0.0`, `style_mode = 0.0` |
