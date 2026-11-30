shader_type spatial;
render_mode diffuse_toon, specular_toon;

uniform vec4 albedo_color : source_color = vec4(0.2, 0.45, 0.96, 1.0);
uniform vec4 rim_color : source_color = vec4(0.85, 0.95, 1.0, 1.0);
uniform float rim_power : hint_range(1.0, 6.0) = 2.8;
uniform float rim_strength : hint_range(0.0, 1.5) = 0.42;
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform float freeze_amount : hint_range(0.0, 1.0) = 0.0;
uniform float alpha_val : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec3 base = mix(albedo_color.rgb, vec3(0.45, 0.90, 1.0), freeze_amount * 0.72);
	ALBEDO = mix(base, vec3(1.0, 0.98, 0.92), flash_amount);
	ROUGHNESS = 0.62;
	METALLIC = 0.08;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim_power);
	vec3 freeze_glow = vec3(0.35, 0.88, 1.0) * (fres * 2.2 + 0.35) * freeze_amount;
	EMISSION = rim_color.rgb * fres * rim_strength + vec3(2.4, 2.3, 2.0) * flash_amount + freeze_glow;
	// Screen-door arcade invincibility blink while staying in opaque depth-tested pipeline (no sorting glitches!)
	if (alpha_val < 0.95) {
		float dither = mod(floor(FRAGCOORD.x) + floor(FRAGCOORD.y), 2.0);
		if (dither < 0.5) {
			discard;
		}
	}
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	// Crisp 3-band anime cel shading (highlight / mid / deep shadow)
	float band = smoothstep(-0.08, 0.04, ndl) * 0.62 + smoothstep(0.45, 0.56, ndl) * 0.38;
	band = mix(0.28, 1.05, band);
	DIFFUSE_LIGHT += ALBEDO * LIGHT_COLOR * ATTENUATION * band;
}
