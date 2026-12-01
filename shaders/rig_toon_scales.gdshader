shader_type spatial;
render_mode diffuse_toon, specular_toon;

uniform vec4 albedo_color : source_color = vec4(0.08, 0.56, 0.78, 1.0);
uniform vec4 scale_dark_color : source_color = vec4(0.03, 0.24, 0.42, 1.0);
uniform vec4 rim_color : source_color = vec4(0.32, 0.94, 1.0, 1.0);
uniform float scale_density : hint_range(2.0, 28.0) = 12.0;
uniform float rim_power : hint_range(1.0, 6.0) = 2.6;
uniform float rim_strength : hint_range(0.0, 1.8) = 0.58;
uniform float metallic_val : hint_range(0.0, 1.0) = 0.22;
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform float freeze_amount : hint_range(0.0, 1.0) = 0.0;
uniform float alpha_val : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	// Procedural overlapping diamond dragon/reptile scales (WebGL2-safe, zero texture needed)
	vec2 uv_s = UV * vec2(scale_density, scale_density * 1.4);
	float row = floor(uv_s.y);
	uv_s.x += mod(row, 2.0) * 0.5;
	vec2 f = fract(uv_s) - vec2(0.5);
	float d = length(vec2(f.x * 1.15, f.y * 0.92 + 0.12));
	float scale_edge = smoothstep(0.34, 0.48, d);
	float scale_hi = smoothstep(0.28, 0.10, length(f - vec2(0.0, -0.14)));

	vec3 col = mix(albedo_color.rgb, scale_dark_color.rgb, scale_edge * 0.65);
	col += rim_color.rgb * scale_hi * 0.14;
	col = mix(col, vec3(0.45, 0.90, 1.0), freeze_amount * 0.72);
	ALBEDO = mix(col, vec3(1.0, 0.98, 0.92), flash_amount);
	ROUGHNESS = mix(0.46, 0.26, scale_hi);
	METALLIC = metallic_val;

	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim_power);
	vec3 freeze_glow = vec3(0.35, 0.88, 1.0) * (fres * 2.2 + 0.35) * freeze_amount;
	EMISSION = rim_color.rgb * fres * rim_strength + vec3(2.2, 2.1, 1.8) * flash_amount + freeze_glow;
	EMISSION += vec3(0.0) * alpha_val;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float band = smoothstep(-0.08, 0.04, ndl) * 0.62 + smoothstep(0.42, 0.54, ndl) * 0.38;
	band = mix(0.26, 1.08, band);
	DIFFUSE_LIGHT += ALBEDO * LIGHT_COLOR * ATTENUATION * band;
}
