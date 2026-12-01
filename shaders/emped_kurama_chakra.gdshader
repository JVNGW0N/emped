shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, unshaded;

// Translucent Golden-Orange Nine-Tails Fox-Flame Chakra Coat
// Reveals glowing internal ribcage & spine chakra skeleton beneath swirling flame wisps.

uniform vec4 core_color : source_color = vec4(0.88, 0.34, 0.04, 0.44);
uniform vec4 mid_color : source_color = vec4(1.00, 0.66, 0.10, 0.72);
uniform vec4 rim_color : source_color = vec4(1.00, 0.96, 0.74, 1.00);
uniform float rim_power : hint_range(1.0, 5.0) = 1.9;
uniform float emission_boost : hint_range(1.0, 5.0) = 2.4;
uniform vec2 scroll_speed = vec2(0.06, -1.25);
uniform float smoke_strength : hint_range(0.0, 1.0) = 0.22;
uniform float tail_sway_amp : hint_range(0.0, 0.4) = 0.0;
uniform float tail_phase : hint_range(0.0, 20.0) = 0.0;
uniform float body_fill : hint_range(0.0, 1.0) = 0.48;
uniform sampler2D noise_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform float use_noise_tex : hint_range(0.0, 1.0) = 0.0;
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
	float flame;
	if (use_noise_tex > 0.5) {
		vec3 wn1 = texture(noise_tex, suv * 0.85 + TIME * scroll_speed * 0.42).rgb;
		vec3 wn2 = texture(noise_tex, suv * 1.75 + TIME * scroll_speed * 0.75 + vec2(wn1.b * 0.18, wn1.g * 0.14)).rgb;
		flame = mix(wn1.r, wn2.g, 0.48);
	} else {
		float n1 = vnoise(suv * 2.4 + TIME * scroll_speed);
		float n2 = vnoise(suv * 4.8 + TIME * scroll_speed * 1.6 + vec2(2.7, 4.1));
		flame = mix(n1, n2, 0.45);
	}

	const vec3 sun_dir = vec3(0.38872, 0.82602, 0.40815);
	float cel_lit = smoothstep(-0.25, 0.35, dot(v_world_normal, sun_dir));

	float rim_factor = clamp(
		fresnel * 1.32 + flame * 0.38 + body_fill * (0.36 + cel_lit * 0.28)
		- (1.0 - fresnel) * smoke_strength * (0.38 * (1.0 - flame)),
		0.0,
		1.0
	);
	float boost = clamp(emission_boost, 1.0, 2.35);
	vec3 col = mix(core_color.rgb, mid_color.rgb, smoothstep(0.08, 0.55, rim_factor));
	col = mix(col, rim_color.rgb * boost, smoothstep(0.42, 0.88, fresnel + flame * 0.18));

	col = mix(col, vec3(0.45, 0.90, 1.0) * 1.15, freeze_amount * 0.65);
	col = mix(col, vec3(1.35, 1.30, 1.15), flash_amount);

	ALBEDO = col;
	ALPHA = clamp(mix(core_color.a, mid_color.a, fresnel * 0.85 + flame * 0.22) * (0.88 + 0.12 * flame), 0.18, 0.96);
}
