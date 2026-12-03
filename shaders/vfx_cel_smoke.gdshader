shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

// 3-Tier Cel-Shaded Billowing Smoke Puff with Smooth Alpha Erosion Dissolve
uniform vec4 lit_color : source_color = vec4(0.78, 0.74, 0.68, 1.0);
uniform vec4 shadow_color : source_color = vec4(0.44, 0.43, 0.48, 1.0);
uniform vec4 rim_color : source_color = vec4(0.84, 0.81, 0.76, 1.0);
uniform vec4 ink_color : source_color = vec4(0.18, 0.18, 0.23, 1.0);
uniform float dissolve : hint_range(0.0, 1.0) = 0.0;
uniform float wobble : hint_range(0.0, 0.25) = 0.065;
uniform float seed : hint_range(0.0, 100.0) = 0.0;
uniform float use_vfx_tex : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D vfx_tex : source_color, filter_linear_mipmap, repeat_enable;

varying vec3 v_world_normal;
varying vec3 v_local_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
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

void vertex() {
	// Smooth billowing cloud lobes
	float b1 = sin(VERTEX.x * 5.2 + seed) * cos(VERTEX.y * 5.2 - seed * 1.1) * sin(VERTEX.z * 5.2 + seed * 0.7);
	float b2 = cos(VERTEX.y * 3.4 + seed * 0.5) * 0.35;
	VERTEX += NORMAL * ((b1 + b2) * wobble);
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_local_pos = VERTEX;
}

void fragment() {
	vec2 np = UV * 3.8 + vec2(seed * 0.37, -TIME * 0.42);
	float n1 = vnoise(np);
	float n2 = vnoise(np * 2.2 + vec2(v_local_pos.x * 1.6, v_local_pos.z * 1.6));
	float n = n1 * 0.62 + n2 * 0.38;

	if (use_vfx_tex > 0.5) {
		vec4 ts = texture(vfx_tex, UV * 1.35 + vec2(seed * 0.13, -TIME * 0.25));
		float tex_n = max(ts.r, ts.a);
		n = mix(n, tex_n, 0.58);
	}

	// Crisp 2-Tier Anime Cel Shading aligned with overhead sun (fewer colors + bold ink contour!)
	vec3 sun_dir = normalize(vec3(0.42, 0.86, 0.30));
	float ndl = dot(normalize(v_world_normal), sun_dir);
	float light_v = ndl + (n - 0.5) * 0.22;

	float cel_lit = smoothstep(-0.04, 0.04, light_v);
	vec3 col = mix(shadow_color.rgb, lit_color.rgb, cel_lit);

	// Crisp anime ink outline contour around grazing silhouette (zero muddy fog)
	float ndotv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fres = pow(1.0 - ndotv, 2.0);
	float rim_lit = smoothstep(0.48, 0.60, fres) * smoothstep(0.08, 0.24, ndl);
	col = mix(col, rim_color.rgb * 0.98, rim_lit * 0.28);
	float ink_edge = smoothstep(0.58, 0.72, fres);
	col = mix(col, ink_color.rgb, ink_edge * 0.82);

	// Crisp cel-pocket dissolve (hand-drawn smoke breakup)
	float cut = dissolve * 1.12;
	float mask = smoothstep(cut - 0.05, cut + 0.05, n + 0.14);
	float end_fade = 1.0 - smoothstep(0.68, 1.0, dissolve);

	ALBEDO = col;
	ALPHA = clamp(mask * end_fade * 0.88, 0.0, 0.92);
}
