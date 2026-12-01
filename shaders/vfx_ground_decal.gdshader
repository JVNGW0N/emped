shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

// WebGL2 gl_compatibility Polar-UV Ground Telegraph & Elemental Floor Decal Shader
// decal_mode:
//   0 = LoL Ground Telegraph (crisp outer ring + rotating dashed rune ticks + center-out progress fill)
//   1 = Akainu Magma Crater (dark obsidian crust + glowing molten orange cracks eroding with progress)
//   2 = Aokiji Ice Frost (hexagonal icy cyan crystal sheen + frost rim)
//   3 = Itachi Amaterasu Black Flames (pure black jagged flame rings with crimson-violet edge)
//   4 = Trafalgar Law ROOM Grid (translucent cyan surgical coordinate ring)
//   5 = Clean Elemental / Scorch Seal (custom tinted outer rune ring + subtle charred center)
uniform int decal_mode : hint_range(0, 5) = 0;
uniform vec4 primary_color : source_color = vec4(1.0, 0.25, 0.15, 1.0);
uniform vec4 secondary_color : source_color = vec4(0.08, 0.04, 0.05, 1.0);
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float fade : hint_range(0.0, 1.0) = 1.0;
uniform float intensity : hint_range(0.5, 6.0) = 1.75;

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

// Crisp procedural hexagonal distance (0 at hex center, 0.5 at hex border)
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

void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float r = length(p);
	vec3 out_col = primary_color.rgb;
	float out_alpha = 0.0;

	if (r <= 1.0) {
	float ang = atan(p.y, p.x);
	float safe_i = clamp(intensity, 0.5, 2.25);

	if (decal_mode == 0) {
		// === MODE 0: LoL Ground Telegraph ===
		float outer_bound = 1.0 - smoothstep(0.975, 1.0, r);
		// Crisp outer danger ring
		float outer_ring = smoothstep(0.905, 0.925, r) * (1.0 - smoothstep(0.965, 0.985, r));
		// Thin dark ink outline hugging outer ring for sharp contrast on any floor
		float ink_ring = smoothstep(0.965, 0.978, r) * (1.0 - smoothstep(0.988, 1.0, r));

		// Rotating dashed rune ticks inside outer perimeter
		float rot_ang = ang + TIME * 1.45;
		float dash_band = smoothstep(0.79, 0.81, r) * (1.0 - smoothstep(0.875, 0.895, r));
		float dash_pat = smoothstep(0.15, 0.32, sin(rot_ang * 24.0));
		float rune_ticks = dash_band * dash_pat;

		// 4 cardinal danger notches + faint mid ring
		float cardinal = smoothstep(0.975, 0.992, abs(cos(ang * 2.0))) * smoothstep(0.68, 0.72, r) * (1.0 - smoothstep(0.90, 0.92, r));
		float mid_ring = smoothstep(0.47, 0.485, r) * (1.0 - smoothstep(0.50, 0.515, r)) * 0.45;

		// Center-out progress fill + razor-bright expanding leading shock ring!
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
		// === MODE 1: Akainu Magma Crater ===
		float n_edge = vnoise(p * 3.8 + vec2(1.7, 2.3));
		float r_crater = r + (n_edge - 0.5) * 0.24;
		float crater_mask = 1.0 - smoothstep(0.76, 0.95, r_crater);

		// Angular tectonic cracks (ridge noise + radial fracture lines)
		float n1 = vnoise(p * 4.8);
		float n2 = vnoise(p * 9.6 + vec2(3.1, -1.9));
		float ridge1 = 1.0 - abs(n1 * 2.0 - 1.0);
		float ridge2 = 1.0 - abs(n2 * 2.0 - 1.0);
		float s_rad = sin(ang * 5.0 + n1 * 2.4);
		float s_r2 = s_rad * s_rad;
		float s_r4 = s_r2 * s_r2;
		float radial_crack = (s_r4 * s_r4) * (1.0 - smoothstep(0.15, 0.88, r));
		float r1_2 = ridge1 * ridge1;
		float r2_2 = ridge2 * ridge2;
		float crack_field = max((r1_2 * r1_2) * 0.85 + (r2_2 * r2_2 * ridge2) * 0.45, radial_crack * 0.95);

		// Molten heat pulses & cools/erodes as progress goes 0 -> 1
		float pulse = 0.88 + 0.12 * sin(TIME * 5.0 + n1 * 6.0);
		float cool = progress * 0.85;
		float lava_mask = smoothstep(0.32 + cool * 0.45, 0.64 + cool * 0.35, crack_field * (1.15 - r * 0.45));
		float hot_core = smoothstep(0.62 + cool * 0.35, 0.88 + cool * 0.20, crack_field * (1.2 - r * 0.4));

		vec3 obsidian = secondary_color.rgb;
		vec3 molten = primary_color.rgb * safe_i * pulse;
		vec3 white_hot = mix(primary_color.rgb, vec3(1.0, 0.84, 0.30), 0.55) * (safe_i * 1.15);

		out_col = mix(obsidian, molten, lava_mask);
		out_col = mix(out_col, white_hot, hot_core);

		// Erode charred crust cleanly as progress nears 1.0
		float erode = smoothstep(progress * 1.15 - 0.18, progress * 1.15 + 0.08, n_edge * 0.6 + (1.0 - r) * 0.65);
		out_alpha = clamp(crater_mask * erode * 0.92, 0.0, 1.0);
	} else if (decal_mode == 2) {
		// === MODE 2: Aokiji Ice Frost ===
		float n_frost = vnoise(p * 5.2 + vec2(4.2, 1.1));
		float r_ice = r + (n_frost - 0.5) * 0.18;
		float ice_mask = 1.0 - smoothstep(0.80, 0.96, r_ice);

		// Hexagonal crystal lattice + 6-spoke snowflake star rays
		float hx = hex_border(p * 4.4);
		float hex_lines = smoothstep(0.41, 0.485, hx);
		float sc = cos(ang * 3.0);
		float sc2 = sc * sc;
		float sc4 = sc2 * sc2;
		float star6 = (sc4 * sc4 * sc2) * (1.0 - smoothstep(0.10, 0.90, r));
		float frost_rim = smoothstep(0.62, 0.86, r_ice) * ice_mask;
		float shimmer = smoothstep(0.76, 0.94, vnoise(p * 11.0 + vec2(TIME * 0.35, -TIME * 0.25)));

		vec3 deep_ice = secondary_color.rgb;
		vec3 cyan_ice = primary_color.rgb * (safe_i * 0.85);
		vec3 crystal_white = vec3(0.86, 0.96, 1.0) * (safe_i * 0.95);

		float facets = clamp(hex_lines * 0.85 + star6 * 0.75 + frost_rim * 0.65, 0.0, 1.0);
		out_col = mix(deep_ice, cyan_ice, clamp(0.42 + facets * 0.58, 0.0, 1.0));
		out_col = mix(out_col, crystal_white, clamp(hex_lines * 0.50 + shimmer * 0.55 + frost_rim * 0.40, 0.0, 1.0));

		float melt = smoothstep(progress * 1.15 - 0.15, progress * 1.15 + 0.10, n_frost * 0.55 + (1.0 - r) * 0.65);
		out_alpha = clamp(ice_mask * melt * (0.55 + facets * 0.32), 0.0, 1.0);
	} else if (decal_mode == 3) {
		// === MODE 3: Itachi Amaterasu Black Flames ===
		// Jagged flickering polar flame ring: pure black ink core + crimson-violet burning rim!
		float t_step = floor(TIME * 18.0) * 0.35;
		float polar_n1 = vnoise(vec2(ang * 4.5, r * 5.0 - TIME * 3.8));
		float polar_n2 = vnoise(vec2(ang * 9.0 + 3.2, r * 8.5 - TIME * 6.2 + t_step));
		float flames = polar_n1 * 0.6 + polar_n2 * 0.4;

		float jagged_r = r + (flames - 0.5) * 0.34;
		// Outer black flame silhouette
		float outer_flame = 1.0 - smoothstep(0.84, 0.94, jagged_r);
		float core_black = 1.0 - smoothstep(0.72, 0.82, jagged_r);

		// Inner flaming fissure ring so center also flickers with crimson-violet embers
		float inner_ring = smoothstep(0.32, 0.40, jagged_r) * (1.0 - smoothstep(0.46, 0.54, jagged_r));
		float rim_band = clamp((outer_flame - core_black) + inner_ring * 0.75, 0.0, 1.0);

		vec3 pitch_black = vec3(0.015, 0.005, 0.025);
		vec3 violet_crimson = mix(vec3(0.68, 0.05, 0.92), primary_color.rgb, polar_n2) * safe_i;

		out_col = mix(pitch_black, violet_crimson, smoothstep(0.18, 0.55, rim_band));

		float burn_out = smoothstep(progress * 1.15 - 0.15, progress * 1.15 + 0.08, flames * 0.65 + (1.0 - r) * 0.55);
		out_alpha = clamp(outer_flame * burn_out * 0.95, 0.0, 1.0);
	} else if (decal_mode == 4) {
		// === MODE 4: Trafalgar Law ROOM Grid ===
		float outer_bound = 1.0 - smoothstep(0.975, 1.0, r);
		// Crisp double surgical perimeter rings
		float ring_out = smoothstep(0.925, 0.945, r) * (1.0 - smoothstep(0.968, 0.985, r));
		float ring_in = smoothstep(0.855, 0.870, r) * (1.0 - smoothstep(0.885, 0.900, r)) * 0.75;
		float ring_mid = smoothstep(0.49, 0.502, r) * (1.0 - smoothstep(0.512, 0.525, r)) * 0.45;

		// Surgical Cartesian coordinate grid inside circle
		vec2 grid_uv = abs(fract(p * 5.0 + 0.5) - 0.5);
		float grid_line = 1.0 - smoothstep(0.018, 0.042, min(grid_uv.x, grid_uv.y));

		// Rotating surgical degree ticks (36 fine ticks) + crosshairs
		float rot_a = ang - TIME * 0.65;
		float deg_ticks = smoothstep(0.87, 0.885, r) * (1.0 - smoothstep(0.925, 0.94, r)) * smoothstep(0.65, 0.85, sin(rot_a * 36.0));
		float cross_axis = (1.0 - smoothstep(0.008, 0.020, min(abs(p.x), abs(p.y)))) * 0.65;

		// Gentle expanding scan pulse
		float scan_r = fract(TIME * 0.85);
		float scan_wave = (1.0 - smoothstep(0.0, 0.06, abs(r - scan_r))) * 0.55;

		float lines = clamp(ring_out + ring_in + ring_mid + grid_line * 0.38 + deg_ticks * 0.80 + cross_axis + scan_wave, 0.0, 1.0);
		float base_tint = (1.0 - smoothstep(0.92, 0.97, r)) * 0.14;

		vec3 cyan_glow = mix(primary_color.rgb * (safe_i * 0.85), vec3(0.84, 0.96, 1.0) * safe_i, clamp(ring_out + scan_wave, 0.0, 1.0));
		out_col = cyan_glow;
		out_alpha = clamp(max(base_tint, lines * 0.86) * outer_bound * (1.0 - smoothstep(0.75, 1.0, progress)), 0.0, 1.0);
	} else {
		// === MODE 5: Clean Elemental / Neutral Scorch / Prism Seal ===
		float n_scorch = vnoise(p * 4.6 + vec2(2.3, -1.9));
		float outer_bound = 1.0 - smoothstep(0.90, 0.99, r + (n_scorch - 0.5) * 0.12);
		float outer_ring = smoothstep(0.80, 0.84, r) * (1.0 - smoothstep(0.89, 0.93, r));
		float inner_ring = smoothstep(0.44, 0.47, r) * (1.0 - smoothstep(0.51, 0.54, r)) * 0.65;
		float st = abs(cos(ang * 4.0 + n_scorch * 1.4));
		float st2 = st * st;
		float streaks = (st2 * st2 * st2 * st) * (1.0 - smoothstep(0.15, 0.86, r)) * 0.65;
		float fill_a = (1.0 - smoothstep(0.0, 0.85, r)) * 0.42;
		float line_m = clamp(outer_ring + inner_ring + streaks * 0.55, 0.0, 1.0);
		out_col = mix(secondary_color.rgb, primary_color.rgb * safe_i, clamp(line_m * 0.9 + 0.15, 0.0, 1.0));
		float vanish = 1.0 - smoothstep(0.55, 1.0, progress);
		out_alpha = clamp(max(fill_a, line_m * 0.82) * outer_bound * vanish, 0.0, 0.82);
	}
	}

	ALBEDO = out_col;
	ALPHA = clamp(out_alpha * fade, 0.0, 1.0);
}
