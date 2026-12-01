shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_back, unshaded;

// Golden Kurama Nine-Tails Chakra Shader (ref_kurama.png)
// Burnt amber smoky core (#471E05) -> Deep amber gold (#B85A0B) -> Golden chakra (#F5AD1B)
// -> Blazing platinum flame rim (#FFF5B8), plus vertex tail sway & opaque seal support.

uniform vec4 core_color : source_color = vec4(0.278, 0.118, 0.020, 0.86);
uniform vec4 mid_color : source_color = vec4(0.961, 0.678, 0.106, 0.94);
uniform vec4 rim_color : source_color = vec4(1.000, 0.961, 0.722, 1.00);
uniform float rim_power : hint_range(1.0, 5.0) = 2.2;
uniform float emission_boost : hint_range(1.0, 5.0) = 1.68;
uniform vec2 scroll_speed = vec2(0.05, -1.1);
uniform float smoke_strength : hint_range(0.0, 1.0) = 0.48;
uniform float tail_sway_amp : hint_range(0.0, 0.4) = 0.0;
uniform float tail_phase : hint_range(0.0, 20.0) = 0.0;
uniform float body_fill : hint_range(0.0, 1.0) = 0.38;
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform float freeze_amount : hint_range(0.0, 1.0) = 0.0;

varying vec3 v_world_normal;
varying vec3 v_local_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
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
	if (tail_sway_amp > 0.001) {
		float w = pow(clamp(UV.y, 0.0, 1.0), 1.4);
		VERTEX.x += sin(TIME * 3.8 + UV.y * 4.5 + tail_phase) * tail_sway_amp * w;
		VERTEX.y += cos(TIME * 3.2 + UV.y * 3.6 + tail_phase) * tail_sway_amp * 0.45 * w;
	}
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_local_pos = VERTEX;
}

void fragment() {
	float ndotv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(1.0 - ndotv, rim_power);

	vec2 suv = vec2(UV.x * 2.2 + v_local_pos.x * 0.7, UV.y * 1.8 + v_local_pos.y * 0.7);
	float n1 = vnoise(suv * 2.4 + TIME * scroll_speed);
	float n2 = vnoise(suv * 4.8 + TIME * scroll_speed * 1.6 + vec2(2.7, 4.1));
	float flame = mix(n1, n2, 0.45);

	vec3 sun_dir = normalize(vec3(0.40, 0.85, 0.42));
	float cel_lit = smoothstep(-0.25, 0.35, dot(normalize(v_world_normal), sun_dir));

	float rim_factor = clamp(
		fresnel * 1.30 + flame * 0.32 + body_fill * (0.35 + cel_lit * 0.35)
		- (1.0 - fresnel) * smoke_strength * (0.55 + (1.0 - flame) * 0.45),
		0.0,
		1.0
	);
	float boost = clamp(emission_boost, 1.0, 2.1);
	vec3 col = mix(core_color.rgb, mid_color.rgb, smoothstep(0.10, 0.58, rim_factor));
	col = mix(col, rim_color.rgb * boost, smoothstep(0.48, 0.92, fresnel + flame * 0.14));

	col = mix(col, vec3(0.45, 0.90, 1.0) * 1.15, freeze_amount * 0.65);
	col = mix(col, vec3(1.35, 1.30, 1.15), flash_amount);

	ALBEDO = col;
	ALPHA = clamp(mix(core_color.a, 1.0, fresnel) * (0.86 + 0.14 * flame), 0.0, 1.0);
}
