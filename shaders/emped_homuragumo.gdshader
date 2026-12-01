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
	float ndotv = clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	float fres = pow(1.0 - ndotv, rim_power);

	float n1 = vnoise(UV * vec2(3.5, 2.5) + TIME * scroll_speed);
	float n2 = vnoise(UV * vec2(7.0, 5.0) + TIME * scroll_speed * 1.6);
	float swirl = mix(n1, n2, 0.45);

	// Outer fire halo stays sharply around silhouette edge while core remains dark soot
	float fire_band = smoothstep(0.26, 0.62, fres + (swirl - 0.5) * 0.24);
	float gold_band = smoothstep(0.58, 0.90, fres + (swirl - 0.5) * 0.16);

	float boost = clamp(emission_boost, 1.0, 2.0);
	vec3 core = soot_color.rgb * mix(0.85, 1.25, swirl);
	vec3 col = mix(core, fire_color.rgb * (boost * 0.85), fire_band);
	col = mix(col, rim_gold.rgb * boost, gold_band);

	float tip_fade = smoothstep(0.0, 0.08, UV.y) * (1.0 - smoothstep(0.92, 1.0, UV.y));
	float alpha = clamp(mix(soot_color.a, 0.98, fire_band) * mix(0.65, 1.0, tip_fade), 0.0, 1.0);

	ALBEDO = col;
	ALPHA = alpha;
}
