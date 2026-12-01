shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

// Kaido Conqueror's Haki Black-Core + Crimson-Rim Lightning Shader (blend_mix MANDATORY!)
// Pure opaque #080407 core along UV.y center + blazing #F01E38 HDR rim + frame-stepped crackle.

uniform vec4 core_color : source_color = vec4(0.031, 0.016, 0.027, 1.0);
uniform vec4 rim_color : source_color = vec4(0.941, 0.118, 0.220, 1.0);
uniform float emission_boost : hint_range(1.0, 6.0) = 1.95;
uniform float crackle_fps : hint_range(6.0, 30.0) = 14.0;
uniform float seed : hint_range(0.0, 100.0) = 1.0;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.5);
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

void fragment() {
	float step_t = floor(TIME * crackle_fps) + seed;
	float u = UV.x;
	float z1 = (vnoise(vec2(u * 9.0, step_t * 0.71)) - 0.5) * 0.32;
	float z2 = (vnoise(vec2(u * 22.0, step_t * 1.83)) - 0.5) * 0.14;
	float center = 0.5 + (z1 + z2) * sin(u * 3.14159265);
	float dist = abs(UV.y - center) * 2.0;

	float taper = pow(clamp(sin(u * 3.14159265), 0.0, 1.0), 0.35);
	float outer_w = 0.88 * taper * (0.85 + 0.25 * vnoise(vec2(u * 12.0, step_t)));
	float core_w = 0.44 * taper;

	float outer_mask = 1.0 - smoothstep(outer_w - 0.05, outer_w + 0.02, dist);
	float core_mask = 1.0 - smoothstep(core_w - 0.04, core_w + 0.02, dist);

	float boost = clamp(emission_boost, 1.0, 2.2);
	vec3 col = mix(rim_color.rgb * boost, core_color.rgb, core_mask);
	ALBEDO = col;
	ALPHA = clamp(outer_mask, 0.0, 1.0);
}
