shader_type spatial;
render_mode diffuse_toon, specular_toon;

// Ancient Ruined Travertine & Fluted Marble Pillar / Arch / Wall / Dais Shader
// 100% WebGL2 (gl_compatibility) safe, opaque Early-Z friendly.

uniform vec4 marble_light : source_color = vec4(0.91, 0.85, 0.74, 1.0);
uniform vec4 marble_shadow : source_color = vec4(0.65, 0.58, 0.48, 1.0);
uniform vec4 crevice_moss : source_color = vec4(0.30, 0.44, 0.43, 1.0);
uniform vec4 gold_rune_color : source_color = vec4(0.96, 0.78, 0.28, 1.0);
uniform vec4 rim_color : source_color = vec4(0.98, 0.90, 0.72, 1.0);

uniform float fluting_strength : hint_range(0.0, 1.0) = 0.55;
uniform float fluting_count : hint_range(4.0, 24.0) = 14.0;
uniform float rune_band_strength : hint_range(0.0, 1.0) = 0.85;
uniform float moss_amount : hint_range(0.0, 1.0) = 0.36;
uniform float rim_strength : hint_range(0.0, 1.2) = 0.32;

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

	// 1) Classical fluted column vertical grooves (active when fluting_strength > 0)
	float flute_wave = sin(UV.x * 6.2831853 * fluting_count);
	float flute_groove = smoothstep(-0.35, 0.65, flute_wave);
	float flute_shade = mix(1.0, mix(0.76, 1.06, flute_groove), fluting_strength * vertical_face);

	// 2) Horizontal masonry courses & vertical weathering streaks
	float course_f = fract(wp.y * 0.92);
	float course_seam = 1.0 - smoothstep(0.025, 0.07, min(course_f, 1.0 - course_f));
	course_seam *= (1.0 - fluting_strength * 0.65) * vertical_face;

	vec2 streak_uv = vec2((wp.x + wp.z) * 1.45, wp.y * 0.28);
	float streaks = vnoise(streak_uv);
	float grain = fbm2(vec2(wp.x * 1.8 + wp.z * 1.3, wp.y * 1.5));

	// Base travertine sandstone marble blend
	vec3 col = mix(marble_shadow.rgb, marble_light.rgb, grain * 0.65 + 0.32);
	col *= flute_shade;
	col = mix(col, marble_shadow.rgb * 0.78, streaks * 0.32 * vertical_face);
	col = mix(col, marble_shadow.rgb * 0.60, course_seam * 0.68);

	// 3) Moss & sky-azure crevice tinting along lower bases and horizontal seams
	float base_moss = (1.0 - smoothstep(0.0, 1.85, max(0.0, wp.y))) * smoothstep(0.32, 0.76, vnoise(wp.xz * 1.2 + vec2(wp.y * 0.7)));
	float seam_moss = course_seam * smoothstep(0.42, 0.75, grain);
	float flute_crevice = (1.0 - flute_groove) * fluting_strength * vertical_face * 0.38;
	float moss_mask = clamp((base_moss * 0.75 + seam_moss * 0.55 + flute_crevice) * moss_amount, 0.0, 0.72);
	col = mix(col, crevice_moss.rgb, moss_mask);

	// 4) Carved Golden-Rune Accent Bands (ornate temple meander near capital / trim heights)
	float band_a = 1.0 - smoothstep(0.05, 0.14, abs(fract(wp.y * 0.34 + 0.18) - 0.5));
	float band_edge = 1.0 - smoothstep(0.015, 0.045, abs(abs(fract(wp.y * 0.34 + 0.18) - 0.5) - 0.11));
	float meander = step(0.46, fract((wp.x + wp.z) * 1.65)) * step(0.32, fract(wp.y * 3.2));
	float rune_mask = clamp((band_edge * 0.95 + band_a * meander * 0.75) * rune_band_strength * vertical_face, 0.0, 1.0);

	// Also highlight top flat cap edges slightly for architectural crispness
	float top_light = smoothstep(0.6, 0.9, wn.y);
	col = mix(col, marble_light.rgb * 1.05, top_light * 0.25);
	col = mix(col, gold_rune_color.rgb, rune_mask);

	ALBEDO = col;
	ROUGHNESS = mix(0.68, 0.26, rune_mask);
	METALLIC = mix(0.06, 0.62, rune_mask);

	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.8);
	EMISSION = rim_color.rgb * fres * (rim_strength * 0.45) + gold_rune_color.rgb * rune_mask * 0.12;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	// Crisp 3-band anime architectural cel shading (normalize LIGHT_COLOR / PI without ALBEDO squaring)
	float band = smoothstep(-0.10, 0.04, ndl) * 0.58 + smoothstep(0.42, 0.56, ndl) * 0.42;
	float cel = mix(0.42, 0.96, band);
	vec3 shadow_sky = vec3(0.82, 0.90, 1.02);
	vec3 lit_warm = vec3(1.01, 0.98, 0.92);
	DIFFUSE_LIGHT += (LIGHT_COLOR / PI) * ATTENUATION * cel * mix(shadow_sky, lit_warm, band);
}
