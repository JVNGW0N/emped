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
		// 4: ICE PRISM clean large cel crystal planes & sharp specular ridge (zero busy micro-stripes)
		float fac1 = abs(fract(UV.x * 1.5 + UV.y * 1.0) - 0.5) * 2.0;
		float ridge = smoothstep(0.76, 0.92, fac1);
		n = mix(0.32 + 0.36 * n1, ridge, 0.42);
	} else if (pattern_mode >= 4.5) {
		// 5: SHADOW CYBER geometric scanline grid
		float scan = step(0.45, fract(UV.y * 14.0 - TIME * 3.5));
		n = mix(n * 0.72, scan, 0.48);
	}

	if (use_vfx_tex > 0.5) {
		float ca_e = texture(vfx_tex, vec2(0.01, 0.01)).a;
		vec4 ts = texture(vfx_tex, UV * uv_tile + flow * 0.6);
		float tex_v = (ca_e < 0.15) ? ts.a : dot(ts.rgb, vec3(0.32, 0.54, 0.14));
		float tex_w = (pattern_mode >= 3.5 && pattern_mode < 4.5) ? 0.16 : 0.64;
		n = mix(n, tex_v, tex_w);
	}

	float ndotv = clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	float fres = pow(1.0 - ndotv, fresnel_power);

	float safe_i = clamp(intensity, 0.5, 1.18);
	float cel_step = smoothstep(0.42, 0.50, n + fres * 0.30);

	vec3 col;
	float extra_alpha = 1.0;
	if (dark_core > 0.5) {
		// Pitch-black abyssal singularity / Amaterasu core with crisp blazing Fresnel rim
		vec3 void_c = secondary_color.rgb * 0.10;
		float edge_fire = smoothstep(0.42, 0.62, fres * 1.15 + (1.0 - cel_step) * 0.20);
		col = mix(void_c, primary_color.rgb * (safe_i * 1.04), edge_fire);
	} else if (pattern_mode >= 3.5 && pattern_mode < 4.5 && base_alpha >= 0.50) {
		// Crisp anime cel-shaded ice crystal prisms with deep navy shadow + dark ink contour
		vec3 deep_ice = secondary_color.rgb * 0.62;
		vec3 bright_ice = primary_color.rgb * safe_i;
		float facet_hi = smoothstep(0.68, 0.78, n);
		col = mix(deep_ice, bright_ice, cel_step);
		col = mix(col, vec3(0.92, 0.98, 1.0) * safe_i, facet_hi * 0.72);
		float ink_rim = smoothstep(0.66, 0.80, 1.0 - ndotv);
		col = mix(col, vec3(0.04, 0.08, 0.18), ink_rim * 0.84);
	} else if (pattern_mode >= 3.5 && pattern_mode < 4.5 && base_alpha < 0.50) {
		// Clean surgical ROOM dome: crystal-clear interior + crisp cyan Fresnel shell rim (zero muddy noise!)
		float shell_rim = smoothstep(0.28, 0.78, fres);
		col = mix(secondary_color.rgb, primary_color.rgb * safe_i, smoothstep(0.22, 0.55, fres));
		col = mix(col, vec3(0.86, 0.98, 1.0), smoothstep(0.68, 0.90, fres) * 0.65);
		extra_alpha = 0.20 + shell_rim * 0.95;
	} else {
		col = mix(secondary_color.rgb, primary_color.rgb * safe_i, cel_step);
		vec3 rim_hi = mix(primary_color.rgb, vec3(0.96, 0.95, 0.92), 0.30) * safe_i;
		col = mix(col, rim_hi, clamp(smoothstep(0.45, 0.65, fres) * 0.55, 0.0, 0.58));
		float dark_edge = smoothstep(0.76, 0.88, 1.0 - ndotv);
		col = mix(col, secondary_color.rgb * 0.25, dark_edge * 0.65);
	}

	float v_ribbon = 1.0;
	if (ribbon_fade > 0.001) {
		float pad = 0.24 * ribbon_fade;
		float edge_y = smoothstep(0.0, pad, UV.y) * smoothstep(1.0, 1.0 - pad, UV.y);
		float center_clear = mix(1.0, mix(0.28, 1.0, fres), ribbon_fade);
		v_ribbon = edge_y * center_clear;
	}

	float mask = smoothstep(dissolve * 1.12 - 0.06, dissolve * 1.12 + 0.08, n + 0.36);
	ALBEDO = col;
	ALPHA = clamp(mask * v_ribbon * base_alpha * extra_alpha * (1.0 - dissolve * 0.78), 0.0, 0.92);
}
