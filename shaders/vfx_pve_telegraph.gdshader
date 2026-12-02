shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

// WebGL2 gl_compatibility Multi-Shape PVE Boss Telegraph & Enrage Windup Shader
// shape_mode:
//   0 = CIRCLE (outer ink/neon ring + rotating rune dashes + center-out fill)
//   1 = RING   (safe inner center <0.32 + hazard band 0.32..1.0 + outward fill)
//   2 = CONE   (forward +Z sector cos>=0.35 + crisp V-borders + radial fill)
//   3 = LINE   (lane advancing from UV.y=0 to UV.y=1 + side rails + chevrons)
//   4 = ENRAGE (crimson-gold dual pulsing boundary rings + warning spikes + fill-up charge)
uniform int shape_mode : hint_range(0, 4) = 0;
uniform vec4 primary_color : source_color = vec4(0.90, 0.30, 0.20, 1.0);
uniform vec4 secondary_color : source_color = vec4(0.88, 0.68, 0.24, 1.0);
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float counter_flash : hint_range(0.0, 1.0) = 0.0;
uniform float fade : hint_range(0.0, 1.0) = 1.0;
uniform float intensity : hint_range(0.5, 4.0) = 1.24;

void fragment() {
	vec3 out_col = primary_color.rgb;
	float out_alpha = 0.0;
	float safe_i = clamp(intensity, 0.5, 1.32);
	float p_clamped = clamp(progress, 0.0, 1.0);
	float cf = clamp(counter_flash, 0.0, 1.0);
	vec3 gold_hi = mix(secondary_color.rgb, vec3(0.95, 0.88, 0.56), 0.38);
	vec3 hot_white = vec3(0.96, 0.93, 0.84);

	if (shape_mode == 3) {
		// === MODE 3: LINE LANE (UV.x width 0..1, UV.y length 0..1 along +Z) ===
		float ax = abs(UV.x - 0.5) * 2.0;
		float side_rail = smoothstep(0.84, 0.89, ax) * (1.0 - smoothstep(0.96, 1.0, ax));
		float side_ink = smoothstep(0.95, 0.985, ax);
		float front_cap = smoothstep(0.955, 0.972, UV.y) * (1.0 - smoothstep(0.988, 1.0, UV.y));
		float back_cap = smoothstep(0.035, 0.015, UV.y);

		// Scrolling forward directional chevrons
		float chev_coord = fract(UV.y * 4.5 - ax * 0.55 - TIME * 2.2);
		float chev = (1.0 - smoothstep(0.06, 0.20, abs(chev_coord - 0.5))) * (1.0 - smoothstep(0.68, 0.82, ax));

		float fill_edge = clamp(p_clamped, 0.02, 1.0);
		float inner_fill = (1.0 - smoothstep(fill_edge - 0.03, fill_edge + 0.015, UV.y)) * smoothstep(0.0, 0.05, p_clamped);
		float lead_line = (1.0 - smoothstep(0.0, 0.045, abs(UV.y - fill_edge))) * smoothstep(0.02, 0.08, p_clamped);

		float base_tint = 0.16 * (1.0 - smoothstep(0.84, 0.96, ax));
		float hot_lines = clamp(side_rail + front_cap + back_cap * 0.8 + lead_line * 1.2 + chev * 0.55, 0.0, 1.0);
		float fill_a = inner_fill * (0.28 + 0.24 * p_clamped) + base_tint;

		vec3 rim_c = mix(primary_color.rgb * safe_i, gold_hi * (safe_i * 1.06), clamp(lead_line * 0.55 + cf * 0.75, 0.0, 1.0));
		out_col = mix(primary_color.rgb * 0.96, rim_c, hot_lines);
		out_col = mix(out_col, hot_white * safe_i, lead_line * 0.28);
		out_col = mix(out_col, vec3(0.04, 0.02, 0.03), side_ink * 0.85);
		out_alpha = clamp(max(fill_a, max(hot_lines * 0.86, side_ink * 0.80)), 0.0, 0.92);
	} else {
		vec2 p = (UV - vec2(0.5)) * 2.0;
		float r = length(p);
		if (r <= 1.0) {
			float ang = atan(p.y, p.x);
			float outer_bound = 1.0 - smoothstep(0.975, 1.0, r);

			if (shape_mode == 1) {
				// === MODE 1: RING (safe inner circle r < 0.32, hazard 0.32..1.0) ===
				float inner_safe = smoothstep(0.295, 0.325, r);
				float inner_ring = smoothstep(0.30, 0.322, r) * (1.0 - smoothstep(0.355, 0.380, r));
				float outer_ring = smoothstep(0.905, 0.928, r) * (1.0 - smoothstep(0.965, 0.985, r));
				float ink_ring = smoothstep(0.965, 0.980, r) * (1.0 - smoothstep(0.990, 1.0, r));

				float rot_a = ang + TIME * 1.6;
				float dash_band = smoothstep(0.80, 0.82, r) * (1.0 - smoothstep(0.875, 0.895, r));
				float dash_pat = smoothstep(0.10, 0.30, sin(rot_a * 22.0));

				float fill_r = mix(0.33, 0.96, p_clamped);
				float inner_fill = inner_safe * (1.0 - smoothstep(fill_r - 0.025, fill_r + 0.015, r)) * smoothstep(0.0, 0.06, p_clamped);
				float lead_ring = (1.0 - smoothstep(0.0, 0.045, abs(r - fill_r))) * smoothstep(0.02, 0.10, p_clamped);

				float hot_lines = clamp(outer_ring + inner_ring * 1.05 + dash_band * dash_pat * 0.85 + lead_ring * 1.15, 0.0, 1.0);
				float fill_a = inner_fill * (0.28 + 0.22 * p_clamped) + inner_safe * (1.0 - smoothstep(0.91, 0.94, r)) * 0.12;

				vec3 rim_c = mix(primary_color.rgb * safe_i, gold_hi * (safe_i * 1.06), clamp(lead_ring * 0.60 + cf * 0.78, 0.0, 1.0));
				out_col = mix(primary_color.rgb * 0.96, rim_c, hot_lines);
				out_col = mix(out_col, hot_white * safe_i, lead_ring * 0.26);
				out_col = mix(out_col, vec3(0.03, 0.02, 0.03), ink_ring * 0.85);
				out_alpha = clamp(max(fill_a, max(hot_lines * 0.86, ink_ring * 0.85)) * outer_bound, 0.0, 0.92);
			} else if (shape_mode == 2) {
				// === MODE 2: CONE (forward +Z sector matching dir.dot(rel/dist) >= 0.35) ===
				float cos_lim = 0.35;
				float sin_lim = 0.93675;
				float abs_px = abs(p.x);
				float side_d = p.y * sin_lim - abs_px * cos_lim;
				float in_sector = smoothstep(-0.025, 0.020, side_d);
				float v_border = (1.0 - smoothstep(0.015, 0.058, abs(side_d))) * smoothstep(0.02, 0.08, r);

				float outer_arc = smoothstep(0.905, 0.928, r) * (1.0 - smoothstep(0.968, 0.986, r)) * in_sector;
				float mid_arc = smoothstep(0.52, 0.535, r) * (1.0 - smoothstep(0.555, 0.57, r)) * in_sector * 0.55;

				float fill_r = clamp(p_clamped, 0.0, 0.96);
				float inner_fill = in_sector * (1.0 - smoothstep(fill_r - 0.025, fill_r + 0.015, r)) * smoothstep(0.0, 0.06, p_clamped);
				float lead_arc = in_sector * (1.0 - smoothstep(0.0, 0.048, abs(r - fill_r))) * smoothstep(0.02, 0.10, p_clamped);

				float hot_lines = clamp(outer_arc + v_border * 1.05 + mid_arc + lead_arc * 1.15, 0.0, 1.0);
				float fill_a = inner_fill * (0.30 + 0.24 * p_clamped) + in_sector * (1.0 - smoothstep(0.91, 0.94, r)) * 0.13;

				vec3 rim_c = mix(primary_color.rgb * safe_i, gold_hi * (safe_i * 1.06), clamp(lead_arc * 0.55 + cf * 0.78, 0.0, 1.0));
				out_col = mix(primary_color.rgb * 0.96, rim_c, hot_lines);
				out_col = mix(out_col, hot_white * safe_i, lead_arc * 0.26);
				out_alpha = clamp(max(fill_a, hot_lines * 0.86) * outer_bound, 0.0, 0.92);
			} else if (shape_mode == 4) {
				// === MODE 4: BOSS ENRAGE WINDUP (Crimson-Gold Dual Rings + Danger Spikes + Charge Fill) ===
				float pulse = 0.85 + 0.15 * sin(TIME * 12.0 + p_clamped * 4.0);
				float outer_ring = smoothstep(0.90, 0.925, r) * (1.0 - smoothstep(0.968, 0.988, r));
				float inner_ring = smoothstep(0.755, 0.775, r) * (1.0 - smoothstep(0.815, 0.835, r));
				float ink_ring = smoothstep(0.968, 0.982, r) * (1.0 - smoothstep(0.992, 1.0, r));

				float rot_cw = ang + TIME * 2.1;
				float rot_ccw = ang - TIME * 2.8;
				float rune_band = smoothstep(0.835, 0.85, r) * (1.0 - smoothstep(0.892, 0.905, r));
				float rune_pat = smoothstep(0.05, 0.30, sin(rot_cw * 16.0));
				float spikes = smoothstep(0.78, 0.94, abs(cos(rot_ccw * 4.0))) * smoothstep(0.56, 0.62, r) * (1.0 - smoothstep(0.90, 0.93, r));

				float fill_r = clamp(p_clamped, 0.0, 0.95);
				float inner_fill = (1.0 - smoothstep(fill_r - 0.03, fill_r + 0.015, r)) * smoothstep(0.0, 0.06, p_clamped);
				float lead_ring = (1.0 - smoothstep(0.0, 0.058, abs(r - fill_r))) * smoothstep(0.02, 0.10, p_clamped);

				float swirl = 0.5 + 0.5 * sin(r * 14.0 - TIME * 8.0 + ang * 3.0);
				vec3 crimson_c = primary_color.rgb * (safe_i * 1.02);
				vec3 gold_c = gold_hi * (safe_i * 1.06);

				float hot_lines = clamp(outer_ring + inner_ring * 0.95 + rune_band * rune_pat * 0.90 + spikes * 0.95 + lead_ring * 1.25, 0.0, 1.0);
				float fill_a = inner_fill * (0.24 + 0.24 * p_clamped) * (0.82 + 0.18 * swirl) + (1.0 - smoothstep(0.91, 0.94, r)) * 0.11;

				vec3 ring_mix = mix(crimson_c, gold_c, clamp(inner_ring * 0.85 + spikes * 0.70 + lead_ring * 0.65, 0.0, 1.0));
				out_col = mix(crimson_c * 0.84, ring_mix * pulse, hot_lines);
				out_col = mix(out_col, hot_white * safe_i, lead_ring * 0.28);
				out_col = mix(out_col, vec3(0.03, 0.015, 0.025), ink_ring * 0.88);
				out_alpha = clamp(max(fill_a, max(hot_lines * 0.88, ink_ring * 0.86)) * outer_bound, 0.0, 0.92);
			} else {
				// === MODE 0: CIRCLE ===
				float outer_ring = smoothstep(0.905, 0.925, r) * (1.0 - smoothstep(0.965, 0.985, r));
				float ink_ring = smoothstep(0.965, 0.978, r) * (1.0 - smoothstep(0.988, 1.0, r));
				float rot_ang = ang + TIME * 1.55;
				float dash_band = smoothstep(0.79, 0.81, r) * (1.0 - smoothstep(0.875, 0.895, r));
				float dash_pat = smoothstep(0.15, 0.32, sin(rot_ang * 24.0));
				float cardinal = smoothstep(0.975, 0.992, abs(cos(ang * 2.0))) * smoothstep(0.68, 0.72, r) * (1.0 - smoothstep(0.90, 0.92, r));
				float mid_ring = smoothstep(0.47, 0.485, r) * (1.0 - smoothstep(0.50, 0.515, r)) * 0.45;

				float fill_r = clamp(p_clamped, 0.0, 0.96);
				float inner_fill = (1.0 - smoothstep(fill_r - 0.02, fill_r + 0.015, r)) * smoothstep(0.0, 0.06, p_clamped);
				float lead_ring = (1.0 - smoothstep(0.0, 0.048, abs(r - fill_r))) * smoothstep(0.02, 0.10, p_clamped);

				float hot_lines = clamp(outer_ring + dash_band * dash_pat * 0.85 + cardinal * 0.95 + lead_ring * 1.15 + mid_ring, 0.0, 1.0);
				float fill_a = inner_fill * (0.24 + 0.20 * p_clamped) + (1.0 - smoothstep(0.91, 0.93, r)) * 0.10;

				vec3 rim_c = mix(primary_color.rgb * safe_i, gold_hi * (safe_i * 1.06), clamp(lead_ring * 0.62 + cf * 0.80, 0.0, 1.0));
				out_col = mix(primary_color.rgb * 0.96, rim_c, hot_lines);
				out_col = mix(out_col, hot_white * safe_i, lead_ring * 0.26);
				out_col = mix(out_col, vec3(0.03, 0.02, 0.03), ink_ring * 0.85);
				out_alpha = clamp(max(fill_a, max(hot_lines * 0.86, ink_ring * 0.85)) * outer_bound, 0.0, 0.92);
			}
		}
	}

	ALBEDO = out_col;
	ALPHA = clamp(out_alpha * fade, 0.0, 1.0);
}
