extends RefCounted

# Itachi Mangekyo Awakening: True Translucent Spiritual Chakra Perfect Susanoo
# Faithful to ref_susanoo.png & 02_naruto_bible.md:
# - 8.5-head towering Tengu War-God (rig_scale = 2.45, hide_human_body = true)
# - WebGL2 (gl_compatibility) 100% compatible translucent spirit shader (alpha 0.38..0.68, depth_draw_never)
# - Visible glowing internal chakra skeleton (spine + 5 pairs curved ribs + sternum + core aura)
# - Forehead diamond sanctum cradling floating Itachi Uchiha silhouette
# - Sharp long-nosed Tengu demon mask + crescent Kabuto horns
# - Sweeping translucent layered chakra wings curving naturally around torso
# - Right hand: pinched double-bulb Sake Gourd + wavy translucent Totsuka flame blade (crossed 3D ribbons)
# - Left hand: smooth curved hemispherical Yata Mirror spiritual aura dome shield (no hexagon)

const MB := preload("res://scripts/rig/rig_mesh_builder.gd")
const SPIRIT_SHADER := preload("res://shaders/emped_susanoo_spirit.gdshader")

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
static var _kabuto_dome_cache: Dictionary = {}
static var _helical_ribbon_cache: Dictionary = {}

static func _make_spirit_mat(
	core_col: Color,
	mid_col: Color,
	rim_col: Color,
	priority: int = 2,
	rim_pow: float = 2.2,
	boost: float = 1.56,
	smoke: float = 0.34,
	armor_mix: float = 0.55,
	plate_bands: float = 0.0,
	wave_amp: float = 0.0,
	scroll: Vector2 = Vector2(0.05, -0.78)
) -> ShaderMaterial:
	var key := "sp:%s:%s:%s:%d:%.2f:%.2f:%.2f:%.2f:%.2f:%.3f:%.2f,%.2f" % [core_col.to_html(), mid_col.to_html(), rim_col.to_html(), priority, rim_pow, boost, smoke, armor_mix, plate_bands, wave_amp, scroll.x, scroll.y]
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


static func build(
	root: Node3D,
	_rig: Node,
	_form_id: String,
	accent_col: Color,
	_accessory_id: int
) -> Dictionary:
	var orbiters: Array = []
	var anim_parts: Dictionary = {"form": "susanoo"}

	# --- Reference Chakra War-God Palette ---
	var col_core := Color.html("#420C03")
	var col_shadow := Color.html("#A12407")
	var col_main := Color.html("#E64F10").lerp(accent_col, 0.10)
	var col_tang := Color.html("#FF9428")
	var col_rim := Color.html("#FFE07A")
	var col_pilot := Color.html("#120302")

	# Layer 0 (soft glowing internal spine & ribcage core seen subtly inside chest Yoroi!)
	var skeleton_core_mat: ShaderMaterial = MB.make_chakra_mat(
		Color(col_main.r, col_main.g, col_main.b, 0.82),
		Color(col_tang.r, col_tang.g, col_tang.b, 0.90),
		Color(col_rim.r, col_rim.g, col_rim.b, 0.96),
		2.0,
		1.48,
		0.18,
		0.72,
		0.0,
		0.0,
		Vector2(0.03, -0.45)
	)
	skeleton_core_mat.render_priority = 0
	var flame_noise_tex: Texture2D = MB.load_cached_texture(MB.FLAME_WISPS_NOISE_PATH)
	if flame_noise_tex != null:
		skeleton_core_mat.set_shader_parameter("noise_tex", flame_noise_tex)
		skeleton_core_mat.set_shader_parameter("use_noise_tex", 1.0)
	skeleton_core_mat.set_shader_parameter("pulse_speed", 3.5)

	var heart_core_mat := StandardMaterial3D.new()
	heart_core_mat.albedo_color = Color(1.0, 0.64, 0.18, 0.56)
	heart_core_mat.emission_enabled = true
	heart_core_mat.emission = Color(1.0, 0.52, 0.12)
	heart_core_mat.emission_energy_multiplier = 1.45
	heart_core_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	heart_core_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	heart_core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	heart_core_mat.render_priority = 1

	# Layer 2 (alpha 0.38..0.60): Smoky vermilion-crimson translucent chakra body & limbs
	var body_spirit_mat := _make_spirit_mat(
		Color(col_core.r, col_core.g, col_core.b, 0.42),
		Color(col_shadow.r, col_shadow.g, col_shadow.b, 0.52),
		Color(col_tang.r, col_tang.g, col_tang.b, 0.64),
		2, 2.5, 1.38, 0.48, 0.34, 0.0, 0.0, Vector2(0.06, -0.82)
	)

	# Layer 3 (alpha 0.46..0.68): Translucent Layered Yoroi Plates (ribs gleam subtly behind chest!)
	var armor_lame_mat := _make_spirit_mat(
		Color(col_shadow.r * 0.82, col_shadow.g * 0.82, col_shadow.b * 0.82, 0.46),
		Color(col_main.r, col_main.g, col_main.b, 0.58),
		Color(col_rim.r, col_rim.g, col_rim.b, 0.68),
		3, 2.6, 1.44, 0.24, 0.76, 6.0, 0.0, Vector2(0.04, -0.52)
	)

	# Layer 3 (alpha 0.48..0.68): Sculpted Translucent Armor (Kabuto, Horns, Tengu Mask, Greaves, Gourd)
	var armor_plate_mat := _make_spirit_mat(
		Color(col_shadow.r * 0.88, col_shadow.g * 0.88, col_shadow.b * 0.88, 0.48),
		Color(col_main.r, col_main.g, col_main.b, 0.60),
		Color(col_rim.r, col_rim.g, col_rim.b, 0.68),
		3, 2.5, 1.46, 0.22, 0.80, 0.0, 0.0, Vector2(0.04, -0.45)
	)

	# Layer 3 (alpha 0.46..0.66): Deep Vermilion Spiritual Accents (Menpo, Obi, Shikoro lining)
	var armor_deep_mat := _make_spirit_mat(
		Color(col_core.r, col_core.g, col_core.b, 0.46),
		Color(col_shadow.r, col_shadow.g, col_shadow.b, 0.58),
		Color(col_tang.r, col_tang.g, col_tang.b, 0.66),
		3, 2.5, 1.42, 0.34, 0.70, 0.0, 0.0, Vector2(0.05, -0.58)
	)

	# Layer 4 (alpha 0.38..0.60): Flowing Translucent Chakra Wings (silky glowing plumes without bright ridge stripes!)
	var wing_feather_mat := _make_spirit_mat(
		Color(col_shadow.r * 0.74, col_shadow.g * 0.74, col_shadow.b * 0.74, 0.38),
		Color(col_main.r * 0.94, col_main.g * 0.94, col_main.b * 0.94, 0.48),
		Color(col_tang.r, col_tang.g, col_tang.b, 0.60),
		4, 3.8, 1.32, 0.16, 0.86, 0.0, 0.022, Vector2(0.08, -1.15)
	)
	var wing_covert_mat := _make_spirit_mat(
		Color(col_core.r, col_core.g, col_core.b, 0.42),
		Color(col_shadow.r * 1.12, col_shadow.g * 1.12, col_shadow.b * 1.12, 0.52),
		Color(col_main.r, col_main.g, col_main.b, 0.62),
		4, 3.6, 1.32, 0.20, 0.82, 0.0, 0.010, Vector2(0.06, -0.92)
	)

	# Layer 5: Totsuka Wavy Translucent Flame Greatsword & Curved Hemispherical Yata Mirror Dome
	var totsuka_flame_mat: ShaderMaterial = MB.make_flame_blade_mat(
		Color(col_main.r, col_main.g, col_main.b, 0.72),
		col_rim,
		1.52,
		0.055,
		9.5,
		0.0,
		col_core,
		0.14,
		0.48,
		0.62,
		Vector2(0.08, -1.95)
	)
	totsuka_flame_mat.render_priority = 5

	var totsuka_core_mat := StandardMaterial3D.new()
	totsuka_core_mat.albedo_color = Color(col_tang.r, col_tang.g, col_tang.b, 0.54)
	totsuka_core_mat.emission_enabled = true
	totsuka_core_mat.emission = col_main
	totsuka_core_mat.emission_energy_multiplier = 1.42
	totsuka_core_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	totsuka_core_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	totsuka_core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	totsuka_core_mat.render_priority = 4

	var yata_dome_mat: ShaderMaterial = MB.make_dome_shield_mat(
		Color(col_main.r, col_main.g, col_main.b, 0.16),
		Color(col_tang.r, col_tang.g, col_tang.b, 0.68),
		2.2,
		1.45,
		2.6
	)
	yata_dome_mat.render_priority = 5

	var yata_inner_mat: ShaderMaterial = MB.make_dome_shield_mat(
		Color(col_shadow.r, col_shadow.g, col_shadow.b, 0.08),
		Color(col_main.r, col_main.g, col_main.b, 0.48),
		2.6,
		1.35,
		-3.2
	)
	yata_inner_mat.render_priority = 4

	# Sanctum Window, Eyes & Itachi Pilot Silhouette (clearly visible through forehead crystal!)
	var sanctum_aura_mat := StandardMaterial3D.new()
	sanctum_aura_mat.albedo_color = Color(col_tang.r, col_tang.g, col_tang.b, 0.56)
	sanctum_aura_mat.emission_enabled = true
	sanctum_aura_mat.emission = col_rim
	sanctum_aura_mat.emission_energy_multiplier = 1.48
	sanctum_aura_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sanctum_aura_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	sanctum_aura_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sanctum_aura_mat.render_priority = 2

	var eye_glow := MB.make_glow_mat(col_rim, 1.72, 0.94, 0.0)
	eye_glow.render_priority = 4
	var pilot_mat := StandardMaterial3D.new()
	pilot_mat.albedo_color = col_pilot
	pilot_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pilot_mat.render_priority = 4
	var pilot_eye_mat := MB.make_glow_mat(Color(1.0, 0.16, 0.16), 1.85, 1.0, 0.0)
	pilot_eye_mat.render_priority = 5
	var fang_mat := MB.make_glow_mat(Color(1.0, 0.90, 0.68), 1.35, 0.85, 0.0)
	fang_mat.render_priority = 4

	var susanoo_root := Node3D.new()
	susanoo_root.name = "SusanooWarGodRoot"
	root.add_child(susanoo_root)

	# ==========================================================================
	# 1. CINCHED SPIRIT PELVIS, SHIMENAWA OBI & TRANSLUCENT KUSAZURI SKIRT
	# ==========================================================================
	var pelvis_piv := Node3D.new()
	pelvis_piv.name = "SusanooPelvis"
	pelvis_piv.position = Vector3(0.0, -0.02, 0.0)
	susanoo_root.add_child(pelvis_piv)

	# Inner pelvic energy sacrum + outer translucent spirit mist
	MB.add_sphere(pelvis_piv, 0.075, Vector3(0.0, 0.02, -0.02), skeleton_core_mat, Vector3(1.25, 0.85, 0.72))
	MB.add_cyl(pelvis_piv, 0.17, 0.19, 0.18, Vector3(0.0, 0.01, 0.0), body_spirit_mat, Vector3.ZERO, 14)

	# Twisted Chakra Obi Belt & Front Bow Knot
	var obi_pts := PackedVector3Array()
	var obi_rads := PackedFloat32Array()
	for ri in 21:
		var ang: float = (float(ri) / 20.0) * TAU
		var twist: float = 0.030 + 0.006 * sin(ang * 6.0)
		obi_pts.append(Vector3(sin(ang) * 0.192, 0.065 + cos(ang * 2.0) * 0.008, cos(ang) * 0.162))
		obi_rads.append(twist)
	MB.add_mesh(pelvis_piv, MB.build_lofted_tube(obi_pts, obi_rads, 8, false, false), armor_plate_mat)
	MB.add_sphere(pelvis_piv, 0.052, Vector3(0.0, 0.068, 0.175), armor_plate_mat, Vector3(1.30, 0.86, 0.78))
	for ts in [-1.0, 1.0]:
		var s: float = float(ts)
		var sash_pts := PackedVector3Array([
			Vector3(s * 0.032, 0.065, 0.172),
			Vector3(s * 0.115, 0.048, 0.162),
			Vector3(s * 0.165, 0.008, 0.122),
		])
		MB.add_mesh(pelvis_piv, MB.build_lofted_tube(sash_pts, PackedFloat32Array([0.024, 0.028, 0.012]), 7, true, true), armor_plate_mat)

	# 3-Split Translucent Samurai Kusazuri Tassets
	var front_tasset: ArrayMesh = MB.build_curved_plate(0.178, 0.162, 58.0, 0.33, 0.022, 6, 4, 0.042)
	MB.add_mesh(pelvis_piv, front_tasset, armor_lame_mat, Vector3(0.0, -0.14, 0.024), Vector3(-6.0, 0.0, 0.0))
	var back_tasset: ArrayMesh = MB.build_curved_plate(0.185, 0.165, 68.0, 0.33, 0.022, 6, 4, 0.046)
	MB.add_mesh(pelvis_piv, back_tasset, armor_lame_mat, Vector3(0.0, -0.14, -0.020), Vector3(6.0, 180.0, 0.0))
	var side_tasset: ArrayMesh = MB.build_curved_plate(0.180, 0.165, 66.0, 0.29, 0.022, 6, 4, 0.050)
	for ss in [-1.0, 1.0]:
		var s: float = float(ss)
		MB.add_mesh(pelvis_piv, side_tasset, armor_lame_mat, Vector3(s * 0.03, -0.12, 0.0), Vector3(0.0, s * 86.0, -s * 10.0))

	# ==========================================================================
	# 2. TRANSLUCENT SPIRIT HAKAMA LEGS & ARMORED GREAVES (soles at y=-0.90)
	# ==========================================================================
	var hakama_pts := PackedVector3Array([
		Vector3(0.0, 0.03, 0.0),
		Vector3(0.0, -0.16, 0.016),
		Vector3(0.0, -0.32, 0.008),
		Vector3(0.0, -0.41, 0.0),
	])
	var hakama_rads := PackedFloat32Array([0.128, 0.148, 0.128, 0.085])
	var hakama_mesh: ArrayMesh = MB.build_lofted_tube(hakama_pts, hakama_rads, 12, true, true, Vector2(1.06, 1.08))

	var greave_pts := PackedVector3Array([
		Vector3(0.0, 0.02, 0.0),
		Vector3(0.0, -0.15, -0.008),
		Vector3(0.0, -0.34, 0.0),
	])
	var greave_rads := PackedFloat32Array([0.084, 0.100, 0.070])
	var greave_mesh: ArrayMesh = MB.build_lofted_tube(greave_pts, greave_rads, 12, true, true)
	var shin_plate: ArrayMesh = MB.build_curved_plate(0.080, 0.090, 130.0, 0.30, 0.018, 6, 4, 0.005)
	var knee_plate: ArrayMesh = MB.build_curved_plate(0.076, 0.084, 110.0, 0.11, 0.018, 6, 3, 0.014)

	var leg_pivs: Array = []
	var knee_pivs: Array = []
	for side_val in [-1.0, 1.0]:
		var side: float = float(side_val)
		var l_piv := Node3D.new()
		l_piv.name = "SusanooLegL" if side < 0.0 else "SusanooLegR"
		l_piv.position = Vector3(side * 0.145, -0.04, 0.0)
		var l_base_rot := Vector3(deg_to_rad(-5.0), side * deg_to_rad(-10.0), side * deg_to_rad(6.0))
		l_piv.rotation = l_base_rot
		pelvis_piv.add_child(l_piv)
		MB.add_mesh(l_piv, hakama_mesh, body_spirit_mat)

		var k_piv := Node3D.new()
		k_piv.name = "SusanooKneeL" if side < 0.0 else "SusanooKneeR"
		k_piv.position = Vector3(0.0, -0.41, 0.0)
		var k_base_rot := Vector3(deg_to_rad(6.0), 0.0, -side * deg_to_rad(4.0))
		k_piv.rotation = k_base_rot
		l_piv.add_child(k_piv)
		MB.add_mesh(k_piv, greave_mesh, body_spirit_mat)
		MB.add_mesh(k_piv, shin_plate, armor_plate_mat, Vector3(0.0, -0.19, 0.01))
		MB.add_mesh(k_piv, knee_plate, armor_plate_mat, Vector3(0.0, 0.01, 0.024), Vector3(-12.0, 0.0, 0.0))
		MB.add_torus(k_piv, 0.080, 0.095, Vector3(0.0, -0.06, 0.005), armor_plate_mat)
		MB.add_torus(k_piv, 0.066, 0.082, Vector3(0.0, -0.34, 0.005), armor_plate_mat)

		# Sleek Spiritual Armored Sandals resting cleanly at y_local = -0.90!
		MB.add_sphere(k_piv, 0.070, Vector3(0.0, -0.39, 0.065), armor_deep_mat, Vector3(0.95, 0.56, 1.72))
		MB.add_cyl(k_piv, 0.070, 0.080, 0.036, Vector3(0.0, -0.415, 0.065), armor_plate_mat, Vector3.ZERO, 10)

		leg_pivs.append({"node": l_piv, "base": l_base_rot, "side": side})
		knee_pivs.append({"node": k_piv, "base": k_base_rot, "side": side})

	# ==========================================================================
	# 3. GLOWING INNER RIBCAGE & SPINE INSIDE TRANSLUCENT YOROI TORSO
	# ==========================================================================
	var upper_piv := Node3D.new()
	upper_piv.name = "SusanooUpperTorso"
	upper_piv.position = Vector3(0.0, 0.04, 0.0)
	susanoo_root.add_child(upper_piv)

	# 3A) Internal Glowing Chakra Spine Column + Segmented Vertebrae (sleek inner silhouette)
	var spine_pts := PackedVector3Array([
		Vector3(0.0, -0.04, -0.055),
		Vector3(0.0, 0.16, -0.068),
		Vector3(0.0, 0.40, -0.070),
		Vector3(0.0, 0.62, -0.045),
	])
	MB.add_mesh(upper_piv, MB.build_lofted_tube(spine_pts, PackedFloat32Array([0.024, 0.028, 0.032, 0.024]), 8, true, true), skeleton_core_mat)
	for vi in 7:
		var vf: float = float(vi) / 6.0
		var vz: float = lerpf(-0.058, -0.052, vf) - sin(vf * PI) * 0.016
		MB.add_sphere(upper_piv, 0.030, Vector3(0.0, 0.02 + vf * 0.54, vz), skeleton_core_mat, Vector3(1.22, 0.62, 1.02))

	# 3B) 5 Pairs of Graceful Curved Spiritual Ribs + Sternum & Clavicles (glowing softly inside chest!)
	var rib_ys: Array[float] = [0.13, 0.21, 0.29, 0.37, 0.45]
	var rib_wids: Array[float] = [0.155, 0.195, 0.220, 0.228, 0.210]
	var rib_fronts: Array[float] = [0.095, 0.118, 0.130, 0.134, 0.122]
	for ri in rib_ys.size():
		var ry: float = rib_ys[ri]
		var rw: float = rib_wids[ri]
		var rf: float = rib_fronts[ri]
		for side_val in [-1.0, 1.0]:
			var s: float = float(side_val)
			var rib_pts := PackedVector3Array([
				Vector3(s * 0.022, ry + 0.022, -0.062),
				Vector3(s * (rw * 0.72), ry + 0.016, -0.042),
				Vector3(s * rw, ry, 0.028),
				Vector3(s * (rw * 0.70), ry - 0.022, rf * 0.88),
				Vector3(s * 0.032, ry - 0.030, rf),
			])
			MB.add_mesh(upper_piv, MB.build_lofted_tube(rib_pts, PackedFloat32Array([0.015, 0.016, 0.015, 0.013, 0.011]), 7, true, true), skeleton_core_mat)

	# Central glowing Sternum & Collarbone Arches
	var stern_pts := PackedVector3Array([
		Vector3(0.0, 0.24, 0.124),
		Vector3(0.0, 0.38, 0.132),
		Vector3(0.0, 0.52, 0.116),
	])
	MB.add_mesh(upper_piv, MB.build_lofted_tube(stern_pts, PackedFloat32Array([0.018, 0.026, 0.022]), 8, true, true, Vector2(1.35, 0.62)), skeleton_core_mat)
	for cs in [-1.0, 1.0]:
		var s: float = float(cs)
		var clav_pts := PackedVector3Array([
			Vector3(s * 0.030, 0.51, 0.116),
			Vector3(s * 0.16, 0.535, 0.090),
			Vector3(s * 0.28, 0.530, 0.020),
		])
		MB.add_mesh(upper_piv, MB.build_lofted_tube(clav_pts, PackedFloat32Array([0.018, 0.015, 0.016]), 7, true, true), skeleton_core_mat)

	# Spectral Heart Core Orb inside the ribcage
	var heart_core: MeshInstance3D = MB.add_sphere(upper_piv, 0.095, Vector3(0.0, 0.34, 0.02), heart_core_mat, Vector3(1.05, 1.25, 0.88))

	# 3C) Translucent Spiritual Body Mist Shell & Layered Translucent O-Yoroi Chest Armor
	var torso_pts := PackedVector3Array([
		Vector3(0.0, -0.03, 0.0),
		Vector3(0.0, 0.16, 0.01),
		Vector3(0.0, 0.40, 0.01),
		Vector3(0.0, 0.60, 0.0),
	])
	var torso_rads := PackedFloat32Array([0.162, 0.205, 0.280, 0.242])
	MB.add_mesh(upper_piv, MB.build_lofted_tube(torso_pts, torso_rads, 16, true, true, Vector2(1.18, 0.68)), body_spirit_mat)

	var do_plate: ArrayMesh = MB.build_curved_plate(0.242, 0.218, 162.0, 0.46, 0.024, 12, 8, -0.042)
	MB.add_mesh(upper_piv, do_plate, armor_lame_mat, Vector3(0.0, 0.25, 0.028))
	var back_do: ArrayMesh = MB.build_curved_plate(0.238, 0.214, 152.0, 0.46, 0.024, 10, 6, -0.038)
	MB.add_mesh(upper_piv, back_do, armor_lame_mat, Vector3(0.0, 0.25, -0.022), Vector3(0.0, 180.0, 0.0))

	var bib_plate: ArrayMesh = MB.build_curved_plate(0.236, 0.206, 118.0, 0.125, 0.022, 8, 3, -0.01)
	MB.add_mesh(upper_piv, bib_plate, armor_plate_mat, Vector3(0.0, 0.49, 0.020), Vector3(-12.0, 0.0, 0.0))
	for ws in [-1.0, 1.0]:
		var s: float = float(ws)
		var strap_pts := PackedVector3Array([
			Vector3(s * 0.13, 0.51, 0.175),
			Vector3(s * 0.16, 0.62, 0.03),
			Vector3(s * 0.15, 0.56, -0.15),
		])
		MB.add_mesh(upper_piv, MB.build_lofted_tube(strap_pts, PackedFloat32Array([0.038, 0.042, 0.036]), 7, true, true, Vector2(1.4, 0.45)), armor_plate_mat)

	var collar_ring: ArrayMesh = MB.build_band_ring(0.165, 0.160, 0.11, 0.022, 18)
	MB.add_mesh(upper_piv, collar_ring, armor_deep_mat, Vector3(0.0, 0.61, -0.01), Vector3(-8.0, 0.0, 0.0))

	# ==========================================================================
	# 4. SHARP LONG-NOSED TENGU MASK + FOREHEAD DIAMOND WITH ITACHI SILHOUETTE
	# ==========================================================================
	var head_piv := Node3D.new()
	head_piv.name = "SusanooHead"
	head_piv.position = Vector3(0.0, 0.69, 0.02)
	upper_piv.add_child(head_piv)

	# Glowing cervical neck spine inside translucent spiritual neck
	MB.add_cyl(head_piv, 0.036, 0.044, 0.12, Vector3(0.0, 0.02, -0.01), skeleton_core_mat, Vector3(6.0, 0.0, 0.0), 8)
	MB.add_cyl(head_piv, 0.090, 0.110, 0.12, Vector3(0.0, 0.02, -0.01), body_spirit_mat, Vector3(6.0, 0.0, 0.0), 12)

	# Inner glowing skull cranium seen faintly through translucent Tengu mask
	MB.add_sphere(head_piv, 0.072, Vector3(0.0, 0.18, 0.01), skeleton_core_mat, Vector3(0.95, 1.15, 1.02))

	# Translucent Sculpted Tengu Face Skull
	var face_pts := PackedVector3Array([
		Vector3(0.0, 0.04, 0.0),
		Vector3(0.0, 0.11, 0.025),
		Vector3(0.0, 0.19, 0.020),
		Vector3(0.0, 0.27, 0.0),
	])
	var face_rads := PackedFloat32Array([0.088, 0.116, 0.128, 0.115])
	MB.add_mesh(head_piv, MB.build_lofted_tube(face_pts, face_rads, 14, true, true, Vector2(0.95, 1.04)), armor_deep_mat)

	# Sharp Sleek LONG TENGU DEMON NOSE (prominent arched hawk-beak!)
	var nose_pts := PackedVector3Array([
		Vector3(0.0, 0.208, 0.112),
		Vector3(0.0, 0.192, 0.210),
		Vector3(0.0, 0.162, 0.305),
		Vector3(0.0, 0.124, 0.365),
	])
	var nose_rads := PackedFloat32Array([0.032, 0.024, 0.015, 0.006])
	MB.add_mesh(head_piv, MB.build_lofted_tube(nose_pts, nose_rads, 10, true, true, Vector2(0.78, 1.16)), armor_plate_mat)

	# Angry Scowling Brow Ridges + Piercing Glowing #FFE484 Eyes + Cheek Guards
	for side_val in [-1.0, 1.0]:
		var side: float = float(side_val)
		var brow_pts := PackedVector3Array([
			Vector3(side * 0.010, 0.205, 0.140),
			Vector3(side * 0.068, 0.228, 0.132),
			Vector3(side * 0.122, 0.254, 0.085),
		])
		MB.add_mesh(head_piv, MB.build_lofted_tube(brow_pts, PackedFloat32Array([0.018, 0.022, 0.014]), 7, true, true), armor_plate_mat)

		var eye_pts := PackedVector3Array([
			Vector3(side * 0.028, 0.184, 0.135),
			Vector3(side * 0.068, 0.198, 0.129),
			Vector3(side * 0.105, 0.214, 0.105),
			Vector3(side * 0.142, 0.236, 0.062),
		])
		MB.add_mesh(head_piv, MB.build_lofted_tube(eye_pts, PackedFloat32Array([0.008, 0.015, 0.008, 0.002]), 6, true, true), eye_glow)

		var cheek_pts := PackedVector3Array([
			Vector3(side * 0.052, 0.135, 0.130),
			Vector3(side * 0.105, 0.152, 0.102),
			Vector3(side * 0.126, 0.188, 0.032),
		])
		MB.add_mesh(head_piv, MB.build_lofted_tube(cheek_pts, PackedFloat32Array([0.016, 0.022, 0.016]), 6, true, true), armor_plate_mat)

		# Swept Tengu fuki-gaeshi temple wing-fins flanking helmet visor
		var temple_fin: ArrayMesh = MB.build_wing_feather(0.24, 0.088, 0.014, 0.05)
		MB.add_mesh(head_piv, temple_fin, armor_plate_mat, Vector3(side * 0.142, 0.258, 0.035), Vector3(-28.0, side * 46.0, -side * 34.0))

	# Snarling Mouth Cavity + Upper/Lower Tengu Fangs + Menpo Chin Guard
	MB.add_sphere(head_piv, 0.048, Vector3(0.0, 0.104, 0.114), pilot_mat, Vector3(1.45, 0.56, 0.55))
	for fs in [-1.0, 1.0]:
		var s: float = float(fs)
		var u_fang: ArrayMesh = MB.build_curved_horn(0.038, 0.009, 0.002, s * 0.004, 0.008, 4, 6)
		MB.add_mesh(head_piv, u_fang, fang_mat, Vector3(s * 0.044, 0.118, 0.132), Vector3(168.0, 0.0, s * 10.0))
		var l_fang: ArrayMesh = MB.build_curved_horn(0.042, 0.010, 0.002, s * 0.004, 0.008, 4, 6)
		MB.add_mesh(head_piv, l_fang, fang_mat, Vector3(s * 0.036, 0.086, 0.134), Vector3(12.0, 0.0, -s * 10.0))
	var chin_plate: ArrayMesh = MB.build_curved_plate(0.095, 0.115, 115.0, 0.068, 0.018, 7, 2, 0.012)
	MB.add_mesh(head_piv, chin_plate, armor_plate_mat, Vector3(0.0, 0.068, 0.026), Vector3(16.0, 0.0, 0.0))

	# Translucent Samurai Kabuto Helmet + Visor + Layered Shikoro Neck-Guards
	var dome_mesh: ArrayMesh = _build_kabuto_dome(0.155, 0.165)
	MB.add_mesh(head_piv, dome_mesh, armor_plate_mat, Vector3(0.0, 0.255, -0.01))
	var mabizashi_visor: ArrayMesh = MB.build_curved_plate(0.145, 0.145, 130.0, 0.048, 0.018, 8, 2, 0.038)
	MB.add_mesh(head_piv, mabizashi_visor, armor_plate_mat, Vector3(0.0, 0.238, 0.015), Vector3(-22.0, 0.0, 0.0))
	for side_val in [-1.0, 1.0]:
		var side: float = float(side_val)
		for si in 3:
			var flap: ArrayMesh = MB.build_curved_plate(0.145 + float(si) * 0.025, 0.145 + float(si) * 0.025, 80.0, 0.060, 0.015, 6, 2, 0.024)
			MB.add_mesh(
				head_piv, flap, armor_plate_mat if si != 1 else armor_deep_mat,
				Vector3(0.0, 0.205 - float(si) * 0.046, -0.02),
				Vector3(-8.0, side * 112.0, 0.0)
			)

	# Sweeping Crescent Kabuto Maedate Horns Framing the Forehead Diamond Sanctum!
	for side_val in [-1.0, 1.0]:
		var side: float = float(side_val)
		var horn_pts := PackedVector3Array([
			Vector3(side * 0.048, 0.270, 0.135),
			Vector3(side * 0.175, 0.355, 0.120),
			Vector3(side * 0.255, 0.468, 0.085),
			Vector3(side * 0.190, 0.585, 0.055),
		])
		MB.add_mesh(
			head_piv,
			MB.build_lofted_tube(horn_pts, PackedFloat32Array([0.028, 0.040, 0.030, 0.008]), 8, true, true, Vector2(1.45, 0.52)),
			armor_plate_mat
		)

	# Glowing Forehead Diamond Crystal Sanctum + Center Kuwagata Spire + Floating Itachi Silhouette Inside!
	var sanctum_pos := Vector3(0.0, 0.365, 0.168)
	var center_spire: ArrayMesh = MB.build_curved_horn(0.22, 0.024, 0.003, 0.0, 0.04, 6, 7)
	MB.add_mesh(head_piv, center_spire, armor_plate_mat, sanctum_pos + Vector3(0.0, 0.082, -0.008), Vector3(-12.0, 0.0, 0.0))
	var sanctum_rim: ArrayMesh = MB.build_band_ring(0.105, 0.105, 0.022, 0.016, 4)
	MB.add_mesh(head_piv, sanctum_rim, armor_plate_mat, sanctum_pos, Vector3(90.0, 0.0, 0.0), Vector3(0.76, 1.0, 1.22))
	var sanctum_back: ArrayMesh = MB.build_faceted_shard(0.20, 0.082, 4, 0.50)
	MB.add_mesh(head_piv, sanctum_back, sanctum_aura_mat, sanctum_pos + Vector3(0.0, -0.100, -0.006), Vector3(0.0, 45.0, 0.0), Vector3(0.92, 1.0, 0.18))

	# Distinct Itachi Ninja Silhouette (Akatsuki high-collar cloak + hair silhouette + glowing Sharingan pinpoints)
	var pilot_root := Node3D.new()
	pilot_root.name = "ItachiPilotSilhouette"
	pilot_root.position = sanctum_pos + Vector3(0.0, -0.062, 0.014)
	head_piv.add_child(pilot_root)
	# Flared Akatsuki cloak body
	MB.add_cyl(pilot_root, 0.014, 0.032, 0.076, Vector3(0.0, 0.038, 0.0), pilot_mat, Vector3.ZERO, 8)
	# High ninja collar & crossed sleeves silhouette
	MB.add_cyl(pilot_root, 0.020, 0.017, 0.018, Vector3(0.0, 0.074, 0.0), pilot_mat, Vector3.ZERO, 8)
	# Head + spiky hair halo
	MB.add_sphere(pilot_root, 0.017, Vector3(0.0, 0.092, 0.0), pilot_mat)
	for hs in [-1.0, 1.0]:
		var hair_s: ArrayMesh = MB.build_curved_horn(0.024, 0.008, 0.002, hs * 0.008, -0.004, 3, 5)
		MB.add_mesh(pilot_root, hair_s, pilot_mat, Vector3(hs * 0.012, 0.094, 0.0), Vector3(0.0, 0.0, -hs * 28.0))
	# Twin glowing Mangekyo crimson pinpoints on silhouette face
	for es in [-1.0, 1.0]:
		MB.add_sphere(pilot_root, 0.0032, Vector3(es * 0.0055, 0.092, 0.015), pilot_eye_mat)

	# ==========================================================================
	# 5. GRACEFUL ARCHED TRANSLUCENT CHAKRA WINGS (swept behind back!)
	# ==========================================================================
	var wing_pivs: Array = []
	for side_val in [-1.0, 1.0]:
		var side: float = float(side_val)
		var w_piv := Node3D.new()
		w_piv.name = "SusanooWingL" if side < 0.0 else "SusanooWingR"
		w_piv.position = Vector3(side * 0.20, 0.56, -0.24)
		var w_base := Vector3(deg_to_rad(8.0), side * deg_to_rad(-28.0), 0.0)
		w_piv.rotation = w_base
		upper_piv.add_child(w_piv)

		# Translucent wing bone spar
		var spar_pts := PackedVector3Array()
		var spar_rads := PackedFloat32Array()
		for sp_i in 9:
			var ts: float = float(sp_i) / 8.0
			var sx: float = side * lerpf(0.0, 1.42, pow(ts, 0.90))
			var sy: float = sin(ts * PI * 0.85) * 0.65 + ts * 0.06
			var sz: float = -0.18 * sin(ts * PI * 0.65)
			spar_pts.append(Vector3(sx, sy, sz))
			spar_rads.append(lerpf(0.044, 0.010, pow(ts, 0.85)))
		MB.add_mesh(w_piv, MB.build_lofted_tube(spar_pts, spar_rads, 10, true, true), armor_plate_mat)

		var apex_claw: ArrayMesh = MB.build_curved_horn(0.20, 0.028, 0.005, side * 0.04, -0.02, 5, 7)
		MB.add_mesh(w_piv, apex_claw, armor_plate_mat, Vector3(side * 0.60, 0.64, -0.14), Vector3(-6.0, 0.0, -side * 12.0))
		# Secondary inner wing strut + razor spirit edge wisp trailing from pinion tip
		var strut_pts := PackedVector3Array([Vector3(side * 0.24, 0.42, -0.10), Vector3(side * 0.68, 0.56, -0.18), Vector3(side * 1.18, 0.44, -0.14)])
		MB.add_mesh(w_piv, MB.build_lofted_tube(strut_pts, PackedFloat32Array([0.020, 0.016, 0.007]), 7, true, true), armor_deep_mat)
		var edge_wids := PackedFloat32Array()
		for _ei in 9:
			var te: float = float(_ei) / 8.0
			edge_wids.append(lerpf(0.06, 0.18, sin(te * PI)))
		MB.add_mesh(w_piv, MB.build_ribbon_strip(spar_pts, edge_wids, false, false), totsuka_flame_mat, Vector3(0.0, 0.04, -0.02))

		# 8 Tapered Translucent Swept Chakra Plume Feathers (clean layered silhouettes framing back!)
		var feather_ts: Array[float] = [0.94, 0.82, 0.70, 0.58, 0.46, 0.35, 0.24, 0.14]
		var feather_lens: Array[float] = [0.68, 0.86, 1.00, 1.10, 1.12, 1.00, 0.84, 0.68]
		var feather_wids: Array[float] = [0.22, 0.24, 0.26, 0.27, 0.26, 0.24, 0.22, 0.20]
		var feather_rzs: Array[float] = [-36.0, -28.0, -21.0, -14.0, -8.0, -3.0, 3.0, 9.0]
		for fi in feather_ts.size():
			var ts: float = feather_ts[fi]
			var sx: float = side * lerpf(0.0, 1.42, pow(ts, 0.90))
			var sy: float = sin(ts * PI * 0.85) * 0.65 + ts * 0.06 + 0.02
			var sz: float = -0.18 * sin(ts * PI * 0.65)
			var f_pos := Vector3(sx, sy, sz)
			var f_len: float = feather_lens[fi]
			var f_wid: float = feather_wids[fi]
			var f_rz: float = side * feather_rzs[fi]
			var f_arch: float = side * lerpf(0.14, 0.04, float(fi) / 7.0)
			var f_mesh: ArrayMesh = MB.build_hanging_feather(f_len, f_wid, 0.008, f_arch, 0.04, 10)
			MB.add_mesh(w_piv, f_mesh, wing_feather_mat, f_pos, Vector3(10.0, -side * 14.0, f_rz))

			var cov_mesh: ArrayMesh = MB.build_hanging_feather(f_len * 0.46, f_wid * 1.24, 0.010, f_arch * 0.6, 0.04, 8)
			MB.add_mesh(w_piv, cov_mesh, wing_covert_mat, f_pos + Vector3(0.0, 0.03, 0.016), Vector3(12.0, -side * 16.0, f_rz - side * 5.0))

		wing_pivs.append({"node": w_piv, "base": w_base, "side": side})

	# ==========================================================================
	# 6. TRANSLUCENT ARMS, 4-TIER O-SODE, GOURD-TOTSUKA BLADE & YATA DOME
	# ==========================================================================
	var upper_arm_pts := PackedVector3Array([
		Vector3(0.0, 0.04, 0.0),
		Vector3(0.0, -0.17, 0.015),
		Vector3(0.0, -0.34, 0.03),
	])
	var upper_arm_mesh: ArrayMesh = MB.build_lofted_tube(upper_arm_pts, PackedFloat32Array([0.128, 0.108, 0.084]), 12, true, true)

	var forearm_pts := PackedVector3Array([
		Vector3(0.0, 0.0, 0.0),
		Vector3(0.0, -0.01, 0.16),
		Vector3(0.0, 0.0, 0.34),
	])
	var forearm_mesh: ArrayMesh = MB.build_lofted_tube(forearm_pts, PackedFloat32Array([0.084, 0.102, 0.076]), 12, true, true)
	var kote_plate: ArrayMesh = MB.build_curved_plate(0.082, 0.090, 165.0, 0.28, 0.016, 7, 4, 0.01)
	var sode_curved: ArrayMesh = MB.build_curved_plate(0.182, 0.182, 118.0, 0.11, 0.020, 7, 3, 0.024)

	var pauldrons: Array = []

	# --- RIGHT ARM (+X): Sake Gourd + Wavy Translucent Totsuka Flame Sword ---
	var r_arm_piv := Node3D.new()
	r_arm_piv.name = "SusanooRightArm"
	r_arm_piv.position = Vector3(0.36, 0.56, 0.01)
	var r_arm_base := Vector3(deg_to_rad(-8.0), deg_to_rad(10.0), deg_to_rad(26.0))
	r_arm_piv.rotation = r_arm_base
	upper_piv.add_child(r_arm_piv)
	MB.add_mesh(r_arm_piv, upper_arm_mesh, body_spirit_mat)

	var r_sode := Node3D.new()
	r_sode.position = Vector3(0.055, 0.085, 0.015)
	var r_sode_base := Vector3(0.0, 0.0, deg_to_rad(-18.0))
	r_sode.rotation = r_sode_base
	r_arm_piv.add_child(r_sode)
	for li in 4:
		var lf: float = float(li)
		MB.add_mesh(
			r_sode, sode_curved, armor_lame_mat if li % 2 == 0 else armor_plate_mat,
			Vector3(0.015 + lf * 0.020, 0.03 - lf * 0.072, 0.0),
			Vector3(0.0, 82.0, -(12.0 + lf * 5.0))
		)
	var r_sode_crest: ArrayMesh = MB.build_curved_horn(0.19, 0.024, 0.004, 0.05, 0.04, 5, 6)
	MB.add_mesh(r_sode, r_sode_crest, armor_plate_mat, Vector3(0.06, 0.08, 0.0), Vector3(0.0, 0.0, -34.0))
	pauldrons.append({"node": r_sode, "base": r_sode_base, "side": 1.0})

	var r_elbow_piv := Node3D.new()
	r_elbow_piv.name = "SusanooRightElbow"
	r_elbow_piv.position = Vector3(0.0, -0.34, 0.03)
	var r_elbow_base := Vector3(deg_to_rad(28.0), deg_to_rad(14.0), deg_to_rad(-6.0))
	r_elbow_piv.rotation = r_elbow_base
	r_arm_piv.add_child(r_elbow_piv)
	MB.add_mesh(r_elbow_piv, forearm_mesh, body_spirit_mat)
	MB.add_mesh(r_elbow_piv, kote_plate, armor_plate_mat, Vector3(0.0, 0.01, 0.16), Vector3(90.0, 0.0, 0.0))
	MB.add_sphere(r_elbow_piv, 0.086, Vector3(0.0, 0.0, 0.36), armor_plate_mat, Vector3(1.04, 0.96, 1.15))

	# Sake-Gourd (Hisagu) + Dual-Crossed Translucent Flame Totsuka Blade!
	var totsuka_root := Node3D.new()
	totsuka_root.name = "TotsukaBlade"
	totsuka_root.position = Vector3(0.04, 0.02, 0.38)
	totsuka_root.rotation_degrees = Vector3(-76.0, 22.0, -14.0)
	r_elbow_piv.add_child(totsuka_root)

	var gourd_pts := PackedVector3Array([
		Vector3(0.0, 0.0, -0.34),
		Vector3(0.0, 0.0, -0.22),
		Vector3(0.0, 0.0, -0.10),
		Vector3(0.0, 0.0, 0.0),
		Vector3(0.0, 0.0, 0.11),
		Vector3(0.0, 0.0, 0.22),
	])
	var gourd_rads := PackedFloat32Array([0.024, 0.115, 0.068, 0.040, 0.088, 0.048])
	MB.add_mesh(totsuka_root, MB.build_lofted_tube(gourd_pts, gourd_rads, 14, true, true), armor_plate_mat)
	MB.add_torus(totsuka_root, 0.042, 0.058, Vector3(0.0, 0.0, 0.0), armor_deep_mat, Vector3(90.0, 0.0, 0.0))

	# Glowing translucent blade spine + crossed wavy flame sheets + helical spirit ribbons!
	MB.add_mesh(totsuka_root, MB.build_band_ring(0.058, 0.058, 0.022, 0.014, 12), skeleton_core_mat, Vector3(0.0, 0.0, 0.0), Vector3(90.0, 0.0, 0.0))
	var totsuka_core: ArrayMesh = MB.build_blade_mesh(1.48, 0.046, 0.015, 0.18, 12, true)
	MB.add_mesh(totsuka_root, totsuka_core, totsuka_core_mat, Vector3(0.0, 0.0, 0.22))
	var totsuka_flame_sheet: ArrayMesh = MB.build_flame_blade_sheet(1.68, 0.42, 0.20, 16)
	MB.add_mesh(totsuka_root, totsuka_flame_sheet, totsuka_flame_mat, Vector3(0.0, 0.0, 0.20))
	MB.add_mesh(totsuka_root, totsuka_flame_sheet, totsuka_flame_mat, Vector3(0.0, 0.0, 0.20), Vector3(0.0, 0.0, 90.0))
	MB.add_mesh(totsuka_root, _build_helical_ribbon(1.46, 0.135, 0.035, 2.2, 0.0), totsuka_flame_mat, Vector3(0.0, 0.0, 0.24))
	MB.add_mesh(totsuka_root, _build_helical_ribbon(1.46, 0.115, 0.030, 2.2, PI), totsuka_flame_mat, Vector3(0.0, 0.0, 0.24))

	# --- LEFT ARM (-X): Yata Mirror Smooth Curved Hemispherical Aura Dome Shield ---
	var l_arm_piv := Node3D.new()
	l_arm_piv.name = "SusanooLeftArm"
	l_arm_piv.position = Vector3(-0.36, 0.56, 0.01)
	var l_arm_base := Vector3(deg_to_rad(-10.0), deg_to_rad(-14.0), deg_to_rad(-24.0))
	l_arm_piv.rotation = l_arm_base
	upper_piv.add_child(l_arm_piv)
	MB.add_mesh(l_arm_piv, upper_arm_mesh, body_spirit_mat)

	var l_sode := Node3D.new()
	l_sode.position = Vector3(-0.055, 0.085, 0.015)
	var l_sode_base := Vector3(0.0, 0.0, deg_to_rad(18.0))
	l_sode.rotation = l_sode_base
	l_arm_piv.add_child(l_sode)
	for li in 4:
		var lf: float = float(li)
		MB.add_mesh(
			l_sode, sode_curved, armor_lame_mat if li % 2 == 0 else armor_plate_mat,
			Vector3(-(0.015 + lf * 0.020), 0.03 - lf * 0.072, 0.0),
			Vector3(0.0, -82.0, 12.0 + lf * 5.0)
		)
	var l_sode_crest: ArrayMesh = MB.build_curved_horn(0.19, 0.024, 0.004, -0.05, 0.04, 5, 6)
	MB.add_mesh(l_sode, l_sode_crest, armor_plate_mat, Vector3(-0.06, 0.08, 0.0), Vector3(0.0, 0.0, 34.0))
	pauldrons.append({"node": l_sode, "base": l_sode_base, "side": -1.0})

	var l_elbow_piv := Node3D.new()
	l_elbow_piv.name = "SusanooLeftElbow"
	l_elbow_piv.position = Vector3(0.0, -0.34, 0.03)
	var l_elbow_base := Vector3(deg_to_rad(12.0), deg_to_rad(-10.0), deg_to_rad(6.0))
	l_elbow_piv.rotation = l_elbow_base
	l_arm_piv.add_child(l_elbow_piv)
	MB.add_mesh(l_elbow_piv, forearm_mesh, body_spirit_mat)
	MB.add_mesh(l_elbow_piv, kote_plate, armor_plate_mat, Vector3(0.0, 0.01, 0.16), Vector3(90.0, 0.0, 0.0))
	MB.add_sphere(l_elbow_piv, 0.086, Vector3(0.0, 0.0, 0.36), armor_plate_mat, Vector3(1.04, 0.96, 1.15))

	# Yata Mirror Translucent Dual-Layer Hemispherical Aura Dome Shield (NO hexagons!)
	var yata_root := Node3D.new()
	yata_root.name = "YataMirrorShield"
	yata_root.position = Vector3(-0.16, 0.02, 0.22)
	yata_root.rotation_degrees = Vector3(4.0, -52.0, 0.0)
	l_elbow_piv.add_child(yata_root)

	MB.add_mesh(yata_root, MB.build_hemisphere_dome(0.43, 0.25, 24, 10), yata_dome_mat)
	MB.add_mesh(yata_root, MB.build_hemisphere_dome(0.35, 0.18, 20, 8), yata_inner_mat, Vector3(0.0, 0.0, -0.02))
	# Glowing sacred 8-fold octagonal pattern set inside the smooth hemispherical shield dome
	var yata_sigil := Node3D.new()
	yata_sigil.name = "YataOctagonSigil"
	yata_sigil.position = Vector3(0.0, 0.0, 0.06)
	yata_root.add_child(yata_sigil)
	MB.add_mesh(yata_sigil, MB.build_band_ring(0.34, 0.34, 0.014, 0.012, 8), skeleton_core_mat, Vector3.ZERO, Vector3(90.0, 0.0, 0.0))
	MB.add_mesh(yata_sigil, MB.build_band_ring(0.24, 0.24, 0.012, 0.010, 4), skeleton_core_mat, Vector3(0.0, 0.0, 0.04), Vector3(90.0, 0.0, 0.0))
	MB.add_mesh(yata_sigil, MB.build_band_ring(0.24, 0.24, 0.012, 0.010, 4), skeleton_core_mat, Vector3(0.0, 0.0, 0.04), Vector3(90.0, 45.0, 0.0))
	MB.add_mesh(yata_sigil, MB.build_band_ring(0.11, 0.11, 0.010, 0.010, 8), skeleton_core_mat, Vector3(0.0, 0.0, 0.08), Vector3(90.0, 0.0, 0.0))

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

	# Default IDLE (State 0): Heavy intimidating giant breathing & menacing scan
	var root_pos := Vector3(0.0, -0.012 + breath * 0.014, 0.0)
	var root_rot := Vector3.ZERO
	var pelvis_dy: float = -breath * 0.008
	var pelvis_rot := Vector3(0.0, 0.04 + sin(t * 1.2) * 0.025, 0.0)
	var upper_rot := Vector3(0.02 - breath * 0.028, -0.04 + sin(t * 1.2) * 0.035, 0.0)
	var head_target: Vector3 = head_base + Vector3(0.04 - breath * 0.024, sin(t * 0.95) * 0.14, cos(t * 0.95) * 0.025)
	var r_target: Vector3 = r_base + Vector3(breath * 0.045, 0.0, breath * 0.035)
	var r_etarget: Vector3 = r_ebase + Vector3(-breath * 0.035, 0.0, 0.0)
	var totsuka_target: Vector3 = totsuka_base + Vector3(breath_lag * 0.03, 0.0, 0.0)
	var l_target: Vector3 = l_base + Vector3(-breath * 0.03, 0.0, -breath * 0.035)
	var l_etarget: Vector3 = l_ebase + Vector3(-breath * 0.025, 0.0, 0.0)
	var yata_target: Vector3 = yata_base + Vector3(0.0, sin(t * 1.6) * 0.04, 0.0)
	var wing_sweep: float = -0.04 + sin(t * 1.9) * 0.05
	var wing_flare: float = 0.06 + breath * 0.08
	var wing_lift: float = 0.04 + breath_lag * 0.07
	var wing_x_pitch: float = 0.0
	var sode_flare: float = breath * 0.04
	var l_leg_x: float = -0.10
	var r_leg_x: float = 0.02
	var l_knee_x: float = 0.16
	var r_knee_x: float = 0.14
	var leg_splay_z: float = 0.03
	var heart_pulse: float = 1.0 + sin(t * 4.4) * 0.10
	var heart_energy: float = 1.45 + sin(t * 4.4) * 0.12

	if state == STATE_DOWNED:
		var down_tremor: float = sin(t * 36.0) if hit_t > 0.0 else 0.0
		root_pos = Vector3(0.0, -0.22, 0.0)
		root_rot = Vector3(-0.58, down_tremor * 0.03, 0.05 + down_tremor * 0.04)
		pelvis_dy = -0.02
		pelvis_rot = Vector3(-0.18, 0.0, 0.0)
		upper_rot = Vector3(0.18, 0.0, down_tremor * 0.04)
		head_target = head_base + Vector3(0.32, 0.08, down_tremor * 0.06)
		r_target = Vector3(deg_to_rad(16.0), deg_to_rad(18.0), deg_to_rad(46.0))
		r_etarget = Vector3(deg_to_rad(36.0), 0.0, 0.0)
		totsuka_target = totsuka_base + Vector3(deg_to_rad(28.0), 0.0, 0.0)
		l_target = Vector3(deg_to_rad(16.0), deg_to_rad(-18.0), deg_to_rad(-46.0))
		l_etarget = Vector3(deg_to_rad(36.0), 0.0, 0.0)
		yata_target = yata_base
		l_leg_x = -0.35
		r_leg_x = -0.35
		l_knee_x = 1.25
		r_knee_x = 1.25
		leg_splay_z = 0.06
		wing_sweep = 0.08
		wing_flare = -0.14
		wing_lift = -0.46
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
		r_target = Vector3(deg_to_rad(-18.0), deg_to_rad(28.0 + tremor * 8.0), deg_to_rad(54.0 + tremor * 6.0))
		r_etarget = Vector3(deg_to_rad(24.0), deg_to_rad(10.0), 0.0)
		totsuka_target = totsuka_base + Vector3(deg_to_rad(14.0), 0.0, 0.0)
		l_target = Vector3(deg_to_rad(-18.0), deg_to_rad(-28.0 - tremor * 8.0), deg_to_rad(-54.0 - tremor * 6.0))
		l_etarget = Vector3(deg_to_rad(24.0), deg_to_rad(-10.0), 0.0)
		yata_target = yata_base
		l_leg_x = -0.22
		r_leg_x = 0.18
		l_knee_x = 0.44
		r_knee_x = 0.44
		leg_splay_z = 0.06
		wing_sweep = 0.24 + tremor * 0.06
		wing_flare = 0.36 + tremor * 0.08
		wing_lift = 0.22 + tremor * 0.06
		sode_flare = 0.22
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
		sode_flare = 0.18
		if is_windup:
			blend = clampf(dt * 20.0, 0.0, 1.0)
		elif is_active:
			blend = clampf(dt * 34.0, 0.0, 1.0)
		else:
			blend = clampf(dt * 14.0, 0.0, 1.0)

		if is_overhead:
			if is_windup:
				root_pos = Vector3(0.0, 0.05, 0.0)
				root_rot = Vector3(-0.08, 0.0, 0.0)
				pelvis_rot = Vector3(-0.04, 0.12, 0.0)
				upper_rot = Vector3(-0.22, 0.14, 0.0)
				head_target = head_base + Vector3(-0.14, -0.10, 0.0)
				r_target = Vector3(deg_to_rad(-142.0), deg_to_rad(8.0), deg_to_rad(14.0))
				r_etarget = Vector3(deg_to_rad(24.0), deg_to_rad(6.0), deg_to_rad(-6.0))
				totsuka_target = Vector3(deg_to_rad(-42.0), deg_to_rad(10.0), deg_to_rad(-8.0))
				l_target = Vector3(deg_to_rad(-28.0), deg_to_rad(-20.0), deg_to_rad(-20.0))
				l_etarget = Vector3(deg_to_rad(28.0), deg_to_rad(14.0), 0.0)
				l_leg_x = -0.20
				r_leg_x = 0.16
				l_knee_x = 0.44
				r_knee_x = 0.44
				wing_sweep = 0.16
				wing_flare = 0.34
				wing_lift = 0.26
			elif is_active:
				root_pos = Vector3(0.0, lerpf(0.04, -0.08, ease_p), 0.0)
				root_rot = Vector3(lerpf(-0.04, 0.14, ease_p), 0.0, 0.0)
				pelvis_rot = Vector3(lerpf(0.0, 0.12, ease_p), lerpf(0.10, -0.14, ease_p), 0.0)
				upper_rot = Vector3(lerpf(-0.12, 0.28, ease_p), lerpf(0.10, -0.18, ease_p), 0.0)
				head_target = head_base + Vector3(lerpf(-0.08, -0.24, ease_p), -upper_rot.y * 0.75, 0.0)
				r_target = Vector3(deg_to_rad(lerpf(-135.0, -18.0, ease_p)), deg_to_rad(lerpf(8.0, -14.0, ease_p)), deg_to_rad(lerpf(14.0, 8.0, ease_p)))
				r_etarget = Vector3(deg_to_rad(lerpf(24.0, 34.0, ease_p)), deg_to_rad(lerpf(6.0, -8.0, ease_p)), deg_to_rad(-4.0))
				totsuka_target = Vector3(deg_to_rad(lerpf(-40.0, -22.0, ease_p)), deg_to_rad(lerpf(8.0, 0.0, ease_p)), deg_to_rad(-6.0))
				l_target = Vector3(deg_to_rad(lerpf(-32.0, 12.0, ease_p)), deg_to_rad(-18.0), deg_to_rad(-24.0))
				l_etarget = Vector3(deg_to_rad(32.0), deg_to_rad(10.0), 0.0)
				l_leg_x = lerpf(-0.22, -0.46, ease_p)
				r_leg_x = lerpf(0.18, 0.36, ease_p)
				l_knee_x = lerpf(0.42, 0.64, ease_p)
				r_knee_x = 0.26
				wing_sweep = 0.22
				wing_flare = 0.36
				wing_lift = 0.22
			else:
				root_pos = Vector3(0.0, lerpf(-0.07, -0.02, p), 0.0)
				root_rot = Vector3(lerpf(0.12, 0.02, p), 0.0, 0.0)
				upper_rot = Vector3(lerpf(0.24, 0.04, p), lerpf(-0.16, -0.06, p), 0.0)
				head_target = head_base + Vector3(lerpf(-0.20, 0.02, p), -upper_rot.y * 0.75, 0.0)
				r_target = Vector3(deg_to_rad(lerpf(-18.0, -12.0, p)), deg_to_rad(lerpf(-12.0, 6.0, p)), deg_to_rad(lerpf(10.0, 22.0, p)))
				r_etarget = Vector3(deg_to_rad(lerpf(34.0, 28.0, p)), deg_to_rad(lerpf(-6.0, 10.0, p)), 0.0)
				totsuka_target = totsuka_base.lerp(Vector3(deg_to_rad(-24.0), 0.0, deg_to_rad(-6.0)), 1.0 - p)
				l_leg_x = lerpf(-0.42, -0.16, p)
				r_leg_x = lerpf(0.32, 0.12, p)
				l_knee_x = lerpf(0.58, 0.28, p)
				r_knee_x = 0.26
				wing_sweep = lerpf(0.20, 0.04, p)
				wing_flare = lerpf(0.30, 0.10, p)
				wing_lift = lerpf(0.18, 0.06, p)
		elif is_upper:
			if is_windup:
				root_pos = Vector3(0.0, 0.0, 0.0)
				root_rot = Vector3(0.10, 0.0, 0.0)
				pelvis_dy = -0.02
				pelvis_rot = Vector3(0.06, 0.18, 0.0)
				upper_rot = Vector3(0.14, 0.38, 0.0)
				head_target = head_base + Vector3(-0.20, -0.30, 0.0)
				r_target = Vector3(deg_to_rad(18.0), deg_to_rad(28.0), deg_to_rad(28.0))
				r_etarget = Vector3(deg_to_rad(44.0), deg_to_rad(14.0), deg_to_rad(-8.0))
				totsuka_target = Vector3(deg_to_rad(-8.0), deg_to_rad(18.0), deg_to_rad(-12.0))
				l_target = Vector3(deg_to_rad(-36.0), deg_to_rad(18.0), deg_to_rad(-18.0))
				l_etarget = Vector3(deg_to_rad(36.0), deg_to_rad(22.0), 0.0)
				l_leg_x = -0.36
				r_leg_x = 0.26
				l_knee_x = 0.68
				r_knee_x = 0.68
				wing_sweep = 0.06
				wing_flare = -0.10
				wing_lift = -0.06
			elif is_active:
				root_pos = Vector3(0.0, lerpf(-0.08, 0.12, ease_p), 0.0)
				root_rot = Vector3(lerpf(0.10, -0.14, ease_p), 0.0, 0.0)
				pelvis_rot = Vector3(0.0, lerpf(0.14, -0.20, ease_p), 0.0)
				upper_rot = Vector3(lerpf(0.12, -0.22, ease_p), lerpf(0.34, -0.46, ease_p), 0.0)
				head_target = head_base + Vector3(lerpf(-0.14, 0.12, ease_p), -upper_rot.y * 0.78, 0.0)
				r_target = Vector3(deg_to_rad(lerpf(12.0, -132.0, ease_p)), deg_to_rad(lerpf(28.0, -30.0, ease_p)), deg_to_rad(lerpf(26.0, 12.0, ease_p)))
				r_etarget = Vector3(deg_to_rad(lerpf(44.0, 66.0, ease_p)), deg_to_rad(lerpf(14.0, -12.0, ease_p)), deg_to_rad(-6.0))
				totsuka_target = Vector3(deg_to_rad(lerpf(-8.0, -10.0, ease_p)), deg_to_rad(lerpf(18.0, -10.0, ease_p)), deg_to_rad(-10.0))
				l_target = Vector3(deg_to_rad(lerpf(-32.0, 20.0, ease_p)), deg_to_rad(-24.0), deg_to_rad(-28.0))
				l_etarget = Vector3(deg_to_rad(28.0), deg_to_rad(12.0), 0.0)
				l_leg_x = lerpf(-0.30, 0.16, ease_p)
				r_leg_x = lerpf(0.22, -0.38, ease_p)
				l_knee_x = lerpf(0.60, 0.18, ease_p)
				r_knee_x = lerpf(0.62, 0.56, ease_p)
				wing_sweep = 0.20
				wing_flare = 0.42
				wing_lift = 0.34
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
				wing_flare = lerpf(0.34, 0.10, p)
				wing_lift = lerpf(0.26, 0.06, p)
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
				r_target = Vector3(deg_to_rad(12.0), deg_to_rad(20.0), deg_to_rad(28.0))
				r_etarget = Vector3(deg_to_rad(32.0), deg_to_rad(14.0), 0.0)
				l_leg_x = -0.16
				r_leg_x = 0.16
				l_knee_x = 0.38
				r_knee_x = 0.38
				wing_sweep = 0.10
				wing_flare = 0.22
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
				r_target = Vector3(deg_to_rad(14.0), deg_to_rad(22.0), deg_to_rad(28.0))
				r_etarget = Vector3(deg_to_rad(28.0), deg_to_rad(12.0), 0.0)
				l_leg_x = lerpf(-0.18, -0.38, ease_p)
				r_leg_x = lerpf(0.18, 0.32, ease_p)
				l_knee_x = lerpf(0.38, 0.54, ease_p)
				r_knee_x = 0.26
				wing_sweep = 0.22
				wing_flare = 0.30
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
				wing_flare = lerpf(0.26, 0.08, p)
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
				wing_flare = 0.20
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
				l_target = Vector3(deg_to_rad(-42.0), deg_to_rad(-28.0), deg_to_rad(-28.0))
				l_etarget = Vector3(deg_to_rad(42.0), deg_to_rad(-10.0), 0.0)
				yata_target = yata_base
				l_leg_x = lerpf(-0.20, -0.40, ease_p)
				r_leg_x = lerpf(0.18, 0.34, ease_p)
				l_knee_x = lerpf(0.42, 0.54, ease_p)
				r_knee_x = 0.26
				wing_sweep = 0.24
				wing_flare = 0.34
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
				wing_flare = lerpf(0.28, 0.08, p)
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
				wing_flare = -0.18
				wing_lift = -0.04
			elif is_active:
				root_pos = Vector3(0.0, 0.02, 0.0)
				root_rot = Vector3(-0.07, 0.0, 0.0)
				upper_rot = Vector3(lerpf(0.08, -0.18, ease_p), 0.0, 0.0)
				head_target = head_base + Vector3(lerpf(-0.08, 0.22, ease_p), 0.0, 0.0)
				r_target = Vector3(deg_to_rad(-48.0), deg_to_rad(lerpf(-10.0, 36.0, ease_p)), deg_to_rad(lerpf(14.0, 34.0, ease_p)))
				r_etarget = Vector3(deg_to_rad(48.0), deg_to_rad(14.0), 0.0)
				totsuka_target = Vector3(deg_to_rad(-42.0), deg_to_rad(24.0), deg_to_rad(-14.0))
				l_target = Vector3(deg_to_rad(-48.0), deg_to_rad(lerpf(10.0, -36.0, ease_p)), deg_to_rad(lerpf(-14.0, -34.0, ease_p)))
				l_etarget = Vector3(deg_to_rad(48.0), deg_to_rad(-14.0), 0.0)
				yata_target = Vector3(deg_to_rad(4.0), deg_to_rad(-40.0), 0.0)
				l_leg_x = -0.26
				r_leg_x = 0.22
				l_knee_x = 0.34
				r_knee_x = 0.34
				wing_sweep = 0.16
				wing_flare = 0.50
				wing_lift = 0.36
				heart_pulse = 1.24 + sin(t * 22.0) * 0.12
				heart_energy = 2.35
			else:
				root_pos = Vector3(0.0, lerpf(0.02, -0.01, p), 0.0)
				root_rot = Vector3(lerpf(-0.05, 0.0, p), 0.0, 0.0)
				upper_rot = Vector3(lerpf(-0.14, 0.02, p), 0.0, 0.0)
				head_target = head_base + Vector3(lerpf(0.16, 0.04, p), 0.0, 0.0)
				r_target = r_base.lerp(Vector3(deg_to_rad(-40.0), deg_to_rad(30.0), deg_to_rad(30.0)), 1.0 - p)
				l_target = l_base.lerp(Vector3(deg_to_rad(-40.0), deg_to_rad(-30.0), deg_to_rad(-30.0)), 1.0 - p)
				wing_sweep = lerpf(0.12, 0.0, p)
				wing_flare = lerpf(0.40, 0.10, p)
				wing_lift = lerpf(0.28, 0.06, p)
		else:
			# Wide Diagonal / Horizontal Sweep (x1, c2, c4, d_x, d_z_crow_dash)
			var is_diag: bool = (attack_id == "c4" or attack_id == "d_x")
			var w_arm_x: float = -96.0 if is_diag else -68.0
			var a_arm_x_end: float = -48.0 if is_diag else -68.0
			var w_elb_x: float = 56.0 if is_diag else 62.0
			var a_elb_x: float = 52.0 if is_diag else 68.0
			if is_windup:
				root_pos = Vector3(0.0, -0.02, 0.0)
				pelvis_rot = Vector3(0.0, 0.16, 0.0)
				upper_rot = Vector3(-0.07, 0.58, 0.0)
				head_target = head_base + Vector3(0.04, -0.44, 0.0)
				r_target = Vector3(deg_to_rad(w_arm_x), deg_to_rad(46.0), deg_to_rad(22.0))
				r_etarget = Vector3(deg_to_rad(w_elb_x), deg_to_rad(16.0), deg_to_rad(-10.0))
				totsuka_target = Vector3(deg_to_rad(-10.0), deg_to_rad(12.0), deg_to_rad(-8.0))
				l_target = Vector3(deg_to_rad(-36.0), deg_to_rad(14.0), deg_to_rad(-18.0))
				l_etarget = Vector3(deg_to_rad(38.0), deg_to_rad(28.0), 0.0)
				l_leg_x = -0.18
				r_leg_x = 0.18
				l_knee_x = 0.40
				r_knee_x = 0.40
				wing_sweep = 0.14
				wing_flare = 0.28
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
				wing_sweep = 0.22
				wing_flare = 0.34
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
				wing_sweep = lerpf(0.18, 0.02, p)
				wing_flare = lerpf(0.28, 0.08, p)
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
		wing_sweep = 0.50
		wing_flare = 0.08 + sin(t * 22.0) * 0.07
		wing_lift = 0.06 + cos(t * 22.0) * 0.06
		wing_x_pitch = 0.04
		sode_flare = 0.12
	elif not on_floor:
		var air_beat: float = sin(t * 8.4)
		root_pos = Vector3(0.0, sin(t * 4.2) * 0.03, 0.0)
		root_rot = Vector3(0.12, 0.0, 0.0)
		pelvis_rot = Vector3(0.06, 0.10, 0.04)
		upper_rot = Vector3(0.08, -0.08, 0.0)
		head_target = head_base + Vector3(-0.14, 0.06, 0.0)
		r_target = Vector3(deg_to_rad(-36.0), deg_to_rad(22.0), deg_to_rad(30.0))
		r_etarget = Vector3(deg_to_rad(24.0), deg_to_rad(14.0), 0.0)
		totsuka_target = totsuka_base + Vector3(deg_to_rad(10.0), 0.0, 0.0)
		l_target = Vector3(deg_to_rad(-44.0), deg_to_rad(10.0), deg_to_rad(-24.0))
		l_etarget = Vector3(deg_to_rad(36.0), deg_to_rad(22.0), 0.0)
		yata_target = yata_base + Vector3(deg_to_rad(12.0), deg_to_rad(-16.0), 0.0)
		l_leg_x = -0.58
		l_knee_x = 0.95
		r_leg_x = 0.26
		r_knee_x = 0.36
		wing_sweep = 0.14 + air_beat * 0.08
		wing_flare = 0.32 + air_beat * 0.14
		wing_lift = 0.28 + cos(t * 8.4) * 0.14
		sode_flare = 0.14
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
		r_target = Vector3(deg_to_rad(18.0), deg_to_rad(24.0), deg_to_rad(26.0))
		r_etarget = Vector3(deg_to_rad(20.0), deg_to_rad(12.0), 0.0)
		totsuka_target = totsuka_base + Vector3(deg_to_rad(12.0), 0.0, 0.0)
		l_leg_x = -0.52
		l_knee_x = 0.42
		r_leg_x = 0.36
		r_knee_x = 0.56
		leg_splay_z = 0.06
		wing_sweep = 0.18
		wing_flare = 0.28
		wing_lift = 0.18
		sode_flare = 0.10
	elif is_guarding:
		root_pos = Vector3(0.0, 0.01, 0.0)
		root_rot = Vector3(-0.04, 0.0, 0.0)
		pelvis_dy = -0.01
		pelvis_rot = Vector3(0.04, 0.14, 0.0)
		upper_rot = Vector3(0.04, 0.32, 0.0)
		head_target = head_base + Vector3(0.06, -0.28, 0.0)
		l_target = Vector3(deg_to_rad(-46.0), deg_to_rad(22.0), deg_to_rad(-4.0))
		l_etarget = Vector3(deg_to_rad(48.0), deg_to_rad(52.0), 0.0)
		yata_target = Vector3(deg_to_rad(28.0), deg_to_rad(-74.0), 0.0)
		r_target = Vector3(deg_to_rad(-32.0), deg_to_rad(12.0), deg_to_rad(14.0))
		r_etarget = Vector3(deg_to_rad(-12.0), deg_to_rad(26.0), deg_to_rad(-8.0))
		totsuka_target = Vector3(deg_to_rad(-64.0), deg_to_rad(18.0), deg_to_rad(-24.0))
		l_leg_x = -0.26
		r_leg_x = 0.18
		l_knee_x = 0.54
		r_knee_x = 0.54
		leg_splay_z = 0.08
		wing_sweep = 0.0
		wing_flare = -0.28
		wing_lift = -0.08
		sode_flare = 0.08
	elif is_moving:
		var walk_spd: float = clampf(spd_ratio, 0.45, 1.25)
		var walk_s: float = sin(t * 7.6)
		var stride: float = walk_s * walk_spd
		var ph_l: float = -stride
		var ph_r: float = stride
		root_pos = Vector3(0.0, absf(walk_s) * 0.045 * spd_ratio, 0.0)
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
		wing_sweep = 0.12 * walk_spd
		wing_flare = 0.08 + cos(t * 7.6) * 0.08 * walk_spd
		wing_lift = 0.06 + sin(t * 15.2) * 0.08 * walk_spd
		sode_flare = 0.06
	elif state == STATE_CHARGING:
		var vib: float = sin(t * 42.0)
		root_pos = Vector3(vib * 0.012, 0.0, 0.0)
		root_rot = Vector3(0.06, 0.0, vib * 0.015)
		pelvis_dy = -0.01
		pelvis_rot = Vector3(0.04, 0.16, 0.0)
		upper_rot = Vector3(0.10, -0.24, 0.0)
		head_target = head_base + Vector3(-0.14, 0.20, 0.0)
		r_target = Vector3(deg_to_rad(14.0), deg_to_rad(28.0), deg_to_rad(30.0))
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
		wing_sweep = 0.14
		wing_flare = 0.38 + sin(t * 16.0) * 0.08
		wing_lift = 0.26 + cos(t * 16.0) * 0.06
		sode_flare = 0.16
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
		wing_sweep = 0.08
		wing_flare = 0.18
		wing_lift = 0.12
		sode_flare = 0.08

	if is_instance_valid(heart_core):
		heart_core.scale = Vector3(1.05 * heart_pulse, 1.25 * heart_pulse, 0.88 * heart_pulse)
		var hmat: StandardMaterial3D = heart_core.material_override as StandardMaterial3D
		if hmat != null:
			hmat.emission_energy_multiplier = heart_energy
	if is_instance_valid(pilot_root):
		var base_py: float = float(anim_parts.get("pilot_base_y", pilot_root.position.y))
		pilot_root.position.y = base_py + sin(t * 3.1) * 0.008

	if is_instance_valid(susanoo_root):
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
		yata_sigil.rotation.z = t * 0.48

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
				wbase.x + wing_sweep * 0.24 + wing_x_pitch,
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


static func _build_kabuto_dome(radius: float = 0.155, height: float = 0.165) -> ArrayMesh:
	var ckey := "kab:%.4f:%.4f" % [radius, height]
	if _kabuto_dome_cache.has(ckey):
		return _kabuto_dome_cache[ckey]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs: int = 14
	var rings: int = 6
	var grid: Array = []
	for ir in rings + 1:
		var t: float = float(ir) / float(rings)
		var phi: float = t * PI * 0.52
		var r: float = radius * cos(phi)
		var y: float = height * sin(phi) - 0.025
		var row := PackedVector3Array()
		for iseg in segs + 1:
			var a: float = (float(iseg) / float(segs)) * TAU
			var ridge: float = 1.0 + 0.04 * cos(a * 8.0)
			row.append(Vector3(sin(a) * r * ridge * 1.02, y, cos(a) * r * ridge * 1.08))
		grid.append(row)
	for ir in rings:
		for iseg in segs:
			var a: Vector3 = grid[ir][iseg]
			var b: Vector3 = grid[ir][iseg + 1]
			var c: Vector3 = grid[ir + 1][iseg + 1]
			var d: Vector3 = grid[ir + 1][iseg]
			st.set_uv(Vector2(float(iseg) / float(segs), float(ir) / float(rings))); st.add_vertex(a)
			st.set_uv(Vector2(float(iseg + 1) / float(segs), float(ir + 1) / float(rings))); st.add_vertex(c)
			st.set_uv(Vector2(float(iseg + 1) / float(segs), float(ir) / float(rings))); st.add_vertex(b)
			st.set_uv(Vector2(float(iseg) / float(segs), float(ir) / float(rings))); st.add_vertex(a)
			st.set_uv(Vector2(float(iseg) / float(segs), float(ir + 1) / float(rings))); st.add_vertex(d)
			st.set_uv(Vector2(float(iseg + 1) / float(segs), float(ir + 1) / float(rings))); st.add_vertex(c)
	st.generate_normals()
	var res := st.commit()
	_kabuto_dome_cache[ckey] = res
	return res


static func _build_helical_ribbon(
	length: float = 1.46,
	radius: float = 0.135,
	half_w: float = 0.035,
	turns: float = 2.2,
	phase_offset: float = 0.0
) -> ArrayMesh:
	var ckey := "hr:%.3f:%.3f:%.3f:%.2f:%.2f" % [length, radius, half_w, turns, phase_offset]
	if _helical_ribbon_cache.has(ckey):
		return _helical_ribbon_cache[ckey]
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
	_helical_ribbon_cache[ckey] = mesh
	return mesh
