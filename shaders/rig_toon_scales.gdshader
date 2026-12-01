shader_type spatial;
render_mode diffuse_toon, specular_toon;

// Overlapping Curved Dragon/Reptile Scales Shader (WebGL2-safe, zero texture needed)
uniform vec4 albedo_color : source_color = vec4(0.118, 0.435, 0.851, 1.0);
uniform vec4 scale_dark_color : source_color = vec4(0.047, 0.180, 0.420, 1.0);
uniform vec4 rim_color : source_color = vec4(0.369, 0.847, 1.000, 1.0);
uniform float scale_density : hint_range(2.0, 28.0) = 14.0;
uniform float rim_power : hint_range(1.0, 6.0) = 2.6;
uniform float rim_strength : hint_range(0.0, 1.8) = 0.62;
uniform float metallic_val : hint_range(0.0, 1.0) = 0.25;
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform float freeze_amount : hint_range(0.0, 1.0) = 0.0;
uniform float alpha_val : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	// Staggered curved fish/dragon scale arcs
	vec2 uv_s = UV * vec2(scale_density, scale_density * 1.35);
	float row = floor(uv_s.y);
	uv_s.x += mod(row, 2.0) * 0.5;
	vec2 f = fract(uv_s) - vec2(0.5);

	// Overlapping teardrop/shield scale outline + bright central ridge highlight
	float arch = abs(f.x) * 0.92 + max(0.0, f.y + 0.18) * 0.85;
	float scale_groove = smoothstep(0.42, 0.54, arch);
	float scale_hi = smoothstep(0.28, 0.06, length(vec2(f.x * 1.1, f.y + 0.12)));

	vec3 col = mix(albedo_color.rgb, scale_dark_color.rgb, scale_groove * 0.72);
	col = mix(col, rim_color.rgb, scale_hi * 0.26);
	col = mix(col, vec3(0.45, 0.90, 1.0), freeze_amount * 0.72);
	ALBEDO = mix(col, vec3(1.0, 0.98, 0.92), flash_amount);
	ROUGHNESS = mix(0.44, 0.22, scale_hi);
	METALLIC = metallic_val;

	float fres = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), rim_power);
	vec3 freeze_glow = vec3(0.35, 0.88, 1.0) * (fres * 2.2 + 0.35) * freeze_amount;
	EMISSION = rim_color.rgb * fres * rim_strength + vec3(2.2, 2.1, 1.8) * flash_amount + freeze_glow;
	EMISSION += vec3(0.0) * alpha_val;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float band = smoothstep(-0.08, 0.04, ndl) * 0.62 + smoothstep(0.46, 0.58, ndl) * 0.38;
	band = mix(0.34, 1.15, band);
	DIFFUSE_LIGHT += (LIGHT_COLOR / PI) * band * ATTENUATION;
	// Sharp specular scale glint on sunlit curves
	vec3 h = normalize(LIGHT + VIEW);
	float spec = smoothstep(0.82, 0.90, dot(NORMAL, h));
	SPECULAR_LIGHT += rim_color.rgb * spec * 0.45 * ATTENUATION;
}
