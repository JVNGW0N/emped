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

	// 2-layer upward flame-smoke turbulence (no external texture required)
	vec2 flow_uv = vec2(UV.x * 2.4 + v_local_pos.x * 0.8, UV.y * 2.0 + v_local_pos.y * 0.6);
	float n1 = vnoise(flow_uv * 2.2 + TIME * scroll_speed);
	float n2 = vnoise(flow_uv * 4.8 + TIME * scroll_speed * 1.65 + vec2(3.7, 1.9));
	float flame_mask = mix(n1, n2, 0.44);

	// Directional cel-shading cue so layered plates & muscles read 3D
	vec3 sun_dir = normalize(vec3(0.45, 0.82, 0.42));
	float cel_lit = smoothstep(-0.20, 0.35, dot(normalize(v_world_normal), sun_dir));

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
	if (scale_density > 0.5) {
		vec2 suv = UV * vec2(scale_density * 0.65, scale_density * 2.6);
		suv.x += mod(floor(suv.y), 2.0) * 0.5;
		vec2 sf = fract(suv) - vec2(0.5);
		float sd = length(vec2(sf.x * 1.10, sf.y * 0.95 + 0.12));
		scale_hi = smoothstep(0.47, 0.36, sd) * (1.0 - smoothstep(0.32, 0.16, sd)) * 0.42;
	}

	// Dark smoky core -> vibrant chakra mid -> HDR incandescent Fresnel rim
	float core_to_mid = clamp(
		fresnel * 1.25 + flame_mask * 0.34 + armor_mix * (0.42 + cel_lit * 0.34)
		- (1.0 - fresnel) * smoke_strength * (0.65 + (1.0 - flame_mask) * 0.35),
		0.0,
		1.0
	);
	vec3 col = mix(core_color.rgb, mid_color.rgb, smoothstep(0.10, 0.62, core_to_mid));
	col = mix(col, mix(mid_color.rgb, rim_color.rgb, 0.55) * 1.15, band_hi * 0.65 + scale_hi);
	col = mix(col, core_color.rgb * 0.55, band_crevice * 0.88);

	float boost = clamp(emission_boost, 0.5, 2.15);
	float rim_hot = smoothstep(0.42, 0.92, fresnel + flame_mask * 0.14 + band_hi * 0.12);
	col = mix(col, rim_color.rgb * boost, rim_hot);

	// Hit flash & ice freeze support
	col = mix(col, vec3(0.45, 0.88, 1.0) * 1.15, freeze_amount * 0.65);
	col = mix(col, vec3(1.35, 1.30, 1.15), flash_amount);

	float base_a = mix(core_color.a, mid_color.a, armor_mix);
	float alpha = clamp(mix(base_a, rim_color.a, fresnel) * (0.86 + 0.14 * flame_mask), 0.0, 1.0);
	alpha = max(alpha, band_crevice * base_a);

	ALBEDO = col;
	ALPHA = alpha;
}
