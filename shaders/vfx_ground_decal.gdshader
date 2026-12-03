shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

// WebGL2 gl_compatibility Polar-UV Ground Telegraph & Shattered Stone/Elemental Floor Decal Shader
// decal_mode:
//   0 = Ground Telegraph (crisp outer ring + rotating dashed rune ticks + center-out fill)
//   1 = Shattered Stone & Molten Magma Fissures (radial stone cracks + glowing lava crevices + outer soot)
//   2 = Frost Crystal Shatter (hexagonal ice lattice + radial crystal cracks + frost rim)
//   3 = Amaterasu Black Flames (jagged flickering obsidian flames + crimson-violet rim)
//   4 = Surgical Coordinate ROOM Grid (translucent cyan grid + scan pulse)
//   5 = Radial Stone Shatter & Elemental Scorch Seal (branching floor fractures + glowing crevices + feathered soot)
uniform int decal_mode : hint_range(0, 5) = 0;
uniform vec4 primary_color : source_color = vec4(1.0, 0.25, 0.15, 1.0);
uniform vec4 secondary_color : source_color = vec4(0.08, 0.04, 0.05, 1.0);
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float fade : hint_range(0.0, 1.0) = 1.0;
uniform float intensity : hint_range(0.5, 6.0) = 1.75;
uniform float use_vfx_tex : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D vfx_tex : source_color, filter_linear_mipmap, repeat_disable;

float hash21(vec2 p) {
	p = fract(p * vec2(234.34, 435.345));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

float hex_border(vec2 uv) {
	vec2 r_vec = vec2(1.0, 1.7320508);
	vec2 h_vec = r_vec * 0.5;
	vec2 a = mod(uv, r_vec) - h_vec;
	vec2 b = mod(uv - h_vec, r_vec) - h_vec;
	vec2 gv = (dot(a, a) < dot(b, b)) ? a : b;
	vec2 av = abs(gv);
	float c = dot(av, vec2(0.5, 0.8660254));
	return max(c, av.x);
}

// Sharp branching radial fracture field (eliminates flat circular disk look!)
float radial_shatter_cracks(vec2 p, float r, float ang, float spokes) {
	float warp = (vnoise(p * 4.5) - 0.5) * 0.36 + (vnoise(p * 11.0) - 0.5) * 0.14;
	float a_norm = (ang + 3.14159265 + warp) * 0.15915494;
	float sec = floor(a_norm * spokes);
	float frac_a = abs(fract(a_norm * spokes) - 0.5) * 2.0;
	float spoke_len = mix(0.55, 0.96, hash21(vec2(sec, 3.1)));
	float spoke_w = mix(0.18, 0.03, smoothstep(0.05, spoke_len, r));
	float main_spoke = (1.0 - smoothstep(spoke_w * 0.2, spoke_w + 0.04, frac_a)) * (1.0 - smoothstep(spoke_len * 0.72, spoke_len, r));

	// Secondary fine angular web cracks + concentric stress rings
	float frac_sub = abs(fract(a_norm * (spokes * 2.0) + 0.31) - 0.5) * 2.0;
	float sub_spoke = (1.0 - smoothstep(0.02, 0.10, frac_sub)) * smoothstep(0.18, 0.32, r) * (1.0 - smoothstep(0.58, 0.86, r));

	float n_ridge = 1.0 - abs(vnoise(p * 7.2 + vec2(1.9, -2.7)) * 2.0 - 1.0);
	float ring_crack = smoothstep(0.86, 0.96, n_ridge) * (1.0 - smoothstep(0.12, 0.82, r));
	return clamp(max(main_spoke, max(sub_spoke * 0.85, ring_crack * 0.80)), 0.0, 1.0);
}

void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float r = length(p);
	vec3 out_col = primary_color.rgb;
	float out_alpha = 0.0;

	if (r <= 1.0) {
		float ang = atan(p.y, p.x);
		float safe_i = clamp(intensity, 0.5, 2.25);

		if (decal_mode == 0) {
			// === MODE 0: Ground Telegraph ===
			float outer_bound = 1.0 - smoothstep(0.975, 1.0, r);
			float outer_ring = smoothstep(0.905, 0.925, r) * (1.0 - smoothstep(0.965, 0.985, r));
			float ink_ring = smoothstep(0.965, 0.978, r) * (1.0 - smoothstep(0.988, 1.0, r));

			float rot_ang = ang + TIME * 1.45;
			float dash_band = smoothstep(0.79, 0.81, r) * (1.0 - smoothstep(0.875, 0.895, r));
			float dash_pat = smoothstep(0.15, 0.32, sin(rot_ang * 24.0));
			float rune_ticks = dash_band * dash_pat;

			float cardinal = smoothstep(0.975, 0.992, abs(cos(ang * 2.0))) * smoothstep(0.68, 0.72, r) * (1.0 - smoothstep(0.90, 0.92, r));
			float mid_ring = smoothstep(0.47, 0.485, r) * (1.0 - smoothstep(0.50, 0.515, r)) * 0.45;

			float fill_r = clamp(progress, 0.0, 0.96);
			float inner_fill = (1.0 - smoothstep(fill_r - 0.02, fill_r + 0.015, r)) * smoothstep(0.0, 0.08, progress);
			float leading_ring = (1.0 - smoothstep(0.0, 0.048, abs(r - fill_r))) * smoothstep(0.02, 0.12, progress);

			float hot_lines = clamp(outer_ring + rune_ticks * 0.85 + cardinal * 0.95 + leading_ring * 1.15 + mid_ring, 0.0, 1.0);
			float fill_a = inner_fill * (0.24 + 0.18 * progress) + (1.0 - smoothstep(0.91, 0.93, r)) * 0.10;

			vec3 hot_col = mix(primary_color.rgb * safe_i, mix(primary_color.rgb, vec3(1.0, 0.96, 0.88), 0.55) * (safe_i * 1.1), leading_ring * 0.65);
			out_col = mix(primary_color.rgb * 1.12, hot_col, hot_lines);
			out_col = mix(out_col, vec3(0.03, 0.02, 0.03), ink_ring * 0.85);
			out_alpha = clamp(max(fill_a, max(hot_lines * 0.88, ink_ring * 0.85)) * outer_bound, 0.0, 1.0);
		} else if (decal_mode == 1) {
			// === MODE 1: Radial Shattered Stone + Molten Magma Fissures + Outer Soot ===
			float n_soot = vnoise(p * 4.2 + vec2(1.7, 2.3));
			float n_fine = vnoise(p * 10.5 - vec2(3.1, 1.4));
			float star_warp = abs(sin(ang * 5.0 + n_soot * 2.2)) * 0.16;
			float r_soot = r - star_warp + (n_soot - 0.5) * 0.24;

			float cracks = radial_shatter_cracks(p, r, ang, 11.0);
			float tex_soot = 0.0;
			if (use_vfx_tex > 0.5) {
				float ca1 = texture(vfx_tex, vec2(0.01, 0.01)).a;
				vec4 tex_d = texture(vfx_tex, UV);
				float tex_m = (ca1 < 0.15) ? tex_d.a : tex_d.r;
				float tex_c = tex_m * (1.0 - smoothstep(0.06, 0.32, tex_d.r) * 0.35);
				cracks = clamp(max(cracks * 0.75, tex_c), 0.0, 1.0);
				tex_soot = tex_m;
			}

			// Dark shattered rock core + crisp cel fracture lips (cracked basalt center, zero yellow puddle!)
			float rock_slab = 1.0 - smoothstep(0.46, 0.68, r_soot);
			float soot_halo = max((1.0 - smoothstep(0.50, 0.88, r_soot)) * (0.55 + 0.45 * n_fine), tex_soot * 0.72);
			float center_slab = smoothstep(0.32, 0.58, n_fine) * (1.0 - smoothstep(0.18, 0.42, r));
			float crack_mask = clamp(smoothstep(0.34, 0.62, cracks) - center_slab * 0.72, 0.0, 1.0) * (1.0 - smoothstep(0.72, 0.95, r));
			float crack_ink = smoothstep(0.16, 0.34, cracks) * (1.0 - crack_mask) * (1.0 - smoothstep(0.76, 0.96, r));

			float pulse = 0.90 + 0.10 * sin(TIME * 5.2 + n_soot * 6.0);
			float cool = progress * 0.85;
			float lava_glow = smoothstep(0.34 + cool * 0.42, 0.54 + cool * 0.25, crack_mask * (1.04 - r * 0.20));
			float core_gold = smoothstep(0.78 + cool * 0.30, 0.92 + cool * 0.12, crack_mask * (1.02 - r * 0.35));

			vec3 soot_col = vec3(0.05, 0.04, 0.05);
			vec3 crack_lip = vec3(0.14, 0.10, 0.10);
			vec3 molten = primary_color.rgb * min(safe_i, 1.18) * pulse;
			vec3 core_hot = mix(primary_color.rgb, vec3(1.0, 0.80, 0.26), 0.52) * min(safe_i, 1.18);

			out_col = mix(soot_col, crack_lip, rock_slab * 0.70);
			out_col = mix(out_col, vec3(0.03, 0.02, 0.03), crack_ink * 0.90);
			out_col = mix(out_col, molten, lava_glow);
			out_col = mix(out_col, core_hot, core_gold);

			float erode = smoothstep(progress * 1.15 - 0.10, progress * 1.15 + 0.06, n_soot * 0.55 + (1.0 - r) * 0.65);
			float shape_a = max(max(soot_halo * 0.58, rock_slab * 0.72), max(crack_mask * 0.96, crack_ink * 0.88));
			out_alpha = clamp(shape_a * erode * (1.0 - smoothstep(0.90, 1.0, r)), 0.0, 0.94);
		} else if (decal_mode == 2) {
			// === MODE 2: Frost Crystal Lattice & Radial Ice Shatter ===
			float n_frost = vnoise(p * 5.2 + vec2(4.2, 1.1));
			float r_ice = r + (n_frost - 0.5) * 0.24;
			float ice_mask = (1.0 - smoothstep(0.52, 0.84, r_ice)) * (1.0 - smoothstep(0.78, 0.98, r));
			float ice_cracks = radial_shatter_cracks(p, r, ang, 8.0);

			float hx = hex_border(p * 4.4);
			float hex_lines = smoothstep(0.42, 0.47, hx);
			float sc = cos(ang * 3.0);
			float sc2 = sc * sc;
			float star6 = (sc2 * sc2 * sc2) * (1.0 - smoothstep(0.10, 0.88, r));
			float frost_rim = smoothstep(0.62, 0.82, r_ice) * ice_mask;

			vec3 deep_ice = secondary_color.rgb * 0.55;
			vec3 cyan_ice = primary_color.rgb * min(safe_i, 1.15) * 0.82;
			vec3 crystal_white = vec3(0.88, 0.96, 1.0) * min(safe_i, 1.15) * 0.92;

			float facets = clamp(hex_lines * 0.82 + star6 * 0.62 + ice_cracks * 0.88 + frost_rim * 0.42, 0.0, 1.0);
			if (use_vfx_tex > 0.5) {
				float ca_i = texture(vfx_tex, vec2(0.01, 0.01)).a;
				vec4 tex_i = texture(vfx_tex, UV * 1.4);
				float tx_i = (ca_i < 0.15) ? tex_i.a : tex_i.r;
				facets = clamp(max(facets * 0.78, tx_i * 0.82), 0.0, 1.0);
			}
			out_col = mix(deep_ice, cyan_ice, smoothstep(0.28, 0.48, facets));
			out_col = mix(out_col, crystal_white, smoothstep(0.58, 0.74, ice_cracks * 0.62 + hex_lines * 0.52));

			float melt = smoothstep(progress * 1.15 - 0.10, progress * 1.15 + 0.08, n_frost * 0.55 + (1.0 - r) * 0.65);
			out_alpha = clamp(ice_mask * melt * (0.38 + facets * 0.54), 0.0, 0.88);
		} else if (decal_mode == 3) {
			// === MODE 3: Amaterasu Black Flames (crisp cel obsidian flames + sharp crimson rim) ===
			float t_step = floor(TIME * 18.0) * 0.35;
			float polar_n1 = vnoise(vec2(ang * 4.5, r * 5.0 - TIME * 3.8));
			float polar_n2 = vnoise(vec2(ang * 9.0 + 3.2, r * 8.5 - TIME * 6.2 + t_step));
			float flames = polar_n1 * 0.6 + polar_n2 * 0.4;
			if (use_vfx_tex > 0.5) {
				float ca_a = texture(vfx_tex, vec2(0.01, 0.01)).a;
				vec4 tex_a = texture(vfx_tex, UV);
				float tx_a = (ca_a < 0.15) ? tex_a.a : tex_a.r;
				flames = mix(flames, tx_a, 0.48);
			}

			float jagged_r = r + (flames - 0.5) * 0.38;
			float outer_flame = (1.0 - smoothstep(0.74, 0.82, jagged_r)) * (1.0 - smoothstep(0.84, 0.94, r));
			float core_black = 1.0 - smoothstep(0.60, 0.68, jagged_r);
			float rim_band = clamp(outer_flame - core_black, 0.0, 1.0);

			vec3 pitch_black = vec3(0.015, 0.008, 0.024);
			vec3 violet_crimson = mix(vec3(0.58, 0.06, 0.28), primary_color.rgb * 0.85, step(0.45, polar_n2)) * min(safe_i, 1.18);
			out_col = mix(pitch_black, violet_crimson, smoothstep(0.22, 0.42, rim_band));

			float burn_out = smoothstep(progress * 1.15 - 0.10, progress * 1.15 + 0.06, flames * 0.65 + (1.0 - r) * 0.55);
			out_alpha = clamp(outer_flame * burn_out * 0.92, 0.0, 0.92);
		} else if (decal_mode == 4) {
			// === MODE 4: Trafalgar Law ROOM Grid ===
			float outer_bound = 1.0 - smoothstep(0.975, 1.0, r);
			float ring_out = smoothstep(0.925, 0.945, r) * (1.0 - smoothstep(0.968, 0.985, r));
			float ring_in = smoothstep(0.855, 0.870, r) * (1.0 - smoothstep(0.885, 0.900, r)) * 0.75;
			float ring_mid = smoothstep(0.49, 0.502, r) * (1.0 - smoothstep(0.512, 0.525, r)) * 0.45;

			vec2 grid_uv = abs(fract(p * 5.0 + 0.5) - 0.5);
			float grid_line = 1.0 - smoothstep(0.018, 0.042, min(grid_uv.x, grid_uv.y));

			float rot_a = ang - TIME * 0.65;
			float deg_ticks = smoothstep(0.87, 0.885, r) * (1.0 - smoothstep(0.925, 0.94, r)) * smoothstep(0.65, 0.85, sin(rot_a * 36.0));
			float cross_axis = (1.0 - smoothstep(0.008, 0.020, min(abs(p.x), abs(p.y)))) * 0.65;

			float scan_r = fract(TIME * 0.85);
			float scan_wave = (1.0 - smoothstep(0.0, 0.06, abs(r - scan_r))) * 0.55;

			float lines = clamp(ring_out + ring_in + ring_mid + grid_line * 0.38 + deg_ticks * 0.80 + cross_axis + scan_wave, 0.0, 1.0);
			if (use_vfx_tex > 0.5) {
				vec4 tex_r = texture(vfx_tex, UV);
				lines = clamp(max(lines, max(tex_r.r, tex_r.a) * 0.88), 0.0, 1.0);
			}
			float base_tint = (1.0 - smoothstep(0.92, 0.97, r)) * 0.14;

			vec3 cyan_glow = mix(primary_color.rgb * (safe_i * 0.85), vec3(0.84, 0.96, 1.0) * safe_i, clamp(ring_out + scan_wave, 0.0, 1.0));
			out_col = cyan_glow;
			out_alpha = clamp(max(base_tint, lines * 0.86) * outer_bound * (1.0 - smoothstep(0.75, 1.0, progress)), 0.0, 1.0);
		} else {
			// === MODE 5: Radial Stone Shatter & Elemental Scorch Seal ===
			float n_scorch = vnoise(p * 4.8 + vec2(2.3, -1.9));
			float n_grain = vnoise(p * 12.0 - vec2(1.4, 2.8));
			float shatter = radial_shatter_cracks(p, r, ang, 10.0);
			float tex_soot = 0.0;
			if (use_vfx_tex > 0.5) {
				float ca5 = texture(vfx_tex, vec2(0.01, 0.01)).a;
				vec4 tex_d = texture(vfx_tex, UV);
				float tex_m = (ca5 < 0.15) ? tex_d.a : tex_d.r;
				float tex_c = tex_m * (1.0 - smoothstep(0.06, 0.32, tex_d.r) * 0.35);
				shatter = clamp(max(shatter * 0.72, tex_c), 0.0, 1.0);
				tex_soot = tex_m;
			}

			float r_warped = r + (n_scorch - 0.5) * 0.24 - abs(sin(ang * 4.0 + n_scorch)) * 0.12;
			float soot_fade = max((1.0 - smoothstep(0.32, 0.92, r_warped)) * (0.45 + 0.55 * n_grain), tex_soot * 0.72);
			float crack_glow = smoothstep(0.30, 0.78, shatter) * (1.0 - smoothstep(0.65, 0.95, r));

			vec3 char_col = mix(secondary_color.rgb, vec3(0.04, 0.04, 0.06), 0.65);
			vec3 glow_col = primary_color.rgb * safe_i;
			out_col = mix(char_col, glow_col, clamp(crack_glow * 0.92 + (1.0 - smoothstep(0.0, 0.35, r)) * 0.35, 0.0, 1.0));

			float vanish = 1.0 - smoothstep(0.55, 1.0, progress);
			float shape_a = max(soot_fade * 0.62, crack_glow * 0.88);
			out_alpha = clamp(shape_a * vanish * (1.0 - smoothstep(0.90, 1.0, r)), 0.0, 0.88);
		}
	}

	ALBEDO = out_col;
	ALPHA = clamp(out_alpha * fade, 0.0, 1.0);
}
