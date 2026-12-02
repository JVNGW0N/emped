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
		if (dark_core > 0.5) {
			float core_obsidian = smoothstep(0.48, 0.88, tex_mask * (0.42 + 0.58 * shade));
			float rim_flame = smoothstep(0.08, 0.48, tex_mask);
			vec3 rim_col = mix(sec_wing, primary_color.rgb * (safe_i * 1.04), rim_flame);
			col = mix(rim_col, ink_color.rgb, core_obsidian * 0.92);
		} else {
			vec3 mid_c = mix(sec_wing, primary_color.rgb, clamp(shade * 0.86 + tex_mask * 0.16, 0.0, 1.0)) * safe_i;
			vec3 hot_c = mix(primary_color.rgb, vec3(0.98, 0.96, 0.90), 0.36) * safe_i;
			col = mix(mid_c, hot_c, smoothstep(0.76, 0.98, tex_mask * shade) * 0.56);
		}

		float life_fade = 1.0 - smoothstep(0.56, 1.0, progress);
		float edge_fade = 1.0 - smoothstep(0.84, 0.99, r);
		ALBEDO = col;
		ALPHA = clamp(tex_mask * life_fade * edge_fade, 0.0, 0.92);
	} else {
		// Snappy pop-in & razor sharpening over lifetime
		float pop = mix(0.76, 1.06, smoothstep(0.0, 0.14, progress)) * (1.0 - smoothstep(0.45, 1.0, progress) * 0.22);
		vec2 q = p / max(pop, 0.05);

		// 1) Long primary razor slash flare (tapers smoothly to needle tips along X)
		float ax = abs(q.x);
		float ay = abs(q.y);
		float half_w_h = mix(0.095, 0.028, progress) * pow(max(1.0 - ax * 0.98, 0.0), 1.35);
		float ray_h = (1.0 - smoothstep(half_w_h * 0.22, half_w_h + 0.014, ay)) * (1.0 - smoothstep(0.68, 0.98, ax));

		// 2) Shorter asymmetric perpendicular cross flare along Y
		float half_w_v = mix(0.072, 0.022, progress) * pow(max(1.0 - ay * 1.42, 0.0), 1.35);
		float ray_v = (1.0 - smoothstep(half_w_v * 0.22, half_w_v + 0.014, ax)) * (1.0 - smoothstep(0.44, 0.68, ay));

		// 3) Asymmetric tilted secondary glint streak (~34 deg)
		vec2 qd = vec2(q.x * 0.829 - q.y * 0.559, q.x * 0.559 + q.y * 0.829);
		float half_w_d = mix(0.042, 0.014, progress) * pow(max(1.0 - abs(qd.x) * 1.75, 0.0), 1.4);
		float ray_d = (1.0 - smoothstep(half_w_d * 0.2, half_w_d + 0.012, abs(qd.y))) * (1.0 - smoothstep(0.30, 0.56, abs(qd.x))) * 0.72;

		// 4) Irregular high-velocity needle spark rays radiating outward
		float norm_a = (ang + 3.14159265) * 0.15915494;
		float sec = floor(norm_a * 12.0);
		float sub = abs(fract(norm_a * 12.0) - 0.5) * 2.0;
		float h_len = hash11(sec * 17.3 + 4.1);
		float ray_len = mix(0.32, 0.94, h_len) * (1.0 - progress * 0.12);
		float needle_w = mix(0.11, 0.025, progress) * (1.0 - smoothstep(0.06, ray_len, r));
		float spark_needles = (1.0 - smoothstep(needle_w * 0.2, needle_w + 0.03, sub))
			* smoothstep(0.04, 0.14, r)
			* (1.0 - smoothstep(ray_len * 0.58, ray_len, r))
			* (1.0 - smoothstep(0.32, 0.92, progress));

		// 5) Compact crisp diamond core
		float diamond_r = ax + ay;
		float core_sz = mix(0.22, 0.06, smoothstep(0.0, 0.72, progress));
		float core_flash = (1.0 - smoothstep(core_sz * 0.30, core_sz + 0.025, diamond_r)) * (1.0 - smoothstep(0.40, 0.90, progress));

		// 6) Fast razor shock-ring ripple
		float ring_prog = 1.0 - pow(1.0 - clamp(progress * 1.45, 0.0, 1.0), 2.6);
		float ring_r = mix(0.08, 0.74, ring_prog);
		float ring_w = mix(0.030, 0.006, progress);
		float shock_ring = (1.0 - smoothstep(ring_w * 0.25, ring_w + 0.012, abs(r - ring_r))) * (1.0 - smoothstep(0.18, 0.64, progress)) * 0.70;

		float flare_mask = clamp(max(max(ray_h, ray_v), max(ray_d, max(spark_needles * 0.88, max(core_flash, shock_ring)))), 0.0, 1.0);
		float hot_center = clamp(max(core_flash, max(ray_h, ray_v) * (1.0 - smoothstep(0.08, 0.48, r))), 0.0, 1.0);

		if (style_mode > 0.5 && style_mode < 1.5) {
			float petals = (0.5 + 0.5 * cos(ang * 5.0 + progress * 4.0)) * (1.0 - smoothstep(0.18, 0.86, r));
			flare_mask = clamp(max(flare_mask * 0.82, smoothstep(0.36, 0.72, petals) * (1.0 - progress * 0.6)), 0.0, 1.0);
		} else if (style_mode >= 1.5 && style_mode < 2.5) {
			float bolts = pow(clamp(0.5 + 0.5 * sin(ang * 14.0 + r * 12.0), 0.0, 1.0), 4.0) * (1.0 - smoothstep(0.45, 0.96, r));
			flare_mask = clamp(max(flare_mask, bolts), 0.0, 1.0);
		} else if (style_mode >= 2.5 && style_mode < 3.5) {
			float swirl = smoothstep(0.68, 0.92, sin(ang * 2.0 + r * 6.5 - progress * 5.0) * 0.5 + 0.5) * (1.0 - smoothstep(0.25, 0.92, r));
			flare_mask = clamp(max(flare_mask * 0.75, swirl), 0.0, 1.0);
		} else if (style_mode >= 3.5 && style_mode < 4.5) {
			float hex_star = pow(clamp(0.5 + 0.5 * cos(ang * 6.0), 0.0, 1.0), 3.2) * (1.0 - smoothstep(0.35, 0.92, r));
			flare_mask = clamp(max(flare_mask * 0.72, hex_star), 0.0, 1.0);
		} else if (style_mode >= 4.5) {
			float x_arms = (1.0 - smoothstep(0.05, 0.14, abs(ax - ay))) * (1.0 - smoothstep(0.50, 0.90, r));
			float dia_ring = 1.0 - smoothstep(0.03, 0.08, abs((ax + ay) - mix(0.30, 0.88, progress)));
			flare_mask = clamp(max(flare_mask * 0.55, max(x_arms, dia_ring * 0.85)), 0.0, 1.0);
		}

		if (use_vfx_tex > 0.5) {
			float corner_a = texture(vfx_tex, vec2(0.01, 0.01)).a;
			vec4 tex_s = texture(vfx_tex, clamp(rot_uv, vec2(0.0), vec2(1.0)));
			float raw_a = (corner_a < 0.15) ? tex_s.a : dot(tex_s.rgb, vec3(0.32, 0.54, 0.14));
			float tex_mask = clamp(raw_a * alpha_boost, 0.0, 1.0);
			flare_mask = clamp(mix(flare_mask, max(flare_mask * 0.65, tex_mask), 0.70), 0.0, 1.0);
		}

		vec3 wing_col = mix(sec_wing, primary_color.rgb, 1.0 - smoothstep(0.12, 0.72, r)) * safe_i;
		vec3 hot_white = mix(primary_color.rgb, vec3(0.96, 0.94, 0.88), 0.50) * (safe_i * 1.02);

		vec3 col = mix(wing_col, hot_white, hot_center);
		float fringe = smoothstep(0.04, 0.16, flare_mask) * (1.0 - smoothstep(0.18, 0.34, flare_mask));
		col = mix(col, mix(ink_color.rgb, primary_color.rgb * 0.45, 0.5), fringe * 0.32);

		float life_fade = 1.0 - smoothstep(0.55, 1.0, progress);
		float bound = 1.0 - smoothstep(0.90, 1.0, r);
		ALBEDO = col;
		ALPHA = clamp(flare_mask * life_fade * bound, 0.0, 0.90);
	}
}
