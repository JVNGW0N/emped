shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, unshaded;

// Kaido Homuragumo (Flame Cloud) Shader — Dark Soot Interior + Glowing Orange-Gold Rim!
// Inverted-Fresnel energy smoke: center (ndotv > 0.45) stays dark volcanic soot (#241716),
// while curled edges blaze fiery orange (#FF6A1A) -> gold (#FFD059).

uniform vec4 soot_color : source_color = vec4(0.141, 0.090, 0.086, 0.92);
uniform vec4 fire_color : source_color = vec4(1.000, 0.416, 0.102, 0.96);
uniform vec4 rim_gold : source_color = vec4(1.000, 0.816, 0.349, 1.00);
uniform float rim_power : hint_range(1.0, 5.0) = 2.1;
uniform float emission_boost : hint_range(1.0, 5.0) = 1.65;
uniform vec2 scroll_speed = vec2(-0.35, -0.18);
uniform float swirl_scale : hint_range(0.3, 4.0) = 1.15;
uniform float cel_rim_sharpness : hint_range(0.0, 1.0) = 0.72;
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
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_local_pos = VERTEX;
}

void fragment() {
	float ndotv = clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	float fres = pow(1.0 - ndotv, rim_power);

	vec2 suv = vec2(UV.x * 1.55 + v_local_pos.x * 0.45, UV.y * 1.25 + v_local_pos.y * 0.45) * swirl_scale;
	float swirl;
	float wisp;
	if (use_noise_tex > 0.5) {
		vec3 wn1 = texture(noise_tex, suv * 0.95 + TIME * scroll_speed * 0.52).rgb;
		vec3 wn2 = texture(noise_tex, suv * 1.85 + TIME * scroll_speed * 0.90 + vec2(wn1.b * 0.20, wn1.g * 0.16)).rgb;
		swirl = mix(wn1.r, wn2.g, 0.48);
		wisp = wn2.b;
	} else {
		float n1 = vnoise(UV * vec2(3.5, 2.5) * swirl_scale + TIME * scroll_speed);
		float n2 = vnoise(UV * vec2(7.0, 5.0) * swirl_scale + TIME * scroll_speed * 1.6);
		swirl = mix(n1, n2, 0.45);
		wisp = n2;
	}

	const vec3 sun_dir = vec3(0.42, 0.80, 0.42);
	float cel_lit = smoothstep(-0.22, 0.32, dot(v_world_normal, sun_dir));

	// Soft cloud swirl volume -> luminous mid fire/cloud -> crisp cel rim highlight
	float soft_w = mix(0.24, 0.07, cel_rim_sharpness);
	float fire_band = smoothstep(0.24 - soft_w * 0.5, 0.56 + soft_w * 0.5, fres + (swirl - 0.46) * 0.26 + cel_lit * 0.16);
	float gold_band = smoothstep(0.56 - soft_w * 0.4, 0.84 + soft_w * 0.4, fres + (wisp - 0.5) * 0.18 + cel_lit * 0.08);

	float boost = clamp(emission_boost, 1.0, 2.1);
	vec3 core = soot_color.rgb * mix(0.84, 1.24, swirl * 0.72 + cel_lit * 0.28);
	vec3 col = mix(core, fire_color.rgb * (boost * 0.86), fire_band);
	col = mix(col, rim_gold.rgb * boost, gold_band);

	col = mix(col, vec3(0.45, 0.88, 1.0) * 1.14, freeze_amount * 0.65);
	col = mix(col, vec3(1.35, 1.30, 1.15), flash_amount);

	float tip_fade = smoothstep(0.0, 0.08, UV.y) * (1.0 - smoothstep(0.92, 1.0, UV.y));
	float alpha = clamp(mix(soot_color.a, 0.98, fire_band) * mix(0.65, 1.0, tip_fade) * (0.90 + 0.10 * wisp), 0.0, 1.0);

	ALBEDO = col;
	ALPHA = alpha;
}
