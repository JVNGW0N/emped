shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_back, unshaded;

// Translucent Chakra / Spirit Energy Core Shader (Susanoo Armor & Wings, Storm Dragon Aura)
// Two-tone luminance inversion: deep smoky core (N.V -> 1.0) + blazing HDR Fresnel rim (N.V -> 0.0)
// WebGL2 (gl_compatibility) 100% compatible.

uniform vec4 core_color : source_color = vec4(0.165, 0.039, 0.016, 0.86);
uniform vec4 mid_color : source_color = vec4(0.910, 0.329, 0.071, 0.92);
uniform vec4 rim_color : source_color = vec4(1.000, 0.914, 0.600, 1.00);
uniform float rim_power : hint_range(1.0, 6.0) = 2.4;
uniform float emission_boost : hint_range(0.5, 5.0) = 1.65;
uniform vec2 scroll_speed = vec2(0.06, -0.85);
uniform float smoke_strength : hint_range(0.0, 1.0) = 0.45;
uniform float plate_bands : hint_range(0.0, 16.0) = 0.0;
uniform float armor_mix : hint_range(0.0, 1.0) = 0.0;
uniform float scale_density : hint_range(0.0, 24.0) = 0.0;
uniform float pulse_speed : hint_range(0.0, 10.0) = 3.2;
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
	vec3 n_view = normalize(NORMAL);
	vec3 v_dir = normalize(VIEW);
	float ndotv = clamp(dot(n_view, v_dir), 0.0, 1.0);
	float fresnel = pow(1.0 - ndotv, rim_power);

	// Flowing chakra energy streaks + pulsating internal spine/ribcage surge
	vec2 flow_uv = vec2(UV.x * 2.3 + v_local_pos.x * 0.8, UV.y * 2.0 + v_local_pos.y * 0.65);
	float flame_mask;
	float vein_streak;
	if (use_noise_tex > 0.5) {
		vec3 wn1 = texture(noise_tex, flow_uv * 0.85 + TIME * scroll_speed * 0.44).rgb;
		vec3 wn2 = texture(noise_tex, flow_uv * 1.78 + TIME * scroll_speed * 0.82 + vec2(wn1.b * 0.16, wn1.g * 0.14)).rgb;
		flame_mask = mix(wn1.r, wn2.g, 0.46);
		vein_streak = smoothstep(0.45, 0.90, mix(wn2.g, wn1.r, 0.36));
	} else {
		float n1 = vnoise(flow_uv * 2.2 + TIME * scroll_speed);
		float n2 = vnoise(flow_uv * 4.8 + TIME * scroll_speed * 1.65 + vec2(3.7, 1.9));
		flame_mask = mix(n1, n2, 0.44);
		vein_streak = smoothstep(0.55, 0.92, flame_mask);
	}

	float spine_wave = sin(UV.y * 6.28318 - TIME * pulse_speed + v_local_pos.y * 4.4 + flame_mask * 2.2) * 0.5 + 0.5;
	float pulse_energy = 0.78 + 0.24 * spine_wave + 0.20 * pow(spine_wave, 3.0) * vein_streak;

	// Directional cel-shading cue so layered plates & muscles read 3D
	const vec3 sun_dir = vec3(0.43888, 0.79974, 0.40962);
	float cel_lit = smoothstep(-0.20, 0.35, dot(v_world_normal, sun_dir));

	// Optional samurai Yoroi horizontal lamellae crevices + specular ridge
	float band_crevice = 0.0;
	float band_hi = 0.0;
	if (plate_bands > 0.5) {
		float bv = fract(UV.y * plate_bands);
		band_crevice = 1.0 - smoothstep(0.0, 0.14, bv);
		band_crevice += smoothstep(0.90, 1.0, bv);
		band_crevice = clamp(band_crevice, 0.0, 1.0);
		band_hi = smoothstep(0.16, 0.24, bv) * (1.0 - smoothstep(0.24, 0.42, bv));
	}

	// Optional spectral dragon scales (for Storm Dragon spirit)
	float scale_hi = 0.0;
	float scale_groove = 0.0;
	if (scale_density > 0.5) {
		vec2 suv = UV * vec2(scale_density * 0.72, scale_density * 2.4);
		suv.x += mod(floor(suv.y), 2.0) * 0.5;
		vec2 sf = fract(suv) - vec2(0.5);
		float arch = abs(sf.x) * 0.94 + max(0.0, sf.y + 0.18) * 0.88;
		scale_groove = smoothstep(0.42, 0.54, arch) * 0.35;
		float keel = smoothstep(0.18, 0.02, abs(sf.x)) * smoothstep(0.42, -0.10, sf.y);
		float lip = smoothstep(0.32, 0.41, arch) * (1.0 - smoothstep(0.42, 0.52, arch));
		scale_hi = (lip * 0.42 + keel * 0.28) * (0.72 + 0.28 * flame_mask);
	}

	// Dark smoky core -> vibrant chakra mid -> HDR incandescent Fresnel rim
	float core_to_mid = clamp(
		fresnel * 1.25 + flame_mask * 0.34 + vein_streak * 0.14 + armor_mix * (0.42 + cel_lit * 0.34)
		- (1.0 - fresnel) * smoke_strength * (0.62 + (1.0 - flame_mask) * 0.38),
		0.0,
		1.0
	);
	vec3 col = mix(core_color.rgb, mid_color.rgb * pulse_energy, smoothstep(0.08, 0.62, core_to_mid));
	col = mix(col, mix(mid_color.rgb, rim_color.rgb, 0.55) * 1.18, clamp(band_hi * 0.65 + scale_hi + vein_streak * 0.22 * (1.0 - armor_mix * 0.5), 0.0, 1.0));
	col = mix(col, core_color.rgb * 0.52, clamp(band_crevice * 0.88 + scale_groove, 0.0, 1.0));

	float boost = clamp(emission_boost, 0.5, 2.25);
	float rim_hot = smoothstep(0.40, 0.92, fresnel + flame_mask * 0.14 + band_hi * 0.12 + vein_streak * 0.10);
	col = mix(col, rim_color.rgb * (boost * (0.94 + 0.16 * spine_wave)), rim_hot);

	// Hit flash & ice freeze support
	col = mix(col, vec3(0.45, 0.88, 1.0) * 1.15, freeze_amount * 0.65);
	col = mix(col, vec3(1.35, 1.30, 1.15), flash_amount);

	float base_a = mix(core_color.a, mid_color.a, armor_mix);
	float alpha = clamp(mix(base_a, rim_color.a, fresnel) * (0.86 + 0.14 * flame_mask + 0.06 * vein_streak), 0.0, 1.0);
	alpha = max(alpha, band_crevice * base_a);

	ALBEDO = col;
	ALPHA = alpha;
}
