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

---

## 4. External CC0 VFX Sprite Pack & Bespoke 512×512 Skill Texture Library

All textures under `assets/textures/vfx/` are 100% commercially safe (CC0 1.0 Public Domain) with zero `OmniLight3D` usage and WebGL2 (`gl_compatibility`) shader compatibility:

### A. Curated External CC0 Assets (`assets/textures/vfx/cc0/` — Kenney Particle Pack v1.1)
- **License**: `assets/textures/vfx/cc0/LICENSE_CC0.txt` (CC0 1.0 Universal, Kenney Vleugels / official Godot AssetLib #783 archive) & `assets/textures/vfx/LICENSE_VFX_CC0.txt`.
- **Fire / Muzzle / Scorch**: `fire_01.png`, `flame_03.png`, `flame_05.png`, `muzzle_01.png`, `muzzle_04.png`, `scorch_02.png`
- **Electric / Haki / Spark**: `spark_01.png`, `spark_02.png`, `spark_05.png`, `spark_07.png`, `trace_06.png`
- **Wind / Slash / Claw**: `twirl_02.png`, `twirl_03.png`, `slash_01.png`, `scratch_01.png`
- **Starburst / Magic Seal / Shock**: `star_08.png`, `star_09.png`, `flare_01.png`, `magic_02.png`, `magic_03.png`, `circle_03.png`
- **Dust / Shatter / Smoke**: `smoke_04.png`, `smoke_09.png`, `dirt_02.png`

### B. Bespoke 512×512 Anime Skill Sprites & Surface Maps (`assets/textures/vfx/`)
- **Surface Maps (used on 3D curved meshes/funnels via `vfx_element.gdshader`)**: `ice_crystal_facets.png`, `wind_cyclone_blades.png`, `beam_plasma_stream.png` (+ existing `flame_wisps_noise.png`)
- **Isolated Alpha Cutout Skill Cards (used on 3D crossed/billboard cards via `vfx_starburst.gdshader` / `vfx_ground_decal.gdshader`)**: `ice_crystal_cluster_card.png`, `rasengan_spiral_vortex.png`, `black_flame_amaterasu.png`, `gravity_singularity_ring.png`, `shockwave_star_ring.png` (+ existing `slash_ribbon_trail.png`, `ground_crack_decal.png`, `lightning_ink_bolt.png`, `hit_spark_flare.png`)

---

## 5. Signature Skill Archetype 1:1 Visual Mapping (`scripts/vfx_helper.gd`)

Every signature skill spawns distinct pooled 3D mesh silhouettes + dedicated CC0/bespoke sprite layers bounded to Wave 5A cinematic intensities (`<= 1.28`) and WebGL2 dual-renderer safety (`gl_compatibility` corner-alpha detection):

| Skill Archetype | Primary `VfxHelper` API | 3D Silhouette & Pooled Geometry | Sprite / Shader Stack | Pool Key & Cache Guard |
|---|---|---|---|---|
| **화염 기둥 / 염계 / 마그마** | `spawn_flame_pillar`, `spawn_magma_fist`, `spawn_magma_meteor` | Tapered fluted roaring fire cone (`_get_flame_plume_mesh`), inner helix ribbons, crossed tri-card spires (`_get_tri_card_mesh`), floor burn decal | `TEX_FIRE_BURST`, `TEX_FLAME_TONGUE`, `TEX_FLAME_RIBBON`, `TEX_SCORCH_RING`, `TEX_FLAME_WISPS` | `_pool_flame_pillar`, `_flame_plume_cache`, `_tri_card_cache` |
| **빙결 가시 / 아이스 타임** | `spawn_ice_spikes`, `spawn_ice_prison`, `spawn_glacier_spikes` | 14 asymmetric 5-sided faceted crystal prisms (`_get_ice_crystal_shard_mesh` variants 0..2), center glacier burst, frost mist | `TEX_ICE_CLUSTER`, `TEX_ICE_FACETS`, `TEX_STAR_FLARE`, `TEX_SHOCK_STAR`, `decal_mode = 2` | `_pool_ice_spikes`, `_ice_crystal_caches[3]` |
| **뇌전 / 치도리 / 패왕색** | `spawn_haki_lightning`, `spawn_lightning_bolt` | Multi-fork crossed 3D jagged bolts (`_get_haki_bolt_mesh`), mid-bolt fork branches, razor shock ripple | `TEX_SPARK_FORK`, `TEX_SPARK_RADIAL`, `TEX_LIGHTNING_HORIZ`, `TEX_SHOCK_STAR` (`HAKI_SHADER`) | `_pool_haki`, `_pool_ring`, `_haki_bolt_caches[6]` |
| **질풍 / 용권 / 삼도류** | `spawn_tornado_vortex`, `spawn_dragon_twister` | Tapered swirling tornado funnel (`_get_tornado_funnel_mesh`), 4 ascending slash blades, 3 stacked swirl planes, low dust swirl | `TEX_WIND_BLADES` (`ELEMENT_SHADER`), `TEX_TWIRL_GALE`, `TEX_SLASH_RIBBON` | `_pool_tornado`, `_tornado_funnel_cache` |
| **나선환 / 에너지구 / 중력 블랙홀** | `spawn_rasengan_vortex`, `spawn_double_shell_orb` | 3 modes: (1) Rasengan orbiting chakra rings + vortex cards, (2) Void black-hole pitch core + tilted dual accretion disks, (3) Celestial prism + arcane seal | `TEX_RASENGAN_VORTEX`, `TEX_GRAVITY_SINGULARITY`, `TEX_MAGIC_CROSS`, `TEX_MAGIC_CIRCLE`, `TEX_STAR_FLARE` | `_pool_rasengan`, `_pool_double_orb`, `_crossed_card_cache` |
| **흑염 / 아마테라스 / 그림자** | `spawn_black_flames`, `spawn_amaterasu_flames` | 6 crossed obsidian flame cards (`dark_core = 1.0`), 4 swayed dark ribbon spires (`_get_amaterasu_ribbon_mesh`), feather soot clouds | `TEX_AMATERASU_FLAME`, `decal_mode = 3` (`HAKI_SHADER` + `STARBURST_SHADER`) | `_pool_black_flames`, `_amaterasu_ribbon_caches[4]` |
| **파이널 스파크 / 에너지 빔 / 룸** | `spawn_final_spark_beam`, `spawn_energy_beam`, `spawn_light_beam`, `spawn_room_dome` | Calibrated core + textured plasma sheath, crossed muzzle lance plumes (`_get_crossed_card_mesh`), 3 radial `TEX_MAGIC_CIRCLE` / `TEX_SHOCK_STAR` waves, surgical `ROOM` sphere seal | `TEX_BEAM_PLASMA`, `TEX_MUZZLE_LANCE`, `TEX_MUZZLE_PLUME`, `TEX_MAGIC_CIRCLE`, `TEX_MAGIC_CROSS`, `TEX_BEAM_TRACE` | `_pool_beam`, `_crossed_card_cache` |
| **6속성 콤보 & 히트 이펙트** | `spawn_elemental_attack_vfx`, `spawn_elemental_hit_burst`, `BladeTrail3D` | Dual slash ribbons + directional shock cone + crossed element card (`elem_card`) + ground aura seal (`circle_plane`) + 3D debris/crystal shards | Per-element CC0/bespoke mapping (`fire_01`, `ice_crystal_cluster_card`, `spark_02`, `twirl_02`/`slash_01`, `scratch_01`, `muzzle_04`) | `_pool_elem_atk`, `_pool_elem_hit` |

