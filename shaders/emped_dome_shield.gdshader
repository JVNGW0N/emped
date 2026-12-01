shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

// Yata Mirror Translucent Hemispherical Dome Shield Shader
// Nearly transparent center (ndotv -> 1.0) so Susanoo's arm reads through it,
// blazing Fresnel gold-white edge rim (ndotv -> 0.0) + subtle outward ripple waves.

uniform vec4 center_color : source_color = vec4(0.910, 0.329, 0.071, 0.22);
uniform vec4 rim_color : source_color = vec4(1.000, 0.914, 0.600, 0.96);
uniform float rim_power : hint_range(1.0, 5.0) = 1.8;
uniform float emission_boost : hint_range(1.0, 5.0) = 1.65;
uniform float ripple_speed : hint_range(0.0, 8.0) = 2.4;

void fragment() {
	float ndotv = clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	float fres = pow(1.0 - ndotv, rim_power);

	// Concentric chakra ripples sweeping from dome apex outward
	float radial = clamp(UV.y, 0.0, 1.0);
	float ripple = 0.5 + 0.5 * sin(radial * 18.0 - TIME * ripple_speed);
	float ring_band = smoothstep(0.65, 0.95, ripple) * (1.0 - radial * 0.4) * 0.35;

	float edge_ring = smoothstep(0.84, 0.99, radial);
	float glow_mask = clamp(fres * 1.05 + edge_ring * 0.50 + ring_band * 0.42, 0.0, 1.0);

	float boost = clamp(emission_boost, 0.8, 2.05);
	vec3 col = mix(center_color.rgb * 1.05, rim_color.rgb * boost, smoothstep(0.18, 0.88, glow_mask));
	float alpha = clamp(mix(center_color.a, rim_color.a, fres) + ring_band * 0.18 + edge_ring * 0.24, 0.08, 0.82);

	ALBEDO = col;
	ALPHA = alpha;
}
