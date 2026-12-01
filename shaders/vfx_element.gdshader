shader_type spatial;
render_mode cull_disabled, unshaded, depth_draw_never;

uniform vec4 primary_color : source_color = vec4(1.0, 0.26, 0.04, 1.0);
uniform vec4 secondary_color : source_color = vec4(0.10, 0.04, 0.03, 1.0);
uniform float intensity : hint_range(0.5, 8.0) = 1.65;
uniform float wobble : hint_range(0.0, 0.35) = 0.08;
uniform float speed : hint_range(0.0, 10.0) = 3.2;
uniform float dissolve : hint_range(0.0, 1.0) = 0.0;
uniform float fresnel_power : hint_range(0.5, 6.0) = 2.2;
uniform float base_alpha : hint_range(0.0, 1.0) = 0.78;

float hash21(vec2 p) {
	p = fract(p * vec2(234.34, 435.345));
	p += dot(p, p + 34.23);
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
	float wave = sin(VERTEX.y * 5.0 + TIME * speed * 2.0) * cos(VERTEX.x * 5.0 - TIME * speed * 1.5);
	VERTEX += NORMAL * (wave * wobble);
}

void fragment() {
	vec2 uv = UV * 4.5 + vec2(0.0, -TIME * speed * 0.45);
	float n = vnoise(uv) * 0.6 + vnoise(uv * 2.3 + vec2(TIME * 0.5, 0.0)) * 0.4;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), fresnel_power);

	// Magma crust cracks / ice crystal shimmer / blazing light core (saturated ACES-safe cap!)
	float safe_i = clamp(intensity, 0.5, 2.25);
	float vein = smoothstep(0.32, 0.78, n + fres * 0.45);
	vec3 col = mix(secondary_color.rgb, primary_color.rgb * safe_i, vein);
	vec3 rim_hi = mix(primary_color.rgb, vec3(1.0), 0.22) * (safe_i * 1.15);
	col = mix(col, rim_hi, clamp(fres * 0.65, 0.0, 0.72));

	float mask = smoothstep(dissolve * 1.1 - 0.1, dissolve * 1.1 + 0.25, n + 0.35);
	ALBEDO = col;
	ALPHA = clamp(mask * base_alpha * (1.0 - dissolve * 0.75), 0.0, 0.92);
}

