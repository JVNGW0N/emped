shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

// WebGL2 gl_compatibility Multi-Shape PVE Boss Telegraph & Enrage Windup Shader
// shape_mode:
//   0 = CIRCLE (outer ink/neon ring + rotating rune dashes + center-out fill)
//   1 = RING   (safe inner center <safezone_ratio + hazard band safezone_ratio..1.0 + outward fill)
//   2 = CONE   (forward +Z sector cos>=0.35 + crisp V-borders + radial fill)
//   3 = LINE   (lane advancing from UV.y=0 to UV.y=1 + side rails + chevrons)
//   4 = ENRAGE (crimson-gold dual pulsing boundary rings + warning spikes + fill-up charge)
// theme_mode:
//   0 = Standard PVE Telegraph
//   1 = Whitebeard Gura-Gura Quake (crisp ink fracture web + cyan inner safezone sanctuary)
//   2 = Kaido Bolo Breath 3-Chain (scalloped cel flame-cloud rim + golden warning core)
//   3 = Itachi Amaterasu 3-Chain (obsidian pitch flame ring + jagged crimson-ink border)
uniform int shape_mode : hint_range(0, 4) = 0;
uniform int theme_mode : hint_range(0, 3) = 0;
uniform float safezone_ratio : hint_range(0.18, 0.55) = 0.32;
uniform vec4 primary_color : source_color = vec4(0.90, 0.30, 0.20, 1.0);
uniform vec4 secondary_color : source_color = vec4(0.88, 0.68, 0.24, 1.0);
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float counter_flash : hint_range(0.0, 1.0) = 0.0;
uniform float fade : hint_range(0.0, 1.0) = 1.0;
uniform float intensity : hint_range(0.5, 4.0) = 1.24;

float quake_crack_web(vec2 p, float r, float ang, float prog) {
	// Crisp anime radial + concentric glass-shatter fracture lines (WebGL2 safe)
	float jag_ang = ang + 0.065 * sin(r * 22.0 + ang * 3.0) + 0.032 * cos(r * 37.0 - ang * 5.0);
	float ray_a = abs(sin(jag_ang * 5.0));
	float ray_b = abs(sin(jag_ang * 7.0 + 1.15));
	float spoke_w = mix(0.032, 0.065, prog) / max(0.28, r);
	float spokes = (1.0 - smoothstep(spoke_w * 0.45, spoke_w, ray_a)) + 0.75 * (1.0 - smoothstep(spoke_w * 0.35, spoke_w * 0.82, ray_b)) * smoothstep(0.24, 0.38, r);
	// Angular glass-pane cross-fracture rings
	float ring_warp = r + 0.026 * sin(ang * 9.0) + 0.015 * cos(ang * 15.0 + 0.7);
	float cross_1 = 1.0 - smoothstep(0.012, 0.026, abs(ring_warp - 0.44));
	float cross_2 = 1.0 - smoothstep(0.012, 0.026, abs(ring_warp - 0.72));
	float radial_gate = smoothstep(0.06, 0.14, r) * (1.0 - smoothstep(0.92, 0.98, r));
	return clamp((spokes * 0.92 + (cross_1 + cross_2) * 0.65) * radial_gate, 0.0, 1.0);
}

void fragment() {
	vec3 out_col = primary_color.rgb;
	float out_alpha = 0.0;
	float safe_i = clamp(intensity, 0.5, 1.32);
	float p_clamped = clamp(progress, 0.0, 1.0);
	float cf = clamp(counter_flash, 0.0, 1.0);
	float sz_r = clamp(safezone_ratio, 0.18, 0.55);
	vec3 gold_hi = mix(secondary_color.rgb, vec3(0.95, 0.88, 0.56), 0.38);
	vec3 hot_white = vec3(0.96, 0.93, 0.84);
	vec3 ink_dark = vec3(0.03, 0.04, 0.09);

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

		// Whitebeard fault-line jagged center fracture crack
		float fault_crack = 0.0;
		if (theme_mode == 1) {
			float zig = 0.14 * sin(UV.y * 26.0) + 0.07 * cos(UV.y * 53.0);
			float d_zig = abs((UV.x - 0.5) * 2.0 - zig);
			fault_crack = (1.0 - smoothstep(0.025, 0.068, d_zig)) * smoothstep(0.02, 0.08, UV.y) * (1.0 - smoothstep(0.94, 0.99, UV.y));
		}

		float base_tint = 0.16 * (1.0 - smoothstep(0.84, 0.96, ax));
		float hot_lines = clamp(side_rail + front_cap + back_cap * 0.8 + lead_line * 1.2 + chev * 0.55 + fault_crack * 0.95, 0.0, 1.0);
		float fill_a = inner_fill * (0.28 + 0.24 * p_clamped) + base_tint;

		vec3 rim_c = mix(primary_color.rgb * safe_i, gold_hi * (safe_i * 1.06), clamp(lead_line * 0.55 + cf * 0.75, 0.0, 1.0));
		out_col = mix(primary_color.rgb * 0.96, rim_c, hot_lines);
		out_col = mix(out_col, hot_white * safe_i, clamp(lead_line * 0.28 + fault_crack * 0.58, 0.0, 1.0));
		out_col = mix(out_col, ink_dark, clamp(side_ink * 0.88 + fault_crack * 0.35 * (1.0 - p_clamped), 0.0, 0.90));
		out_alpha = clamp(max(fill_a, max(hot_lines * 0.88, side_ink * 0.84)), 0.0, 0.94);
	} else {
		vec2 p = (UV - vec2(0.5)) * 2.0;
		float r = length(p);
		if (r <= 1.0) {
			float ang = atan(p.y, p.x);
			float outer_bound = 1.0 - smoothstep(0.975, 1.0, r);

			if (shape_mode == 1) {
				// === MODE 1: RING (safe inner circle r < sz_r, hazard band sz_r..1.0) ===
				float inner_safe = smoothstep(sz_r - 0.022, sz_r + 0.008, r);
				float in_sanctuary = 1.0 - smoothstep(sz_r - 0.015, sz_r + 0.012, r);
				float inner_ring = smoothstep(sz_r - 0.020, sz_r - 0.002, r) * (1.0 - smoothstep(sz_r + 0.028, sz_r + 0.052, r));
				float inner_ink = smoothstep(sz_r - 0.032, sz_r - 0.018, r) * (1.0 - smoothstep(sz_r - 0.004, sz_r + 0.008, r));
				float outer_ring = smoothstep(0.905, 0.928, r) * (1.0 - smoothstep(0.965, 0.985, r));
				float ink_ring = smoothstep(0.965, 0.980, r) * (1.0 - smoothstep(0.990, 1.0, r));

				float rot_a = ang + TIME * 1.6;
				float dash_band = smoothstep(0.80, 0.82, r) * (1.0 - smoothstep(0.875, 0.895, r));
				float dash_pat = smoothstep(0.10, 0.30, sin(rot_a * 22.0));

				float fill_r = mix(sz_r + 0.01, 0.96, p_clamped);
				float inner_fill = inner_safe * (1.0 - smoothstep(fill_r - 0.025, fill_r + 0.015, r)) * smoothstep(0.0, 0.06, p_clamped);
				float lead_ring = (1.0 - smoothstep(0.0, 0.045, abs(r - fill_r))) * smoothstep(0.02, 0.10, p_clamped);

				float crack_h = 0.0;
				if (theme_mode == 1) {
					crack_h = quake_crack_web(p, r, ang, p_clamped) * inner_safe;
				}

				// Crisp inward safezone sanctuary tint + safe chevrons (especially unmistakable for Whitebeard Seaquake!)
				float safe_chev = 0.0;
				float safe_inner_circle = 0.0;
				if (in_sanctuary > 0.01) {
					float s_ring_r = sz_r * 0.62;
					safe_inner_circle = (1.0 - smoothstep(0.012, 0.028, abs(r - s_ring_r))) * in_sanctuary;
					float chev_p = fract(r * 8.0 + TIME * 1.4);
					safe_chev = (1.0 - smoothstep(0.08, 0.22, abs(chev_p - 0.5))) * smoothstep(0.15, 0.45, sin(ang * 8.0)) * in_sanctuary * step(0.08, r);
				}

				float hot_lines = clamp(outer_ring + inner_ring * 1.15 + dash_band * dash_pat * 0.85 + lead_ring * 1.18 + crack_h * 0.85, 0.0, 1.0);
				float fill_a = inner_fill * (0.30 + 0.24 * p_clamped) + inner_safe * (1.0 - smoothstep(0.91, 0.94, r)) * 0.14;

				vec3 hazard_pri = (theme_mode == 1) ? mix(primary_color.rgb, vec3(0.92, 0.32, 0.18), 0.38) : primary_color.rgb;
				vec3 safe_cyan = vec3(0.24, 0.92, 0.96);
				vec3 safe_bright = vec3(0.84, 0.99, 1.0);

				vec3 rim_c = mix(hazard_pri * safe_i, gold_hi * (safe_i * 1.06), clamp(lead_ring * 0.60 + cf * 0.78, 0.0, 1.0));
				out_col = mix(hazard_pri * 0.96, rim_c, hot_lines);
				out_col = mix(out_col, hot_white * safe_i, clamp(lead_ring * 0.28 + crack_h * 0.48, 0.0, 1.0));
				// Paint crystal-clear cyan safezone interior & crisp border
				float safe_fill_a = in_sanctuary * (theme_mode == 1 ? 0.26 : 0.14);
				float safe_line_a = clamp(inner_ring * 0.92 + safe_inner_circle * 0.68 + safe_chev * 0.55, 0.0, 1.0);
				vec3 safe_col = mix(safe_cyan, safe_bright, clamp(inner_ring * 0.72 + safe_inner_circle * 0.55 + safe_chev * 0.5, 0.0, 1.0));
				float safe_mix = clamp(in_sanctuary * 0.92 + inner_ring * 0.85, 0.0, 1.0);
				out_col = mix(out_col, safe_col * safe_i, safe_mix);
				out_col = mix(out_col, ink_dark, clamp(ink_ring * 0.88 + inner_ink * 0.86 + crack_h * 0.36 * (1.0 - p_clamped), 0.0, 0.90));
				float hazard_a = max(fill_a, max(hot_lines * 0.88, ink_ring * 0.86));
				float sanctuary_a = max(safe_fill_a, max(safe_line_a * (theme_mode == 1 ? 0.90 : 0.65), inner_ink * 0.86));
				out_alpha = clamp(max(hazard_a, sanctuary_a) * outer_bound, 0.0, 0.94);
			} else if (shape_mode == 2) {
				// === MODE 2: CONE (forward +Z sector matching dir.dot(rel/dist) >= 0.35) ===
				float cos_lim = 0.35;
				float sin_lim = 0.93675;
				float abs_px = abs(p.x);
				float side_d = p.y * sin_lim - abs_px * cos_lim;
				float in_sector = smoothstep(-0.025, 0.020, side_d);
				float v_border = (1.0 - smoothstep(0.015, 0.058, abs(side_d))) * smoothstep(0.02, 0.08, r);
				float v_ink = (1.0 - smoothstep(0.002, 0.018, abs(side_d + 0.022))) * smoothstep(0.03, 0.08, r);

				float outer_arc = smoothstep(0.905, 0.928, r) * (1.0 - smoothstep(0.968, 0.986, r)) * in_sector;
				float outer_ink = smoothstep(0.968, 0.982, r) * (1.0 - smoothstep(0.992, 1.0, r)) * in_sector;
				float mid_arc = smoothstep(0.52, 0.535, r) * (1.0 - smoothstep(0.555, 0.57, r)) * in_sector * 0.55;

				float fill_r = clamp(p_clamped, 0.0, 0.96);
				float inner_fill = in_sector * (1.0 - smoothstep(fill_r - 0.025, fill_r + 0.015, r)) * smoothstep(0.0, 0.06, p_clamped);
				float lead_arc = in_sector * (1.0 - smoothstep(0.0, 0.048, abs(r - fill_r))) * smoothstep(0.02, 0.10, p_clamped);

				float crack_c = 0.0;
				if (theme_mode == 1) {
					crack_c = quake_crack_web(p, r, ang, p_clamped) * in_sector;
				}

				float hot_lines = clamp(outer_arc + v_border * 1.08 + mid_arc + lead_arc * 1.18 + crack_c * 0.95, 0.0, 1.0);
				float fill_a = inner_fill * (0.30 + 0.24 * p_clamped) + in_sector * (1.0 - smoothstep(0.91, 0.94, r)) * 0.14;

				vec3 rim_c = mix(primary_color.rgb * safe_i, gold_hi * (safe_i * 1.06), clamp(lead_arc * 0.55 + cf * 0.78, 0.0, 1.0));
				out_col = mix(primary_color.rgb * 0.96, rim_c, hot_lines);
				out_col = mix(out_col, hot_white * safe_i, clamp(lead_arc * 0.30 + crack_c * 0.56, 0.0, 1.0));
				out_col = mix(out_col, ink_dark, clamp(outer_ink * 0.88 + v_ink * 0.84 + crack_c * 0.34 * (1.0 - p_clamped), 0.0, 0.90));
				out_alpha = clamp(max(fill_a, max(hot_lines * 0.88, max(outer_ink, v_ink) * 0.85)) * outer_bound, 0.0, 0.94);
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
				// === MODE 0: CIRCLE (Theme-Aware: Standard / Whitebeard Quake / Kaido Bolo / Itachi Amaterasu) ===
				float r_mod = r;
				if (theme_mode == 2) {
					// Kaido Bolo Breath 3-chain: scalloped 2-tier cel flame-cloud contour
					r_mod = r + 0.022 * sin(ang * 12.0 + TIME * 4.5);
				} else if (theme_mode == 3) {
					// Itachi Amaterasu 3-chain: sharp jagged obsidian flame tongues around rim
					r_mod = r + 0.030 * abs(sin(ang * 9.0 - TIME * 5.2)) - 0.015;
				}
				float outer_ring = smoothstep(0.895, 0.920, r_mod) * (1.0 - smoothstep(0.962, 0.984, r_mod));
				float ink_ring = smoothstep(0.960, 0.976, r_mod) * (1.0 - smoothstep(0.988, 1.0, r_mod));
				float rot_ang = ang + TIME * (theme_mode == 2 ? 2.4 : 1.55);
				float dash_band = smoothstep(0.79, 0.81, r) * (1.0 - smoothstep(0.875, 0.895, r));
				float dash_pat = smoothstep(0.15, 0.32, sin(rot_ang * (theme_mode == 3 ? 12.0 : 24.0)));
				float cardinal = smoothstep(0.972, 0.990, abs(cos(ang * (theme_mode == 3 ? 3.0 : 2.0)))) * smoothstep(0.62, 0.68, r) * (1.0 - smoothstep(0.89, 0.92, r));
				float mid_ring = smoothstep(0.47, 0.485, r) * (1.0 - smoothstep(0.50, 0.515, r)) * 0.50;

				float fill_r = clamp(p_clamped, 0.0, 0.96);
				float inner_fill = (1.0 - smoothstep(fill_r - 0.02, fill_r + 0.015, r)) * smoothstep(0.0, 0.06, p_clamped);
				float lead_ring = (1.0 - smoothstep(0.0, 0.052, abs(r - fill_r))) * smoothstep(0.02, 0.10, p_clamped);

				float extra_pat = 0.0;
				if (theme_mode == 1) {
					extra_pat = quake_crack_web(p, r, ang, p_clamped);
				} else if (theme_mode == 2) {
					// Kaido Bolo Breath cel target cross + inner flame step
					float ember_ring = smoothstep(0.24, 0.26, r) * (1.0 - smoothstep(0.30, 0.32, r));
					extra_pat = ember_ring * 0.85;
				} else if (theme_mode == 3) {
					// Itachi Amaterasu obsidian dark core with scarlet rim
					float ama_ring = (1.0 - smoothstep(0.02, 0.06, abs(r - 0.34))) * smoothstep(0.1, 0.5, sin(ang * 6.0 - TIME * 4.0) * 0.5 + 0.5);
					extra_pat = ama_ring * 0.90;
				}

				float hot_lines = clamp(outer_ring + dash_band * dash_pat * 0.85 + cardinal * 0.95 + lead_ring * 1.18 + mid_ring + extra_pat * 0.90, 0.0, 1.0);
				float fill_a = inner_fill * (0.26 + 0.22 * p_clamped) + (1.0 - smoothstep(0.91, 0.93, r)) * 0.12;

				if (theme_mode == 3) {
					// Pitch-obsidian Amaterasu interior + fierce crimson-scarlet anime rim
					vec3 ama_obsidian = vec3(0.04, 0.015, 0.06);
					vec3 ama_crimson = vec3(0.96, 0.16, 0.22) * safe_i;
					vec3 ama_gold = vec3(0.98, 0.42, 0.24) * safe_i;
					out_col = mix(ama_obsidian, ama_crimson, clamp(outer_ring * 0.95 + lead_ring * 1.0 + cardinal * 0.80 + dash_band * dash_pat * 0.70, 0.0, 1.0));
					out_col = mix(out_col, ama_gold, clamp(lead_ring * 0.55 + cf * 0.65, 0.0, 1.0));
					out_col = mix(out_col, ink_dark, ink_ring * 0.92);
					out_alpha = clamp(max(fill_a * 1.15, max(hot_lines * 0.90, ink_ring * 0.90)) * outer_bound, 0.0, 0.94);
				} else {
					vec3 rim_c = mix(primary_color.rgb * safe_i, gold_hi * (safe_i * 1.08), clamp(lead_ring * 0.64 + cf * 0.80 + (theme_mode == 2 ? outer_ring * 0.42 : 0.0), 0.0, 1.0));
					out_col = mix(primary_color.rgb * 0.96, rim_c, hot_lines);
					out_col = mix(out_col, hot_white * safe_i, clamp(lead_ring * 0.30 + (theme_mode == 1 ? extra_pat * 0.55 : 0.0), 0.0, 1.0));
					out_col = mix(out_col, ink_dark, clamp(ink_ring * 0.88 + (theme_mode == 1 ? extra_pat * 0.35 * (1.0 - p_clamped) : 0.0), 0.0, 0.90));
					out_alpha = clamp(max(fill_a, max(hot_lines * 0.88, ink_ring * 0.86)) * outer_bound, 0.0, 0.94);
				}
			}
		}
	}

	ALBEDO = out_col;
	ALPHA = clamp(out_alpha * fade, 0.0, 1.0);
}
