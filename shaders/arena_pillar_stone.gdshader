shader_type spatial;
render_mode diffuse_toon, specular_toon;

// Ancient Ruined Travertine & Fluted Marble Pillar / Arch / Wall / Dais Shader v2
// Harmonized mid-value travertine palette + optional albedo/normal texture support +
// 3-band cool-indigo shadow anime cel lighting with metallic gold rune glints.

uniform vec4 marble_light : source_color = vec4(0.74, 0.68, 0.58, 1.0);
uniform vec4 marble_shadow : source_color = vec4(0.46, 0.41, 0.35, 1.0);
uniform vec4 crevice_moss : source_color = vec4(0.24, 0.39, 0.36, 1.0);
uniform vec4 gold_rune_color : source_color = vec4(0.88, 0.68, 0.24, 1.0);
uniform vec4 rim_color : source_color = vec4(0.95, 0.87, 0.68, 1.0);

uniform float fluting_strength : hint_range(0.0, 1.0) = 0.55;
uniform float fluting_count : hint_range(4.0, 24.0) = 14.0;
uniform float rune_band_strength : hint_range(0.0, 1.0) = 0.85;
uniform float moss_amount : hint_range(0.0, 1.0) = 0.36;
uniform float rim_strength : hint_range(0.0, 1.2) = 0.32;

// Optional texture hooks (bound automatically when assets/textures/arena/*.png exist)
uniform sampler2D pillar_albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform float use_pillar_albedo_tex : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D stone_normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float use_stone_normal_tex : hint_range(0.0, 1.0) = 0.0;
uniform float tex_uv_scale : hint_range(0.05, 1.0) = 0.28;

varying vec3 v_world_pos;
varying vec3 v_world_normal;
varying vec3 v_local_pos;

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
	return vnoise(p) * 0.64 + vnoise(p * 2.15 + vec2(3.1, 5.7)) * 0.36;
}

void vertex() {
	v_local_pos = VERTEX;
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 wp = v_world_pos;
	vec3 wn = normalize(v_world_normal);
	float vertical_face = 1.0 - smoothstep(0.55, 0.85, abs(wn.y));

	// 1) Classical fluted column vertical grooves
	float flute_wave = sin(UV.x * 6.2831853 * fluting_count);
	float flute_groove = smoothstep(-0.35, 0.65, flute_wave);
	float flute_shade = mix(1.0, mix(0.74, 1.05, flute_groove), fluting_strength * vertical_face);

	// 2) Horizontal masonry courses & vertical weathering streaks
	float course_f = fract(wp.y * 0.92);
	float course_seam = 1.0 - smoothstep(0.025, 0.072, min(course_f, 1.0 - course_f));
	course_seam *= (1.0 - fluting_strength * 0.65) * vertical_face;

	vec2 streak_uv = vec2((wp.x + wp.z) * 1.45, wp.y * 0.28);
	float streaks = vnoise(streak_uv);
	float grain = fbm2(vec2(wp.x * 1.8 + wp.z * 1.3, wp.y * 1.5));

	vec3 col = mix(marble_shadow.rgb, marble_light.rgb, grain * 0.65 + 0.30);
	float top_light = smoothstep(0.6, 0.9, wn.y);
	// Planar XZ masonry seams & texture coords on horizontal dais tops so they never stretch into 1D stripes
	vec2 top_uv = wp.xz * 0.48;
	top_uv.x += mod(floor(top_uv.y), 2.0) * 0.5;
	vec2 top_f = fract(top_uv);
	float top_seam = (1.0 - smoothstep(0.025, 0.072, min(min(top_f.x, 1.0 - top_f.x), min(top_f.y, 1.0 - top_f.y)))) * top_light;
	if (use_pillar_albedo_tex > 0.5) {
		vec2 puv = mix(vec2((wp.x + wp.z) * tex_uv_scale, wp.y * tex_uv_scale), wp.xz * tex_uv_scale, top_light);
		vec3 ptex = texture(pillar_albedo_tex, puv).rgb;
		col = mix(col, clamp(ptex * 0.80, vec3(0.08), vec3(0.42)), 0.58);
	}
	col *= flute_shade;
	col = mix(col, marble_shadow.rgb * 0.72, streaks * 0.34 * vertical_face);
	col = mix(col, marble_shadow.rgb * 0.52, max(course_seam * 0.74, top_seam * 0.72));

	// 3) Moss & sky-azure crevice tinting along lower bases and horizontal seams
	float base_moss = (1.0 - smoothstep(0.0, 1.85, max(0.0, wp.y))) * smoothstep(0.32, 0.76, vnoise(wp.xz * 1.2 + vec2(wp.y * 0.7)));
	float seam_moss = course_seam * smoothstep(0.42, 0.75, grain);
	float flute_crevice = (1.0 - flute_groove) * fluting_strength * vertical_face * 0.38;
	float moss_mask = clamp((base_moss * 0.75 + seam_moss * 0.55 + flute_crevice) * moss_amount, 0.0, 0.72);
	col = mix(col, crevice_moss.rgb, moss_mask);

	// 4) Carved Golden-Rune Accent Bands
	float band_a = 1.0 - smoothstep(0.05, 0.14, abs(fract(wp.y * 0.34 + 0.18) - 0.5));
	float band_edge = 1.0 - smoothstep(0.015, 0.045, abs(abs(fract(wp.y * 0.34 + 0.18) - 0.5) - 0.11));
	float meander = step(0.46, fract((wp.x + wp.z) * 1.65)) * step(0.32, fract(wp.y * 3.2));
	float rune_mask = clamp((band_edge * 0.95 + band_a * meander * 0.75) * rune_band_strength * vertical_face, 0.0, 1.0);

	col = mix(col, marble_light.rgb * 0.88, top_light * 0.16);
	col = mix(col, gold_rune_color.rgb, rune_mask);

	ALBEDO = col;
	ROUGHNESS = mix(0.70, 0.24, rune_mask);
	METALLIC = mix(0.05, 0.62, rune_mask);
	if (use_stone_normal_tex > 0.5) {
		vec2 nuv = mix(vec2((wp.x + wp.z) * tex_uv_scale, wp.y * tex_uv_scale), wp.xz * tex_uv_scale, top_light);
		NORMAL_MAP = texture(stone_normal_tex, nuv).rgb;
		NORMAL_MAP_DEPTH = 0.65;
	} else {
		NORMAL_MAP = vec3(0.5, 0.5, 1.0);
		NORMAL_MAP_DEPTH = 0.0;
	}
	EMISSION = gold_rune_color.rgb * rune_mask * 0.06;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float shadow_cut = smoothstep(0.18, 0.52, ATTENUATION);
	float band_lit = smoothstep(-0.10, 0.04, ndl) * shadow_cut;
	float band_key = smoothstep(0.42, 0.56, ndl) * shadow_cut;

	float cel = mix(0.36, 0.82, band_lit);
	cel = mix(cel, 0.94, band_key);
	vec3 shadow_sky = vec3(0.58, 0.68, 0.94);
	vec3 lit_warm = vec3(1.00, 0.96, 0.89);
	DIFFUSE_LIGHT += (LIGHT_COLOR / PI) * cel * mix(shadow_sky, lit_warm, band_lit);

	// Directional rim kick + crisp gold rune specular
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.8);
	float rim_step = smoothstep(0.42, 0.64, fres);
	float dir_gate = smoothstep(-0.20, 0.30, ndl) * shadow_cut;
	vec3 half_vec = normalize(LIGHT + VIEW);
	float ndh = max(dot(NORMAL, half_vec), 0.0);
	float gold_spec = smoothstep(0.84, 0.92, ndh) * band_lit * shadow_cut * smoothstep(0.25, 0.55, METALLIC);
	SPECULAR_LIGHT += rim_color.rgb * (LIGHT_COLOR / PI) * rim_step * dir_gate * (rim_strength * 0.42);
	SPECULAR_LIGHT += gold_rune_color.rgb * (LIGHT_COLOR / PI) * gold_spec * 0.45;
}
