shader_type spatial;
render_mode cull_disabled, unshaded, depth_draw_never, blend_mix;

// Stylized Anime Swirling Elemental Energy, Chakra Aura Ribbon, Magma, Ice & Void Shader
uniform vec4 primary_color : source_color = vec4(0.92, 0.38, 0.14, 1.0);
uniform vec4 secondary_color : source_color = vec4(0.14, 0.06, 0.05, 1.0);
uniform float intensity : hint_range(0.5, 8.0) = 1.18;
uniform float wobble : hint_range(0.0, 0.35) = 0.08;
uniform float speed : hint_range(0.0, 10.0) = 3.2;
uniform float dissolve : hint_range(0.0, 1.0) = 0.0;
uniform float fresnel_power : hint_range(0.5, 6.0) = 2.2;
uniform float base_alpha : hint_range(0.0, 1.0) = 0.78;
uniform vec2 scroll_dir = vec2(0.18, -1.0);
uniform float scroll_speed_pad = 0.0;
uniform float ribbon_fade : hint_range(0.0, 1.0) = 0.0;
uniform float pattern_mode : hint_range(0.0, 5.0) = 0.0;
uniform float use_vfx_tex : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D vfx_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec2 uv_tile = vec2(2.0, 2.0);
uniform float dark_core : hint_range(0.0, 1.0) = 0.0;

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
	vec2 flow = scroll_dir * (TIME * speed * 0.42);
	vec2 uv = UV * vec2(3.6, 4.8) + flow;
	float n1 = vnoise(uv);
	float n2 = vnoise(uv * 2.2 + vec2(n1 * 0.85, -TIME * speed * 0.35));
	float n = n1 * 0.58 + n2 * 0.42;

	if (pattern_mode > 0.5 && pattern_mode < 1.5) {
		// 1: FLAME roaring cel tongues
		float flame_n = vnoise(UV * vec2(5.2, 2.2) + flow * 1.4);
		n = mix(n, smoothstep(0.25, 0.78, flame_n + (1.0 - UV.y) * 0.28), 0.58);
	} else if (pattern_mode >= 1.5 && pattern_mode < 2.5) {
		// 2: LIGHTNING / HAKI sharp crack veins
		float arc = 1.0 - abs(vnoise(UV * vec2(8.0, 8.0) + flow * 1.6) - 0.5) * 2.0;
		n = mix(n, pow(clamp(arc, 0.0, 1.0), 2.4), 0.62);
	} else if (pattern_mode >= 2.5 && pattern_mode < 3.5) {
		// 3: WIND BLADE helical shear streaks
		float shear = sin((UV.x * 10.0 + UV.y * 6.0) * 3.14159265 + TIME * speed * 2.4) * 0.5 + 0.5;
		n = mix(n, shear, 0.54);
	} else if (pattern_mode >= 3.5 && pattern_mode < 4.5) {
		// 4: ICE PRISM sharp crystal bevel facets & frost specular ridges
		float fac1 = abs(fract(UV.x * 6.0 + UV.y * 4.0) - 0.5) * 2.0;
		float fac2 = abs(fract(UV.x * 3.0 - UV.y * 5.0) - 0.5) * 2.0;
		float ridge = smoothstep(0.68, 0.90, max(fac1, fac2));
		n = mix(n * 0.45, ridge, 0.68);
	} else if (pattern_mode >= 4.5) {
		// 5: SHADOW CYBER geometric scanline grid
		float scan = step(0.45, fract(UV.y * 14.0 - TIME * 3.5));
		n = mix(n * 0.72, scan, 0.48);
	}

	if (use_vfx_tex > 0.5) {
		float ca_e = texture(vfx_tex, vec2(0.01, 0.01)).a;
		vec4 ts = texture(vfx_tex, UV * uv_tile + flow * 0.6);
		float tex_v = (ca_e < 0.15) ? ts.a : dot(ts.rgb, vec3(0.32, 0.54, 0.14));
		n = mix(n, tex_v, 0.64);
	}

	float ndotv = clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	float fres = pow(1.0 - ndotv, fresnel_power);

	float safe_i = clamp(intensity, 0.5, 1.26);
	float vein = smoothstep(0.28, 0.72, n + fres * 0.42);
	float cel_step = mix(vein, smoothstep(0.38, 0.52, n + fres * 0.35), 0.48);

	vec3 col;
	if (dark_core > 0.5) {
		// Pitch-black abyssal singularity / Amaterasu core with blazing Fresnel & vein edge
		vec3 void_c = secondary_color.rgb * 0.14;
		float edge_fire = smoothstep(0.36, 0.84, fres * 1.15 + (1.0 - cel_step) * 0.25);
		col = mix(void_c, primary_color.rgb * (safe_i * 1.04), edge_fire);
	} else {
		col = mix(secondary_color.rgb, primary_color.rgb * safe_i, cel_step);
		vec3 rim_hi = mix(primary_color.rgb, vec3(0.96, 0.95, 0.92), 0.24) * (safe_i * 1.03);
		col = mix(col, rim_hi, clamp(fres * 0.58, 0.0, 0.64));
	}

	float v_ribbon = 1.0;
	if (ribbon_fade > 0.001) {
		float pad = 0.24 * ribbon_fade;
		float edge_y = smoothstep(0.0, pad, UV.y) * smoothstep(1.0, 1.0 - pad, UV.y);
		float center_clear = mix(1.0, mix(0.28, 1.0, fres), ribbon_fade);
		v_ribbon = edge_y * center_clear;
	}

	float mask = smoothstep(dissolve * 1.12 - 0.10, dissolve * 1.12 + 0.22, n + 0.36);
	ALBEDO = col;
	ALPHA = clamp(mask * v_ribbon * base_alpha * (1.0 - dissolve * 0.72), 0.0, 0.88);
}
