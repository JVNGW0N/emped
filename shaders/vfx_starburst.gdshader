shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

// AAA Anime Asymmetric Cross-Lens Flare, Needle Spark & Textured Skill Card Shader
// Supports both billboarded quads (billboard_mode=1) and true 3D local cards (billboard_mode=0),
// plus tex_only CC0 sprite mode and dark_core mode (Amaterasu / Black Hole).
uniform vec4 primary_color : source_color = vec4(0.92, 0.70, 0.24, 1.0);
uniform vec4 secondary_color : source_color = vec4(0.86, 0.40, 0.16, 1.0);
uniform vec4 ink_color : source_color = vec4(0.05, 0.04, 0.07, 1.0);
uniform float intensity : hint_range(0.5, 6.0) = 1.20;
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float spin_angle : hint_range(-6.283185, 6.283185) = 0.0;
uniform float use_secondary : hint_range(0.0, 1.0) = 0.0;
uniform float style_mode : hint_range(0.0, 5.0) = 0.0;
uniform float use_vfx_tex : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D vfx_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform float billboard_mode : hint_range(0.0, 1.0) = 1.0;
uniform float tex_only : hint_range(0.0, 1.0) = 0.0;
uniform float spin_speed : hint_range(-24.0, 24.0) = 0.0;
uniform float alpha_boost : hint_range(0.2, 2.4) = 1.0;
uniform float dark_core : hint_range(0.0, 1.0) = 0.0;
uniform float uv_scale : hint_range(0.25, 3.0) = 1.0;

float hash11(float p) {
	p = fract(p * 0.1031);
	p *= p + 33.33;
	p *= p + p;
	return fract(p);
}

void vertex() {
	if (billboard_mode > 0.5) {
		float c = cos(spin_angle);
		float s = sin(spin_angle);
		vec3 v = VERTEX;
		VERTEX = vec3(v.x * c - v.y * s, v.x * s + v.y * c, v.z);

		float sx = length(MODEL_MATRIX[0].xyz);
		float sy = length(MODEL_MATRIX[1].xyz);
		float sz = length(MODEL_MATRIX[2].xyz);
		mat4 bb = mat4(
			INV_VIEW_MATRIX[0] * sx,
			INV_VIEW_MATRIX[1] * sy,
			INV_VIEW_MATRIX[2] * sz,
			MODEL_MATRIX[3]
		);
		MODELVIEW_MATRIX = VIEW_MATRIX * bb;
	}
}

void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float r = length(p);
	float ang = atan(p.y, p.x);

	float uv_rot = TIME * spin_speed + (billboard_mode <= 0.5 ? spin_angle : 0.0);
	float rc = cos(uv_rot);
	float rs = sin(uv_rot);
	vec2 p_rot = vec2(p.x * rc - p.y * rs, p.x * rs + p.y * rc) / max(uv_scale, 0.25);
	vec2 rot_uv = p_rot * 0.5 + vec2(0.5);

	float safe_i = clamp(intensity, 0.55, 1.28);
	vec3 sec_wing = mix(primary_color.rgb, secondary_color.rgb, use_secondary);

	if (tex_only > 0.5 && use_vfx_tex > 0.5) {
		float in_bounds = step(0.0, rot_uv.x) * step(rot_uv.x, 1.0) * step(0.0, rot_uv.y) * step(rot_uv.y, 1.0);
		float corner_a = texture(vfx_tex, vec2(0.01, 0.01)).a;
		vec4 tex_s = texture(vfx_tex, clamp(rot_uv, vec2(0.0), vec2(1.0)));
		float shade = clamp(dot(tex_s.rgb, vec3(0.32, 0.54, 0.14)), 0.0, 1.0);
		float raw_m = (corner_a < 0.15) ? (tex_s.a * in_bounds) : (shade * in_bounds);
		float tex_mask = clamp(raw_m * alpha_boost, 0.0, 1.0);

		vec3 col;
		float hard_cut = smoothstep(0.18, 0.34, tex_mask);
		if (dark_core > 0.5) {
			float core_obsidian = smoothstep(0.42, 0.64, tex_mask * (0.42 + 0.58 * shade));
			float rim_flame = smoothstep(0.16, 0.38, tex_mask);
			vec3 rim_col = mix(sec_wing, primary_color.rgb * (safe_i * 1.04), rim_flame);
			col = mix(rim_col, ink_color.rgb, core_obsidian * 0.96);
		} else {
			float cel_hi = smoothstep(0.58, 0.68, tex_mask * shade);
			float cel_ink = hard_cut * (1.0 - smoothstep(0.34, 0.48, tex_mask));
			vec3 mid_c = mix(sec_wing, primary_color.rgb, smoothstep(0.34, 0.52, shade)) * safe_i;
			vec3 hot_c = mix(primary_color.rgb, vec3(0.98, 0.96, 0.90), 0.58) * safe_i;
			col = mix(mid_c, hot_c, cel_hi);
			col = mix(col, ink_color.rgb, cel_ink * 0.88);
		}

		float life_fade = 1.0 - smoothstep(0.56, 1.0, progress);
		float edge_fade = 1.0 - smoothstep(0.86, 0.99, r);
		ALBEDO = col;
		ALPHA = clamp(hard_cut * life_fade * edge_fade * 0.95, 0.0, 0.95);
	} else {
		// Snappy anime 1-2 frame hold & razor sharpening (bold comic impact star + dark ink outline!)
		float pop = mix(0.82, 1.08, smoothstep(0.0, 0.12, progress)) * (1.0 - smoothstep(0.55, 1.0, progress) * 0.24);
		vec2 q = p / max(pop, 0.05);

		// 1) Bold primary asymmetric anime impact slash along X
		float ax = abs(q.x);
		float ay = abs(q.y);
		float half_w_h = mix(0.165, 0.048, progress) * pow(max(1.0 - ax * 0.96, 0.0), 1.15);
		float ray_h = (1.0 - smoothstep(half_w_h * 0.68, half_w_h + 0.018, ay)) * (1.0 - smoothstep(0.82, 0.98, ax));

		// 2) Bold perpendicular cross spike along Y
		float half_w_v = mix(0.130, 0.038, progress) * pow(max(1.0 - ay * 1.24, 0.0), 1.15);
		float ray_v = (1.0 - smoothstep(half_w_v * 0.68, half_w_v + 0.018, ax)) * (1.0 - smoothstep(0.58, 0.78, ay));

		// 3) Asymmetric tilted secondary manga strike (~34 deg)
		vec2 qd = vec2(q.x * 0.829 - q.y * 0.559, q.x * 0.559 + q.y * 0.829);
		float half_w_d = mix(0.090, 0.026, progress) * pow(max(1.0 - abs(qd.x) * 1.48, 0.0), 1.2);
		float ray_d = (1.0 - smoothstep(half_w_d * 0.68, half_w_d + 0.016, abs(qd.y))) * (1.0 - smoothstep(0.42, 0.64, abs(qd.x))) * 0.92;

		// 4) Bold irregular jagged comic impact spikes radiating outward (8 asymmetric sectors)
		float norm_a = (ang + 3.14159265) * 0.15915494;
		float sec = floor(norm_a * 8.0);
		float sub = abs(fract(norm_a * 8.0) - 0.5) * 2.0;
		float h_len = hash11(sec * 17.3 + 4.1);
		float ray_len = mix(0.42, 0.94, h_len) * (1.0 - progress * 0.10);
		float needle_w = mix(0.24, 0.07, progress) * (1.0 - smoothstep(0.08, ray_len, r));
		float spark_needles = (1.0 - smoothstep(needle_w * 0.65, needle_w + 0.03, sub))
			* smoothstep(0.02, 0.10, r)
			* (1.0 - smoothstep(ray_len * 0.82, ray_len, r))
			* (1.0 - smoothstep(0.45, 0.95, progress));

		// 5) Bold 4-point manga diamond core
		float diamond_r = ax + ay;
		float core_sz = mix(0.32, 0.10, smoothstep(0.0, 0.72, progress));
		float core_flash = (1.0 - smoothstep(core_sz * 0.68, core_sz + 0.025, diamond_r)) * (1.0 - smoothstep(0.50, 0.94, progress));

		float flare_mask = clamp(max(max(ray_h, ray_v), max(ray_d, max(spark_needles, core_flash))), 0.0, 1.0);

		if (style_mode > 0.5 && style_mode < 1.5) {
			float petals = (0.5 + 0.5 * cos(ang * 5.0 + progress * 3.5)) * (1.0 - smoothstep(0.24, 0.88, r));
			flare_mask = clamp(max(flare_mask * 0.90, smoothstep(0.42, 0.58, petals) * (1.0 - progress * 0.55)), 0.0, 1.0);
		} else if (style_mode >= 1.5 && style_mode < 2.5) {
			float bolts = pow(clamp(0.5 + 0.5 * sin(ang * 10.0 + r * 10.0), 0.0, 1.0), 3.0) * (1.0 - smoothstep(0.52, 0.94, r));
			flare_mask = clamp(max(flare_mask, smoothstep(0.35, 0.52, bolts)), 0.0, 1.0);
		} else if (style_mode >= 2.5 && style_mode < 3.5) {
			float swirl = smoothstep(0.58, 0.72, sin(ang * 2.0 + r * 6.0 - progress * 5.0) * 0.5 + 0.5) * (1.0 - smoothstep(0.28, 0.90, r));
			flare_mask = clamp(max(flare_mask * 0.85, swirl), 0.0, 1.0);
		} else if (style_mode >= 3.5 && style_mode < 4.5) {
			float hex_star = pow(clamp(0.5 + 0.5 * cos(ang * 6.0), 0.0, 1.0), 2.8) * (1.0 - smoothstep(0.38, 0.92, r));
			flare_mask = clamp(max(flare_mask * 0.85, smoothstep(0.34, 0.50, hex_star)), 0.0, 1.0);
		} else if (style_mode >= 4.5) {
			float x_arms = (1.0 - smoothstep(0.08, 0.14, abs(ax - ay))) * (1.0 - smoothstep(0.56, 0.92, r));
			flare_mask = clamp(max(flare_mask * 0.70, x_arms), 0.0, 1.0);
		}

		// Hard cel silhouette + thick dark ink border + 2-tone color fill (ZERO fuzzy glow!)
		float outer_cut = smoothstep(0.14, 0.24, flare_mask);
		float fill_cut = smoothstep(0.38, 0.48, flare_mask);
		float core_cut = smoothstep(0.72, 0.82, max(core_flash, flare_mask * (1.0 - smoothstep(0.18, 0.56, r))));

		vec3 vivid_col = mix(sec_wing, primary_color.rgb, smoothstep(0.25, 0.65, 1.0 - r)) * min(safe_i, 1.18);
		vec3 paper_core = mix(primary_color.rgb, vec3(0.99, 0.98, 0.93), 0.84) * min(safe_i, 1.14);

		vec3 col = mix(ink_color.rgb, vivid_col, fill_cut);
		col = mix(col, paper_core, core_cut);

		float life_fade = 1.0 - smoothstep(0.62, 1.0, progress);
		float bound = 1.0 - smoothstep(0.90, 0.99, r);
		ALBEDO = col;
		ALPHA = clamp(outer_cut * life_fade * bound * 0.96, 0.0, 0.96);
	}
}
