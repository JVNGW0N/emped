shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

// Naruto Storm hard-edged 2-tone cel smoke puff with Fresnel highlight & procedural noise erosion dissolve!
uniform vec4 lit_color : source_color = vec4(0.96, 0.97, 1.0, 1.0);
uniform vec4 shadow_color : source_color = vec4(0.60, 0.66, 0.78, 1.0);
uniform vec4 rim_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 ink_color : source_color = vec4(0.18, 0.22, 0.30, 1.0);
uniform float dissolve : hint_range(0.0, 1.0) = 0.0;
uniform float wobble : hint_range(0.0, 0.25) = 0.065;
uniform float seed : hint_range(0.0, 100.0) = 0.0;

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
	// Stylized billowing cel puff displacement
	float bump = sin(VERTEX.x * 7.5 + seed) * cos(VERTEX.y * 7.5 - seed * 1.3) * sin(VERTEX.z * 7.5 + seed * 0.7);
	VERTEX += NORMAL * (bump * wobble);
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_local_pos = VERTEX;
}

void fragment() {
	// Procedural billowing cloud noise
	vec2 np = UV * 4.2 + vec2(seed * 0.37, -TIME * 0.45);
	float n1 = vnoise(np);
	float n2 = vnoise(np * 2.1 + vec2(v_local_pos.x * 1.5, v_local_pos.z * 1.5));
	float n = n1 * 0.62 + n2 * 0.38;

	// Hard-edged 2-tone Naruto Storm cel shading aligned with overhead arena sun
	vec3 sun_dir = normalize(vec3(0.42, 0.86, 0.30));
	float ndl = dot(normalize(v_world_normal), sun_dir);
	float cel_band = smoothstep(-0.08, 0.04, ndl + (n - 0.5) * 0.24);
	vec3 col = mix(shadow_color.rgb, lit_color.rgb, cel_band);

	// Crisp Fresnel highlight on sun-facing side + subtle stylized cel contour at extreme grazing edge
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.3);
	float rim_lit = smoothstep(0.38, 0.52, fres) * smoothstep(-0.12, 0.12, ndl);
	col = mix(col, rim_color.rgb * 1.15, rim_lit * 0.72);
	float ink_edge = smoothstep(0.72, 0.86, fres);
	col = mix(col, ink_color.rgb, ink_edge * 0.38);

	// Hard-edged procedural noise erosion dissolve (0 -> 1)
	float cut = dissolve * 1.12;
	float mask = smoothstep(cut - 0.06, cut + 0.05, n + 0.06);
	float end_fade = 1.0 - smoothstep(0.86, 1.0, dissolve);

	ALBEDO = col;
	ALPHA = clamp(mask * end_fade * 0.94, 0.0, 1.0);
}
