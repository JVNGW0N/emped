shader_type spatial;
render_mode diffuse_toon, specular_toon;

// Anime Sky Colosseum (stage_mode = 0.0) & Cyberpunk Wet-Slate Rooftop (stage_mode = 1.0)
// v2: Mid-value travertine & ancient bronze-gold medallions (zero white paper-plate glare!),
// optional artist albedo/normal texture hooks, and crisp 3-band cool-shadow cel lighting.

uniform float stage_mode : hint_range(0.0, 1.0) = 0.0;
uniform float medallion_tier : hint_range(0.0, 2.0) = 0.0;
uniform float half_x = 16.5;
uniform float half_z = 12.5;

// Sky Colosseum palette (mid-value 0.46..0.60 sunlit travertine, deep mortar & aged bronze-gold inlays)
uniform vec4 stone_light : source_color = vec4(0.60, 0.53, 0.43, 1.0);
uniform vec4 stone_mid : source_color = vec4(0.49, 0.43, 0.35, 1.0);
uniform vec4 stone_warm : source_color = vec4(0.56, 0.47, 0.36, 1.0);
uniform vec4 mortar_color : source_color = vec4(0.19, 0.15, 0.12, 1.0);
uniform vec4 gold_inlay : source_color = vec4(0.84, 0.64, 0.22, 1.0);
uniform vec4 bronze_inlay : source_color = vec4(0.55, 0.39, 0.19, 1.0);
uniform vec4 danger_crimson : source_color = vec4(0.66, 0.16, 0.13, 1.0);

// Rooftop Ring palette (wet dark slate + cyan-magenta neon trim)
uniform vec4 roof_slate_a : source_color = vec4(0.13, 0.14, 0.21, 1.0);
uniform vec4 roof_slate_b : source_color = vec4(0.085, 0.095, 0.155, 1.0);
uniform vec4 roof_mortar : source_color = vec4(0.04, 0.045, 0.08, 1.0);
uniform vec4 neon_cyan : source_color = vec4(0.18, 0.86, 1.0, 1.0);
uniform vec4 neon_magenta : source_color = vec4(0.98, 0.24, 0.62, 1.0);

// Optional texture hooks (bound automatically when assets/textures/arena/*.png exist)
uniform sampler2D stone_albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform float use_stone_albedo_tex : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D stone_normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float use_stone_normal_tex : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D roof_albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform float use_roof_albedo_tex : hint_range(0.0, 1.0) = 0.0;
uniform float tex_uv_scale : hint_range(0.05, 1.0) = 0.22;

varying vec3 v_world_pos;
varying vec3 v_world_normal;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm2(vec2 p) {
	float v = vnoise(p) * 0.62;
	v += vnoise(p * 2.13 + vec2(4.7, 1.9)) * 0.38;
	return v;
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 wp = v_world_pos;
	vec3 wn = normalize(v_world_normal);
	float is_top = smoothstep(0.45, 0.72, wn.y);

	vec3 final_albedo = stone_mid.rgb;
	vec3 final_emit = vec3(0.0);
	float final_rough = 0.66;
	float final_metal = 0.08;
	vec3 final_nrm = vec3(0.5, 0.5, 1.0);
	float final_nrm_depth = 0.0;

	if (stage_mode < 0.5) {
		// === SKY COLOSSEUM: Mid-Value Sunlit Travertine, Deep Mortar & Gold-Bronze Medallions ===
		if (is_top > 0.5) {
			vec2 xz = wp.xz;
			float r = length(xz);
			float ang = atan(xz.y, xz.x);
			float ang_norm = (ang + 3.14159265) / 6.2831853;

			// 1) Concentric radial flagstones (tighter refined masonry for CenterRingInner / Outer)
			float ring_step = (medallion_tier > 1.5) ? 1.28 : 1.72;
			float ring_idx = floor(r / ring_step);
			float r_local = fract(r / ring_step);
			float segs = max(8.0, floor((ring_idx + 1.5) * 8.0));
			float ang_stagger = mod(ring_idx, 2.0) * 0.5;
			float a_scaled = ang_norm * segs + ang_stagger;
			float seg_idx = floor(a_scaled);
			float a_local = fract(a_scaled);

			float seam_r = 1.0 - smoothstep(0.025, 0.072, min(r_local, 1.0 - r_local));
			float seam_a = 1.0 - smoothstep(0.020, 0.058, min(a_local, 1.0 - a_local));
			float radial_seam = max(seam_r, seam_a);
			float radial_bevel = smoothstep(0.06, 0.16, r_local) * (1.0 - smoothstep(0.84, 0.94, r_local));
			float radial_id = hash21(vec2(ring_idx * 7.3, seg_idx * 3.1));

			// 2) Running-bond ashlar flagstones for outer colosseum deck
			vec2 grid_uv = xz * vec2(0.48, 0.64);
			float row_id = floor(grid_uv.y);
			grid_uv.x += mod(row_id, 2.0) * 0.5;
			vec2 cell_id = floor(grid_uv);
			vec2 cell_f = fract(grid_uv);
			float gx = min(cell_f.x, 1.0 - cell_f.x);
			float gy = min(cell_f.y, 1.0 - cell_f.y);
			float ashlar_seam = 1.0 - smoothstep(0.028, 0.075, min(gx, gy));
			float ashlar_bevel = smoothstep(0.06, 0.18, min(gx, gy));
			float ashlar_id = hash21(cell_id + vec2(11.3, 5.7));

			float use_radial = (medallion_tier > 0.5) ? 1.0 : (1.0 - smoothstep(8.8, 10.6, r));
			float seam = mix(ashlar_seam, radial_seam, use_radial);
			float bevel = mix(ashlar_bevel, radial_bevel, use_radial);
			float tile_rnd = mix(ashlar_id, radial_id, use_radial);

			// Travertine porous grain & balanced mid-value stone variation
			float grain = fbm2(xz * 1.25);
			float fine = vnoise(xz * 5.8);
			float grain_dx = vnoise((xz + vec2(0.08, 0.0)) * 4.5) - vnoise((xz - vec2(0.08, 0.0)) * 4.5);
			float grain_dy = vnoise((xz + vec2(0.0, 0.08)) * 4.5) - vnoise((xz - vec2(0.0, 0.08)) * 4.5);

			vec3 base_a = stone_mid.rgb;
			vec3 base_b = stone_light.rgb;
			if (medallion_tier > 1.5) {
				// CenterRingInner: slightly darker slate-travertine center court so characters pop!
				base_a = stone_mid.rgb * 0.84;
				base_b = stone_warm.rgb * 0.92;
			} else if (medallion_tier > 0.5) {
				// CenterRingOuter: warm weathered travertine step ring
				base_a = stone_mid.rgb * 0.90;
				base_b = stone_light.rgb * 0.94;
			}

			vec3 tile_col = mix(base_a, base_b, tile_rnd * 0.68 + grain * 0.32);
			tile_col = mix(tile_col, stone_warm.rgb * 0.94, smoothstep(0.42, 0.84, grain) * 0.34);
			tile_col *= mix(0.88, 1.06, bevel);
			tile_col *= mix(0.95, 1.04, fine);

			// Blend optional generated albedo texture while strictly capping mid-value brightness
			if (use_stone_albedo_tex > 0.5) {
				vec3 tex_col = texture(stone_albedo_tex, xz * tex_uv_scale).rgb;
				vec3 graded_tex = clamp(tex_col * 0.82, vec3(0.08), vec3(0.34));
				tile_col = mix(tile_col, graded_tex * mix(0.86, 1.10, tile_rnd), 0.65);
			}

			// Subtle weathered hairline cracks & corner edge patina
			float cr_n = vnoise(xz * 0.92 + vec2(19.2, -7.4));
			float crack = 1.0 - smoothstep(0.0, 0.032, abs(cr_n - 0.5));
			crack *= smoothstep(0.40, 0.76, vnoise(xz * 0.44 + vec2(3.1, 8.2)));
			tile_col = mix(tile_col, mortar_color.rgb * 0.85, crack * 0.64);

			// Subtle ambient contact darkening near North Colosseum Wall
			float north_ao = smoothstep(-half_z + 2.4, -half_z + 0.35, wp.z);
			tile_col *= mix(1.0, 0.72, north_ao * (1.0 - step(0.5, medallion_tier)));

			// Apply crisp recessed mortar joints
			vec3 col = mix(tile_col, mortar_color.rgb, seam * 0.88);

			// 3) Ornate Gold & Aged Bronze Medallion Inlays
			float band_center = 1.0 - smoothstep(0.04, 0.11, abs(r - 1.25));
			float band_inner = 1.0 - smoothstep(0.06, 0.14, abs(r - 2.48));
			float band_mid = 1.0 - smoothstep(0.06, 0.15, abs(r - 5.05));
			float band_outer = 1.0 - smoothstep(0.07, 0.16, abs(r - 7.38));
			float band_court = 1.0 - smoothstep(0.07, 0.16, abs(r - 10.55));

			// Inner medallion sun-compass star + carved outer rune ring
			float inner_star_spoke = abs(fract(ang_norm * 8.0 + 0.5) - 0.5) * (r * 0.82);
			float spokes = (1.0 - smoothstep(0.045, 0.105, inner_star_spoke)) * smoothstep(0.75, 1.05, r) * (1.0 - smoothstep(10.2, 10.6, r));
			float diag_spoke = abs(fract(ang_norm * 16.0 + 0.5) - 0.5) * (r * 0.82);
			float minor_spokes = (1.0 - smoothstep(0.03, 0.075, diag_spoke)) * smoothstep(2.55, 2.85, r) * (1.0 - smoothstep(4.85, 5.05, r));

			// Recessed dark bronze border groove cradling gold inlays for depth
			float rune_zone_outer = smoothstep(5.40, 5.65, r) * (1.0 - smoothstep(7.00, 7.25, r));
			float rune_ticks = step(0.52, fract(ang_norm * 36.0)) * (1.0 - smoothstep(0.24, 0.38, abs(fract(r * 0.95) - 0.5)));
			float rune_glyph = rune_zone_outer * rune_ticks * step(0.30, sin(ang_norm * 6.2831853 * 18.0) * 0.5 + 0.5);

			// Center rosette emblem (r < 1.22m on CenterRingInner)
			float rosette_mask = (1.0 - smoothstep(1.10, 1.24, r)) * step(1.5, medallion_tier);
			float rosette_petal = abs(sin(ang_norm * 6.2831853 * 4.0)) * 0.35 + 0.65;
			float rosette_ring = 1.0 - smoothstep(0.05, 0.12, abs(r - 0.82 * rosette_petal));
			col = mix(col, stone_mid.rgb * 0.62, rosette_mask * 0.65);

			float bronze_band = clamp(max(band_outer * 1.15, max(minor_spokes * 0.85, rune_glyph * 0.72)), 0.0, 1.0);
			float gold_mask = clamp(max(max(band_center, band_inner), max(band_mid, max(band_court, max(spokes * 0.88, rosette_ring * rosette_mask)))), 0.0, 1.0);

			vec3 rich_bronze = bronze_inlay.rgb * mix(0.88, 1.12, fine);
			vec3 rich_gold = gold_inlay.rgb * mix(0.86, 1.10, fine);
			col = mix(col, rich_bronze, bronze_band * 0.85);
			col = mix(col, rich_gold, gold_mask);

			// 4) Ring-Out Danger Crimson-Bronze Edge Trim along open cliffs (MainFloor)
			float cliff_zone = 0.0;
			float gold_frame = 0.0;
			if (medallion_tier < 0.5) {
				float near_x = smoothstep(half_x - 1.55, half_x - 1.25, abs(wp.x));
				float near_z_south = smoothstep(half_z - 1.55, half_z - 1.25, wp.z) * (1.0 - smoothstep(7.9, 8.35, abs(wp.x)));
				cliff_zone = clamp(max(near_x, near_z_south), 0.0, 1.0);

				float edge_dist = min(half_x - abs(wp.x), (abs(wp.x) < 8.2 && wp.z > 0.0) ? (half_z - wp.z) : 99.0);
				gold_frame = (1.0 - smoothstep(0.05, 0.13, abs(edge_dist - 1.38))) + (1.0 - smoothstep(0.05, 0.13, abs(edge_dist - 0.24)));
				float chev_coord = (near_x > near_z_south) ? wp.z : wp.x;
				float chev = step(0.45, fract(chev_coord * 0.65 + edge_dist * 0.45));
				vec3 trim_col = mix(danger_crimson.rgb * 0.74, danger_crimson.rgb * 1.04, chev * 0.65);
				trim_col = mix(trim_col, gold_inlay.rgb, clamp(gold_frame, 0.0, 1.0));
				col = mix(col, trim_col, cliff_zone * 0.90);
			}

			float metal_mask = clamp(max(max(gold_mask, bronze_band * 0.75), cliff_zone * clamp(gold_frame, 0.0, 1.0)), 0.0, 1.0);
			final_albedo = col;
			final_rough = mix(0.68, 0.26, metal_mask);
			final_metal = mix(0.05, 0.62, metal_mask);
			// Restrained warm sheen on gold inlays (no over-bright glare)
			final_emit = gold_inlay.rgb * (gold_mask * 0.04 + cliff_zone * clamp(gold_frame, 0.0, 1.0) * 0.06);

			if (use_stone_normal_tex > 0.5) {
				final_nrm = texture(stone_normal_tex, xz * tex_uv_scale).rgb;
				final_nrm_depth = 0.75;
			} else {
				final_nrm = vec3(0.5 + grain_dx * 0.22, 0.5 + grain_dy * 0.22, 1.0);
				final_nrm_depth = 0.48 * (1.0 - seam * 0.5);
			}
		} else {
			// Carved Colosseum Retaining Wall Side Rim (and 6mm medallion chamfer rim)
			vec2 suv = vec2(wp.x + wp.z, wp.y);
			float course = fract(wp.y * 1.45);
			float block_x = fract(suv.x * 0.42 + floor(wp.y * 1.45) * 0.5);
			float seam_s = 1.0 - smoothstep(0.03, 0.08, min(min(course, 1.0 - course), min(block_x, 1.0 - block_x)));
			float cornice = smoothstep(-0.26, -0.10, wp.y);
			float gold_lip = 1.0 - smoothstep(0.03, 0.09, abs(wp.y + 0.24));
			float shade_bot = smoothstep(-1.5, 0.0, wp.y);
			vec3 side_col = mix(stone_mid.rgb * 0.62, stone_light.rgb * 0.90, shade_bot * 0.75 + cornice * 0.25);
			side_col = mix(side_col, mortar_color.rgb, seam_s * 0.78);
			side_col = mix(side_col, bronze_inlay.rgb, step(0.5, medallion_tier) * 0.85);
			side_col = mix(side_col, gold_inlay.rgb, gold_lip * 0.9);
			final_albedo = side_col;
			final_rough = mix(0.72, 0.28, max(gold_lip, step(0.5, medallion_tier) * 0.5));
			final_metal = mix(0.08, 0.55, max(gold_lip, step(0.5, medallion_tier) * 0.5));
			final_emit = gold_inlay.rgb * gold_lip * 0.05;
		}
	} else {
		// === ROOFTOP RING: Dark Wet-Slate Cyberpunk Tiles + Glowing Cyan-Magenta Trim ===
		if (is_top > 0.5) {
			vec2 xz = wp.xz;
			vec2 guv = xz * 0.52;
			float row_id = floor(guv.y);
			guv.x += mod(row_id, 2.0) * 0.5;
			vec2 cid = floor(guv);
			vec2 cf = fract(guv);
			float seam = 1.0 - smoothstep(0.02, 0.055, min(min(cf.x, 1.0 - cf.x), min(cf.y, 1.0 - cf.y)));
			float rnd = hash21(cid + vec2(3.7, 9.1));

			float wet_n = vnoise(xz * 0.28 + vec2(2.1, -3.4));
			float puddle = smoothstep(0.44, 0.66, wet_n);
			vec3 tile_col = mix(roof_slate_b.rgb, roof_slate_a.rgb, rnd * 0.75 + 0.25);
			if (use_roof_albedo_tex > 0.5) {
				vec3 rtex = texture(roof_albedo_tex, xz * tex_uv_scale).rgb;
				tile_col = mix(tile_col, clamp(rtex * 0.75, vec3(0.015), vec3(0.14)), 0.58);
			}
			tile_col = mix(tile_col, tile_col * 0.70 + vec3(0.03, 0.06, 0.13), puddle * 0.65);
			tile_col = mix(tile_col, roof_mortar.rgb, seam * 0.88);

			float tech_line = (1.0 - smoothstep(0.02, 0.05, abs(fract(xz.x * 0.25) - 0.5)))
				+ (1.0 - smoothstep(0.02, 0.05, abs(fract(xz.y * 0.25) - 0.5)));
			tech_line = clamp(tech_line, 0.0, 1.0) * 0.14;

			float ex = half_x - abs(wp.x);
			float ez = half_z - abs(wp.z);
			float ed = min(ex, ez);
			float edge_zone = 1.0 - smoothstep(1.25, 1.50, ed);
			float outer_strip = 1.0 - smoothstep(0.05, 0.13, abs(ed - 0.22));
			float inner_strip = 1.0 - smoothstep(0.04, 0.11, abs(ed - 1.28));
			float dash = step(0.38, fract((wp.x + wp.z) * 0.45));
			float pulse = 0.86 + 0.14 * sin(TIME * 2.6 + (wp.x - wp.z) * 0.35);

			vec3 neon_edge = mix(neon_cyan.rgb, neon_magenta.rgb, dash);
			float neon_mask = clamp(max(outer_strip, inner_strip * 0.85), 0.0, 1.0);
			tile_col = mix(tile_col, vec3(0.07, 0.06, 0.12), edge_zone * 0.45);
			tile_col = mix(tile_col, neon_edge, neon_mask * 0.9);

			final_albedo = tile_col;
			final_rough = mix(0.60, 0.14, puddle);
			final_metal = mix(0.18, 0.50, puddle);
			final_emit = neon_edge * neon_mask * 0.96 * pulse + neon_cyan.rgb * tech_line * 0.22;
		} else {
			float rib = step(0.5, fract((wp.x + wp.z) * 0.8));
			float strip = 1.0 - smoothstep(0.04, 0.10, abs(wp.y + 0.22));
			vec3 side_col = mix(roof_slate_b.rgb * 0.8, roof_slate_a.rgb * 1.1, rib * 0.5);
			side_col = mix(side_col, neon_cyan.rgb, strip * 0.85);
			final_albedo = side_col;
			final_rough = 0.48;
			final_metal = 0.42;
			final_emit = neon_cyan.rgb * strip * 0.85;
		}
	}

	ALBEDO = final_albedo;
	ROUGHNESS = final_rough;
	METALLIC = final_metal;
	NORMAL_MAP = final_nrm;
	NORMAL_MAP_DEPTH = final_nrm_depth;
	EMISSION = final_emit;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float shadow_cut = smoothstep(0.18, 0.52, ATTENUATION);
	float band_lit = smoothstep(-0.08, 0.05, ndl) * shadow_cut;
	float band_key = smoothstep(0.40, 0.54, ndl) * shadow_cut;

	// Balanced mid-value cel curve so sunlit stone reads warm & textured without clipping white
	float cel = mix(0.36, 0.80, band_lit);
	cel = mix(cel, 0.92, band_key);

	// Cool azure-indigo sky shadows vs warm golden sunlight key
	vec3 shadow_tint = (stage_mode < 0.5) ? vec3(0.56, 0.64, 0.92) : vec3(0.50, 0.46, 0.86);
	vec3 lit_tint = mix(shadow_tint, vec3(0.99, 0.96, 0.90), band_lit);
	DIFFUSE_LIGHT += (LIGHT_COLOR / PI) * cel * lit_tint;

	// Subtle crisp specular highlight on inlaid bronze/gold and wet rooftop rain puddles
	vec3 half_vec = normalize(LIGHT + VIEW);
	float ndh = max(dot(NORMAL, half_vec), 0.0);
	float wet_or_metal = smoothstep(0.48, 0.16, ROUGHNESS);
	float spec_band = smoothstep(0.84, 0.92, ndh) * band_lit * shadow_cut * wet_or_metal;
	vec3 spec_tint = (stage_mode < 0.5) ? gold_inlay.rgb : vec3(0.75, 0.88, 1.0);
	SPECULAR_LIGHT += spec_tint * (LIGHT_COLOR / PI) * spec_band * 0.34;
}
