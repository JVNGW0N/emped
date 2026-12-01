shader_type spatial;
render_mode diffuse_toon, specular_toon;

// Procedural Anime Sky Colosseum (stage_mode = 0.0) & Cyberpunk Wet-Slate Rooftop (stage_mode = 1.0)
// 100% WebGL2 (gl_compatibility) safe, zero texture lookups, crisp at any camera zoom.

uniform float stage_mode : hint_range(0.0, 1.0) = 0.0;
uniform float half_x = 16.5;
uniform float half_z = 12.5;

// Sky Colosseum palette (warm sunlit travertine & ancient gold inlays)
uniform vec4 stone_light : source_color = vec4(0.79, 0.72, 0.60, 1.0);
uniform vec4 stone_mid : source_color = vec4(0.67, 0.59, 0.47, 1.0);
uniform vec4 stone_warm : source_color = vec4(0.73, 0.63, 0.50, 1.0);
uniform vec4 mortar_color : source_color = vec4(0.32, 0.26, 0.21, 1.0);
uniform vec4 gold_inlay : source_color = vec4(0.88, 0.69, 0.24, 1.0);
uniform vec4 danger_crimson : source_color = vec4(0.72, 0.18, 0.14, 1.0);

// Rooftop Ring palette (wet dark slate + cyan-magenta neon trim)
uniform vec4 roof_slate_a : source_color = vec4(0.14, 0.15, 0.22, 1.0);
uniform vec4 roof_slate_b : source_color = vec4(0.10, 0.11, 0.17, 1.0);
uniform vec4 roof_mortar : source_color = vec4(0.05, 0.06, 0.10, 1.0);
uniform vec4 neon_cyan : source_color = vec4(0.18, 0.86, 1.0, 1.0);
uniform vec4 neon_magenta : source_color = vec4(0.98, 0.24, 0.62, 1.0);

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

	vec3 final_albedo = stone_light.rgb;
	vec3 final_emit = vec3(0.0);
	float final_rough = 0.64;
	float final_metal = 0.08;

	if (stage_mode < 0.5) {
		// === SKY COLOSSEUM: Sunlit Ancient Travertine Flagstones + Gold Inlays ===
		if (is_top > 0.5) {
			vec2 xz = wp.xz;
			float r = length(xz);
			float ang = atan(xz.y, xz.x);

			// 1) Concentric radial flagstones inside r < 10.6m
			float ring_step = 1.85;
			float ring_idx = floor(r / ring_step);
			float r_local = fract(r / ring_step);
			float segs = max(8.0, floor((ring_idx + 1.5) * 6.0));
			float ang_norm = (ang + 3.14159265) / 6.2831853;
			float ang_stagger = mod(ring_idx, 2.0) * 0.5;
			float a_scaled = ang_norm * segs + ang_stagger;
			float seg_idx = floor(a_scaled);
			float a_local = fract(a_scaled);

			float seam_r = 1.0 - smoothstep(0.022, 0.062, min(r_local, 1.0 - r_local));
			float seam_a = 1.0 - smoothstep(0.018, 0.052, min(a_local, 1.0 - a_local));
			float radial_seam = max(seam_r, seam_a);
			float radial_bevel = smoothstep(0.06, 0.14, r_local) * (1.0 - smoothstep(0.86, 0.94, r_local));
			float radial_id = hash21(vec2(ring_idx * 7.3, seg_idx * 3.1));

			// 2) Running-bond ashlar flagstones outside center ring
			vec2 grid_uv = xz * vec2(0.46, 0.62);
			float row_id = floor(grid_uv.y);
			grid_uv.x += mod(row_id, 2.0) * 0.5;
			vec2 cell_id = floor(grid_uv);
			vec2 cell_f = fract(grid_uv);
			float gx = min(cell_f.x, 1.0 - cell_f.x);
			float gy = min(cell_f.y, 1.0 - cell_f.y);
			float ashlar_seam = 1.0 - smoothstep(0.024, 0.065, min(gx, gy));
			float ashlar_bevel = smoothstep(0.06, 0.16, min(gx, gy));
			float ashlar_id = hash21(cell_id + vec2(11.3, 5.7));

			// Blend radial center court into ashlar outer court smoothly around r = 9.2..10.6
			float radial_mask = 1.0 - smoothstep(9.0, 10.6, r);
			float seam = mix(ashlar_seam, radial_seam, radial_mask);
			float bevel = mix(ashlar_bevel, radial_bevel, radial_mask);
			float tile_rnd = mix(ashlar_id, radial_id, radial_mask);

			// Travertine porous grain & warm sunbaked stone variation
			float grain = fbm2(xz * 1.15);
			float fine = vnoise(xz * 5.4);
			vec3 tile_col = mix(stone_mid.rgb, stone_light.rgb, tile_rnd * 0.72 + grain * 0.28);
			tile_col = mix(tile_col, stone_warm.rgb, smoothstep(0.45, 0.85, grain) * 0.35);
			tile_col *= mix(0.93, 1.05, bevel);

			// Subtle weathered hairline cracks
			float cr_n = vnoise(xz * 0.85 + vec2(19.2, -7.4));
			float crack = 1.0 - smoothstep(0.0, 0.030, abs(cr_n - 0.5));
			crack *= smoothstep(0.42, 0.75, vnoise(xz * 0.42 + vec2(3.1, 8.2)));
			tile_col = mix(tile_col, mortar_color.rgb * 0.88, crack * 0.58);

			// Apply mortar joints
			vec3 col = mix(tile_col, mortar_color.rgb, seam * 0.82);

			// 3) Golden Inlaid Battle-Ring Rune Accents
			float band_inner = 1.0 - smoothstep(0.06, 0.14, abs(r - 5.15));
			float band_mid = 1.0 - smoothstep(0.08, 0.18, abs(r - 7.55));
			float band_outer = 1.0 - smoothstep(0.07, 0.16, abs(r - 10.55));
			float rune_ring_zone = smoothstep(5.45, 5.75, r) * (1.0 - smoothstep(6.95, 7.25, r));
			float rune_ticks = step(0.55, fract(ang_norm * 32.0)) * (1.0 - smoothstep(0.28, 0.42, abs(fract(r * 0.9) - 0.5)));
			float rune_glyph = rune_ring_zone * rune_ticks * step(0.32, sin(ang_norm * 6.2831853 * 16.0) * 0.5 + 0.5);

			// 8 radiating golden sun-compass spokes between r=2.6 and r=10.5
			float spoke_ang = abs(fract(ang_norm * 8.0 + 0.5) - 0.5) * (r * 0.78);
			float spokes = (1.0 - smoothstep(0.05, 0.11, spoke_ang)) * smoothstep(2.4, 2.7, r) * (1.0 - smoothstep(10.3, 10.6, r));

			float gold_mask = clamp(max(max(band_inner, band_mid), max(band_outer, max(rune_glyph * 0.85, spokes * 0.75))), 0.0, 1.0);
			vec3 rich_gold = gold_inlay.rgb * mix(0.88, 1.12, fine);
			col = mix(col, rich_gold, gold_mask);

			// 4) Ring-Out Danger Crimson-Gold Edge Trim along open cliffs!
			float near_x = smoothstep(half_x - 1.55, half_x - 1.25, abs(wp.x));
			float near_z_south = smoothstep(half_z - 1.55, half_z - 1.25, wp.z) * (1.0 - smoothstep(7.9, 8.35, abs(wp.x)));
			float cliff_zone = clamp(max(near_x, near_z_south), 0.0, 1.0);

			// Ornate crimson border inlaid with crisp golden chevron ticks
			float edge_dist = min(half_x - abs(wp.x), (abs(wp.x) < 8.2 && wp.z > 0.0) ? (half_z - wp.z) : 99.0);
			float gold_frame = (1.0 - smoothstep(0.05, 0.13, abs(edge_dist - 1.38))) + (1.0 - smoothstep(0.05, 0.13, abs(edge_dist - 0.24)));
			float chev_coord = (near_x > near_z_south) ? wp.z : wp.x;
			float chev = step(0.45, fract(chev_coord * 0.65 + edge_dist * 0.45));
			vec3 trim_col = mix(danger_crimson.rgb * 0.78, danger_crimson.rgb * 1.08, chev * 0.65);
			trim_col = mix(trim_col, gold_inlay.rgb, clamp(gold_frame, 0.0, 1.0));
			col = mix(col, trim_col, cliff_zone * 0.88);

			final_albedo = col;
			final_rough = mix(0.68, 0.28, max(gold_mask, cliff_zone * clamp(gold_frame, 0.0, 1.0)));
			final_metal = mix(0.06, 0.58, max(gold_mask, cliff_zone * clamp(gold_frame, 0.0, 1.0)));
			// Subtle warm glint on gold runes (restrained so ACES bloom stays crisp)
			final_emit = gold_inlay.rgb * (gold_mask * 0.10 + cliff_zone * clamp(gold_frame, 0.0, 1.0) * 0.12);
		} else {
			// Carved Colosseum Retaining Wall Side Rim
			vec2 suv = vec2(wp.x + wp.z, wp.y);
			float course = fract(wp.y * 1.45);
			float block_x = fract(suv.x * 0.42 + floor(wp.y * 1.45) * 0.5);
			float seam_s = 1.0 - smoothstep(0.03, 0.08, min(min(course, 1.0 - course), min(block_x, 1.0 - block_x)));
			float cornice = smoothstep(-0.26, -0.10, wp.y);
			float gold_lip = 1.0 - smoothstep(0.03, 0.09, abs(wp.y + 0.24));
			float shade_bot = smoothstep(-1.5, 0.0, wp.y);
			vec3 side_col = mix(stone_mid.rgb * 0.68, stone_light.rgb * 0.94, shade_bot * 0.75 + cornice * 0.25);
			side_col = mix(side_col, mortar_color.rgb, seam_s * 0.75);
			side_col = mix(side_col, gold_inlay.rgb, gold_lip * 0.9);
			final_albedo = side_col;
			final_rough = mix(0.72, 0.30, gold_lip);
			final_metal = mix(0.08, 0.55, gold_lip);
			final_emit = gold_inlay.rgb * gold_lip * 0.10;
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

			// Rain-slicked puddle variation across the slate rooftop
			float wet_n = vnoise(xz * 0.28 + vec2(2.1, -3.4));
			float puddle = smoothstep(0.46, 0.68, wet_n);
			vec3 tile_col = mix(roof_slate_b.rgb, roof_slate_a.rgb, rnd * 0.75 + 0.25);
			tile_col = mix(tile_col, tile_col * 0.72 + vec3(0.04, 0.07, 0.14), puddle * 0.65);
			tile_col = mix(tile_col, roof_mortar.rgb, seam * 0.85);

			// Subtle tech grid conduit lines
			float tech_line = (1.0 - smoothstep(0.02, 0.05, abs(fract(xz.x * 0.25) - 0.5)))
				+ (1.0 - smoothstep(0.02, 0.05, abs(fract(xz.y * 0.25) - 0.5)));
			tech_line = clamp(tech_line, 0.0, 1.0) * 0.14;

			// Glowing Cyan-Magenta Safety Perimeter Trim near open edges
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
			tile_col = mix(tile_col, vec3(0.08, 0.07, 0.14), edge_zone * 0.45);
			tile_col = mix(tile_col, neon_edge, neon_mask * 0.9);

			final_albedo = tile_col;
			final_rough = mix(0.62, 0.16, puddle);
			final_metal = mix(0.18, 0.48, puddle);
			final_emit = neon_edge * neon_mask * 0.92 * pulse + neon_cyan.rgb * tech_line * 0.22;
		} else {
			// Skyscraper steel-concrete parapet side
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

	// Subtle warm sunlit rim highlight (or cool neon rim on rooftop)
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.4);
	vec3 rim_tint = (stage_mode < 0.5) ? vec3(0.95, 0.88, 0.72) : vec3(0.28, 0.72, 0.98);
	EMISSION = final_emit + rim_tint * fres * 0.05;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	// Crisp 3-band anime cel shading (Godot multiplies DIFFUSE_LIGHT by ALBEDO automatically, so normalize by PI!)
	float band = smoothstep(-0.08, 0.05, ndl) * 0.58 + smoothstep(0.42, 0.55, ndl) * 0.42;
	float cel = mix(0.46, 0.98, band);
	// Subtle sky-cool shadow lift so stone shadows look painted, never muddy grey
	vec3 shadow_tint = (stage_mode < 0.5) ? vec3(0.86, 0.91, 1.00) : vec3(0.76, 0.72, 0.96);
	vec3 lit_tint = mix(shadow_tint, vec3(1.01, 0.99, 0.94), band);
	DIFFUSE_LIGHT += (LIGHT_COLOR / PI) * ATTENUATION * cel * lit_tint;
}
