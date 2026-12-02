shader_type spatial;
render_mode diffuse_toon, specular_toon;

// Nightbringer Obsidian-Lava Armor Shader
// Matte faceted obsidian (#18161B) + crisp edge highlight (#46414F)
// + pulsing 3-tier temperature lava cracks (#9E1B0E -> #FF5A14 -> #FFE359)
// modulated by vertex color COLOR.r (1.0 = hot chest core, 0.2 = limb tips).

uniform vec4 obsidian_color : source_color = vec4(0.094, 0.086, 0.106, 1.0);
uniform vec4 edge_color : source_color = vec4(0.275, 0.255, 0.310, 1.0);
uniform vec4 deep_magma : source_color = vec4(0.620, 0.106, 0.055, 1.0);
uniform vec4 mid_lava : source_color = vec4(1.000, 0.353, 0.078, 1.0);
uniform vec4 hot_core : source_color = vec4(1.000, 0.890, 0.349, 1.0);
uniform float crack_density : hint_range(2.0, 20.0) = 7.5;
uniform float crack_amount : hint_range(0.0, 1.5) = 0.85;
uniform float emission_boost : hint_range(1.0, 5.0) = 1.85;
uniform float magma_flow_speed : hint_range(0.0, 3.0) = 0.42;
uniform sampler2D noise_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform float use_noise_tex : hint_range(0.0, 1.0) = 0.0;
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform float freeze_amount : hint_range(0.0, 1.0) = 0.0;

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

void fragment() {
	// Procedural jagged fissure veins modulated by flowing magma noise texture
	vec2 p = UV * crack_density;
	float tex_warp = 0.0;
	float magma_surge = 1.0;
	float ember_bleed = 0.0;
	if (use_noise_tex > 0.5) {
		vec3 fn = texture(noise_tex, UV * (crack_density * 0.26)).rgb;
		vec3 mn = texture(noise_tex, UV * (crack_density * 0.34) + vec2(fn.b * 0.14, -TIME * magma_flow_speed)).rgb;
		tex_warp = (fn.b - 0.5) * 0.58;
		magma_surge = 0.78 + 0.46 * mix(mn.r, mn.g, 0.55);
		ember_bleed = smoothstep(0.64, 0.94, mn.g) * fn.b;
	}
	float warp = vnoise(p * 0.75 + vec2(1.7, 3.1)) * 0.65 + tex_warp;
	float n1 = vnoise(p + vec2(warp, -warp));
	float r1 = 1.0 - abs(n1 * 2.0 - 1.0);
	float r2 = 1.0 - abs(vnoise(p * 2.1 - vec2(warp * 1.4, warp)) * 2.0 - 1.0);
	float v = max(r1, r2 * 0.92);
	float v2 = v * v;
	float vein = v2 * v2 * v;

	float heat_bias = clamp(COLOR.r, 0.25, 1.0);
	float pulse = 0.82 + 0.22 * sin(TIME * 3.4 + n1 * 4.0);
	float crack = clamp(vein * crack_amount * heat_bias * pulse * magma_surge * 1.48, 0.0, 1.0);

	float fres = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.2);
	vec3 base_col = mix(obsidian_color.rgb, edge_color.rgb, fres * 0.78);
	base_col = mix(base_col, vec3(0.45, 0.90, 1.0), freeze_amount * 0.65);
	ALBEDO = mix(base_col, vec3(1.0, 0.98, 0.92), flash_amount);
	ROUGHNESS = mix(0.44, 0.16, crack);
	METALLIC = 0.25;

	// 3-tier temperature gradient inside cracks + incandescent obsidian bevel bleed
	float boost = clamp(emission_boost, 1.0, 2.25);
	vec3 lava_emit = vec3(0.0);
	lava_emit = mix(lava_emit, deep_magma.rgb * 0.95, smoothstep(0.16, 0.38, crack));
	lava_emit = mix(lava_emit, mid_lava.rgb * (boost * 0.80), smoothstep(0.40, 0.70, crack));
	lava_emit = mix(lava_emit, hot_core.rgb * boost, smoothstep(0.70, 0.95, crack));
	lava_emit += deep_magma.rgb * ember_bleed * crack_amount * 0.32 * heat_bias;

	// Subtle sharp edge rim so black plates remain distinct in shadow
	vec3 rim_emit = edge_color.rgb * fres * 0.38;
	vec3 freeze_glow = vec3(0.35, 0.85, 0.98) * (fres * 1.45 + 0.22) * freeze_amount;
	EMISSION = lava_emit + rim_emit + vec3(1.35, 1.30, 1.15) * flash_amount + freeze_glow;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float band = smoothstep(-0.06, 0.08, ndl) * 0.65 + smoothstep(0.45, 0.60, ndl) * 0.35;
	DIFFUSE_LIGHT += (LIGHT_COLOR / PI) * mix(0.45, 1.25, band) * ATTENUATION;
}
