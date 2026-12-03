extends RefCounted

# Itachi Mangekyo Awakening: Anime Theatrical-Quality Perfect Tengu Susanoo
# Reworked sculptural anatomy, depth-clean layered chakra armor, and swept-back Tengu wings:
# - 8.5-head colossal Samurai War-God (rig_scale = 2.45, hide_human_body = true, soles at y = -0.90)
# - WebGL2 (gl_compatibility) 100% compatible dual-tier chakra shading:
#   * Sculpted semi-solid cel-shaded armor (emped_susanoo_chakra.gdshader, depth_draw_always)
#     with verified CW outward winding on all curved armor shells
#   * Translucent ethereal energy mantle & swept-back Tengu wings (emped_susanoo_spirit.gdshader)
#   * Glowing internal chakra skeleton (spine + 5 pairs arched ribs + sternum + clavicles + core)
# - Continuous V-tapered O-Yoroi torso framing an open arched ribcage window (0 chest/waist gaps)
# - Chiseled Samurai Tengu Mask + Hawk-Beak Nose + Snarling Menpo Tusks + Suji-Kabuto & Kuwagata
# - Integrated Forehead Diamond Crystal Sanctum cradling Itachi silhouette with Sharingan eyes
# - Right hand: Sculpted gauntlet gripping Hisagu Sake Gourd + blazing wavy Totsuka Spirit Greatsword
# - Left hand: Sculpted curved octagonal Yata Mirror bezel + smooth hemispherical energy dome + flush curved seal

const MB := preload("res://scripts/rig/rig_mesh_builder.gd")
const SPIRIT_SHADER := preload("res://shaders/emped_susanoo_spirit.gdshader")
const CHAKRA_ARMOR_SHADER := preload("res://shaders/emped_susanoo_chakra.gdshader")

const STATE_IDLE := 0
const STATE_MOVE := 1
const STATE_DASH := 2
const STATE_BRAKE := 3
const STATE_ATTACK := 4
const STATE_CHASE_DASH := 5
const STATE_GUARD := 8
const STATE_STUNNED := 9
const STATE_DOWNED := 10
const STATE_CHARGING := 11
const STATE_AIMING := 15

static var _spirit_mat_templates: Dictionary = {}
static var _armor_mat_templates: Dictionary = {}
static var _susanoo_mesh_cache: Dictionary = {}


static func _make_spirit_mat(
	core_col: Color,
	mid_col: Color,
	rim_col: Color,
	priority: int = 2,
	rim_pow: float = 2.2,
	boost: float = 1.48,
	smoke: float = 0.34,
	armor_mix: float = 0.50,
	plate_bands: float = 0.0,
	wave_amp: float = 0.0,
	scroll: Vector2 = Vector2(0.05, -0.78)
) -> ShaderMaterial:
	var key := "sp:%s:%s:%s:%d:%.2f:%.2f:%.2f:%.2f:%.2f:%.3f:%.2f,%.2f" % [
		core_col.to_html(), mid_col.to_html(), rim_col.to_html(),
		priority, rim_pow, boost, smoke, armor_mix, plate_bands, wave_amp, scroll.x, scroll.y
	]
	var tmpl: ShaderMaterial = _spirit_mat_templates.get(key, null)
	if tmpl == null:
		tmpl = ShaderMaterial.new()
		tmpl.shader = SPIRIT_SHADER
		tmpl.render_priority = priority
		tmpl.set_shader_parameter("core_color", core_col)
		tmpl.set_shader_parameter("mid_color", mid_col)
		tmpl.set_shader_parameter("rim_color", rim_col)
		tmpl.set_shader_parameter("rim_power", rim_pow)
		tmpl.set_shader_parameter("emission_boost", boost)
		tmpl.set_shader_parameter("smoke_strength", smoke)
		tmpl.set_shader_parameter("armor_mix", armor_mix)
		tmpl.set_shader_parameter("plate_bands", plate_bands)
		tmpl.set_shader_parameter("wave_amp", wave_amp)
		tmpl.set_shader_parameter("scroll_speed", scroll)
		var noise_tex: Texture2D = MB.load_cached_texture(MB.FLAME_WISPS_NOISE_PATH)
		if noise_tex != null:
			tmpl.set_shader_parameter("noise_tex", noise_tex)
			tmpl.set_shader_parameter("use_noise_tex", 1.0)
		_spirit_mat_templates[key] = tmpl
	return tmpl.duplicate(false) as ShaderMaterial


static func _make_armor_mat(
	core_col: Color,
	mid_col: Color,
	lit_col: Color,
	rim_col: Color,
	priority: int = 1,
	rim_pow: float = 2.6,
	boost: float = 1.36,
	vein_str: float = 0.28,
	plate_bands: float = 0.0,
	opacity: float = 0.90,
	scroll: Vector2 = Vector2(0.03, -0.55)
) -> ShaderMaterial:
	var key := "arm:%s:%s:%s:%s:%d:%.2f:%.2f:%.2f:%.2f:%.2f:%.2f,%.2f" % [
		core_col.to_html(), mid_col.to_html(), lit_col.to_html(), rim_col.to_html(),
		priority, rim_pow, boost, vein_str, plate_bands, opacity, scroll.x, scroll.y
	]
	var tmpl: ShaderMaterial = _armor_mat_templates.get(key, null)
	if tmpl == null:
		tmpl = ShaderMaterial.new()
		tmpl.shader = CHAKRA_ARMOR_SHADER
		tmpl.render_priority = priority
		tmpl.set_shader_parameter("core_color", core_col)
		tmpl.set_shader_parameter("mid_color", mid_col)
		tmpl.set_shader_parameter("lit_color", lit_col)
		tmpl.set_shader_parameter("rim_color", rim_col)
		tmpl.set_shader_parameter("rim_power", rim_pow)
		tmpl.set_shader_parameter("emission_boost", boost)
		tmpl.set_shader_parameter("chakra_vein_strength", vein_str)
		tmpl.set_shader_parameter("plate_bands", plate_bands)
		tmpl.set_shader_parameter("armor_opacity", opacity)
		tmpl.set_shader_parameter("scroll_speed", scroll)
		var noise_tex: Texture2D = MB.load_cached_texture(MB.FLAME_WISPS_NOISE_PATH)
		if noise_tex != null:
			tmpl.set_shader_parameter("noise_tex", noise_tex)
			tmpl.set_shader_parameter("use_noise_tex", 1.0)
		_armor_mat_templates[key] = tmpl
	return tmpl.duplicate(false) as ShaderMaterial


static func build(
	root: Node3D,
	_rig: Node,
	_form_id: String,
	accent_col: Color,
	_accessory_id: int
) -> Dictionary:
	var orbiters: Array = []
	var anim_parts: Dictionary = {"form": "susanoo"}

	# --- Palette: Deep Crimson-Vermilion & Amber Gold (supports optional violet tint if accent_col is strongly purple) ---
	var is_violet: bool = (accent_col.b > accent_col.r + 0.14)
	var col_core := Color.html("#2D0942") if is_violet else Color.html("#4A0D04")
	var col_shadow := Color.html("#681CA4") if is_violet else Color.html("#A82206")
	var col_main := (Color.html("#8D30E8") if is_violet else Color.html("#DF420B")).lerp(accent_col, 0.10)
	var col_lit := Color.html("#C46BFF") if is_violet else Color.html("#FF8022")
	var col_rim := Color.html("#F0C4FF") if is_violet else Color.html("#FFD666")
	var col_pilot := Color.html("#1C0708")

	# Layer 0: Internal Glowing Chakra Skeleton (spine, curved ribs, sternum, clavicles, Yata curved seal)
	var skeleton_core_mat: ShaderMaterial = MB.make_chakra_mat(
		Color(col_main.r, col_main.g, col_main.b, 0.88),
		Color(col_lit.r, col_lit.g, col_lit.b, 0.94),
		Color(col_rim.r, col_rim.g, col_rim.b, 0.98),
		2.0,
		1.48,
		0.14,
		0.76,
		0.0,
		0.0,
		Vector2(0.03, -0.45)
	)
	skeleton_core_mat.render_priority = 0
	var flame_noise_tex: Texture2D = MB.load_cached_texture(MB.FLAME_WISPS_NOISE_PATH)
	if flame_noise_tex != null:
		skeleton_core_mat.set_shader_parameter("noise_tex", flame_noise_tex)
		skeleton_core_mat.set_shader_parameter("use_noise_tex", 1.0)
	skeleton_core_mat.set_shader_parameter("pulse_speed", 3.6)

	var heart_core_mat := StandardMaterial3D.new()
	heart_core_mat.albedo_color = Color(col_lit.r, col_lit.g, col_lit.b, 0.60)
	heart_core_mat.emission_enabled = true
	heart_core_mat.emission = col_lit
	heart_core_mat.emission_energy_multiplier = 1.45
	heart_core_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	heart_core_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	heart_core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	heart_core_mat.render_priority = 1

	# Layer 1: Sculpted Semi-Solid Chakra Armor (depth_draw_always -> crisp cel facets, zero muddy X-ray overlap!)
	var armor_ch_mat := _make_armor_mat(
		Color(col_core.r, col_core.g, col_core.b, 0.94),
		Color(col_shadow.r * 1.08, col_shadow.g * 1.08, col_shadow.b * 1.08, 0.95),
		Color(col_main.r, col_main.g, col_main.b, 0.96),
		Color(col_rim.r, col_rim.g, col_rim.b, 0.98),
		1, 2.7, 1.32, 0.28, 0.0, 0.95, Vector2(0.03, -0.52)
	)
	var armor_lame_mat := _make_armor_mat(
		Color(col_core.r, col_core.g, col_core.b, 0.94),
		Color(col_shadow.r, col_shadow.g, col_shadow.b, 0.95),
		Color(col_main.r * 0.96, col_main.g * 0.96, col_main.b * 0.96, 0.96),
		Color(col_rim.r, col_rim.g, col_rim.b, 0.96),
		1, 2.8, 1.28, 0.22, 4.0, 0.95, Vector2(0.02, -0.45)
	)
	var armor_lit_mat := _make_armor_mat(
		Color(col_shadow.r * 0.88, col_shadow.g * 0.88, col_shadow.b * 0.88, 0.94),
		Color(col_main.r, col_main.g, col_main.b, 0.96),
		Color(col_lit.r, col_lit.g, col_lit.b, 0.97),
		Color(col_rim.r, col_rim.g, col_rim.b, 1.0),
		1, 2.5, 1.38, 0.34, 0.0, 0.95, Vector2(0.04, -0.58)
	)
	var armor_deep_mat := _make_armor_mat(
		Color(col_core.r * 0.84, col_core.g * 0.84, col_core.b * 0.84, 0.94),
		Color(col_core.r * 1.35, col_core.g * 1.35, col_core.b * 1.35, 0.95),
		Color(col_shadow.r * 1.05, col_shadow.g * 1.05, col_shadow.b * 1.05, 0.96),
		Color(col_lit.r, col_lit.g, col_lit.b, 0.96),
		1, 2.9, 1.24, 0.18, 0.0, 0.96, Vector2(0.02, -0.38)
	)

	# Layer 2: Translucent Ethereal Chakra Body Mantle (reveals internal ribcage cleanly inside chest window!)
	var body_spirit_mat := _make_spirit_mat(
		Color(col_core.r, col_core.g, col_core.b, 0.38),
		Color(col_shadow.r, col_shadow.g, col_shadow.b, 0.48),
		Color(col_lit.r, col_lit.g, col_lit.b, 0.62),
		2, 2.6, 1.32, 0.48, 0.34, 0.0, 0.0, Vector2(0.05, -0.78)
	)

	# Layer 3: Translucent Swept-Back Tengu Chakra Wings (deep crimson-amber ethereal plumes)
	var wing_feather_mat := _make_spirit_mat(
		Color(col_core.r * 1.15, col_core.g * 1.15, col_core.b * 1.15, 0.44),
		Color(col_main.r * 0.94, col_main.g * 0.94, col_main.b * 0.94, 0.58),
		Color(col_rim.r, col_rim.g, col_rim.b, 0.68),
		3, 3.0, 1.36, 0.18, 0.80, 0.0, 0.016, Vector2(0.06, -1.05)
	)
	var wing_covert_mat := _make_spirit_mat(
		Color(col_core.r, col_core.g, col_core.b, 0.50),
		Color(col_shadow.r * 1.15, col_shadow.g * 1.15, col_shadow.b * 1.15, 0.60),
		Color(col_lit.r, col_lit.g, col_lit.b, 0.68),
		3, 2.9, 1.32, 0.22, 0.86, 0.0, 0.008, Vector2(0.05, -0.82)
	)

	# Layer 4: Totsuka Wavy Spirit Greatsword & Yata Mirror Energy Dome
	var totsuka_flame_mat: ShaderMaterial = MB.make_flame_blade_mat(
		Color(col_main.r, col_main.g, col_main.b, 0.78),
		col_rim,
		1.50,
		0.046,
		9.0,
		0.0,
		col_core,
		0.18,
		0.42,
		0.72,
		Vector2(0.06, -1.85)
	)
	totsuka_flame_mat.render_priority = 4

	var totsuka_core_mat := StandardMaterial3D.new()
	totsuka_core_mat.albedo_color = Color(col_lit.r, col_lit.g, col_lit.b, 0.70)
	totsuka_core_mat.emission_enabled = true
	totsuka_core_mat.emission = col_main.lerp(col_rim, 0.35)
	totsuka_core_mat.emission_energy_multiplier = 1.46
	totsuka_core_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	totsuka_core_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	totsuka_core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	totsuka_core_mat.render_priority = 3

	var yata_dome_mat: ShaderMaterial = MB.make_dome_shield_mat(
		Color(col_main.r, col_main.g, col_main.b, 0.14),
		Color(col_rim.r, col_rim.g, col_rim.b, 0.72),
		2.3,
		1.40,
		2.6
	)
	yata_dome_mat.render_priority = 4

	var yata_inner_mat: ShaderMaterial = MB.make_dome_shield_mat(
		Color(col_shadow.r, col_shadow.g, col_shadow.b, 0.08),
		Color(col_lit.r, col_lit.g, col_lit.b, 0.50),
		2.8,
		1.32,
		-3.0
	)
	yata_inner_mat.render_priority = 3

	# Forehead Sanctum Crystal, Eyes, Recessed Face Cavity, Tusks & Itachi Silhouette
	var sanctum_aura_mat := StandardMaterial3D.new()
	sanctum_aura_mat.albedo_color = Color(col_lit.r, col_lit.g, col_lit.b, 0.56)
	sanctum_aura_mat.emission_enabled = true
	sanctum_aura_mat.emission = col_rim
	sanctum_aura_mat.emission_energy_multiplier = 1.42
	sanctum_aura_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sanctum_aura_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	sanctum_aura_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sanctum_aura_mat.render_priority = 3

	var eye_glow := MB.make_glow_mat(Color(1.0, 0.78, 0.26), 1.58, 0.96, 0.0)
	eye_glow.render_priority = 3
	var eye_socket_mat := StandardMaterial3D.new()
	eye_socket_mat.albedo_color = Color(0.24, 0.04, 0.02, 1.0)
	eye_socket_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	eye_socket_mat.render_priority = 1

	var pilot_mat := StandardMaterial3D.new()
	pilot_mat.albedo_color = col_pilot
	pilot_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pilot_mat.render_priority = 2
	var pilot_cloak_trim := MB.make_glow_mat(Color(0.80, 0.12, 0.12), 1.15, 0.95, 0.0)
	pilot_cloak_trim.render_priority = 2
	var pilot_eye_mat := MB.make_glow_mat(Color(1.0, 0.14, 0.14), 1.90, 1.0, 0.0)
	pilot_eye_mat.render_priority = 4
	var fang_mat := MB.make_glow_mat(Color(1.0, 0.90, 0.64), 1.25, 0.96, 0.0)
	fang_mat.render_priority = 2

	var susanoo_root := Node3D.new()
	susanoo_root.name = "SusanooWarGodRoot"
	root.add_child(susanoo_root)

	# ==========================================================================
	# 1. CINCHED SAMURAI PELVIS, OBI SASH & 6-PANEL FLARED KUSAZURI SKIRT
	# ==========================================================================
	var pelvis_piv := Node3D.new()
	pelvis_piv.name = "SusanooPelvis"
	pelvis_piv.position = Vector3(0.0, -0.02, 0.0)
	susanoo_root.add_child(pelvis_piv)

	MB.add_sphere(pelvis_piv, 0.072, Vector3(0.0, 0.02, -0.02), skeleton_core_mat, Vector3(1.22, 0.85, 0.72))
	MB.add_cyl(pelvis_piv, 0.178, 0.198, 0.18, Vector3(0.0, 0.01, 0.0), body_spirit_mat, Vector3.ZERO, 14)

	# Sculpted Obi Waist Belt + Twisted Chakra Cord + Front Koshi-ita Buckle & Twin Sash Tails
	MB.add_mesh(pelvis_piv, _build_obi_belt(0.200, 0.160, 0.105, 0.025), armor_deep_mat, Vector3(0.0, 0.055, 0.0))
	var obi_pts := PackedVector3Array()
	var obi_rads := PackedFloat32Array()
	for ri in 21:
		var ang: float = (float(ri) / 20.0) * TAU
		var twist: float = 0.026 + 0.005 * sin(ang * 6.0)
		obi_pts.append(Vector3(sin(ang) * 0.214, 0.068 + cos(ang * 2.0) * 0.006, cos(ang) * 0.174))
		obi_rads.append(twist)
	MB.add_mesh(pelvis_piv, MB.build_lofted_tube(obi_pts, obi_rads, 8, false, false), armor_lit_mat)
	MB.add_mesh(pelvis_piv, _build_kusazuri_panel(0.115, 0.085, 0.115, 0.02, 0.022), armor_lit_mat, Vector3(0.0, 0.068, 0.180))
	for ts in [-1.0, 1.0]:
		var s: float = float(ts)
		var sash_pts := PackedVector3Array([
			Vector3(s * 0.036, 0.065, 0.184),
			Vector3(s * 0.125, 0.038, 0.167),
			Vector3(s * 0.185, -0.055, 0.120),
			Vector3(s * 0.215, -0.175, 0.055),
		])
		MB.add_mesh(pelvis_piv, MB.build_lofted_tube(sash_pts, PackedFloat32Array([0.020, 0.025, 0.022, 0.008]), 7, true, true, Vector2(1.35, 0.55)), armor_ch_mat)

	# 6-Panel Flared Layered Kusazuri Samurai Battle Skirt
	var front_tasset: ArrayMesh = _build_kusazuri_panel(0.135, 0.185, 0.34, 0.055, 0.022)
	for fs in [-1.0, 1.0]:
		var s: float = float(fs)
		MB.add_mesh(pelvis_piv, front_tasset, armor_lame_mat, Vector3(s * 0.088, -0.145, 0.145), Vector3(-13.0, s * 22.0, s * 6.0))
	var side_tasset: ArrayMesh = _build_kusazuri_panel(0.165, 0.235, 0.36, 0.065, 0.022)
	for ss in [-1.0, 1.0]:
		var s: float = float(ss)
		MB.add_mesh(pelvis_piv, side_tasset, armor_lame_mat, Vector3(s * 0.195, -0.140, 0.0), Vector3(0.0, s * 90.0, -s * 14.0))
	var back_tasset: ArrayMesh = _build_kusazuri_panel(0.155, 0.215, 0.37, 0.055, 0.022)
	for bs in [-1.0, 1.0]:
		var s: float = float(bs)
		MB.add_mesh(pelvis_piv, back_tasset, armor_lame_mat, Vector3(s * 0.090, -0.148, -0.135), Vector3(12.0, 180.0 - s * 22.0, -s * 6.0))

	# ==========================================================================
	# 2. ATHLETIC SPIRIT THIGHS, HAIDATE PLATES, SUNEATE GREAVES & WAR BOOTS (soles at y=-0.90)
	# ==========================================================================
	var hakama_pts := PackedVector3Array([
		Vector3(0.0, 0.04, 0.0),
		Vector3(0.0, -0.14, 0.014),
		Vector3(0.0, -0.31, 0.008),
		Vector3(0.0, -0.42, 0.0),
	])
	var hakama_rads := PackedFloat32Array([0.138, 0.162, 0.132, 0.090])
	var hakama_mesh: ArrayMesh = MB.build_lofted_tube(hakama_pts, hakama_rads, 12, true, true, Vector2(1.06, 1.04))
	var haidate_plate: ArrayMesh = _build_kusazuri_panel(0.125, 0.145, 0.24, 0.060, 0.020)
	var greave_mesh: ArrayMesh = _build_shin_greave()
	var knee_guard_mesh: ArrayMesh = _build_knee_guard()

	var leg_pivs: Array = []
	var knee_pivs: Array = []
	for side_val in [-1.0, 1.0]:
		var side: float = float(side_val)
		var l_piv := Node3D.new()
		l_piv.name = "SusanooLegL" if side < 0.0 else "SusanooLegR"
		l_piv.position = Vector3(side * 0.150, -0.04, 0.0)
		var l_base_rot := Vector3(deg_to_rad(-6.0), side * deg_to_rad(-12.0), side * deg_to_rad(7.0))
		l_piv.rotation = l_base_rot
		pelvis_piv.add_child(l_piv)
		MB.add_mesh(l_piv, hakama_mesh, body_spirit_mat)
		MB.add_mesh(l_piv, haidate_plate, armor_ch_mat, Vector3(side * 0.045, -0.19, 0.095), Vector3(-6.0, side * 26.0, 0.0))

		var k_piv := Node3D.new()
		k_piv.name = "SusanooKneeL" if side < 0.0 else "SusanooKneeR"
		k_piv.position = Vector3(0.0, -0.41, 0.0)
		var k_base_rot := Vector3(deg_to_rad(8.0), 0.0, -side * deg_to_rad(5.0))
		k_piv.rotation = k_base_rot
		l_piv.add_child(k_piv)
		# Spirit calf bridge + Suneate shin greaves + flush Tateage knee shield + War sabaton
		MB.add_cyl(k_piv, 0.072, 0.056, 0.42, Vector3(0.0, -0.21, 0.0), body_spirit_mat, Vector3.ZERO, 10)
		MB.add_mesh(k_piv, greave_mesh, armor_ch_mat)
		MB.add_mesh(k_piv, knee_guard_mesh, armor_lit_mat, Vector3(0.0, 0.025, 0.074), Vector3(-8.0, 0.0, 0.0))
		MB.add_mesh(k_piv, _build_war_boot(side), armor_deep_mat, Vector3(0.0, -0.43, 0.0))

		leg_pivs.append({"node": l_piv, "base": l_base_rot, "side": side})
		knee_pivs.append({"node": k_piv, "base": k_base_rot, "side": side})

	# ==========================================================================
	# 3. HEROIC V-TAPERED TORSO, INTERNAL GLOWING RIBCAGE & CONTINUOUS O-YOROI
	# ==========================================================================
	var upper_piv := Node3D.new()
	upper_piv.name = "SusanooUpperTorso"
	upper_piv.position = Vector3(0.0, 0.04, 0.0)
	susanoo_root.add_child(upper_piv)

	# 3A) Internal Glowing Chakra Spine Column
	var spine_pts := PackedVector3Array([
		Vector3(0.0, -0.04, -0.068),
		Vector3(0.0, 0.16, -0.086),
		Vector3(0.0, 0.40, -0.092),
		Vector3(0.0, 0.62, -0.056),
	])
	MB.add_mesh(upper_piv, MB.build_lofted_tube(spine_pts, PackedFloat32Array([0.026, 0.032, 0.036, 0.026]), 8, true, true), skeleton_core_mat)

	# 3B) 5 Pairs of Anatomical Arched Ribs + Sculpted Sternum & Clavicles (glowing inside open chest!)
	var rib_ys: Array[float] = [0.14, 0.22, 0.30, 0.38, 0.46]
	var rib_wids: Array[float] = [0.168, 0.218, 0.258, 0.278, 0.255]
	var rib_fronts: Array[float] = [0.105, 0.130, 0.148, 0.155, 0.140]
	for ri in rib_ys.size():
		var ry: float = rib_ys[ri]
		var rw: float = rib_wids[ri]
		var rf: float = rib_fronts[ri]
		for side_val in [-1.0, 1.0]:
			var s: float = float(side_val)
			var rib_pts := PackedVector3Array([
				Vector3(s * 0.024, ry + 0.026, -0.082),
				Vector3(s * (rw * 0.68), ry + 0.022, -0.056),
				Vector3(s * rw, ry + 0.002, 0.022),
				Vector3(s * (rw * 0.68), ry - 0.022, rf * 0.88),
				Vector3(s * 0.028, ry - 0.030, rf),
			])
			MB.add_mesh(upper_piv, MB.build_lofted_tube(rib_pts, PackedFloat32Array([0.017, 0.019, 0.018, 0.015, 0.013]), 7, true, true), skeleton_core_mat)

	var stern_pts := PackedVector3Array([
		Vector3(0.0, 0.22, 0.142),
		Vector3(0.0, 0.38, 0.154),
		Vector3(0.0, 0.53, 0.132),
	])
	MB.add_mesh(upper_piv, MB.build_lofted_tube(stern_pts, PackedFloat32Array([0.020, 0.030, 0.024]), 8, true, true, Vector2(1.42, 0.60)), skeleton_core_mat)
	for cs in [-1.0, 1.0]:
		var s: float = float(cs)
		var clav_pts := PackedVector3Array([
			Vector3(s * 0.030, 0.525, 0.132),
			Vector3(s * 0.17, 0.555, 0.105),
			Vector3(s * 0.31, 0.550, 0.025),
		])
		MB.add_mesh(upper_piv, MB.build_lofted_tube(clav_pts, PackedFloat32Array([0.020, 0.018, 0.018]), 7, true, true), skeleton_core_mat)

	var heart_core: MeshInstance3D = MB.add_sphere(upper_piv, 0.095, Vector3(0.0, 0.35, 0.025), heart_core_mat, Vector3(1.08, 1.28, 0.90))

	# 3C) Translucent Heroic V-Tapered Spirit Torso Shell
	MB.add_mesh(upper_piv, _build_v_torso_mesh(), body_spirit_mat)

	# 3D) Continuous Sculpted O-Yoroi Armor (verified CW outward winding, 0 torso/waist gaps!)
	for fs in [-1.0, 1.0]:
		var s: float = float(fs)
		MB.add_mesh(upper_piv, _build_chest_flank_armor(s), armor_ch_mat)
	# Layered Hara-ate waist-ab guard overlapping cleanly into chest flanks (top y=0.19) & Obi belt (bot y=-0.02)
	var hara_plate: ArrayMesh = _build_kusazuri_panel(0.27, 0.21, 0.22, 0.135, 0.024)
	MB.add_mesh(upper_piv, hara_plate, armor_lame_mat, Vector3(0.0, 0.09, 0.072), Vector3(4.0, 0.0, 0.0))
	# Flush Watagami Shoulder Yoke + Raised Samurai Throat Guard
	MB.add_mesh(upper_piv, _build_shoulder_yoke_collar(), armor_ch_mat)
	# Continuous Dorsal Back Armor extending down to Obi belt (y=0.04..0.56)
	MB.add_mesh(upper_piv, _build_dorsal_back_armor(), armor_ch_mat)

	# ==========================================================================
	# 4. CHISELED TENGU MASK, SUJI-KABUTO HELMET & FOREHEAD CRYSTAL SANCTUM
	# ==========================================================================
	var head_piv := Node3D.new()
	head_piv.name = "SusanooHead"
	head_piv.position = Vector3(0.0, 0.69, 0.02)
	upper_piv.add_child(head_piv)

	# Glowing cervical spine inside strong spirit neck
	MB.add_cyl(head_piv, 0.038, 0.048, 0.13, Vector3(0.0, 0.02, -0.01), skeleton_core_mat, Vector3(5.0, 0.0, 0.0), 8)
	MB.add_cyl(head_piv, 0.095, 0.118, 0.13, Vector3(0.0, 0.02, -0.01), body_spirit_mat, Vector3(5.0, 0.0, 0.0), 12)

	# Inner glowing skull cranium seen subtly behind face mask
	MB.add_sphere(head_piv, 0.070, Vector3(0.0, 0.18, 0.005), skeleton_core_mat, Vector3(0.92, 1.12, 0.98))

	# Chiseled Samurai Tengu Face Mask + Recessed Eye Cavities + Fierce Narrow Amber-Gold Slit Eyes
	MB.add_mesh(head_piv, _build_tengu_face_mask(), armor_ch_mat)
	MB.add_mesh(head_piv, _build_tengu_eye_cavities(), eye_socket_mat)
	MB.add_mesh(head_piv, _build_tengu_eyes_mesh(), eye_glow)

	# Faceted Sharp Hawk-Beak Tengu Nose (cleanly seated above upper lip!)
	MB.add_mesh(head_piv, _build_tengu_nose(), armor_lit_mat)

	# Fierce Grimacing Samurai Menpo Jaw + Sculpted Canine Tusks
	MB.add_mesh(head_piv, _build_tengu_jaw_menpo(), armor_deep_mat)
	MB.add_mesh(head_piv, _build_tengu_fangs(), fang_mat)

	# Grand Suji-Kabuto Helmet Dome + Visor + Temple Wing-Fins + 3-Tier Shikoro Neck Curtains
	MB.add_mesh(head_piv, _build_kabuto_helmet(), armor_ch_mat)
	for side_val in [-1.0, 1.0]:
		var side: float = float(side_val)
		var temple_fin: ArrayMesh = MB.build_wing_feather(0.26, 0.095, 0.018, 0.06)
		MB.add_mesh(head_piv, temple_fin, armor_lit_mat, Vector3(side * 0.145, 0.245, 0.045), Vector3(-24.0, side * 50.0, -side * 34.0))
		for si in 3:
			var sf: float = float(si)
			var flap: ArrayMesh = MB.build_curved_plate(0.155 + sf * 0.028, 0.155 + sf * 0.028, 92.0, 0.062, 0.018, 7, 2, 0.026)
			MB.add_mesh(
				head_piv, flap, armor_ch_mat if si != 1 else armor_deep_mat,
				Vector3(0.0, 0.195 - sf * 0.048, -0.015),
				Vector3(-10.0, side * 116.0, 0.0)
			)
		# Razor-faceted Crescent Kabuto Kuwagata Horns (verified symmetric CW outward winding!)
		MB.add_mesh(head_piv, _build_kuwagata_horn(side), armor_lit_mat)

	# Forehead Diamond Crystal Sanctum + Center Maedate Spire + Itachi Pilot Silhouette!
	var sanctum_pos := Vector3(0.0, 0.340, 0.148)
	var center_spire: ArrayMesh = _build_center_crest_spire()
	MB.add_mesh(head_piv, center_spire, armor_lit_mat, sanctum_pos + Vector3(0.0, 0.032, -0.024))
	var sanctum_bezel: ArrayMesh = MB.build_band_ring(0.092, 0.092, 0.026, 0.018, 4)
	MB.add_mesh(head_piv, sanctum_bezel, armor_lit_mat, sanctum_pos, Vector3(90.0, 0.0, 0.0), Vector3(0.80, 1.0, 1.24))
	var sanctum_crystal: ArrayMesh = MB.build_faceted_shard(0.195, 0.076, 4, 0.50)
	MB.add_mesh(head_piv, sanctum_crystal, sanctum_aura_mat, sanctum_pos + Vector3(0.0, -0.097, -0.004), Vector3(0.0, 45.0, 0.0), Vector3(0.92, 1.0, 0.26))

	# Distinct Itachi Silhouette Inside Forehead Diamond Crystal
	var pilot_root := Node3D.new()
	pilot_root.name = "ItachiPilotSilhouette"
	pilot_root.position = sanctum_pos + Vector3(0.0, -0.056, 0.002)
	head_piv.add_child(pilot_root)
	MB.add_cyl(pilot_root, 0.013, 0.028, 0.068, Vector3(0.0, 0.034, 0.0), pilot_mat, Vector3.ZERO, 8)
	MB.add_cyl(pilot_root, 0.019, 0.015, 0.018, Vector3(0.0, 0.066, 0.0), pilot_mat, Vector3.ZERO, 8)
	MB.add_cyl(pilot_root, 0.020, 0.016, 0.006, Vector3(0.0, 0.074, 0.0), pilot_cloak_trim, Vector3.ZERO, 8)
	MB.add_sphere(pilot_root, 0.016, Vector3(0.0, 0.084, 0.0), pilot_mat)
	for es in [-1.0, 1.0]:
		MB.add_sphere(pilot_root, 0.0032, Vector3(es * 0.0052, 0.085, 0.014), pilot_eye_mat)

	# ==========================================================================
	# 5. SWEPT-BACK MAJESTIC TENGU CHAKRA WINGS (swept backward & arched cleanly)
	# ==========================================================================
	var wing_pivs: Array = []
	for side_val in [-1.0, 1.0]:
		var side: float = float(side_val)
		var w_piv := Node3D.new()
		w_piv.name = "SusanooWingL" if side < 0.0 else "SusanooWingR"
		w_piv.position = Vector3(side * 0.16, 0.54, -0.17)
		var w_base := Vector3(deg_to_rad(8.0), side * deg_to_rad(30.0), side * deg_to_rad(8.0))
		w_piv.rotation = w_base
		upper_piv.add_child(w_piv)

		# Sculpted Armored Wing Spar & Dorsal Talon Crest
		var spar_pts := PackedVector3Array()
		var spar_rads := PackedFloat32Array()
		for sp_i in 9:
			var ts: float = float(sp_i) / 8.0
			var sx: float = side * lerpf(0.0, 1.26, pow(ts, 0.90))
			var sy: float = sin(ts * PI * 0.80) * 0.58 + ts * 0.10
			var sz: float = -0.16 * sin(ts * PI * 0.72)
			spar_pts.append(Vector3(sx, sy, sz))
			spar_rads.append(lerpf(0.052, 0.014, pow(ts, 0.85)))
		MB.add_mesh(w_piv, MB.build_lofted_tube(spar_pts, spar_rads, 9, true, true), armor_ch_mat)

		var apex_claw: ArrayMesh = MB.build_curved_horn(0.24, 0.030, 0.004, side * 0.04, -0.02, 5, 7)
		MB.add_mesh(w_piv, apex_claw, armor_lit_mat, Vector3(side * 0.54, 0.58, -0.12), Vector3(-6.0, 0.0, -side * 14.0))

		# Luminous inner wing shoulder plume connecting spar smoothly to scapula (no bare stick!)
		var edge_wids := PackedFloat32Array([0.16, 0.22, 0.22, 0.19, 0.15, 0.11, 0.08, 0.05, 0.01])
		MB.add_mesh(w_piv, MB.build_ribbon_strip(spar_pts, edge_wids, false, false), wing_covert_mat, Vector3(0.0, 0.01, -0.01))

		# 7 Crisp Fuller Tapered Tengu Pinions fanning outward in an avian crescent + 6 Covert Plumes
		var feather_ts: Array[float] = [0.95, 0.82, 0.69, 0.56, 0.43, 0.30, 0.17]
		var feather_lens: Array[float] = [0.64, 0.82, 0.96, 1.02, 0.96, 0.84, 0.68]
		var feather_wids: Array[float] = [0.22, 0.24, 0.25, 0.25, 0.24, 0.23, 0.22]
		var feather_rzs: Array[float] = [44.0, 34.0, 24.0, 14.0, 5.0, -4.0, -12.0]
		for fi in feather_ts.size():
			var ts: float = feather_ts[fi]
			var sx: float = side * lerpf(0.0, 1.26, pow(ts, 0.90))
			var sy: float = sin(ts * PI * 0.80) * 0.58 + ts * 0.10 + 0.01
			var sz: float = -0.16 * sin(ts * PI * 0.72)
			var f_pos := Vector3(sx, sy, sz)
			var f_len: float = feather_lens[fi]
			var f_wid: float = feather_wids[fi]
			# Outward avian crescent fan (positive Z on +X wing fans feathers outward/upward!)
			var f_rz: float = side * feather_rzs[fi]
			var f_arch: float = side * lerpf(0.14, 0.04, float(fi) / 6.0)
			var f_mesh: ArrayMesh = MB.build_hanging_feather(f_len, f_wid, 0.012, f_arch, 0.04, 9)
			MB.add_mesh(w_piv, f_mesh, wing_feather_mat, f_pos, Vector3(12.0, side * 18.0, f_rz))

			if fi < 6:
				var cov_mesh: ArrayMesh = MB.build_hanging_feather(f_len * 0.50, f_wid * 1.28, 0.014, f_arch * 0.55, 0.04, 7)
				MB.add_mesh(w_piv, cov_mesh, wing_covert_mat, f_pos + Vector3(0.0, 0.02, 0.016), Vector3(14.0, side * 20.0, f_rz - side * 4.0))

		wing_pivs.append({"node": w_piv, "base": w_base, "side": side})

	# ==========================================================================
	# 6. CONNECTED SHOULDERS, HIGH-SEATED 4-TIER O-SODE, GAUNTLETS, TOTSUKA & YATA
	# ==========================================================================
	var upper_arm_pts := PackedVector3Array([
		Vector3(0.0, 0.04, 0.0),
		Vector3(0.0, -0.16, 0.015),
		Vector3(0.0, -0.35, 0.03),
	])
	var upper_arm_mesh: ArrayMesh = MB.build_lofted_tube(upper_arm_pts, PackedFloat32Array([0.132, 0.114, 0.092]), 12, true, true)
	var bicep_plate: ArrayMesh = MB.build_curved_plate(0.105, 0.108, 145.0, 0.24, 0.018, 6, 3, 0.008)

	var forearm_pts := PackedVector3Array([
		Vector3(0.0, -0.02, -0.02),
		Vector3(0.0, -0.01, 0.16),
		Vector3(0.0, 0.0, 0.34),
	])
	var forearm_mesh: ArrayMesh = MB.build_lofted_tube(forearm_pts, PackedFloat32Array([0.092, 0.110, 0.080]), 12, true, true)
	var kote_plate: ArrayMesh = MB.build_curved_plate(0.094, 0.104, 195.0, 0.30, 0.018, 8, 4, 0.010)
	var sode_curved: ArrayMesh = _build_kusazuri_panel(0.26, 0.31, 0.115, 0.110, 0.022)

	var pauldrons: Array = []

	# --- RIGHT ARM (+X): Sculpted O-Sode + Gauntlet + Hisagu Sake Gourd + Totsuka Sword ---
	var r_arm_piv := Node3D.new()
	r_arm_piv.name = "SusanooRightArm"
	r_arm_piv.position = Vector3(0.34, 0.54, 0.01)
	var r_arm_base := Vector3(deg_to_rad(-10.0), deg_to_rad(8.0), deg_to_rad(22.0))
	r_arm_piv.rotation = r_arm_base
	upper_piv.add_child(r_arm_piv)
	# Layered armored shoulder cap nested directly under high-seated O-Sode (no exposed shiny toy ball!)
	MB.add_sphere(r_arm_piv, 0.118, Vector3(-0.03, 0.02, 0.0), body_spirit_mat, Vector3(1.12, 1.05, 1.05))
	MB.add_mesh(r_arm_piv, upper_arm_mesh, body_spirit_mat)
	MB.add_mesh(r_arm_piv, bicep_plate, armor_ch_mat, Vector3(0.02, -0.17, 0.01), Vector3(0.0, 90.0, 0.0))

	var r_sode := Node3D.new()
	r_sode.position = Vector3(0.02, 0.11, 0.0)
	var r_sode_base := Vector3(0.0, 0.0, deg_to_rad(-6.0))
	r_sode.rotation = r_sode_base
	r_arm_piv.add_child(r_sode)
	for li in 4:
		var lf: float = float(li)
		MB.add_mesh(
			r_sode, sode_curved, armor_lame_mat if li % 2 == 0 else armor_ch_mat,
			Vector3(0.035 + lf * 0.014, 0.035 - lf * 0.072, 0.0),
			Vector3(0.0, 90.0, -(8.0 + lf * 4.0))
		)
	var r_sode_crest: ArrayMesh = MB.build_curved_horn(0.20, 0.026, 0.004, 0.05, 0.03, 5, 6)
	MB.add_mesh(r_sode, r_sode_crest, armor_lit_mat, Vector3(0.04, 0.08, 0.0), Vector3(0.0, 0.0, -28.0))
	pauldrons.append({"node": r_sode, "base": r_sode_base, "side": 1.0})

	var r_elbow_piv := Node3D.new()
	r_elbow_piv.name = "SusanooRightElbow"
	r_elbow_piv.position = Vector3(0.0, -0.34, 0.03)
	var r_elbow_base := Vector3(deg_to_rad(30.0), deg_to_rad(10.0), deg_to_rad(-6.0))
	r_elbow_piv.rotation = r_elbow_base
	r_arm_piv.add_child(r_elbow_piv)
	MB.add_sphere(r_elbow_piv, 0.088, Vector3(0.0, 0.0, 0.0), body_spirit_mat)
	MB.add_mesh(r_elbow_piv, _build_knee_guard(), armor_lit_mat, Vector3(0.0, 0.0, -0.03), Vector3(80.0, 180.0, 0.0))
	MB.add_mesh(r_elbow_piv, forearm_mesh, body_spirit_mat)
	MB.add_mesh(r_elbow_piv, kote_plate, armor_ch_mat, Vector3(0.0, 0.01, 0.16), Vector3(90.0, 0.0, 0.0))
	MB.add_mesh(r_elbow_piv, _build_gauntlet_hand(1.0), armor_ch_mat, Vector3(0.0, 0.0, 0.35))

	var totsuka_root := Node3D.new()
	totsuka_root.name = "TotsukaBlade"
	totsuka_root.position = Vector3(0.01, 0.01, 0.38)
	totsuka_root.rotation_degrees = Vector3(-56.0, 14.0, -10.0)
	r_elbow_piv.add_child(totsuka_root)

	var gourd_pts := PackedVector3Array([
		Vector3(0.0, 0.0, -0.30),
		Vector3(0.0, 0.0, -0.20),
		Vector3(0.0, 0.0, -0.09),
		Vector3(0.0, 0.0, 0.0),
		Vector3(0.0, 0.0, 0.10),
		Vector3(0.0, 0.0, 0.19),
	])
	var gourd_rads := PackedFloat32Array([0.024, 0.118, 0.064, 0.042, 0.086, 0.046])
	MB.add_mesh(totsuka_root, MB.build_lofted_tube(gourd_pts, gourd_rads, 14, true, true), armor_ch_mat)
	MB.add_mesh(totsuka_root, MB.build_band_ring(0.052, 0.052, 0.028, 0.016, 12), skeleton_core_mat, Vector3(0.0, 0.0, 0.0), Vector3(90.0, 0.0, 0.0))

	var totsuka_core: ArrayMesh = MB.build_blade_mesh(1.66, 0.082, 0.024, 0.17, 14, true)
	MB.add_mesh(totsuka_root, totsuka_core, totsuka_core_mat, Vector3(0.0, 0.0, 0.18))
	var totsuka_flame_sheet: ArrayMesh = MB.build_flame_blade_sheet(1.82, 0.44, 0.19, 16)
	MB.add_mesh(totsuka_root, totsuka_flame_sheet, totsuka_flame_mat, Vector3(0.0, 0.0, 0.17))
	MB.add_mesh(totsuka_root, totsuka_flame_sheet, totsuka_flame_mat, Vector3(0.0, 0.0, 0.17), Vector3(0.0, 0.0, 90.0))
	MB.add_mesh(totsuka_root, _build_helical_ribbon(1.58, 0.135, 0.032, 2.2, 0.0), totsuka_flame_mat, Vector3(0.0, 0.0, 0.20))
	MB.add_mesh(totsuka_root, _build_helical_ribbon(1.58, 0.112, 0.028, 2.2, PI), totsuka_flame_mat, Vector3(0.0, 0.0, 0.20))

	# --- LEFT ARM (-X): Sculpted O-Sode + Gauntlet + Curved Octagonal Yata Mirror Shield ---
	var l_arm_piv := Node3D.new()
	l_arm_piv.name = "SusanooLeftArm"
	l_arm_piv.position = Vector3(-0.34, 0.54, 0.01)
	var l_arm_base := Vector3(deg_to_rad(-12.0), deg_to_rad(-12.0), deg_to_rad(-20.0))
	l_arm_piv.rotation = l_arm_base
	upper_piv.add_child(l_arm_piv)
	MB.add_sphere(l_arm_piv, 0.118, Vector3(0.03, 0.02, 0.0), body_spirit_mat, Vector3(1.12, 1.05, 1.05))
	MB.add_mesh(l_arm_piv, upper_arm_mesh, body_spirit_mat)
	MB.add_mesh(l_arm_piv, bicep_plate, armor_ch_mat, Vector3(-0.02, -0.17, 0.01), Vector3(0.0, -90.0, 0.0))

	var l_sode := Node3D.new()
	l_sode.position = Vector3(-0.02, 0.11, 0.0)
	var l_sode_base := Vector3(0.0, 0.0, deg_to_rad(6.0))
	l_sode.rotation = l_sode_base
	l_arm_piv.add_child(l_sode)
	for li in 4:
		var lf: float = float(li)
		MB.add_mesh(
			l_sode, sode_curved, armor_lame_mat if li % 2 == 0 else armor_ch_mat,
			Vector3(-(0.035 + lf * 0.014), 0.035 - lf * 0.072, 0.0),
			Vector3(0.0, -90.0, 8.0 + lf * 4.0)
		)
	var l_sode_crest: ArrayMesh = MB.build_curved_horn(0.20, 0.026, 0.004, -0.05, 0.03, 5, 6)
	MB.add_mesh(l_sode, l_sode_crest, armor_lit_mat, Vector3(-0.04, 0.08, 0.0), Vector3(0.0, 0.0, 28.0))
	pauldrons.append({"node": l_sode, "base": l_sode_base, "side": -1.0})

	var l_elbow_piv := Node3D.new()
	l_elbow_piv.name = "SusanooLeftElbow"
	l_elbow_piv.position = Vector3(0.0, -0.34, 0.03)
	var l_elbow_base := Vector3(deg_to_rad(14.0), deg_to_rad(-8.0), deg_to_rad(6.0))
	l_elbow_piv.rotation = l_elbow_base
	l_arm_piv.add_child(l_elbow_piv)
	MB.add_sphere(l_elbow_piv, 0.088, Vector3(0.0, 0.0, 0.0), body_spirit_mat)
	MB.add_mesh(l_elbow_piv, _build_knee_guard(), armor_lit_mat, Vector3(0.0, 0.0, -0.03), Vector3(80.0, 180.0, 0.0))
	MB.add_mesh(l_elbow_piv, forearm_mesh, body_spirit_mat)
	MB.add_mesh(l_elbow_piv, kote_plate, armor_ch_mat, Vector3(0.0, 0.01, 0.16), Vector3(90.0, 0.0, 0.0))
	MB.add_mesh(l_elbow_piv, _build_gauntlet_hand(-1.0), armor_ch_mat, Vector3(0.0, 0.0, 0.35))

	# Yata Mirror: Sculpted Curved Octagonal Frame + Hemispherical Energy Dome + Flush Curved Sigil!
	var yata_root := Node3D.new()
	yata_root.name = "YataMirrorShield"
	yata_root.position = Vector3(-0.14, 0.02, 0.24)
	yata_root.rotation_degrees = Vector3(6.0, -46.0, 0.0)
	l_elbow_piv.add_child(yata_root)

	MB.add_mesh(yata_root, _build_yata_mirror_frame(0.49, 0.24), armor_ch_mat)
	MB.add_mesh(yata_root, MB.build_hemisphere_dome(0.48, 0.24, 24, 10), yata_dome_mat)
	MB.add_mesh(yata_root, MB.build_hemisphere_dome(0.40, 0.18, 20, 8), yata_inner_mat, Vector3(0.0, 0.0, -0.01))

	var yata_sigil := Node3D.new()
	yata_sigil.name = "YataOctagonSigil"
	yata_root.add_child(yata_sigil)
	MB.add_mesh(yata_sigil, _build_curved_sigil_ring(0.34, 0.365, 0.48, 0.24, 8), skeleton_core_mat)
	MB.add_mesh(yata_sigil, _build_curved_sigil_ring(0.23, 0.248, 0.48, 0.24, 4), skeleton_core_mat)
	MB.add_mesh(yata_sigil, _build_curved_sigil_ring(0.23, 0.248, 0.48, 0.24, 4), skeleton_core_mat, Vector3.ZERO, Vector3(0.0, 0.0, 45.0))
	MB.add_mesh(yata_sigil, _build_curved_sigil_ring(0.10, 0.120, 0.48, 0.24, 8), skeleton_core_mat)

	anim_parts["susanoo_root"] = susanoo_root
	anim_parts["pelvis"] = pelvis_piv
	anim_parts["pelvis_base_y"] = pelvis_piv.position.y
	anim_parts["upper"] = upper_piv
	anim_parts["head"] = head_piv
	anim_parts["head_base"] = head_piv.rotation
	anim_parts["heart_core"] = heart_core
	anim_parts["pilot_root"] = pilot_root
	anim_parts["pilot_base_y"] = pilot_root.position.y
	anim_parts["legs"] = leg_pivs
	anim_parts["knees"] = knee_pivs
	anim_parts["wings"] = wing_pivs
	anim_parts["pauldrons"] = pauldrons
	anim_parts["r_arm"] = r_arm_piv
	anim_parts["r_arm_base"] = r_arm_base
	anim_parts["r_elbow"] = r_elbow_piv
	anim_parts["r_elbow_base"] = r_elbow_base
	anim_parts["totsuka"] = totsuka_root
	anim_parts["totsuka_base"] = totsuka_root.rotation
	anim_parts["l_arm"] = l_arm_piv
	anim_parts["l_arm_base"] = l_arm_base
	anim_parts["l_elbow"] = l_elbow_piv
	anim_parts["l_elbow_base"] = l_elbow_base
	anim_parts["yata"] = yata_root
	anim_parts["yata_base"] = yata_root.rotation
	anim_parts["yata_sigil"] = yata_sigil

	return {
		"hide_human_body": true,
		"rig_scale": 2.45,
		"hover_y": 0.0,
		"chains": [],
		"orbiters": orbiters,
		"anim_parts": anim_parts,
		"palette": {
			"primary_rim": Color(1.0, 0.44, 0.10),
			"iris": Color(1.0, 0.08, 0.08),
			"iris_emit": Color(1.0, 0.18, 0.06),
		},
		"custom_animate": animate,
	}


static func animate(
	t: float,
	dt: float,
	state: int,
	attack_phase: String,
	attack_id: String,
	anim_parts: Dictionary
) -> void:
	var blend: float = clampf(dt * 14.0, 0.0, 1.0)
	var default_spd: float = 1.0 if (state == STATE_MOVE or state == STATE_DASH or state == STATE_CHASE_DASH) else 0.0
	var spd_ratio: float = float(anim_parts.get("_move_speed_ratio", default_spd))
	var on_floor: bool = bool(anim_parts.get("_is_on_floor", true))
	var atk_prog: float = float(anim_parts.get("_attack_progress", 0.5))
	var phase_prog: float = float(anim_parts.get("_phase_progress", 0.5))
	var hit_t: float = float(anim_parts.get("_hit_reaction_timer", 0.0))

	var is_moving: bool = (state == STATE_MOVE)
	var is_dashing: bool = (state == STATE_DASH or state == STATE_CHASE_DASH)
	var is_attacking: bool = (state == STATE_ATTACK)
	var is_guarding: bool = (state == STATE_GUARD)
	var breath: float = sin(t * 2.4)
	var breath_lag: float = sin(t * 2.4 - 0.55)

	var susanoo_root: Node3D = anim_parts.get("susanoo_root") as Node3D
	var pelvis: Node3D = anim_parts.get("pelvis") as Node3D
	var upper: Node3D = anim_parts.get("upper") as Node3D
	var head: Node3D = anim_parts.get("head") as Node3D
	var heart_core: MeshInstance3D = anim_parts.get("heart_core") as MeshInstance3D
	var pilot_root: Node3D = anim_parts.get("pilot_root") as Node3D
	var r_arm: Node3D = anim_parts.get("r_arm") as Node3D
	var r_elbow: Node3D = anim_parts.get("r_elbow") as Node3D
	var totsuka: Node3D = anim_parts.get("totsuka") as Node3D
	var l_arm: Node3D = anim_parts.get("l_arm") as Node3D
	var l_elbow: Node3D = anim_parts.get("l_elbow") as Node3D
	var yata: Node3D = anim_parts.get("yata") as Node3D

	var pelvis_base_y: float = float(anim_parts.get("pelvis_base_y", -0.02))
	var head_base: Vector3 = anim_parts.get("head_base", Vector3.ZERO)
	var r_base: Vector3 = anim_parts.get("r_arm_base", Vector3.ZERO)
	var r_ebase: Vector3 = anim_parts.get("r_elbow_base", Vector3.ZERO)
	var totsuka_base: Vector3 = anim_parts.get("totsuka_base", Vector3.ZERO)
	var l_base: Vector3 = anim_parts.get("l_arm_base", Vector3.ZERO)
	var l_ebase: Vector3 = anim_parts.get("l_elbow_base", Vector3.ZERO)
	var yata_base: Vector3 = anim_parts.get("yata_base", Vector3.ZERO)

	# Default IDLE (State 0): Grounded heroic Samurai War-God stance (0 floor clipping at 2.69x!)
	var root_pos := Vector3(0.0, 0.028 + breath * 0.010, 0.0)
	var root_rot := Vector3.ZERO
	var pelvis_dy: float = -breath * 0.008
	var pelvis_rot := Vector3(0.0, 0.06 + sin(t * 1.2) * 0.025, 0.0)
	var upper_rot := Vector3(0.02 - breath * 0.024, -0.06 + sin(t * 1.2) * 0.035, 0.0)
	var head_target: Vector3 = head_base + Vector3(0.03 - breath * 0.020, sin(t * 0.95) * 0.12, cos(t * 0.95) * 0.020)
	var r_target: Vector3 = r_base + Vector3(breath * 0.040, 0.0, breath * 0.030)
	var r_etarget: Vector3 = r_ebase + Vector3(-breath * 0.030, 0.0, 0.0)
	var totsuka_target: Vector3 = totsuka_base + Vector3(breath_lag * 0.03, 0.0, 0.0)
	var l_target: Vector3 = l_base + Vector3(-breath * 0.03, 0.0, -breath * 0.030)
	var l_etarget: Vector3 = l_ebase + Vector3(-breath * 0.025, 0.0, 0.0)
	var yata_target: Vector3 = yata_base + Vector3(0.0, sin(t * 1.6) * 0.04, 0.0)
	var wing_sweep: float = 0.04 + sin(t * 1.9) * 0.05
	var wing_flare: float = 0.04 + breath * 0.06
	var wing_lift: float = 0.05 + breath_lag * 0.06
	var wing_x_pitch: float = 0.0
	var sode_flare: float = breath * 0.035
	var l_leg_x: float = -0.12
	var r_leg_x: float = 0.02
	var l_knee_x: float = 0.18
	var r_knee_x: float = 0.16
	var leg_splay_z: float = 0.04
	var heart_pulse: float = 1.0 + sin(t * 4.4) * 0.10
	var heart_energy: float = 1.48 + sin(t * 4.4) * 0.12

	if state == STATE_DOWNED:
		var down_tremor: float = sin(t * 36.0) if hit_t > 0.0 else 0.0
		root_pos = Vector3(0.0, -0.22, 0.0)
		root_rot = Vector3(-0.58, down_tremor * 0.03, 0.05 + down_tremor * 0.04)
		pelvis_dy = -0.02
		pelvis_rot = Vector3(-0.18, 0.0, 0.0)
		upper_rot = Vector3(0.18, 0.0, down_tremor * 0.04)
		head_target = head_base + Vector3(0.32, 0.08, down_tremor * 0.06)
		r_target = Vector3(deg_to_rad(16.0), deg_to_rad(18.0), deg_to_rad(42.0))
		r_etarget = Vector3(deg_to_rad(36.0), 0.0, 0.0)
		totsuka_target = totsuka_base + Vector3(deg_to_rad(28.0), 0.0, 0.0)
		l_target = Vector3(deg_to_rad(16.0), deg_to_rad(-18.0), deg_to_rad(-42.0))
		l_etarget = Vector3(deg_to_rad(36.0), 0.0, 0.0)
		yata_target = yata_base
		l_leg_x = -0.35
		r_leg_x = -0.35
		l_knee_x = 1.25
		r_knee_x = 1.25
		leg_splay_z = 0.06
		wing_sweep = 0.22
		wing_flare = 0.08
		wing_lift = -0.38
		sode_flare = 0.08
		if hit_t > 0.0:
			heart_pulse = 0.72 + absf(sin(t * 46.0)) * 0.44
			heart_energy = 0.35 + absf(sin(t * 52.0)) * 2.1
		else:
			heart_pulse = 0.88 + sin(t * 2.6) * 0.04
			heart_energy = 0.92
	elif state == STATE_STUNNED or (hit_t > 0.0 and state != STATE_ATTACK and state != STATE_GUARD):
		var tremor: float = sin(t * 36.0)
		root_pos = Vector3(0.0, -0.04, 0.0)
		root_rot = Vector3(-0.24, tremor * 0.04, tremor * 0.06)
		pelvis_dy = -0.02
		pelvis_rot = Vector3(-0.08, 0.0, tremor * 0.04)
		upper_rot = Vector3(-0.14, tremor * 0.08, tremor * 0.05)
		head_target = head_base + Vector3(-0.30, tremor * 0.10, tremor * 0.08)
		r_target = Vector3(deg_to_rad(-18.0), deg_to_rad(28.0 + tremor * 8.0), deg_to_rad(48.0 + tremor * 6.0))
		r_etarget = Vector3(deg_to_rad(24.0), deg_to_rad(10.0), 0.0)
		totsuka_target = totsuka_base + Vector3(deg_to_rad(14.0), 0.0, 0.0)
		l_target = Vector3(deg_to_rad(-18.0), deg_to_rad(-28.0 - tremor * 8.0), deg_to_rad(-48.0 - tremor * 6.0))
		l_etarget = Vector3(deg_to_rad(24.0), deg_to_rad(-10.0), 0.0)
		yata_target = yata_base
		l_leg_x = -0.22
		r_leg_x = 0.18
		l_knee_x = 0.44
		r_knee_x = 0.44
		leg_splay_z = 0.06
		wing_sweep = 0.24 + tremor * 0.06
		wing_flare = 0.16 + tremor * 0.08
		wing_lift = 0.22 + tremor * 0.06
		sode_flare = 0.18
		heart_pulse = 0.72 + absf(sin(t * 46.0)) * 0.46
		heart_energy = 0.35 + absf(sin(t * 52.0)) * 2.2
		blend = clampf(dt * 26.0, 0.0, 1.0)
	elif is_attacking:
		var p: float = clampf(phase_prog if phase_prog >= 0.0 else atk_prog, 0.0, 1.0)
		var ease_p: float = p * p * (3.0 - 2.0 * p)
		var is_windup: bool = (attack_phase == "windup" or attack_phase == "startup")
		var is_active: bool = (attack_phase == "active")
		var is_overhead: bool = (attack_id == "x3" or attack_id == "c5" or attack_id == "air_x" or attack_id == "x_chase" or attack_id == "z_susanoo" or attack_id == "j_z_crows")
		var is_upper: bool = (attack_id == "x2" or attack_id == "charge_break")
		var is_yata_bash: bool = (attack_id == "cx_branch")
		var is_thrust: bool = (attack_id == "c3" or attack_id == "air_c")
		var is_burst: bool = (attack_id == "a_s_itachi_fireball" or attack_id == "a_b_amaterasu" or attack_id == "guard_counter")

		leg_splay_z = 0.06
		sode_flare = 0.15
		if is_windup:
			blend = clampf(dt * 20.0, 0.0, 1.0)
		elif is_active:
			blend = clampf(dt * 34.0, 0.0, 1.0)
		else:
			blend = clampf(dt * 14.0, 0.0, 1.0)

		if is_overhead:
			if is_windup:
				root_pos = Vector3(0.0, 0.04, 0.0)
				root_rot = Vector3(-0.08, 0.0, 0.0)
				pelvis_rot = Vector3(-0.04, 0.12, 0.0)
				upper_rot = Vector3(-0.20, 0.14, 0.0)
				head_target = head_base + Vector3(-0.14, -0.10, 0.0)
				r_target = Vector3(deg_to_rad(-140.0), deg_to_rad(8.0), deg_to_rad(14.0))
				r_etarget = Vector3(deg_to_rad(24.0), deg_to_rad(6.0), deg_to_rad(-6.0))
				totsuka_target = Vector3(deg_to_rad(-38.0), deg_to_rad(10.0), deg_to_rad(-8.0))
				l_target = Vector3(deg_to_rad(-28.0), deg_to_rad(-20.0), deg_to_rad(-20.0))
				l_etarget = Vector3(deg_to_rad(28.0), deg_to_rad(14.0), 0.0)
				l_leg_x = -0.20
				r_leg_x = 0.16
				l_knee_x = 0.44
				r_knee_x = 0.44
				wing_sweep = 0.16
				wing_flare = 0.18
				wing_lift = 0.24
			elif is_active:
				root_pos = Vector3(0.0, lerpf(0.04, -0.08, ease_p), 0.0)
				root_rot = Vector3(lerpf(-0.04, 0.14, ease_p), 0.0, 0.0)
				pelvis_rot = Vector3(lerpf(0.0, 0.12, ease_p), lerpf(0.10, -0.14, ease_p), 0.0)
				upper_rot = Vector3(lerpf(-0.12, 0.26, ease_p), lerpf(0.10, -0.18, ease_p), 0.0)
				head_target = head_base + Vector3(lerpf(-0.08, -0.22, ease_p), -upper_rot.y * 0.75, 0.0)
				r_target = Vector3(deg_to_rad(lerpf(-134.0, -18.0, ease_p)), deg_to_rad(lerpf(8.0, -14.0, ease_p)), deg_to_rad(lerpf(14.0, 8.0, ease_p)))
				r_etarget = Vector3(deg_to_rad(lerpf(24.0, 34.0, ease_p)), deg_to_rad(lerpf(6.0, -8.0, ease_p)), deg_to_rad(-4.0))
				totsuka_target = Vector3(deg_to_rad(lerpf(-36.0, -20.0, ease_p)), deg_to_rad(lerpf(8.0, 0.0, ease_p)), deg_to_rad(-6.0))
				l_target = Vector3(deg_to_rad(lerpf(-32.0, 12.0, ease_p)), deg_to_rad(-18.0), deg_to_rad(-24.0))
				l_etarget = Vector3(deg_to_rad(32.0), deg_to_rad(10.0), 0.0)
				l_leg_x = lerpf(-0.22, -0.46, ease_p)
				r_leg_x = lerpf(0.18, 0.36, ease_p)
				l_knee_x = lerpf(0.42, 0.64, ease_p)
				r_knee_x = 0.26
				wing_sweep = 0.22
				wing_flare = 0.22
				wing_lift = 0.22
			else:
				root_pos = Vector3(0.0, lerpf(-0.07, -0.02, p), 0.0)
				root_rot = Vector3(lerpf(0.12, 0.02, p), 0.0, 0.0)
				upper_rot = Vector3(lerpf(0.24, 0.04, p), lerpf(-0.16, -0.06, p), 0.0)
				head_target = head_base + Vector3(lerpf(-0.20, 0.02, p), -upper_rot.y * 0.75, 0.0)
				r_target = Vector3(deg_to_rad(lerpf(-18.0, -12.0, p)), deg_to_rad(lerpf(-12.0, 6.0, p)), deg_to_rad(lerpf(10.0, 22.0, p)))
				r_etarget = Vector3(deg_to_rad(lerpf(34.0, 28.0, p)), deg_to_rad(lerpf(-6.0, 10.0, p)), 0.0)
				totsuka_target = totsuka_base.lerp(Vector3(deg_to_rad(-22.0), 0.0, deg_to_rad(-6.0)), 1.0 - p)
				l_leg_x = lerpf(-0.42, -0.16, p)
				r_leg_x = lerpf(0.32, 0.12, p)
				l_knee_x = lerpf(0.58, 0.28, p)
				r_knee_x = 0.26
				wing_sweep = lerpf(0.20, 0.04, p)
				wing_flare = lerpf(0.18, 0.06, p)
				wing_lift = lerpf(0.18, 0.06, p)
		elif is_upper:
			if is_windup:
				root_pos = Vector3(0.0, 0.0, 0.0)
				root_rot = Vector3(0.10, 0.0, 0.0)
				pelvis_dy = -0.02
				pelvis_rot = Vector3(0.06, 0.18, 0.0)
				upper_rot = Vector3(0.14, 0.36, 0.0)
				head_target = head_base + Vector3(-0.18, -0.28, 0.0)
				r_target = Vector3(deg_to_rad(18.0), deg_to_rad(28.0), deg_to_rad(26.0))
				r_etarget = Vector3(deg_to_rad(44.0), deg_to_rad(14.0), deg_to_rad(-8.0))
				totsuka_target = Vector3(deg_to_rad(-8.0), deg_to_rad(18.0), deg_to_rad(-12.0))
				l_target = Vector3(deg_to_rad(-36.0), deg_to_rad(18.0), deg_to_rad(-18.0))
				l_etarget = Vector3(deg_to_rad(36.0), deg_to_rad(22.0), 0.0)
				l_leg_x = -0.36
				r_leg_x = 0.26
				l_knee_x = 0.68
				r_knee_x = 0.68
				wing_sweep = 0.06
				wing_flare = -0.08
				wing_lift = -0.06
			elif is_active:
				root_pos = Vector3(0.0, lerpf(-0.08, 0.12, ease_p), 0.0)
				root_rot = Vector3(lerpf(0.10, -0.14, ease_p), 0.0, 0.0)
				pelvis_rot = Vector3(0.0, lerpf(0.14, -0.20, ease_p), 0.0)
				upper_rot = Vector3(lerpf(0.12, -0.20, ease_p), lerpf(0.32, -0.44, ease_p), 0.0)
				head_target = head_base + Vector3(lerpf(-0.14, 0.12, ease_p), -upper_rot.y * 0.78, 0.0)
				r_target = Vector3(deg_to_rad(lerpf(12.0, -130.0, ease_p)), deg_to_rad(lerpf(28.0, -28.0, ease_p)), deg_to_rad(lerpf(24.0, 12.0, ease_p)))
				r_etarget = Vector3(deg_to_rad(lerpf(44.0, 64.0, ease_p)), deg_to_rad(lerpf(14.0, -12.0, ease_p)), deg_to_rad(-6.0))
				totsuka_target = Vector3(deg_to_rad(lerpf(-8.0, -10.0, ease_p)), deg_to_rad(lerpf(18.0, -10.0, ease_p)), deg_to_rad(-10.0))
				l_target = Vector3(deg_to_rad(lerpf(-32.0, 20.0, ease_p)), deg_to_rad(-24.0), deg_to_rad(-26.0))
				l_etarget = Vector3(deg_to_rad(28.0), deg_to_rad(12.0), 0.0)
				l_leg_x = lerpf(-0.30, 0.16, ease_p)
				r_leg_x = lerpf(0.22, -0.38, ease_p)
				l_knee_x = lerpf(0.60, 0.18, ease_p)
				r_knee_x = lerpf(0.62, 0.56, ease_p)
				wing_sweep = 0.22
				wing_flare = 0.26
				wing_lift = 0.30
			else:
				root_pos = Vector3(0.0, lerpf(0.10, -0.01, p), 0.0)
				root_rot = Vector3(lerpf(-0.10, 0.0, p), 0.0, 0.0)
				upper_rot = Vector3(lerpf(-0.18, 0.02, p), lerpf(-0.40, -0.06, p), 0.0)
				head_target = head_base + Vector3(0.04, -upper_rot.y * 0.78, 0.0)
				r_target = r_base.lerp(Vector3(deg_to_rad(-118.0), deg_to_rad(-24.0), deg_to_rad(14.0)), 1.0 - p)
				r_etarget = r_ebase.lerp(Vector3(deg_to_rad(56.0), deg_to_rad(-10.0), 0.0), 1.0 - p)
				totsuka_target = totsuka_base.lerp(Vector3(deg_to_rad(-14.0), deg_to_rad(-8.0), deg_to_rad(-8.0)), 1.0 - p)
				l_leg_x = lerpf(0.12, -0.14, p)
				r_leg_x = lerpf(-0.30, 0.08, p)
				l_knee_x = 0.22
				r_knee_x = lerpf(0.46, 0.22, p)
				wing_sweep = lerpf(0.16, 0.04, p)
				wing_flare = lerpf(0.20, 0.06, p)
				wing_lift = lerpf(0.24, 0.06, p)
		elif is_yata_bash:
			if is_windup:
				root_pos = Vector3(0.0, -0.02, 0.0)
				root_rot = Vector3(-0.04, 0.0, 0.0)
				pelvis_rot = Vector3(0.0, -0.10, 0.0)
				upper_rot = Vector3(-0.07, -0.24, 0.0)
				head_target = head_base + Vector3(0.06, 0.20, 0.0)
				l_target = Vector3(deg_to_rad(-26.0), deg_to_rad(-18.0), deg_to_rad(-16.0))
				l_etarget = Vector3(deg_to_rad(26.0), deg_to_rad(16.0), 0.0)
				yata_target = Vector3(0.0, deg_to_rad(-40.0), 0.0)
				r_target = Vector3(deg_to_rad(12.0), deg_to_rad(20.0), deg_to_rad(26.0))
				r_etarget = Vector3(deg_to_rad(32.0), deg_to_rad(14.0), 0.0)
				l_leg_x = -0.16
				r_leg_x = 0.16
				l_knee_x = 0.38
				r_knee_x = 0.38
				wing_sweep = 0.10
				wing_flare = 0.14
				wing_lift = 0.12
			elif is_active:
				root_pos = Vector3(0.0, -0.04, 0.0)
				root_rot = Vector3(lerpf(-0.02, 0.14, ease_p), 0.0, 0.0)
				pelvis_rot = Vector3(0.04, lerpf(-0.06, 0.18, ease_p), 0.0)
				upper_rot = Vector3(lerpf(-0.04, 0.18, ease_p), lerpf(-0.18, 0.38, ease_p), 0.0)
				head_target = head_base + Vector3(-0.04, -upper_rot.y * 0.78, 0.0)
				l_target = Vector3(deg_to_rad(lerpf(-32.0, -78.0, ease_p)), deg_to_rad(lerpf(-10.0, 22.0, ease_p)), deg_to_rad(lerpf(-14.0, 2.0, ease_p)))
				l_etarget = Vector3(deg_to_rad(lerpf(32.0, 76.0, ease_p)), deg_to_rad(lerpf(20.0, 48.0, ease_p)), 0.0)
				yata_target = Vector3(deg_to_rad(lerpf(4.0, 24.0, ease_p)), deg_to_rad(lerpf(-42.0, -68.0, ease_p)), 0.0)
				r_target = Vector3(deg_to_rad(14.0), deg_to_rad(22.0), deg_to_rad(26.0))
				r_etarget = Vector3(deg_to_rad(28.0), deg_to_rad(12.0), 0.0)
				l_leg_x = lerpf(-0.18, -0.38, ease_p)
				r_leg_x = lerpf(0.18, 0.32, ease_p)
				l_knee_x = lerpf(0.38, 0.54, ease_p)
				r_knee_x = 0.26
				wing_sweep = 0.22
				wing_flare = 0.20
				wing_lift = 0.18
			else:
				root_pos = Vector3(0.0, lerpf(-0.04, -0.01, p), 0.0)
				root_rot = Vector3(lerpf(0.10, 0.0, p), 0.0, 0.0)
				upper_rot = Vector3(lerpf(0.14, 0.02, p), lerpf(0.32, 0.04, p), 0.0)
				head_target = head_base + Vector3(0.02, -upper_rot.y * 0.78, 0.0)
				l_target = l_base.lerp(Vector3(deg_to_rad(-72.0), deg_to_rad(20.0), 0.0), 1.0 - p)
				l_etarget = l_ebase.lerp(Vector3(deg_to_rad(68.0), deg_to_rad(42.0), 0.0), 1.0 - p)
				yata_target = yata_base.lerp(Vector3(deg_to_rad(22.0), deg_to_rad(-64.0), 0.0), 1.0 - p)
				l_leg_x = lerpf(-0.32, -0.14, p)
				r_leg_x = lerpf(0.28, 0.08, p)
				l_knee_x = 0.30
				r_knee_x = 0.24
				wing_sweep = lerpf(0.18, 0.04, p)
				wing_flare = lerpf(0.16, 0.06, p)
				wing_lift = lerpf(0.14, 0.05, p)
		elif is_thrust:
			if is_windup:
				root_pos = Vector3(0.0, -0.04, 0.0)
				root_rot = Vector3(-0.06, 0.0, 0.0)
				pelvis_rot = Vector3(0.0, 0.14, 0.0)
				upper_rot = Vector3(-0.06, 0.34, 0.0)
				head_target = head_base + Vector3(0.06, -0.28, 0.0)
				r_target = Vector3(deg_to_rad(-32.0), deg_to_rad(36.0), deg_to_rad(20.0))
				r_etarget = Vector3(deg_to_rad(40.0), deg_to_rad(24.0), deg_to_rad(-8.0))
				totsuka_target = Vector3(deg_to_rad(-16.0), deg_to_rad(18.0), deg_to_rad(-10.0))
				l_target = Vector3(deg_to_rad(-44.0), deg_to_rad(18.0), deg_to_rad(-10.0))
				l_etarget = Vector3(deg_to_rad(48.0), deg_to_rad(38.0), 0.0)
				yata_target = Vector3(deg_to_rad(20.0), deg_to_rad(-62.0), 0.0)
				l_leg_x = -0.18
				r_leg_x = 0.18
				l_knee_x = 0.42
				r_knee_x = 0.42
				wing_sweep = 0.14
				wing_flare = 0.12
				wing_lift = 0.14
			elif is_active:
				root_pos = Vector3(0.0, -0.03, 0.0)
				root_rot = Vector3(lerpf(-0.02, 0.12, ease_p), 0.0, 0.0)
				pelvis_rot = Vector3(0.04, lerpf(0.10, -0.18, ease_p), 0.0)
				upper_rot = Vector3(lerpf(-0.02, 0.12, ease_p), lerpf(0.24, -0.42, ease_p), 0.0)
				head_target = head_base + Vector3(-0.06, -upper_rot.y * 0.80, 0.0)
				r_target = Vector3(deg_to_rad(-76.0), deg_to_rad(lerpf(24.0, -8.0, ease_p)), deg_to_rad(10.0))
				r_etarget = Vector3(deg_to_rad(74.0), deg_to_rad(16.0), deg_to_rad(-6.0))
				totsuka_target = Vector3(deg_to_rad(-8.0), deg_to_rad(12.0), deg_to_rad(-8.0))
				l_target = Vector3(deg_to_rad(-42.0), deg_to_rad(-28.0), deg_to_rad(-26.0))
				l_etarget = Vector3(deg_to_rad(42.0), deg_to_rad(-10.0), 0.0)
				yata_target = yata_base
				l_leg_x = lerpf(-0.20, -0.40, ease_p)
				r_leg_x = lerpf(0.18, 0.34, ease_p)
				l_knee_x = lerpf(0.42, 0.54, ease_p)
				r_knee_x = 0.26
				wing_sweep = 0.24
				wing_flare = 0.20
				wing_lift = 0.22
			else:
				root_pos = Vector3(0.0, lerpf(-0.03, -0.01, p), 0.0)
				upper_rot = Vector3(lerpf(0.10, 0.02, p), lerpf(-0.36, -0.04, p), 0.0)
				head_target = head_base + Vector3(0.02, -upper_rot.y * 0.80, 0.0)
				r_target = r_base.lerp(Vector3(deg_to_rad(-70.0), deg_to_rad(-6.0), deg_to_rad(14.0)), 1.0 - p)
				r_etarget = r_ebase.lerp(Vector3(deg_to_rad(68.0), deg_to_rad(14.0), 0.0), 1.0 - p)
				totsuka_target = totsuka_base.lerp(Vector3(deg_to_rad(-12.0), deg_to_rad(12.0), deg_to_rad(-8.0)), 1.0 - p)
				l_leg_x = lerpf(-0.34, -0.14, p)
				r_leg_x = lerpf(0.28, 0.08, p)
				l_knee_x = 0.28
				r_knee_x = 0.22
				wing_sweep = lerpf(0.20, 0.04, p)
				wing_flare = lerpf(0.16, 0.06, p)
				wing_lift = lerpf(0.18, 0.05, p)
		elif is_burst:
			if is_windup:
				root_pos = Vector3(0.0, -0.04, 0.0)
				root_rot = Vector3(0.04, 0.0, 0.0)
				upper_rot = Vector3(0.16, 0.0, 0.0)
				head_target = head_base + Vector3(0.12, 0.0, 0.0)
				r_target = Vector3(deg_to_rad(-46.0), deg_to_rad(-24.0), deg_to_rad(8.0))
				r_etarget = Vector3(deg_to_rad(38.0), deg_to_rad(-12.0), 0.0)
				totsuka_target = Vector3(deg_to_rad(-54.0), deg_to_rad(10.0), deg_to_rad(-10.0))
				l_target = Vector3(deg_to_rad(-46.0), deg_to_rad(24.0), deg_to_rad(-8.0))
				l_etarget = Vector3(deg_to_rad(38.0), deg_to_rad(12.0), 0.0)
				yata_target = Vector3(deg_to_rad(12.0), deg_to_rad(-48.0), 0.0)
				l_leg_x = -0.22
				r_leg_x = 0.16
				l_knee_x = 0.44
				r_knee_x = 0.44
				wing_sweep = -0.04
				wing_flare = -0.12
				wing_lift = -0.04
			elif is_active:
				root_pos = Vector3(0.0, 0.02, 0.0)
				root_rot = Vector3(-0.07, 0.0, 0.0)
				upper_rot = Vector3(lerpf(0.08, -0.18, ease_p), 0.0, 0.0)
				head_target = head_base + Vector3(lerpf(-0.08, 0.22, ease_p), 0.0, 0.0)
				r_target = Vector3(deg_to_rad(-48.0), deg_to_rad(lerpf(-10.0, 36.0, ease_p)), deg_to_rad(lerpf(14.0, 32.0, ease_p)))
				r_etarget = Vector3(deg_to_rad(48.0), deg_to_rad(14.0), 0.0)
				totsuka_target = Vector3(deg_to_rad(-42.0), deg_to_rad(24.0), deg_to_rad(-14.0))
				l_target = Vector3(deg_to_rad(-48.0), deg_to_rad(lerpf(10.0, -36.0, ease_p)), deg_to_rad(lerpf(-14.0, -32.0, ease_p)))
				l_etarget = Vector3(deg_to_rad(48.0), deg_to_rad(-14.0), 0.0)
				yata_target = Vector3(deg_to_rad(4.0), deg_to_rad(-40.0), 0.0)
				l_leg_x = -0.26
				r_leg_x = 0.22
				l_knee_x = 0.34
				r_knee_x = 0.34
				wing_sweep = 0.22
				wing_flare = 0.26
				wing_lift = 0.32
				heart_pulse = 1.24 + sin(t * 22.0) * 0.12
				heart_energy = 2.35
			else:
				root_pos = Vector3(0.0, lerpf(0.02, -0.01, p), 0.0)
				root_rot = Vector3(lerpf(-0.05, 0.0, p), 0.0, 0.0)
				upper_rot = Vector3(lerpf(-0.14, 0.02, p), 0.0, 0.0)
				head_target = head_base + Vector3(lerpf(0.16, 0.04, p), 0.0, 0.0)
				r_target = r_base.lerp(Vector3(deg_to_rad(-40.0), deg_to_rad(30.0), deg_to_rad(28.0)), 1.0 - p)
				l_target = l_base.lerp(Vector3(deg_to_rad(-40.0), deg_to_rad(-30.0), deg_to_rad(-28.0)), 1.0 - p)
				wing_sweep = lerpf(0.18, 0.04, p)
				wing_flare = lerpf(0.20, 0.06, p)
				wing_lift = lerpf(0.24, 0.06, p)
		else:
			var is_diag: bool = (attack_id == "c4" or attack_id == "d_x")
			var w_arm_x: float = -96.0 if is_diag else -68.0
			var a_arm_x_end: float = -48.0 if is_diag else -68.0
			var w_elb_x: float = 56.0 if is_diag else 62.0
			var a_elb_x: float = 52.0 if is_diag else 68.0
			if is_windup:
				root_pos = Vector3(0.0, -0.02, 0.0)
				pelvis_rot = Vector3(0.0, 0.16, 0.0)
				upper_rot = Vector3(-0.07, 0.56, 0.0)
				head_target = head_base + Vector3(0.04, -0.42, 0.0)
				r_target = Vector3(deg_to_rad(w_arm_x), deg_to_rad(46.0), deg_to_rad(22.0))
				r_etarget = Vector3(deg_to_rad(w_elb_x), deg_to_rad(16.0), deg_to_rad(-10.0))
				totsuka_target = Vector3(deg_to_rad(-10.0), deg_to_rad(12.0), deg_to_rad(-8.0))
				l_target = Vector3(deg_to_rad(-36.0), deg_to_rad(14.0), deg_to_rad(-18.0))
				l_etarget = Vector3(deg_to_rad(38.0), deg_to_rad(28.0), 0.0)
				l_leg_x = -0.18
				r_leg_x = 0.18
				l_knee_x = 0.40
				r_knee_x = 0.40
				wing_sweep = 0.16
				wing_flare = 0.18
				wing_lift = 0.18
			elif is_active:
				root_pos = Vector3(0.0, -0.04, 0.0)
				root_rot = Vector3(lerpf(0.02, 0.10, ease_p), 0.0, 0.0)
				pelvis_rot = Vector3(0.04, lerpf(0.14, -0.22, ease_p), 0.0)
				upper_rot = Vector3(lerpf(-0.04, 0.14, ease_p), lerpf(0.50, -0.62, ease_p), 0.0)
				head_target = head_base + Vector3(-0.04, -upper_rot.y * 0.80, 0.0)
				r_target = Vector3(deg_to_rad(lerpf(w_arm_x + 10.0, a_arm_x_end, ease_p)), deg_to_rad(lerpf(40.0, -64.0, ease_p)), deg_to_rad(lerpf(18.0, 8.0, ease_p)))
				r_etarget = Vector3(deg_to_rad(lerpf(w_elb_x, a_elb_x, ease_p)), deg_to_rad(lerpf(16.0, -22.0, ease_p)), deg_to_rad(-6.0))
				totsuka_target = Vector3(deg_to_rad(-10.0), deg_to_rad(lerpf(12.0, -18.0, ease_p)), deg_to_rad(-8.0))
				l_target = Vector3(deg_to_rad(lerpf(-32.0, 14.0, ease_p)), deg_to_rad(-24.0), deg_to_rad(-24.0))
				l_etarget = Vector3(deg_to_rad(30.0), deg_to_rad(10.0), 0.0)
				l_leg_x = lerpf(-0.20, -0.36, ease_p)
				r_leg_x = lerpf(0.18, 0.30, ease_p)
				l_knee_x = lerpf(0.40, 0.48, ease_p)
				r_knee_x = 0.26
				wing_sweep = 0.24
				wing_flare = 0.22
				wing_lift = 0.22
			else:
				root_pos = Vector3(0.0, lerpf(-0.04, -0.01, p), 0.0)
				root_rot = Vector3(lerpf(0.08, 0.0, p), 0.0, 0.0)
				pelvis_rot = Vector3(0.0, lerpf(-0.18, 0.02, p), 0.0)
				upper_rot = Vector3(lerpf(0.10, 0.02, p), lerpf(-0.56, -0.06, p), 0.0)
				head_target = head_base + Vector3(0.02, -upper_rot.y * 0.80, 0.0)
				r_target = r_base.lerp(Vector3(deg_to_rad(a_arm_x_end), deg_to_rad(-56.0), deg_to_rad(10.0)), 1.0 - p)
				r_etarget = r_ebase.lerp(Vector3(deg_to_rad(a_elb_x), deg_to_rad(-18.0), 0.0), 1.0 - p)
				totsuka_target = totsuka_base.lerp(Vector3(deg_to_rad(-12.0), deg_to_rad(-14.0), deg_to_rad(-8.0)), 1.0 - p)
				l_leg_x = lerpf(-0.32, -0.12, p)
				r_leg_x = lerpf(0.26, 0.06, p)
				l_knee_x = 0.28
				r_knee_x = 0.22
				wing_sweep = lerpf(0.18, 0.04, p)
				wing_flare = lerpf(0.16, 0.06, p)
				wing_lift = lerpf(0.16, 0.05, p)
	elif is_dashing:
		var dash_s: float = sin(t * 14.0)
		var d_ph_l: float = -dash_s * 0.56
		var d_ph_r: float = dash_s * 0.56
		root_pos = Vector3(0.0, 0.06 + absf(dash_s) * 0.05, 0.0)
		root_rot = Vector3(0.22, 0.0, dash_s * 0.025)
		pelvis_rot = Vector3(0.06, dash_s * 0.16, dash_s * 0.05)
		upper_rot = Vector3(0.14, 0.14 - dash_s * 0.16, 0.0)
		head_target = head_base + Vector3(-0.26, -upper_rot.y * 0.85, 0.0)
		r_target = Vector3(deg_to_rad(28.0), deg_to_rad(34.0), deg_to_rad(24.0))
		r_etarget = Vector3(deg_to_rad(18.0), deg_to_rad(40.0), deg_to_rad(-8.0))
		totsuka_target = Vector3(deg_to_rad(6.0), deg_to_rad(78.0), deg_to_rad(-10.0))
		l_target = Vector3(deg_to_rad(-54.0), deg_to_rad(14.0), deg_to_rad(-10.0))
		l_etarget = Vector3(deg_to_rad(48.0), deg_to_rad(28.0), 0.0)
		yata_target = Vector3(0.0, deg_to_rad(-36.0), 0.0)
		l_leg_x = -0.10 + d_ph_l
		r_leg_x = -0.10 + d_ph_r
		l_knee_x = clampf(0.30 + maxf(0.0, -d_ph_l) * 1.15 + maxf(0.0, d_ph_l) * 0.24, 0.22, 1.02)
		r_knee_x = clampf(0.30 + maxf(0.0, -d_ph_r) * 1.15 + maxf(0.0, d_ph_r) * 0.24, 0.22, 1.02)
		wing_sweep = 0.44
		wing_flare = 0.06 + sin(t * 22.0) * 0.06
		wing_lift = 0.06 + cos(t * 22.0) * 0.06
		wing_x_pitch = 0.04
		sode_flare = 0.10
	elif not on_floor:
		var air_beat: float = sin(t * 8.4)
		root_pos = Vector3(0.0, sin(t * 4.2) * 0.03, 0.0)
		root_rot = Vector3(0.12, 0.0, 0.0)
		pelvis_rot = Vector3(0.06, 0.10, 0.04)
		upper_rot = Vector3(0.08, -0.08, 0.0)
		head_target = head_base + Vector3(-0.14, 0.06, 0.0)
		r_target = Vector3(deg_to_rad(-36.0), deg_to_rad(22.0), deg_to_rad(28.0))
		r_etarget = Vector3(deg_to_rad(24.0), deg_to_rad(14.0), 0.0)
		totsuka_target = totsuka_base + Vector3(deg_to_rad(10.0), 0.0, 0.0)
		l_target = Vector3(deg_to_rad(-44.0), deg_to_rad(10.0), deg_to_rad(-22.0))
		l_etarget = Vector3(deg_to_rad(36.0), deg_to_rad(22.0), 0.0)
		yata_target = yata_base + Vector3(deg_to_rad(12.0), deg_to_rad(-16.0), 0.0)
		l_leg_x = -0.58
		l_knee_x = 0.95
		r_leg_x = 0.26
		r_knee_x = 0.36
		wing_sweep = 0.16 + air_beat * 0.08
		wing_flare = 0.20 + air_beat * 0.10
		wing_lift = 0.26 + cos(t * 8.4) * 0.14
		sode_flare = 0.12
	elif state == STATE_BRAKE:
		root_pos = Vector3(0.0, -0.06, 0.0)
		root_rot = Vector3(-0.18, 0.0, 0.0)
		pelvis_dy = -0.02
		pelvis_rot = Vector3(-0.08, 0.16, 0.0)
		upper_rot = Vector3(-0.10, 0.32, 0.0)
		head_target = head_base + Vector3(0.22, -0.26, 0.0)
		l_target = Vector3(deg_to_rad(-58.0), deg_to_rad(22.0), deg_to_rad(-6.0))
		l_etarget = Vector3(deg_to_rad(64.0), deg_to_rad(32.0), 0.0)
		yata_target = Vector3(deg_to_rad(24.0), deg_to_rad(-50.0), 0.0)
		r_target = Vector3(deg_to_rad(18.0), deg_to_rad(24.0), deg_to_rad(24.0))
		r_etarget = Vector3(deg_to_rad(20.0), deg_to_rad(12.0), 0.0)
		totsuka_target = totsuka_base + Vector3(deg_to_rad(12.0), 0.0, 0.0)
		l_leg_x = -0.52
		l_knee_x = 0.42
		r_leg_x = 0.36
		r_knee_x = 0.56
		leg_splay_z = 0.06
		wing_sweep = 0.18
		wing_flare = 0.18
		wing_lift = 0.18
		sode_flare = 0.08
	elif is_guarding:
		root_pos = Vector3(0.0, 0.01, 0.0)
		root_rot = Vector3(-0.04, 0.0, 0.0)
		pelvis_dy = -0.01
		pelvis_rot = Vector3(0.04, 0.14, 0.0)
		upper_rot = Vector3(0.04, 0.32, 0.0)
		head_target = head_base + Vector3(0.06, -0.28, 0.0)
		l_target = Vector3(deg_to_rad(-46.0), deg_to_rad(22.0), deg_to_rad(-4.0))
		l_etarget = Vector3(deg_to_rad(48.0), deg_to_rad(52.0), 0.0)
		yata_target = Vector3(deg_to_rad(26.0), deg_to_rad(-72.0), 0.0)
		r_target = Vector3(deg_to_rad(-32.0), deg_to_rad(12.0), deg_to_rad(14.0))
		r_etarget = Vector3(deg_to_rad(-12.0), deg_to_rad(26.0), deg_to_rad(-8.0))
		totsuka_target = Vector3(deg_to_rad(-64.0), deg_to_rad(18.0), deg_to_rad(-24.0))
		l_leg_x = -0.26
		r_leg_x = 0.18
		l_knee_x = 0.54
		r_knee_x = 0.54
		leg_splay_z = 0.08
		wing_sweep = -0.14
		wing_flare = -0.10
		wing_lift = -0.06
		sode_flare = 0.06
	elif is_moving:
		var walk_spd: float = clampf(spd_ratio, 0.45, 1.25)
		var walk_s: float = sin(t * 7.6)
		var stride: float = walk_s * walk_spd
		var ph_l: float = -stride
		var ph_r: float = stride
		root_pos = Vector3(0.0, absf(walk_s) * 0.042 * spd_ratio, 0.0)
		root_rot = Vector3(0.08 * walk_spd, 0.0, 0.0)
		pelvis_dy = -0.015
		pelvis_rot = Vector3(0.03, stride * 0.14, stride * 0.055)
		upper_rot = Vector3(0.06 * walk_spd, -stride * 0.15, -stride * 0.025)
		head_target = head_base + Vector3(-0.04 * walk_spd, stride * 0.12, 0.0)
		r_target = r_base + Vector3(-stride * 0.28, 0.0, 0.02)
		r_etarget = r_ebase + Vector3(-stride * 0.12, 0.0, 0.0)
		totsuka_target = totsuka_base + Vector3(stride * 0.08, 0.0, 0.0)
		l_target = l_base + Vector3(stride * 0.22, 0.0, -0.02)
		l_etarget = l_ebase + Vector3(stride * 0.10, 0.0, 0.0)
		yata_target = yata_base + Vector3(0.0, stride * 0.06, 0.0)
		l_leg_x = -0.02 + ph_l * 0.42
		r_leg_x = -0.02 + ph_r * 0.42
		l_knee_x = lerpf(0.21, 0.73, pow(clampf(-ph_l / walk_spd, 0.0, 1.0), 0.50)) - clampf(ph_l / walk_spd, 0.0, 1.0) * 0.11
		r_knee_x = lerpf(0.21, 0.73, pow(clampf(-ph_r / walk_spd, 0.0, 1.0), 0.50)) - clampf(ph_r / walk_spd, 0.0, 1.0) * 0.11
		wing_sweep = 0.14 * walk_spd
		wing_flare = 0.06 + cos(t * 7.6) * 0.07 * walk_spd
		wing_lift = 0.06 + sin(t * 15.2) * 0.08 * walk_spd
		sode_flare = 0.05
	elif state == STATE_CHARGING:
		var vib: float = sin(t * 42.0)
		root_pos = Vector3(vib * 0.012, 0.0, 0.0)
		root_rot = Vector3(0.06, 0.0, vib * 0.015)
		pelvis_dy = -0.01
		pelvis_rot = Vector3(0.04, 0.16, 0.0)
		upper_rot = Vector3(0.10, -0.24, 0.0)
		head_target = head_base + Vector3(-0.14, 0.20, 0.0)
		r_target = Vector3(deg_to_rad(14.0), deg_to_rad(28.0), deg_to_rad(28.0))
		r_etarget = Vector3(deg_to_rad(28.0), deg_to_rad(20.0), 0.0)
		totsuka_target = totsuka_base + Vector3(deg_to_rad(8.0), 0.0, 0.0)
		l_target = Vector3(deg_to_rad(-44.0), deg_to_rad(18.0), deg_to_rad(-12.0))
		l_etarget = Vector3(deg_to_rad(46.0), deg_to_rad(36.0), 0.0)
		yata_target = Vector3(deg_to_rad(18.0), deg_to_rad(-62.0), 0.0)
		l_leg_x = -0.32
		r_leg_x = 0.24
		l_knee_x = 0.64
		r_knee_x = 0.64
		leg_splay_z = 0.08
		wing_sweep = 0.20
		wing_flare = 0.24 + sin(t * 16.0) * 0.08
		wing_lift = 0.26 + cos(t * 16.0) * 0.06
		sode_flare = 0.14
		heart_pulse = 1.18 + sin(t * 18.0) * 0.16
		heart_energy = 2.20
	elif state == STATE_AIMING:
		root_pos = Vector3(0.0, -0.03 + sin(t * 5.0) * 0.01, 0.0)
		root_rot = Vector3(0.04, 0.0, 0.0)
		pelvis_rot = Vector3(0.0, 0.12, 0.0)
		upper_rot = Vector3(0.04, 0.22, 0.0)
		head_target = head_base + Vector3(0.0, -0.20, 0.0)
		l_target = Vector3(deg_to_rad(-52.0), deg_to_rad(20.0), deg_to_rad(-6.0))
		l_etarget = Vector3(deg_to_rad(52.0), deg_to_rad(42.0), 0.0)
		yata_target = Vector3(deg_to_rad(20.0), deg_to_rad(-64.0), 0.0)
		r_target = Vector3(deg_to_rad(-54.0), deg_to_rad(24.0), deg_to_rad(18.0))
		r_etarget = Vector3(deg_to_rad(46.0), deg_to_rad(14.0), 0.0)
		totsuka_target = Vector3(deg_to_rad(-28.0), deg_to_rad(14.0), deg_to_rad(-10.0))
		l_leg_x = -0.22
		r_leg_x = 0.18
		l_knee_x = 0.36
		r_knee_x = 0.34
		leg_splay_z = 0.05
		wing_sweep = 0.10
		wing_flare = 0.14
		wing_lift = 0.12
		sode_flare = 0.07

	if is_instance_valid(heart_core):
		heart_core.scale = Vector3(1.08 * heart_pulse, 1.28 * heart_pulse, 0.90 * heart_pulse)
		var hmat: StandardMaterial3D = heart_core.material_override as StandardMaterial3D
		if hmat != null:
			hmat.emission_energy_multiplier = heart_energy
	if is_instance_valid(pilot_root):
		var base_py: float = float(anim_parts.get("pilot_base_y", pilot_root.position.y))
		pilot_root.position.y = base_py + sin(t * 3.1) * 0.005

	if is_instance_valid(susanoo_root):
		# Guarantee 0 floor clipping across giant boss scales (up to 2.69x) during idle/attack/stunned/recovery!
		if state != STATE_DOWNED:
			root_pos.y = maxf(root_pos.y, 0.020)
		else:
			root_pos.y = maxf(root_pos.y, -0.04)
		susanoo_root.position = susanoo_root.position.lerp(root_pos, blend)
		susanoo_root.rotation = susanoo_root.rotation.lerp(root_rot, blend)
	if is_instance_valid(pelvis):
		pelvis.position = pelvis.position.lerp(Vector3(0.0, pelvis_base_y + pelvis_dy, 0.0), blend)
		pelvis.rotation = pelvis.rotation.lerp(pelvis_rot, blend)
	if is_instance_valid(upper):
		upper.rotation = upper.rotation.lerp(upper_rot, blend)
	if is_instance_valid(head):
		head.rotation = head.rotation.lerp(head_target, blend)
	if is_instance_valid(r_arm):
		r_arm.rotation = r_arm.rotation.lerp(r_target, blend)
	if is_instance_valid(r_elbow):
		r_elbow.rotation = r_elbow.rotation.lerp(r_etarget, blend)
	if is_instance_valid(totsuka):
		totsuka.rotation = totsuka.rotation.lerp(totsuka_target, blend)
	if is_instance_valid(l_arm):
		l_arm.rotation = l_arm.rotation.lerp(l_target, blend)
	if is_instance_valid(l_elbow):
		l_elbow.rotation = l_elbow.rotation.lerp(l_etarget, blend)
	if is_instance_valid(yata):
		yata.rotation = yata.rotation.lerp(yata_target, blend)
	var yata_sigil: Node3D = anim_parts.get("yata_sigil") as Node3D
	if is_instance_valid(yata_sigil):
		yata_sigil.rotation.z = t * 0.45

	var legs: Array = anim_parts.get("legs", [])
	var knees: Array = anim_parts.get("knees", [])
	for i in mini(legs.size(), knees.size()):
		var ld: Dictionary = legs[i]
		var kd: Dictionary = knees[i]
		var l_node: Node3D = ld.get("node") as Node3D
		var k_node: Node3D = kd.get("node") as Node3D
		var side: float = float(ld.get("side", 1.0))
		var lbase: Vector3 = ld.get("base", Vector3.ZERO)
		var kbase: Vector3 = kd.get("base", Vector3.ZERO)
		var lt: Vector3 = lbase
		var kt: Vector3 = kbase
		lt.x = l_leg_x if side < 0.0 else r_leg_x
		lt.z = lbase.z + side * leg_splay_z
		kt.x = l_knee_x if side < 0.0 else r_knee_x
		if is_instance_valid(l_node):
			l_node.rotation = l_node.rotation.lerp(lt, blend)
		if is_instance_valid(k_node):
			k_node.rotation = k_node.rotation.lerp(kt, blend)

	var wings: Array = anim_parts.get("wings", [])
	for w_item in wings:
		var wd: Dictionary = w_item
		var w_node: Node3D = wd.get("node") as Node3D
		if is_instance_valid(w_node):
			var wbase: Vector3 = wd.get("base", Vector3.ZERO)
			var wside: float = float(wd.get("side", 1.0))
			var wt := Vector3(
				wbase.x + wing_sweep * 0.18 + wing_x_pitch,
				wbase.y + wside * (wing_sweep + wing_flare),
				wbase.z + wside * wing_lift
			)
			w_node.rotation = w_node.rotation.lerp(wt, blend)

	var pauldrons: Array = anim_parts.get("pauldrons", [])
	for p_item in pauldrons:
		var pd: Dictionary = p_item
		var p_node: Node3D = pd.get("node") as Node3D
		if is_instance_valid(p_node):
			var pbase: Vector3 = pd.get("base", Vector3.ZERO)
			var pside: float = float(pd.get("side", 1.0))
			p_node.rotation = p_node.rotation.lerp(Vector3(pbase.x, pbase.y, pbase.z + pside * sode_flare), blend)


# ==============================================================================
# CACHED PROCEDURAL 3D SCULPTING HELPERS (Verified CW Outward Winding)
# ==============================================================================

static func _add_quad_cw(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, uva: Vector2, uvb: Vector2, uvc: Vector2, uvd: Vector2) -> void:
	st.set_uv(uva); st.add_vertex(a)
	st.set_uv(uvb); st.add_vertex(b)
	st.set_uv(uvc); st.add_vertex(c)
	st.set_uv(uva); st.add_vertex(a)
	st.set_uv(uvc); st.add_vertex(c)
	st.set_uv(uvd); st.add_vertex(d)


# Ring loft with rings bottom->top and angle 0..TAU in (sin, cos) around +Y:
# Outward CW winding is bot-left -> top-left -> top-right -> bot-right.
static func _add_ring_loft(st: SurfaceTool, rings: Array, cap_bot: bool = true, cap_top: bool = true) -> void:
	var n_r: int = rings.size()
	if n_r < 2:
		return
	var segs: int = (rings[0] as PackedVector3Array).size() - 1
	for ir in n_r - 1:
		var v0: float = float(ir) / float(n_r - 1)
		var v1: float = float(ir + 1) / float(n_r - 1)
		var r0: PackedVector3Array = rings[ir]
		var r1: PackedVector3Array = rings[ir + 1]
		for iseg in segs:
			var u0: float = float(iseg) / float(segs)
			var u1: float = float(iseg + 1) / float(segs)
			_add_quad_cw(st, r0[iseg], r1[iseg], r1[iseg + 1], r0[iseg + 1], Vector2(u0, v0), Vector2(u0, v1), Vector2(u1, v1), Vector2(u1, v0))
	if cap_bot:
		var rb: PackedVector3Array = rings[0]
		var cb := Vector3.ZERO
		for iseg in segs:
			cb += rb[iseg]
		cb /= float(segs)
		for iseg in segs:
			st.set_uv(Vector2(0.5, 0.0)); st.add_vertex(cb)
			st.set_uv(Vector2(float(iseg) / float(segs), 0.0)); st.add_vertex(rb[iseg])
			st.set_uv(Vector2(float(iseg + 1) / float(segs), 0.0)); st.add_vertex(rb[iseg + 1])
	if cap_top:
		var rt: PackedVector3Array = rings[n_r - 1]
		var ct := Vector3.ZERO
		for iseg in segs:
			ct += rt[iseg]
		ct /= float(segs)
		for iseg in segs:
			st.set_uv(Vector2(0.5, 1.0)); st.add_vertex(ct)
			st.set_uv(Vector2(float(iseg + 1) / float(segs), 1.0)); st.add_vertex(rt[iseg + 1])
			st.set_uv(Vector2(float(iseg) / float(segs), 1.0)); st.add_vertex(rt[iseg])


static func _build_v_torso_mesh() -> ArrayMesh:
	var ckey := "vtorso_v2"
	if _susanoo_mesh_cache.has(ckey):
		return _susanoo_mesh_cache[ckey]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ys := [-0.04, 0.08, 0.22, 0.36, 0.48, 0.58, 0.65]
	var rxs := [0.165, 0.188, 0.248, 0.312, 0.336, 0.285, 0.125]
	var rzfs := [0.115, 0.126, 0.150, 0.176, 0.182, 0.145, 0.112]
	var rzbs := [0.115, 0.122, 0.138, 0.155, 0.160, 0.142, 0.112]
	var segs: int = 20
	var rings: Array = []
	for i in ys.size():
		var row := PackedVector3Array()
		var y: float = ys[i]
		var rx: float = rxs[i]
		var rzf: float = rzfs[i]
		var rzb: float = rzbs[i]
		for j in segs + 1:
			var a: float = (float(j) / float(segs)) * TAU
			var sa: float = sin(a)
			var ca: float = cos(a)
			var rz: float = rzf if ca >= 0.0 else rzb
			var pec: float = (1.0 + 0.10 * sin(absf(sa) * PI)) if (ca > 0.2 and i >= 3 and i <= 4) else 1.0
			row.append(Vector3(sa * rx, y, ca * rz * pec))
		rings.append(row)
	_add_ring_loft(st, rings, true, true)
	st.generate_normals()
	var res := st.commit()
	_susanoo_mesh_cache[ckey] = res
	return res


static func _build_chest_flank_armor(side: float) -> ArrayMesh:
	var ckey := "chest_flank_v2:%.0f" % side
	if _susanoo_mesh_cache.has(ckey):
		return _susanoo_mesh_cache[ckey]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Extends down to y=0.05 to connect cleanly with Hara-ate & Obi belt (zero gap!)
	var ys := [0.05, 0.16, 0.28, 0.40, 0.50, 0.56]
	var rxs := [0.185, 0.228, 0.278, 0.332, 0.348, 0.310]
	var rzs := [0.130, 0.152, 0.170, 0.190, 0.192, 0.160]
	var min_angs := [22.0, 28.0, 34.0, 34.0, 24.0, 14.0]
	var max_angs := [142.0, 148.0, 150.0, 148.0, 144.0, 136.0]
	var thick: float = 0.022
	var u_segs: int = 8
	var out_grid: Array = []
	var in_grid: Array = []
	for iv in ys.size():
		var o_row := PackedVector3Array()
		var i_row := PackedVector3Array()
		var y: float = ys[iv]
		var rx: float = rxs[iv]
		var rz: float = rzs[iv]
		var a0: float = deg_to_rad(min_angs[iv])
		var a1: float = deg_to_rad(max_angs[iv])
		for iu in u_segs + 1:
			var tu: float = float(iu) / float(u_segs)
			# Always order iu so increasing angle goes LEFT -> RIGHT when looking from outside (+X/+Z)!
			var ang: float = lerpf(a0, a1, tu) if side > 0.0 else lerpf(-a1, -a0, tu)
			var sx: float = sin(ang)
			var cz: float = cos(ang)
			o_row.append(Vector3(sx * (rx + thick), y, cz * (rz + thick)))
			i_row.append(Vector3(sx * rx, y, cz * rz))
		out_grid.append(o_row)
		in_grid.append(i_row)
	# Verified CW outward winding on outer surface: bot-left -> top-left -> top-right -> bot-right
	for iv in ys.size() - 1:
		var v0: float = float(iv) / float(ys.size() - 1)
		var v1: float = float(iv + 1) / float(ys.size() - 1)
		for iu in u_segs:
			var u0: float = float(iu) / float(u_segs)
			var u1: float = float(iu + 1) / float(u_segs)
			_add_quad_cw(st, out_grid[iv][iu], out_grid[iv + 1][iu], out_grid[iv + 1][iu + 1], out_grid[iv][iu + 1], Vector2(u0, v0), Vector2(u0, v1), Vector2(u1, v1), Vector2(u1, v0))
			_add_quad_cw(st, in_grid[iv][iu], in_grid[iv][iu + 1], in_grid[iv + 1][iu + 1], in_grid[iv + 1][iu], Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v1))
	for iv in ys.size() - 1:
		_add_quad_cw(st, out_grid[iv][0], in_grid[iv][0], in_grid[iv + 1][0], out_grid[iv + 1][0], Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN)
		_add_quad_cw(st, in_grid[iv][u_segs], out_grid[iv][u_segs], out_grid[iv + 1][u_segs], in_grid[iv + 1][u_segs], Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN)
	for iu in u_segs:
		_add_quad_cw(st, out_grid[ys.size() - 1][iu], in_grid[ys.size() - 1][iu], in_grid[ys.size() - 1][iu + 1], out_grid[ys.size() - 1][iu + 1], Vector2.ZERO, Vector2.DOWN, Vector2.ONE, Vector2.RIGHT)
		_add_quad_cw(st, in_grid[0][iu], out_grid[0][iu], out_grid[0][iu + 1], in_grid[0][iu + 1], Vector2.ZERO, Vector2.DOWN, Vector2.ONE, Vector2.RIGHT)
	st.generate_normals()
	var res := st.commit()
	_susanoo_mesh_cache[ckey] = res
	return res


static func _build_shoulder_yoke_collar() -> ArrayMesh:
	var ckey := "yoke_collar_v3"
	if _susanoo_mesh_cache.has(ckey):
		return _susanoo_mesh_cache[ckey]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs: int = 20
	var out_grid: Array = []
	var in_grid: Array = []
	var ts := [0.0, 0.48, 1.0]
	for iv in ts.size():
		var tv: float = ts[iv]
		var o_row := PackedVector3Array()
		var i_row := PackedVector3Array()
		for iu in segs + 1:
			var tu: float = float(iu) / float(segs)
			var ang: float = lerpf(deg_to_rad(30.0), deg_to_rad(330.0), tu)
			var sx: float = sin(ang)
			var cz: float = cos(ang)
			var r_x: float = lerpf(0.335, 0.136, pow(tv, 0.85))
			var r_z: float = lerpf(0.168, 0.126, pow(tv, 0.85))
			var back_lift: float = maxf(0.0, -cz) * 0.062 * tv
			var y: float = lerpf(0.510, 0.668, tv) + back_lift
			var thick: float = 0.020
			o_row.append(Vector3(sx * (r_x + thick), y, cz * (r_z + thick)))
			i_row.append(Vector3(sx * r_x, y - 0.008 * (1.0 - tv), cz * r_z))
		out_grid.append(o_row)
		in_grid.append(i_row)
	# Verified CW outward winding on outer surface
	for iv in ts.size() - 1:
		var v0: float = float(iv) / float(ts.size() - 1)
		var v1: float = float(iv + 1) / float(ts.size() - 1)
		for iu in segs:
			var u0: float = float(iu) / float(segs)
			var u1: float = float(iu + 1) / float(segs)
			_add_quad_cw(st, out_grid[iv][iu], out_grid[iv + 1][iu], out_grid[iv + 1][iu + 1], out_grid[iv][iu + 1], Vector2(u0, v0), Vector2(u0, v1), Vector2(u1, v1), Vector2(u1, v0))
			_add_quad_cw(st, in_grid[iv][iu], in_grid[iv][iu + 1], in_grid[iv + 1][iu + 1], in_grid[iv + 1][iu], Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v1))
	for iu in segs:
		_add_quad_cw(st, out_grid[2][iu], in_grid[2][iu], in_grid[2][iu + 1], out_grid[2][iu + 1], Vector2.ZERO, Vector2.DOWN, Vector2.ONE, Vector2.RIGHT)
		_add_quad_cw(st, in_grid[0][iu], out_grid[0][iu], out_grid[0][iu + 1], in_grid[0][iu + 1], Vector2.ZERO, Vector2.DOWN, Vector2.ONE, Vector2.RIGHT)
	for iv in ts.size() - 1:
		_add_quad_cw(st, out_grid[iv][0], in_grid[iv][0], in_grid[iv + 1][0], out_grid[iv + 1][0], Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN)
		_add_quad_cw(st, in_grid[iv][segs], out_grid[iv][segs], out_grid[iv + 1][segs], in_grid[iv + 1][segs], Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN)
	st.generate_normals()
	var res := st.commit()
	_susanoo_mesh_cache[ckey] = res
	return res


static func _build_dorsal_back_armor() -> ArrayMesh:
	var ckey := "dorsal_back_v2"
	if _susanoo_mesh_cache.has(ckey):
		return _susanoo_mesh_cache[ckey]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Extends seamlessly down to Obi belt (y=0.04) so back has zero waist gap!
	var ys := [0.04, 0.18, 0.34, 0.48, 0.56]
	var rxs := [0.175, 0.215, 0.265, 0.295, 0.265]
	var rzs := [0.132, 0.152, 0.172, 0.178, 0.165]
	var segs: int = 12
	var out_grid: Array = []
	var in_grid: Array = []
	for iv in ys.size():
		var o_row := PackedVector3Array()
		var i_row := PackedVector3Array()
		var y: float = ys[iv]
		var rx: float = rxs[iv]
		var rz: float = rzs[iv]
		for iu in segs + 1:
			var tu: float = float(iu) / float(segs)
			var ang: float = lerpf(deg_to_rad(132.0), deg_to_rad(228.0), tu)
			var sx: float = sin(ang)
			var cz: float = cos(ang)
			var ridge: float = 0.028 * exp(-pow((tu - 0.5) * 4.5, 2.0))
			o_row.append(Vector3(sx * (rx + 0.022), y, cz * (rz + 0.024 + ridge)))
			i_row.append(Vector3(sx * rx, y, cz * rz))
		out_grid.append(o_row)
		in_grid.append(i_row)
	# Verified CW outward winding on outer surface
	for iv in ys.size() - 1:
		var v0: float = float(iv) / float(ys.size() - 1)
		var v1: float = float(iv + 1) / float(ys.size() - 1)
		for iu in segs:
			var u0: float = float(iu) / float(segs)
			var u1: float = float(iu + 1) / float(segs)
			_add_quad_cw(st, out_grid[iv][iu], out_grid[iv + 1][iu], out_grid[iv + 1][iu + 1], out_grid[iv][iu + 1], Vector2(u0, v0), Vector2(u0, v1), Vector2(u1, v1), Vector2(u1, v0))
			_add_quad_cw(st, in_grid[iv][iu], in_grid[iv][iu + 1], in_grid[iv + 1][iu + 1], in_grid[iv + 1][iu], Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v1))
	for iu in segs:
		_add_quad_cw(st, out_grid[ys.size() - 1][iu], in_grid[ys.size() - 1][iu], in_grid[ys.size() - 1][iu + 1], out_grid[ys.size() - 1][iu + 1], Vector2.ZERO, Vector2.DOWN, Vector2.ONE, Vector2.RIGHT)
		_add_quad_cw(st, in_grid[0][iu], out_grid[0][iu], out_grid[0][iu + 1], in_grid[0][iu + 1], Vector2.ZERO, Vector2.DOWN, Vector2.ONE, Vector2.RIGHT)
	for iv in ys.size() - 1:
		_add_quad_cw(st, out_grid[iv][0], in_grid[iv][0], in_grid[iv + 1][0], out_grid[iv + 1][0], Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN)
		_add_quad_cw(st, in_grid[iv][segs], out_grid[iv][segs], out_grid[iv + 1][segs], in_grid[iv + 1][segs], Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN)
	st.generate_normals()
	var res := st.commit()
	_susanoo_mesh_cache[ckey] = res
	return res


static func _build_obi_belt(rx: float, rz: float, height: float, thick: float) -> ArrayMesh:
	var ckey := "obi:%.3f:%.3f:%.3f:%.3f" % [rx, rz, height, thick]
	if _susanoo_mesh_cache.has(ckey):
		return _susanoo_mesh_cache[ckey]
	return MB.build_band_ring(rx, rz, height, thick, 20)


static func _build_kusazuri_panel(w_top: float, w_bot: float, height: float, curve_r: float, thick: float) -> ArrayMesh:
	var ckey := "kus:%.3f:%.3f:%.3f:%.3f:%.3f" % [w_top, w_bot, height, curve_r, thick]
	if _susanoo_mesh_cache.has(ckey):
		return _susanoo_mesh_cache[ckey]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var u_segs: int = 6
	var v_segs: int = 4
	var out_grid: Array = []
	var in_grid: Array = []
	for iv in v_segs + 1:
		var tv: float = float(iv) / float(v_segs)
		var w: float = lerpf(w_top, w_bot, tv)
		var y: float = (0.5 - tv) * height
		var o_row := PackedVector3Array()
		var i_row := PackedVector3Array()
		for iu in u_segs + 1:
			var tu: float = float(iu) / float(u_segs)
			var sx: float = (tu - 0.5) * 2.0
			var x: float = sx * w * 0.5
			var z_arch: float = (1.0 - sx * sx) * curve_r
			var notch: float = -0.015 * (1.0 - absf(sx)) * tv
			o_row.append(Vector3(x, y + notch, z_arch + thick * 0.5))
			i_row.append(Vector3(x * 0.96, y + notch, z_arch - thick * 0.5))
		out_grid.append(o_row)
		in_grid.append(i_row)
	for iv in v_segs:
		var v0: float = float(iv) / float(v_segs)
		var v1: float = float(iv + 1) / float(v_segs)
		for iu in u_segs:
			var u0: float = float(iu) / float(u_segs)
			var u1: float = float(iu + 1) / float(u_segs)
			_add_quad_cw(st, out_grid[iv][iu], out_grid[iv][iu + 1], out_grid[iv + 1][iu + 1], out_grid[iv + 1][iu], Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v1))
			_add_quad_cw(st, in_grid[iv][iu], in_grid[iv + 1][iu], in_grid[iv + 1][iu + 1], in_grid[iv][iu + 1], Vector2(u0, v0), Vector2(u0, v1), Vector2(u1, v1), Vector2(u1, v0))
	for iv in v_segs:
		_add_quad_cw(st, in_grid[iv][0], out_grid[iv][0], out_grid[iv + 1][0], in_grid[iv + 1][0], Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN)
		_add_quad_cw(st, out_grid[iv][u_segs], in_grid[iv][u_segs], in_grid[iv + 1][u_segs], out_grid[iv + 1][u_segs], Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN)
	for iu in u_segs:
		_add_quad_cw(st, in_grid[0][iu], in_grid[0][iu + 1], out_grid[0][iu + 1], out_grid[0][iu], Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN)
		_add_quad_cw(st, out_grid[v_segs][iu], out_grid[v_segs][iu + 1], in_grid[v_segs][iu + 1], in_grid[v_segs][iu], Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN)
	st.generate_normals()
	var res := st.commit()
	_susanoo_mesh_cache[ckey] = res
	return res


static func _build_shin_greave() -> ArrayMesh:
	var ckey := "shin_greave_v2"
	if _susanoo_mesh_cache.has(ckey):
		return _susanoo_mesh_cache[ckey]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ys := [-0.415, -0.33, -0.18, -0.04, 0.045]
	var rxs := [0.068, 0.084, 0.106, 0.100, 0.086]
	var rzs := [0.074, 0.090, 0.114, 0.106, 0.090]
	var segs: int = 12
	var rings: Array = []
	for i in ys.size():
		var row := PackedVector3Array()
		var y: float = ys[i]
		var rx: float = rxs[i]
		var rz: float = rzs[i]
		for j in segs + 1:
			var a: float = (float(j) / float(segs)) * TAU
			var sa: float = sin(a)
			var ca: float = cos(a)
			var keel: float = 0.028 * maxf(0.0, ca) * maxf(0.0, 1.0 - absf(sa) * 2.5)
			var calf_bulge: float = 0.022 * maxf(0.0, -ca) if (i == 2) else 0.0
			row.append(Vector3(sa * rx, y, ca * rz + keel - calf_bulge))
		rings.append(row)
	_add_ring_loft(st, rings, true, true)
	st.generate_normals()
	var res := st.commit()
	_susanoo_mesh_cache[ckey] = res
	return res


static func _build_knee_guard() -> ArrayMesh:
	var ckey := "knee_guard_v1"
	if _susanoo_mesh_cache.has(ckey):
		return _susanoo_mesh_cache[ckey]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := PackedVector3Array([
		Vector3(0.0, -0.075, 0.015),
		Vector3(0.078, -0.02, -0.025),
		Vector3(0.085, 0.035, -0.025),
		Vector3(0.0, 0.088, 0.012),
		Vector3(-0.085, 0.035, -0.025),
		Vector3(-0.078, -0.02, -0.025),
	])
	var front := Vector3(0.0, 0.012, 0.048)
	var back := Vector3(0.0, 0.010, -0.042)
	for i in 6:
		var ni := (i + 1) % 6
		st.set_uv(Vector2(0.5, 0.5)); st.add_vertex(front)
		st.set_uv(Vector2(1.0, 0.5)); st.add_vertex(pts[ni])
		st.set_uv(Vector2(0.0, 0.5)); st.add_vertex(pts[i])
		st.set_uv(Vector2(0.5, 0.5)); st.add_vertex(back)
		st.set_uv(Vector2(0.0, 0.5)); st.add_vertex(pts[i])
		st.set_uv(Vector2(1.0, 0.5)); st.add_vertex(pts[ni])
	st.generate_normals()
	var res := st.commit()
	_susanoo_mesh_cache[ckey] = res
	return res


static func _build_war_boot(side: float) -> ArrayMesh:
	var ckey := "war_boot_v2:%.0f" % side
	if _susanoo_mesh_cache.has(ckey):
		return _susanoo_mesh_cache[ckey]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var z_sts := [-0.075, 0.01, 0.10, 0.17, 0.215]
	var ws := [0.076, 0.088, 0.088, 0.068, 0.028]
	var hs := [0.095, 0.098, 0.066, 0.044, 0.024]
	var segs: int = 10
	var rings: Array = []
	for i in z_sts.size():
		var row := PackedVector3Array()
		var z: float = z_sts[i]
		var w: float = ws[i]
		var h: float = hs[i]
		var toe_lift: float = 0.012 if i == 4 else 0.0
		for j in segs + 1:
			var a: float = (float(j) / float(segs)) * TAU
			var sx: float = cos(a)
			var sy: float = sin(a)
			var y: float = maxf(0.0, (sy + 0.55) * 0.55 * h) + toe_lift
			row.append(Vector3(sx * w, y, z))
		rings.append(row)
	for ir in z_sts.size() - 1:
		var r0: PackedVector3Array = rings[ir]
		var r1: PackedVector3Array = rings[ir + 1]
		for iseg in segs:
			_add_quad_cw(st, r0[iseg], r1[iseg], r1[iseg + 1], r0[iseg + 1], Vector2.ZERO, Vector2.DOWN, Vector2.ONE, Vector2.RIGHT)
	var f_c := Vector3(0.0, 0.022, 0.220)
	var b_c := Vector3(0.0, 0.042, -0.078)
	for iseg in segs:
		st.set_uv(Vector2.ZERO); st.add_vertex(f_c)
		st.set_uv(Vector2.RIGHT); st.add_vertex(rings[4][iseg + 1])
		st.set_uv(Vector2.ONE); st.add_vertex(rings[4][iseg])
		st.set_uv(Vector2.ZERO); st.add_vertex(b_c)
		st.set_uv(Vector2.RIGHT); st.add_vertex(rings[0][iseg])
		st.set_uv(Vector2.ONE); st.add_vertex(rings[0][iseg + 1])
	st.generate_normals()
	var res := st.commit()
	_susanoo_mesh_cache[ckey] = res
	return res


static func _build_tengu_face_mask() -> ArrayMesh:
	var ckey := "tengu_face_v3"
	if _susanoo_mesh_cache.has(ckey):
		return _susanoo_mesh_cache[ckey]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ys := [0.11, 0.155, 0.195, 0.232, 0.270]
	var rxs := [0.095, 0.116, 0.128, 0.134, 0.118]
	var rzs := [0.095, 0.116, 0.128, 0.136, 0.118]
	var segs: int = 16
	var rings: Array = []
	for i in ys.size():
		var row := PackedVector3Array()
		var y: float = ys[i]
		var rx: float = rxs[i]
		var rz: float = rzs[i]
		for j in segs + 1:
			var a: float = (float(j) / float(segs)) * TAU
			var sa: float = sin(a)
			var ca: float = cos(a)
			var brow_push: float = 0.032 * maxf(0.0, ca) if i == 3 else 0.0
			var eye_indent: float = -0.020 * maxf(0.0, ca) * (1.0 - absf(absf(sa) - 0.52) * 2.2) if (i == 2 and absf(sa) > 0.22 and absf(sa) < 0.85) else 0.0
			var cheek_push: float = 0.022 * maxf(0.0, ca) * sin(absf(sa) * PI) if i == 1 else 0.0
			row.append(Vector3(sa * rx, y, ca * rz + brow_push + eye_indent + cheek_push))
		rings.append(row)
	_add_ring_loft(st, rings, true, true)
	st.generate_normals()
	var res := st.commit()
	_susanoo_mesh_cache[ckey] = res
	return res


static func _build_tengu_eye_cavities() -> ArrayMesh:
	var ckey := "tengu_eye_cav_v2"
	if _susanoo_mesh_cache.has(ckey):
		return _susanoo_mesh_cache[ckey]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side_val in [-1.0, 1.0]:
		var s: float = float(side_val)
		var p_in := Vector3(s * 0.028, 0.184, 0.132)
		var p_top := Vector3(s * 0.072, 0.208, 0.132)
		var p_out := Vector3(s * 0.114, 0.214, 0.098)
		var p_bot := Vector3(s * 0.070, 0.178, 0.126)
		if s > 0.0:
			st.add_vertex(p_in); st.add_vertex(p_top); st.add_vertex(p_bot)
			st.add_vertex(p_top); st.add_vertex(p_out); st.add_vertex(p_bot)
		else:
			st.add_vertex(p_in); st.add_vertex(p_bot); st.add_vertex(p_top)
			st.add_vertex(p_top); st.add_vertex(p_bot); st.add_vertex(p_out)
	st.generate_normals()
	var res := st.commit()
	_susanoo_mesh_cache[ckey] = res
	return res


static func _build_tengu_eyes_mesh() -> ArrayMesh:
	var ckey := "tengu_eyes_v2"
	if _susanoo_mesh_cache.has(ckey):
		return _susanoo_mesh_cache[ckey]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Sleek, fierce narrow golden-amber Tengu eye slits tucked tightly beneath brow
	for side_val in [-1.0, 1.0]:
		var s: float = float(side_val)
		var p_in := Vector3(s * 0.032, 0.186, 0.136)
		var p_top := Vector3(s * 0.072, 0.202, 0.136)
		var p_out := Vector3(s * 0.108, 0.210, 0.104)
		var p_bot := Vector3(s * 0.070, 0.184, 0.131)
		if s > 0.0:
			st.add_vertex(p_in); st.add_vertex(p_top); st.add_vertex(p_bot)
			st.add_vertex(p_top); st.add_vertex(p_out); st.add_vertex(p_bot)
		else:
			st.add_vertex(p_in); st.add_vertex(p_bot); st.add_vertex(p_top)
			st.add_vertex(p_top); st.add_vertex(p_bot); st.add_vertex(p_out)
	st.generate_normals()
	var res := st.commit()
	_susanoo_mesh_cache[ckey] = res
	return res


static func _build_tengu_nose() -> ArrayMesh:
	var ckey := "tengu_nose_v2"
	if _susanoo_mesh_cache.has(ckey):
		return _susanoo_mesh_cache[ckey]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# High-bridged sharp hawk-beak Tengu nose seated cleanly above upper teeth
	var pts := PackedVector3Array([
		Vector3(0.0, 0.222, 0.118),
		Vector3(0.0, 0.212, 0.205),
		Vector3(0.0, 0.194, 0.278),
		Vector3(0.0, 0.165, 0.308),
	])
	var ws := [0.025, 0.019, 0.012, 0.004]
	var hs := [0.028, 0.021, 0.014, 0.004]
	var rings: Array = []
	for i in pts.size():
		var c: Vector3 = pts[i]
		var w: float = ws[i]
		var h: float = hs[i]
		rings.append(PackedVector3Array([
			c + Vector3(0.0, h, 0.0),
			c + Vector3(w, 0.0, -0.006),
			c + Vector3(0.0, -h, 0.0),
			c + Vector3(-w, 0.0, -0.006),
		]))
	for i in pts.size() - 1:
		var r0: PackedVector3Array = rings[i]
		var r1: PackedVector3Array = rings[i + 1]
		for s in 4:
			var sn := (s + 1) % 4
			_add_quad_cw(st, r0[s], r0[sn], r1[sn], r1[s], Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN)
	var tip := Vector3(0.0, 0.158, 0.315)
	for s in 4:
		var sn := (s + 1) % 4
		st.add_vertex(rings[3][s]); st.add_vertex(rings[3][sn]); st.add_vertex(tip)
	st.generate_normals()
	var res := st.commit()
	_susanoo_mesh_cache[ckey] = res
	return res


static func _build_tengu_jaw_menpo() -> ArrayMesh:
	var ckey := "tengu_jaw_v2"
	if _susanoo_mesh_cache.has(ckey):
		return _susanoo_mesh_cache[ckey]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ys := [0.035, 0.068, 0.105, 0.135]
	var rxs := [0.072, 0.095, 0.104, 0.098]
	var rzs := [0.088, 0.118, 0.112, 0.102]
	var segs: int = 12
	var rings: Array = []
	for i in ys.size():
		var row := PackedVector3Array()
		var y: float = ys[i]
		var rx: float = rxs[i]
		var rz: float = rzs[i]
		for j in segs + 1:
			var a: float = (float(j) / float(segs)) * TAU
			var sa: float = sin(a)
			var ca: float = cos(a)
			var chin_keel: float = 0.024 * maxf(0.0, ca) * (1.0 - absf(sa) * 1.8) if i == 1 else 0.0
			var mouth_recess: float = -0.025 * maxf(0.0, ca) if (i == 2 and absf(sa) < 0.55) else 0.0
			row.append(Vector3(sa * rx, y, ca * rz + chin_keel + mouth_recess))
		rings.append(row)
	_add_ring_loft(st, rings, true, true)
	st.generate_normals()
	var res := st.commit()
	_susanoo_mesh_cache[ckey] = res
	return res


static func _build_tengu_fangs() -> ArrayMesh:
	var ckey := "tengu_fangs_v2"
	if _susanoo_mesh_cache.has(ckey):
		return _susanoo_mesh_cache[ckey]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# 4 bold curved demon-samurai canines (2 prominent lower tusks + 2 upper fangs)
	var fang_specs := [
		{"pos": Vector3(-0.040, 0.086, 0.120), "tip": Vector3(-0.042, 0.130, 0.128), "r": 0.012},
		{"pos": Vector3(0.040, 0.086, 0.120), "tip": Vector3(0.042, 0.130, 0.128), "r": 0.012},
		{"pos": Vector3(-0.024, 0.124, 0.118), "tip": Vector3(-0.022, 0.095, 0.124), "r": 0.0085},
		{"pos": Vector3(0.024, 0.124, 0.118), "tip": Vector3(0.022, 0.095, 0.124), "r": 0.0085},
	]
	for fs in fang_specs:
		var bp: Vector3 = fs["pos"]
		var tp: Vector3 = fs["tip"]
		var r: float = float(fs["r"])
		var b0 := bp + Vector3(-r, 0.0, 0.0)
		var b1 := bp + Vector3(0.0, 0.0, r)
		var b2 := bp + Vector3(r, 0.0, 0.0)
		var b3 := bp + Vector3(0.0, 0.0, -r)
		var base_pts := [b0, b1, b2, b3]
		var is_up: bool = tp.y > bp.y
		for k in 4:
			var kn := (k + 1) % 4
			if is_up:
				st.add_vertex(base_pts[k]); st.add_vertex(tp); st.add_vertex(base_pts[kn])
			else:
				st.add_vertex(base_pts[k]); st.add_vertex(base_pts[kn]); st.add_vertex(tp)
	st.generate_normals()
	var res := st.commit()
	_susanoo_mesh_cache[ckey] = res
	return res


static func _build_kabuto_helmet() -> ArrayMesh:
	var ckey := "kabuto_full_v1"
	if _susanoo_mesh_cache.has(ckey):
		return _susanoo_mesh_cache[ckey]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs: int = 18
	var rings_n: int = 7
	var grid: Array = []
	for ir in rings_n + 1:
		var t: float = float(ir) / float(rings_n)
		var phi: float = t * PI * 0.54
		var r: float = 0.165 * cos(phi)
		var y: float = 0.238 + 0.175 * sin(phi)
		var row := PackedVector3Array()
		for iseg in segs + 1:
			var a: float = (float(iseg) / float(segs)) * TAU
			var sa: float = sin(a)
			var ca: float = cos(a)
			var suji_rib: float = 1.0 + 0.045 * cos(a * 10.0) * (1.0 - t * 0.6)
			var visor: float = 0.0
			if ir == 0:
				if ca > 0.35:
					visor = 0.042 * (ca - 0.35)
				elif ca < -0.2:
					visor = 0.032 * (-ca - 0.2)
			row.append(Vector3(sa * (r * suji_rib + visor * 0.35), y - visor * 0.45, ca * (r * suji_rib * 1.06 + visor) - 0.008))
		grid.append(row)
	_add_ring_loft(st, grid, false, false)
	st.generate_normals()
	var res := st.commit()
	_susanoo_mesh_cache[ckey] = res
	return res


static func _build_kuwagata_horn(side: float) -> ArrayMesh:
	var ckey := "kuwagata_v2:%.0f" % side
	if _susanoo_mesh_cache.has(ckey):
		return _susanoo_mesh_cache[ckey]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Always build base geometry along +X, then mirror X & reverse winding if side < 0 (100% outward normals!)
	var pts := PackedVector3Array([
		Vector3(0.042, 0.285, 0.145),
		Vector3(0.155, 0.345, 0.132),
		Vector3(0.265, 0.455, 0.098),
		Vector3(0.295, 0.565, 0.068),
		Vector3(0.215, 0.665, 0.042),
	])
	var ws := [0.026, 0.046, 0.042, 0.028, 0.006]
	var ths := [0.016, 0.020, 0.016, 0.010, 0.003]
	var rings: Array = []
	for i in pts.size():
		var c: Vector3 = pts[i]
		var tang: Vector3
		if i == 0:
			tang = (pts[1] - pts[0]).normalized()
		elif i == pts.size() - 1:
			tang = (pts[i] - pts[i - 1]).normalized()
		else:
			tang = (pts[i + 1] - pts[i - 1]).normalized()
		var fwd := Vector3(0.0, 0.0, 1.0)
		var out_blade: Vector3 = tang.cross(fwd).normalized()
		var thick_dir: Vector3 = out_blade.cross(tang).normalized()
		var hw: float = ws[i]
		var ht: float = ths[i]
		rings.append(PackedVector3Array([
			c + out_blade * hw,
			c + thick_dir * ht,
			c - out_blade * hw,
			c - thick_dir * ht,
		]))
	var sx: float = 1.0 if side > 0.0 else -1.0
	for i in pts.size() - 1:
		var r0: PackedVector3Array = rings[i]
		var r1: PackedVector3Array = rings[i + 1]
		for s in 4:
			var sn := (s + 1) % 4
			var a := Vector3(r0[s].x * sx, r0[s].y, r0[s].z)
			var b := Vector3(r0[sn].x * sx, r0[sn].y, r0[sn].z)
			var c := Vector3(r1[sn].x * sx, r1[sn].y, r1[sn].z)
			var d := Vector3(r1[s].x * sx, r1[s].y, r1[s].z)
			if side > 0.0:
				_add_quad_cw(st, a, d, c, b, Vector2.ZERO, Vector2.DOWN, Vector2.ONE, Vector2.RIGHT)
			else:
				_add_quad_cw(st, a, b, c, d, Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN)
	var tip := Vector3((pts[4].x - 0.02) * sx, pts[4].y + 0.03, pts[4].z - 0.006)
	for s in 4:
		var sn := (s + 1) % 4
		var a := Vector3(rings[4][s].x * sx, rings[4][s].y, rings[4][s].z)
		var b := Vector3(rings[4][sn].x * sx, rings[4][sn].y, rings[4][sn].z)
		if side > 0.0:
			st.add_vertex(a); st.add_vertex(tip); st.add_vertex(b)
		else:
			st.add_vertex(a); st.add_vertex(b); st.add_vertex(tip)
	st.generate_normals()
	var res := st.commit()
	_susanoo_mesh_cache[ckey] = res
	return res


static func _build_center_crest_spire() -> ArrayMesh:
	var ckey := "center_spire_v1"
	if _susanoo_mesh_cache.has(ckey):
		return _susanoo_mesh_cache[ckey]
	return MB.build_faceted_shard(0.28, 0.034, 4, 0.25)


static func _build_gauntlet_hand(side: float) -> ArrayMesh:
	var ckey := "gauntlet_hand:%.0f" % side
	if _susanoo_mesh_cache.has(ckey):
		return _susanoo_mesh_cache[ckey]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var palm_pts := PackedVector3Array([
		Vector3(0.0, 0.0, -0.02),
		Vector3(0.0, 0.005, 0.045),
		Vector3(0.0, -0.008, 0.105),
	])
	var palm_ws := [0.068, 0.074, 0.062]
	var palm_hs := [0.052, 0.054, 0.036]
	var p_rings: Array = []
	for i in palm_pts.size():
		var row := PackedVector3Array()
		for j in 9:
			var a: float = (float(j) / 8.0) * TAU
			row.append(palm_pts[i] + Vector3(cos(a) * palm_ws[i], sin(a) * palm_hs[i], 0.0))
		p_rings.append(row)
	for i in palm_pts.size() - 1:
		for j in 8:
			_add_quad_cw(st, p_rings[i][j], p_rings[i + 1][j], p_rings[i + 1][j + 1], p_rings[i][j + 1], Vector2.ZERO, Vector2.DOWN, Vector2.ONE, Vector2.RIGHT)
	for fi in 4:
		var fx: float = (float(fi) - 1.5) * 0.030
		var f_pts := PackedVector3Array([
			Vector3(fx, 0.0, 0.095),
			Vector3(fx, -0.032, 0.135),
			Vector3(fx, -0.068, 0.105),
			Vector3(fx, -0.062, 0.058),
		])
		var frs := [0.015, 0.014, 0.012, 0.008]
		var f_rings: Array = []
		for k in f_pts.size():
			var row := PackedVector3Array()
			for j in 7:
				var a: float = (float(j) / 6.0) * TAU
				row.append(f_pts[k] + Vector3(cos(a) * frs[k], sin(a) * frs[k], 0.0))
			f_rings.append(row)
		for k in f_pts.size() - 1:
			for j in 6:
				_add_quad_cw(st, f_rings[k][j], f_rings[k + 1][j], f_rings[k + 1][j + 1], f_rings[k][j + 1], Vector2.ZERO, Vector2.DOWN, Vector2.ONE, Vector2.RIGHT)
	var th_pts := PackedVector3Array([
		Vector3(-side * 0.055, 0.015, 0.035),
		Vector3(-side * 0.078, -0.008, 0.088),
		Vector3(-side * 0.052, -0.034, 0.115),
	])
	var th_rs := [0.018, 0.015, 0.010]
	var th_rings: Array = []
	for k in th_pts.size():
		var row := PackedVector3Array()
		for j in 7:
			var a: float = (float(j) / 6.0) * TAU
			row.append(th_pts[k] + Vector3(cos(a) * th_rs[k], sin(a) * th_rs[k], 0.0))
		th_rings.append(row)
	for k in th_pts.size() - 1:
		for j in 6:
			_add_quad_cw(st, th_rings[k][j], th_rings[k + 1][j], th_rings[k + 1][j + 1], th_rings[k][j + 1], Vector2.ZERO, Vector2.DOWN, Vector2.ONE, Vector2.RIGHT)
	st.generate_normals()
	var res := st.commit()
	_susanoo_mesh_cache[ckey] = res
	return res


static func _build_yata_mirror_frame(radius: float = 0.43, _depth: float = 0.22) -> ArrayMesh:
	var ckey := "yata_frame_v2:%.3f" % radius
	if _susanoo_mesh_cache.has(ckey):
		return _susanoo_mesh_cache[ckey]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Verified CW outward winding on all 4 bezel surfaces (front, outer, back, inner)
	var segs: int = 8
	var r_in: float = radius * 0.90
	var r_out: float = radius * 1.07
	var z_front: float = 0.045
	var z_back: float = -0.035
	var rim_f_in := PackedVector3Array()
	var rim_f_out := PackedVector3Array()
	var rim_b_out := PackedVector3Array()
	var rim_b_in := PackedVector3Array()
	for i in segs + 1:
		var a: float = (float(i) / float(segs)) * TAU + PI / 8.0
		var ca: float = cos(a)
		var sa: float = sin(a)
		rim_f_in.append(Vector3(ca * r_in, sa * r_in, z_front * 0.65))
		rim_f_out.append(Vector3(ca * r_out, sa * r_out, z_front * 0.35))
		rim_b_out.append(Vector3(ca * r_out, sa * r_out, z_back))
		rim_b_in.append(Vector3(ca * r_in, sa * r_in, z_back))
	for i in segs:
		# Front face (+Z normal -> CW: in[i] -> in[i+1] -> out[i+1] -> out[i])
		_add_quad_cw(st, rim_f_in[i], rim_f_in[i + 1], rim_f_out[i + 1], rim_f_out[i], Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN)
		# Outer rim (+radial normal -> CW: f_out[i] -> f_out[i+1] -> b_out[i+1] -> b_out[i])
		_add_quad_cw(st, rim_f_out[i], rim_f_out[i + 1], rim_b_out[i + 1], rim_b_out[i], Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN)
		# Back face (-Z normal -> CW: b_out[i] -> b_out[i+1] -> b_in[i+1] -> b_in[i])
		_add_quad_cw(st, rim_b_out[i], rim_b_out[i + 1], rim_b_in[i + 1], rim_b_in[i], Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN)
		# Inner rim (-radial normal -> CW: b_in[i] -> b_in[i+1] -> f_in[i+1] -> f_in[i])
		_add_quad_cw(st, rim_b_in[i], rim_b_in[i + 1], rim_f_in[i + 1], rim_f_in[i], Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN)
	# 8 compact radial flame-finial teeth integrated into bezel corners (verified CW outward)
	for i in segs:
		var a: float = (float(i) / float(segs)) * TAU + PI / 8.0
		var dir := Vector3(cos(a), sin(a), 0.0)
		var tang := Vector3(-sin(a), cos(a), 0.0)
		var b_l := dir * (r_out * 0.96) - tang * 0.036 + Vector3(0.0, 0.0, 0.01)
		var b_r := dir * (r_out * 0.96) + tang * 0.036 + Vector3(0.0, 0.0, 0.01)
		var b_b := dir * (r_out * 0.96) + Vector3(0.0, 0.0, -0.025)
		var tip := dir * (r_out * 1.16) + tang * 0.016 + Vector3(0.0, 0.0, -0.012)
		st.add_vertex(b_l); st.add_vertex(b_r); st.add_vertex(tip)
		st.add_vertex(b_r); st.add_vertex(b_b); st.add_vertex(tip)
		st.add_vertex(b_b); st.add_vertex(b_l); st.add_vertex(tip)
	st.generate_normals()
	var res := st.commit()
	_susanoo_mesh_cache[ckey] = res
	return res


static func _build_curved_sigil_ring(
	r_in: float,
	r_out: float,
	dome_rad: float,
	dome_depth: float,
	segs: int
) -> ArrayMesh:
	var ckey := "csigil_v2:%.3f:%.3f:%.3f:%.3f:%d" % [r_in, r_out, dome_rad, dome_depth, segs]
	if _susanoo_mesh_cache.has(ckey):
		return _susanoo_mesh_cache[ckey]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var z_in: float = sqrt(maxf(0.05, 1.0 - pow(r_in / dome_rad, 2.0))) * dome_depth * 0.86
	var z_out: float = sqrt(maxf(0.05, 1.0 - pow(r_out / dome_rad, 2.0))) * dome_depth * 0.86
	var p_in_f := PackedVector3Array()
	var p_out_f := PackedVector3Array()
	var p_in_b := PackedVector3Array()
	var p_out_b := PackedVector3Array()
	for i in segs + 1:
		var a: float = (float(i) / float(segs)) * TAU
		var ca: float = cos(a)
		var sa: float = sin(a)
		p_in_f.append(Vector3(ca * r_in, sa * r_in, z_in + 0.008))
		p_out_f.append(Vector3(ca * r_out, sa * r_out, z_out + 0.008))
		p_in_b.append(Vector3(ca * r_in, sa * r_in, z_in - 0.008))
		p_out_b.append(Vector3(ca * r_out, sa * r_out, z_out - 0.008))
	for i in segs:
		_add_quad_cw(st, p_in_f[i], p_in_f[i + 1], p_out_f[i + 1], p_out_f[i], Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN)
		_add_quad_cw(st, p_out_b[i], p_out_b[i + 1], p_in_b[i + 1], p_in_b[i], Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN)
	st.generate_normals()
	var res := st.commit()
	_susanoo_mesh_cache[ckey] = res
	return res


static func _build_helical_ribbon(
	length: float = 1.48,
	radius: float = 0.125,
	half_w: float = 0.030,
	turns: float = 2.2,
	phase_offset: float = 0.0
) -> ArrayMesh:
	var ckey := "hr:%.3f:%.3f:%.3f:%.2f:%.2f" % [length, radius, half_w, turns, phase_offset]
	if _susanoo_mesh_cache.has(ckey):
		return _susanoo_mesh_cache[ckey]
	var pts := PackedVector3Array()
	var wids := PackedFloat32Array()
	var steps: int = 20
	for i in steps + 1:
		var u: float = float(i) / float(steps)
		var ang: float = u * TAU * turns + phase_offset
		var r: float = radius * (1.0 - 0.52 * u)
		pts.append(Vector3(cos(ang) * r, sin(ang) * r, u * length))
		wids.append(half_w * 2.0 * (0.45 + 0.55 * sin(u * PI)))
	var mesh: ArrayMesh = MB.build_ribbon_strip(pts, wids, false, false)
	_susanoo_mesh_cache[ckey] = mesh
	return mesh
