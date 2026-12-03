extends RefCounted

# Kaido Stage 1 Awakening: Full Azure Dragon Form (Uo Uo no Mi / GetAmped Hell Kite homage)
# Complete sculpted Eastern Azure Dragon transformation (hide_human_body = true) built with
# RigMeshBuilder lofted organic tubes, curved horns, faceted dorsal crests, and swirling Homuragumo.

const MB := preload("res://scripts/rig/rig_mesh_builder.gd")


static func build(root: Node3D, _rig: Node, _form_id: String, _accent_col: Color, _accessory_id: int) -> Dictionary:
	var chains: Array = []
	var orbiters: Array = []
	var anim_parts: Dictionary = {}

	# --- Reference Palette (ref_kaido_dragon.png & VISUAL_SPEC 2-2) ---
	var col_cobalt := Color.html("#0C2E6B")
	var col_azure := Color.html("#1E6FD9")
	var col_spec := Color.html("#5ED8FF")
	var col_ivory := Color.html("#F2E4C6")
	var col_ivory_sh := Color.html("#B8A27E")
	var col_indigo := Color.html("#161B33")
	var col_indigo_rim := Color.html("#3A4E8C")
	var col_whisker := Color.html("#A8FFF0")

	var flame_noise_tex: Texture2D = MB.load_cached_texture(MB.FLAME_WISPS_NOISE_PATH)
	var scale_mat: ShaderMaterial = MB.make_scale_mat(
		col_azure,
		col_cobalt,
		col_spec,
		9.0,
		0.018,
		Color(0.03, 0.07, 0.16, 1.0)
	)
	if flame_noise_tex != null:
		scale_mat.set_shader_parameter("noise_tex", flame_noise_tex)
		scale_mat.set_shader_parameter("use_noise_tex", 1.0)
	scale_mat.set_shader_parameter("jade_sheen", 0.70)
	var belly_mat: ShaderMaterial = MB.make_cel_mat(
		col_ivory,
		col_ivory_sh,
		Color(1.0, 0.98, 0.92),
		0.22,
		0.014,
		Color(0.14, 0.11, 0.09, 1.0),
		0.14
	)
	var mane_mat: ShaderMaterial = MB.make_cel_mat(
		col_indigo,
		Color(0.05, 0.06, 0.13),
		col_indigo_rim,
		0.62,
		0.014,
		Color(0.03, 0.03, 0.07, 1.0),
		0.10
	)
	var fin_mat: ShaderMaterial = MB.make_cel_mat(
		col_indigo,
		col_cobalt,
		col_spec,
		0.55,
		0.012,
		Color(0.03, 0.05, 0.12, 1.0),
		0.12
	)
	var ivory_mat: ShaderMaterial = MB.make_cel_mat(
		col_ivory,
		col_ivory_sh,
		Color(1.0, 0.98, 0.90),
		0.25,
		0.014,
		Color(0.16, 0.12, 0.08, 1.0),
		0.16
	)
	var mouth_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.42, 0.08, 0.12),
		Color(0.92, 0.26, 0.14),
		0.24,
		0.008
	)
	var pupil_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.04, 0.02, 0.02),
		Color(0.22, 0.05, 0.02),
		0.08,
		0.0
	)
	var eye_mat: StandardMaterial3D = MB.make_glow_mat(
		Color(1.0, 0.86, 0.16),
		2.8,
		1.0,
		0.008
	)
	var whisker_mat: StandardMaterial3D = MB.make_glow_mat(
		col_whisker,
		2.4,
		1.0,
		0.0
	)
	# Homuragumo dark soot interior + fiery orange-gold rim! (duplicate immutable cache for safe uniforms & per-fighter hit-flash)
	var cloud_mat: ShaderMaterial = MB.make_homuragumo_mat(
		Color.html("#241716"),
		Color.html("#FF6A1A"),
		Color.html("#FFD059"),
		2.0,
		2.8
	).duplicate(false) as ShaderMaterial
	if flame_noise_tex != null:
		cloud_mat.set_shader_parameter("noise_tex", flame_noise_tex)
		cloud_mat.set_shader_parameter("use_noise_tex", 1.0)
	cloud_mat.set_shader_parameter("swirl_scale", 1.25)
	cloud_mat.set_shader_parameter("cel_rim_sharpness", 0.76)
	var breath_mat: ShaderMaterial = MB.make_aura_mat(
		Color(1.0, 0.55, 0.08),
		Color(1.0, 0.95, 0.65),
		0.85,
		2.6,
		4.0,
		8.0
	)
	var breath_inner_mat: StandardMaterial3D = MB.make_glow_mat(
		Color(1.0, 0.94, 0.68),
		3.4,
		0.95,
		0.0
	)

	# --- Root Dragon Carriage (centered near y = 0.0, facing +Z) ---
	var dragon_root := Node3D.new()
	dragon_root.name = "KaidoAzureDragonRoot"
	root.add_child(dragon_root)
	anim_parts["dragon_root"] = dragon_root

	# =========================================================================
	# 1. MUSCULAR CHEST CORE + GOLDEN BELLY PLATES + SHOULDER MANE
	# =========================================================================
	var chest_pts := PackedVector3Array([
		Vector3(0.0, 0.01, -0.24),
		Vector3(0.0, 0.03, -0.06),
		Vector3(0.0, 0.06, 0.12),
		Vector3(0.0, 0.07, 0.29),
	])
	var chest_rads := PackedFloat32Array([0.30, 0.34, 0.33, 0.27])
	var chest_mesh: ArrayMesh = MB.build_lofted_tube(chest_pts, chest_rads, 14, true, true, Vector2(1.10, 0.95))
	MB.add_mesh(dragon_root, chest_mesh, scale_mat)

	# Curved golden chest belly scutes (4 overlapping ventral armor plates)
	for ci in 4:
		var cz: float = -0.16 + float(ci) * 0.135
		var cy: float = -0.235 + float(ci) * 0.022
		var cw: float = 0.21 + sin(float(ci) * 0.85) * 0.03
		var scute_pts := PackedVector3Array([
			Vector3(-cw, cy + 0.09, cz),
			Vector3(-cw * 0.52, cy + 0.02, cz + 0.02),
			Vector3(0.0, cy, cz + 0.03),
			Vector3(cw * 0.52, cy + 0.02, cz + 0.02),
			Vector3(cw, cy + 0.09, cz),
		])
		var scute_rads := PackedFloat32Array([0.024, 0.056, 0.068, 0.056, 0.024])
		var scute_mesh: ArrayMesh = MB.build_lofted_tube(scute_pts, scute_rads, 8, true, true, Vector2(1.15, 0.65))
		MB.add_mesh(dragon_root, scute_mesh, belly_mat)

	# Shoulder dorsal fin crest + fiery mantle tufts
	var chest_fin: ArrayMesh = MB.build_faceted_shard(0.32, 0.068, 6, 0.28)
	MB.add_mesh(dragon_root, chest_fin, fin_mat, Vector3(0.0, 0.32, -0.02), Vector3(-36.0, 0.0, 0.0))
	for side_val in [-1.0, 1.0]:
		var side: float = float(side_val)
		var sh_flame: ArrayMesh = MB.build_curved_horn(0.38, 0.072, 0.010, side * 0.14, -0.18, 7, 8)
		MB.add_mesh(dragon_root, sh_flame, mane_mat, Vector3(side * 0.22, 0.20, 0.08), Vector3(-42.0, 0.0, -side * 28.0))

	# =========================================================================
	# 2. S-CURVED ARTICULATED NECK (3 JOINTS) -> HEAD_PIVOT (y ~ 0.65, z ~ 0.88)
	# =========================================================================
	var neck_0 := Node3D.new()
	neck_0.name = "DragonNeck0"
	neck_0.position = Vector3(0.0, 0.06, 0.25)
	dragon_root.add_child(neck_0)
	_build_neck_segment(
		neck_0,
		PackedVector3Array([
			Vector3(0.0, -0.03, -0.06),
			Vector3(0.0, 0.08, 0.05),
			Vector3(0.0, 0.17, 0.15),
			Vector3(0.0, 0.25, 0.23),
		]),
		PackedFloat32Array([0.275, 0.25, 0.23, 0.215]),
		scale_mat, belly_mat, mane_mat, fin_mat, 1.0
	)

	var neck_1 := Node3D.new()
	neck_1.name = "DragonNeck1"
	neck_1.position = Vector3(0.0, 0.23, 0.21)
	neck_0.add_child(neck_1)
	_build_neck_segment(
		neck_1,
		PackedVector3Array([
			Vector3(0.0, -0.04, -0.04),
			Vector3(0.0, 0.08, 0.06),
			Vector3(0.0, 0.17, 0.15),
			Vector3(0.0, 0.25, 0.24),
		]),
		PackedFloat32Array([0.22, 0.205, 0.195, 0.185]),
		scale_mat, belly_mat, mane_mat, fin_mat, 0.90
	)

	var neck_2 := Node3D.new()
	neck_2.name = "DragonNeck2"
	neck_2.position = Vector3(0.0, 0.23, 0.22)
	neck_1.add_child(neck_2)
	_build_neck_segment(
		neck_2,
		PackedVector3Array([
			Vector3(0.0, -0.04, -0.04),
			Vector3(0.0, 0.05, 0.05),
			Vector3(0.0, 0.11, 0.14),
			Vector3(0.0, 0.14, 0.22),
		]),
		PackedFloat32Array([0.19, 0.188, 0.182, 0.172]),
		scale_mat, belly_mat, mane_mat, fin_mat, 0.82
	)

	anim_parts["neck_0"] = neck_0
	anim_parts["neck_1"] = neck_1
	anim_parts["neck_2"] = neck_2

	# =========================================================================
	# 3. SCULPTED AZURE DRAGON HEAD (ZERO BOXMESH!)
	# =========================================================================
	var head_pivot := Node3D.new()
	head_pivot.name = "DragonHeadPivot"
	head_pivot.position = Vector3(0.0, 0.13, 0.20)
	neck_2.add_child(head_pivot)
	anim_parts["head_pivot"] = head_pivot

	# Upper skull + tapered dragon snout (oval aspect_xy = (1.18, 0.82))
	var skull_pts := PackedVector3Array([
		Vector3(0.0, 0.05, -0.10),
		Vector3(0.0, 0.10, 0.04),
		Vector3(0.0, 0.09, 0.18),
		Vector3(0.0, 0.04, 0.34),
		Vector3(0.0, 0.045, 0.49),
		Vector3(0.0, 0.015, 0.59),
	])
	var skull_rads := PackedFloat32Array([0.165, 0.235, 0.205, 0.155, 0.145, 0.092])
	var skull_mesh: ArrayMesh = MB.build_lofted_tube(skull_pts, skull_rads, 14, true, true, Vector2(1.18, 0.82))
	MB.add_mesh(head_pivot, skull_mesh, scale_mat)

	# Sculpted upper lip / muzzle ridge + dark inner palate
	var palate_pts := PackedVector3Array([
		Vector3(0.0, -0.02, 0.04),
		Vector3(0.0, -0.03, 0.28),
		Vector3(0.0, -0.025, 0.48),
	])
	var palate_rads := PackedFloat32Array([0.13, 0.11, 0.075])
	var palate_mesh: ArrayMesh = MB.build_lofted_tube(palate_pts, palate_rads, 10, true, true, Vector2(1.22, 0.35))
	MB.add_mesh(head_pivot, palate_mesh, mouth_mat)

	# Nasal bridge dorsal crest + snout tip horn
	var nose_crest: ArrayMesh = MB.build_faceted_shard(0.18, 0.042, 6, 0.32)
	MB.add_mesh(head_pivot, nose_crest, fin_mat, Vector3(0.0, 0.15, 0.36), Vector3(-48.0, 0.0, 0.0))
	var crown_crest: ArrayMesh = MB.build_faceted_shard(0.24, 0.050, 6, 0.30)
	MB.add_mesh(head_pivot, crown_crest, fin_mat, Vector3(0.0, 0.24, 0.06), Vector3(-40.0, 0.0, 0.0))

	# Symmetric facial features: nostrils, fierce brows, golden eyes, cheek crests, fangs, antlers, whiskers
	var whiskers: Array = []
	for side_val in [-1.0, 1.0]:
		var side: float = float(side_val)

		# Flared dragon nostril ridge + dark nostril pit
		MB.add_sphere(head_pivot, 0.056, Vector3(side * 0.105, 0.072, 0.465), scale_mat, Vector3(0.92, 0.85, 1.38))
		MB.add_sphere(head_pivot, 0.022, Vector3(side * 0.128, 0.068, 0.505), pupil_mat, Vector3(0.75, 0.65, 1.2))

		# Fierce swept brow ridge (curved horn arching over eye)
		var brow_mesh: ArrayMesh = MB.build_curved_horn(0.30, 0.048, 0.012, side * 0.06, -0.10, 7, 8)
		MB.add_mesh(head_pivot, brow_mesh, scale_mat, Vector3(side * 0.11, 0.135, 0.30), Vector3(-72.0, side * 14.0, -side * 22.0))
		var brow_fin: ArrayMesh = MB.build_curved_horn(0.24, 0.026, 0.006, side * 0.05, -0.08, 6, 6)
		MB.add_mesh(head_pivot, brow_fin, fin_mat, Vector3(side * 0.14, 0.165, 0.24), Vector3(-66.0, side * 16.0, -side * 28.0))

		# Swept malar / cheekbone crest framing jaw hinge
		var cheek_crest: ArrayMesh = MB.build_curved_horn(0.28, 0.050, 0.010, side * 0.08, -0.12, 7, 8)
		MB.add_mesh(head_pivot, cheek_crest, scale_mat, Vector3(side * 0.19, 0.00, 0.14), Vector3(-86.0, side * 18.0, -side * 16.0))

		# Fierce glowing golden eye + vertical draconic slit pupil
		var eye_mi: MeshInstance3D = MB.add_sphere(
			head_pivot, 0.064,
			Vector3(side * 0.162, 0.098, 0.225),
			eye_mat,
			Vector3(0.74, 0.84, 1.24)
		)
		eye_mi.rotation_degrees = Vector3(6.0, side * 24.0, -side * 10.0)
		var pupil_mi: MeshInstance3D = MB.add_sphere(
			head_pivot, 0.036,
			Vector3(side * 0.195, 0.098, 0.245),
			pupil_mat,
			Vector3(0.22, 1.22, 0.30)
		)
		pupil_mi.rotation_degrees = Vector3(6.0, side * 24.0, -side * 10.0)
		var eye_flare: ArrayMesh = MB.build_curved_horn(0.18, 0.015, 0.002, side * 0.03, 0.03, 5, 6)
		MB.add_mesh(head_pivot, eye_flare, eye_mat, Vector3(side * 0.175, 0.104, 0.205), Vector3(-78.0, side * 24.0, -side * 18.0))

		# Curved ivory upper saber fangs + sharp mid-jaw fang
		var main_fang: ArrayMesh = MB.build_curved_horn(0.155, 0.026, 0.004, side * 0.012, -0.025, 6, 8)
		MB.add_mesh(head_pivot, main_fang, ivory_mat, Vector3(side * 0.105, -0.022, 0.445), Vector3(172.0, 0.0, side * 8.0))
		var side_fang: ArrayMesh = MB.build_curved_horn(0.095, 0.018, 0.004, 0.0, -0.014, 5, 6)
		MB.add_mesh(head_pivot, side_fang, ivory_mat, Vector3(side * 0.130, -0.025, 0.31), Vector3(174.0, 0.0, side * 10.0))

		# Majestic branching curved deer-antler horns (main beam + 2 tines each side)
		var antler_root := Node3D.new()
		antler_root.name = "Antler_%s" % ("R" if side > 0.0 else "L")
		antler_root.position = Vector3(side * 0.135, 0.195, 0.01)
		antler_root.rotation_degrees = Vector3(-34.0, 0.0, -side * 22.0)
		head_pivot.add_child(antler_root)

		var collar_mesh: ArrayMesh = MB.build_band_ring(0.056, 0.056, 0.048, 0.014, 14)
		MB.add_mesh(antler_root, collar_mesh, belly_mat, Vector3(0.0, 0.02, 0.0))

		var main_antler: ArrayMesh = MB.build_curved_horn(0.88, 0.058, 0.010, side * 0.16, -0.24, 10, 10)
		MB.add_mesh(antler_root, main_antler, ivory_mat)

		# Lower forward/outward tine
		var tine_1: ArrayMesh = MB.build_curved_horn(0.36, 0.032, 0.007, side * 0.10, 0.12, 7, 8)
		MB.add_mesh(antler_root, tine_1, ivory_mat, Vector3(side * 0.11, 0.34, -0.04), Vector3(26.0, 0.0, -side * 34.0))

		# Upper sweeping crown tine
		var tine_2: ArrayMesh = MB.build_curved_horn(0.30, 0.026, 0.006, side * 0.08, -0.06, 7, 8)
		MB.add_mesh(antler_root, tine_2, ivory_mat, Vector3(side * 0.15, 0.58, -0.11), Vector3(-16.0, 0.0, -side * 24.0))

		# Smooth 16-point sinuous Eastern Dragon whisker (S-curve silk arc, 2.2x head length!)
		var whisker_pivot := Node3D.new()
		whisker_pivot.name = "Whisker_%s" % ("R" if side > 0.0 else "L")
		whisker_pivot.position = Vector3(side * 0.135, 0.020, 0.485)
		head_pivot.add_child(whisker_pivot)
		var w_pts := PackedVector3Array()
		var w_rads := PackedFloat32Array()
		var w_sheath := PackedFloat32Array()
		for wi in 16:
			var wu: float = float(wi) / 15.0
			var wx: float = side * sin(wu * PI * 0.72) * 0.92 + side * wu * 0.12
			var wy: float = -sin(wu * PI * 1.15) * 0.16 + pow(wu, 1.8) * 0.42
			var wz: float = sin(wu * PI * 0.45) * 0.14 - pow(wu, 1.3) * 0.96
			w_pts.append(Vector3(wx, wy, wz))
			var wr: float = maxf(0.003, 0.020 * (1.0 - pow(wu, 0.85) * 0.85))
			w_rads.append(wr)
			w_sheath.append(wr * 3.4 * sin(clampf(wu, 0.06, 0.96) * PI))
		var w_mesh: ArrayMesh = MB.build_lofted_tube(w_pts, w_rads, 8, true, true)
		MB.add_mesh(whisker_pivot, w_mesh, whisker_mat)
		MB.add_mesh(whisker_pivot, MB.build_ribbon_strip(w_pts, w_sheath, true, false), breath_mat)
		var barbel_pts := PackedVector3Array([
			Vector3(0.0, -0.04, -0.02),
			Vector3(side * 0.18, -0.10, -0.14),
			Vector3(side * 0.34, -0.04, -0.32),
		])
		MB.add_mesh(whisker_pivot, MB.build_lofted_tube(barbel_pts, PackedFloat32Array([0.011, 0.008, 0.002]), 6, true, true), whisker_mat)
		whisker_pivot.set_meta("side", side)
		whiskers.append(whisker_pivot)

	anim_parts["whiskers"] = whiskers

	# Fiery Mane Collar Ruff + Central Dorsal Crown Crest framing back & sides of skull
	for mi in 9:
		var ang: float = lerpf(-1.95, 1.95, float(mi) / 8.0)
		var mx: float = sin(ang) * 0.21
		var my: float = cos(ang) * 0.19 + 0.05
		var mz: float = -0.06 - absf(sin(ang)) * 0.04
		var m_len: float = 0.44 - absf(sin(ang)) * 0.09
		var mane_lock: ArrayMesh = MB.build_curved_horn(m_len, 0.064, 0.010, sin(ang) * 0.10, -0.18, 7, 8)
		MB.add_mesh(
			head_pivot, mane_lock, mane_mat,
			Vector3(mx, my, mz),
			Vector3(-56.0, 0.0, -rad_to_deg(ang) * 0.48)
		)
	for ci_m in 3:
		var c_off: float = float(ci_m - 1) * 0.055
		var crown_mane: ArrayMesh = MB.build_curved_horn(0.46 - absf(c_off) * 1.1, 0.048, 0.008, c_off * 0.4, -0.14, 7, 7)
		MB.add_mesh(head_pivot, crown_mane, mane_mat, Vector3(c_off, 0.23, -0.05), Vector3(-68.0, 0.0, -c_off * 90.0))

	# --- Articulated Lower Jaw + Lower Fangs + Chin Goatee ---
	var jaw_pivot := Node3D.new()
	jaw_pivot.name = "DragonJawPivot"
	jaw_pivot.position = Vector3(0.0, -0.055, 0.08)
	jaw_pivot.rotation_degrees = Vector3(10.0, 0.0, 0.0)
	head_pivot.add_child(jaw_pivot)
	anim_parts["jaw_pivot"] = jaw_pivot

	var jaw_pts := PackedVector3Array([
		Vector3(0.0, -0.01, -0.04),
		Vector3(0.0, -0.032, 0.12),
		Vector3(0.0, -0.038, 0.28),
		Vector3(0.0, -0.028, 0.43),
	])
	var jaw_rads := PackedFloat32Array([0.145, 0.128, 0.098, 0.062])
	var jaw_belly_mesh: ArrayMesh = MB.build_lofted_tube(jaw_pts, jaw_rads, 12, true, true, Vector2(1.22, 0.56))
	MB.add_mesh(jaw_pivot, jaw_belly_mesh, belly_mat)

	var jaw_rim_pts := PackedVector3Array([
		Vector3(0.0, 0.008, 0.02),
		Vector3(0.0, -0.006, 0.22),
		Vector3(0.0, -0.004, 0.41),
	])
	var jaw_rim_rads := PackedFloat32Array([0.138, 0.108, 0.064])
	var jaw_rim_mesh: ArrayMesh = MB.build_lofted_tube(jaw_rim_pts, jaw_rim_rads, 10, true, true, Vector2(1.20, 0.36))
	MB.add_mesh(jaw_pivot, jaw_rim_mesh, scale_mat)

	# Dragon tongue inside lower jaw
	var tongue_pts := PackedVector3Array([
		Vector3(0.0, 0.01, 0.04),
		Vector3(0.0, 0.018, 0.20),
		Vector3(0.0, 0.005, 0.35),
	])
	var tongue_rads := PackedFloat32Array([0.075, 0.062, 0.024])
	var tongue_mesh: ArrayMesh = MB.build_lofted_tube(tongue_pts, tongue_rads, 8, true, true, Vector2(1.25, 0.35))
	MB.add_mesh(jaw_pivot, tongue_mesh, mouth_mat)

	# Lower ivory fangs + fiery chin goatee beard
	for side_val in [-1.0, 1.0]:
		var side: float = float(side_val)
		var l_fang: ArrayMesh = MB.build_curved_horn(0.115, 0.021, 0.004, side * 0.008, -0.018, 5, 6)
		MB.add_mesh(jaw_pivot, l_fang, ivory_mat, Vector3(side * 0.072, 0.005, 0.36), Vector3(-8.0, 0.0, -side * 10.0))
		var l_side_fang: ArrayMesh = MB.build_curved_horn(0.075, 0.015, 0.003, 0.0, -0.010, 5, 6)
		MB.add_mesh(jaw_pivot, l_side_fang, ivory_mat, Vector3(side * 0.105, 0.004, 0.24), Vector3(-6.0, 0.0, -side * 12.0))

		var chin_tuft: ArrayMesh = MB.build_curved_horn(0.24, 0.036, 0.006, side * 0.06, -0.08, 6, 7)
		MB.add_mesh(jaw_pivot, chin_tuft, mane_mat, Vector3(side * 0.055, -0.055, 0.30), Vector3(-135.0, 0.0, side * 18.0))
	var center_beard: ArrayMesh = MB.build_curved_horn(0.32, 0.044, 0.007, 0.0, -0.10, 7, 8)
	MB.add_mesh(jaw_pivot, center_beard, mane_mat, Vector3(0.0, -0.062, 0.34), Vector3(-130.0, 0.0, 0.0))

	# --- Boro Breath Glowing Throat/Mouth Core (Crisp Cel Flame Fangs, ZERO C-grade hula-hoop toruses!) ---
	var breath_core := Node3D.new()
	breath_core.name = "BoroBreathCore"
	breath_core.position = Vector3(0.0, -0.03, 0.28)
	breath_core.scale = Vector3.ONE * 0.04
	breath_core.visible = false
	head_pivot.add_child(breath_core)
	MB.add_sphere(breath_core, 0.15, Vector3.ZERO, breath_mat)
	MB.add_sphere(breath_core, 0.09, Vector3.ZERO, breath_inner_mat)
	var b_fang: ArrayMesh = MB.build_faceted_shard(0.32, 0.052, 5, 0.34)
	for bi in 4:
		var bang: float = float(bi) * (TAU * 0.25) + 0.35
		MB.add_mesh(
			breath_core,
			b_fang,
			breath_mat,
			Vector3(cos(bang) * 0.08, sin(bang) * 0.08, 0.04),
			Vector3(64.0, rad_to_deg(bang), 18.0)
		)
	anim_parts["breath_core"] = breath_core

	# =========================================================================
	# 4. 10-SEGMENT ARTICULATED SERPENTINE DRAGON BODY & TAIL + FLAME TUFT
	# =========================================================================
	var tail_root_pivot := Node3D.new()
	tail_root_pivot.name = "DragonTailRoot"
	tail_root_pivot.position = Vector3(0.0, 0.02, -0.18)
	dragon_root.add_child(tail_root_pivot)
	anim_parts["tail_root_pivot"] = tail_root_pivot

	var tail_nodes: Array = []
	var tail_rots: Array = []
	var parent_seg: Node3D = tail_root_pivot
	var hind_hip_parent: Node3D = tail_root_pivot

	for si in 10:
		var u0: float = float(si) / 9.0
		var u1: float = minf(1.0, float(si + 1) / 9.0)
		var r_front: float = lerpf(0.32, 0.056, pow(u0, 0.88))
		var r_back: float = lerpf(0.285, 0.044, pow(u1, 0.90))
		var seg_len: float = lerpf(0.34, 0.25, u0)

		var jp := Node3D.new()
		jp.name = "DragonBodySeg_%d" % si
		jp.position = Vector3.ZERO if si == 0 else Vector3(0.0, 0.0, -lerpf(0.34, 0.25, float(si - 1) / 9.0))
		# Classic S-curve serpentine posture (arch up over waist, sweep down, curl up at tail)
		var pitch_deg: float = -6.0 + sin(float(si) * 0.82) * 14.0
		if si >= 7:
			pitch_deg += 10.0
		var yaw_deg: float = cos(float(si) * 0.72) * 11.0
		var base_rot := Vector3(deg_to_rad(pitch_deg), deg_to_rad(yaw_deg), 0.0)
		jp.rotation = base_rot
		parent_seg.add_child(jp)

		# Smooth overlapping lofted scale segment
		var seg_pts := PackedVector3Array([
			Vector3(0.0, 0.0, 0.06),
			Vector3(0.0, 0.008, -seg_len * 0.35),
			Vector3(0.0, 0.004, -seg_len * 0.72),
			Vector3(0.0, 0.0, -seg_len - 0.05),
		])
		var seg_rads := PackedFloat32Array([
			r_front * 0.96,
			lerpf(r_front, r_back, 0.32) * 1.03,
			lerpf(r_front, r_back, 0.70),
			r_back * 0.94,
		])
		var seg_mesh: ArrayMesh = MB.build_lofted_tube(seg_pts, seg_rads, 12, true, true, Vector2(1.06, 0.94))
		MB.add_mesh(jp, seg_mesh, scale_mat)

		# Curved golden belly scute ridge along the underside of the segment
		var r_mid: float = (r_front + r_back) * 0.5
		var b_pts := PackedVector3Array([
			Vector3(0.0, -r_front * 0.78, 0.04),
			Vector3(0.0, -r_mid * 0.88, -seg_len * 0.35),
			Vector3(0.0, -r_mid * 0.86, -seg_len * 0.72),
			Vector3(0.0, -r_back * 0.76, -seg_len - 0.03),
		])
		var b_rads := PackedFloat32Array([r_front * 0.50, r_mid * 0.56, r_mid * 0.52, r_back * 0.48])
		var b_mesh: ArrayMesh = MB.build_lofted_tube(b_pts, b_rads, 8, true, true, Vector2(1.42, 0.42))
		MB.add_mesh(jp, b_mesh, belly_mat)

		# Sharp turquoise dorsal fin crest
		var fin_len: float = maxf(0.11, r_mid * 1.25)
		var fin_rad: float = maxf(0.022, r_mid * 0.23)
		var fin_mesh: ArrayMesh = MB.build_faceted_shard(fin_len, fin_rad, 6, 0.28)
		MB.add_mesh(jp, fin_mesh, fin_mat, Vector3(0.0, r_mid * 0.86, -seg_len * 0.45), Vector3(-38.0, 0.0, 0.0))

		# Upper back fiery ridge tufts on first 3 torso segments
		if si < 3:
			var back_mane: ArrayMesh = MB.build_curved_horn(0.26 - float(si) * 0.04, 0.048 - float(si) * 0.008, 0.008, 0.0, -0.12, 6, 7)
			MB.add_mesh(jp, back_mane, mane_mat, Vector3(0.0, r_mid * 0.90, -seg_len * 0.22), Vector3(-48.0, 0.0, 0.0))

		# Dramatic dark indigo tail tuft at tip (si == 9)
		if si == 9:
			var tuft_root := Node3D.new()
			tuft_root.name = "DragonTailFlameTuft"
			tuft_root.position = Vector3(0.0, 0.0, -seg_len)
			jp.add_child(tuft_root)
			var core_tuft: ArrayMesh = MB.build_curved_horn(0.66, 0.096, 0.008, 0.08, -0.24, 8, 10)
			MB.add_mesh(tuft_root, core_tuft, mane_mat, Vector3.ZERO, Vector3(-86.0, 0.0, 0.0))
			for fi in 7:
				var fang: float = (float(fi) / 7.0) * TAU
				var f_len: float = 0.52 + 0.10 * sin(float(fi) * 1.7)
				var f_horn: ArrayMesh = MB.build_curved_horn(f_len, 0.058, 0.007, cos(fang) * 0.16, -0.18, 7, 8)
				MB.add_mesh(
					tuft_root, f_horn, mane_mat,
					Vector3(cos(fang) * 0.032, sin(fang) * 0.032, -0.02),
					Vector3(-82.0 + sin(fang) * 18.0, cos(fang) * 20.0, 0.0)
				)

		if si == 3:
			hind_hip_parent = jp

		tail_nodes.append(jp)
		tail_rots.append(base_rot)
		parent_seg = jp

	# Driven directly per-state in animate() via tail_nodes + tail_rots
	anim_parts["tail_nodes"] = tail_nodes
	anim_parts["tail_rots"] = tail_rots

	# =========================================================================
	# 5. FOUR ARTICULATED DRAGON LIMBS (2 FRONT ARMS + 2 HIND LEGS)
	# =========================================================================
	for side_val in [-1.0, 1.0]:
		var side: float = float(side_val)
		var tag: String = "r" if side > 0.0 else "l"

		# --- Front Dragon Arm (muscular shoulder + forearm + 4 curved claws + wrist flame tuft) ---
		var f_arm := Node3D.new()
		f_arm.name = "DragonFrontArm_%s" % tag
		f_arm.position = Vector3(side * 0.34, -0.04, 0.16)
		dragon_root.add_child(f_arm)

		var u_pts := PackedVector3Array([
			Vector3(-side * 0.04, 0.04, -0.02),
			Vector3(side * 0.10, -0.08, 0.06),
			Vector3(side * 0.18, -0.20, 0.14),
		])
		var u_rads := PackedFloat32Array([0.138, 0.112, 0.095])
		MB.add_mesh(f_arm, MB.build_lofted_tube(u_pts, u_rads, 10, true, true), scale_mat)

		# Elbow flame tuft streaming backward
		for efi in 3:
			var ef_mesh: ArrayMesh = MB.build_curved_horn(0.24 - float(efi) * 0.03, 0.042, 0.007, side * 0.06, -0.10, 6, 7)
			MB.add_mesh(
				f_arm, ef_mesh, mane_mat,
				Vector3(side * 0.18, -0.18 + (float(efi) - 1.0) * 0.04, 0.10),
				Vector3(-74.0 + float(efi) * 8.0, 0.0, -side * 20.0)
			)

		var f_fore := Node3D.new()
		f_fore.name = "DragonFrontFore_%s" % tag
		f_fore.position = Vector3(side * 0.18, -0.20, 0.14)
		f_arm.add_child(f_fore)

		var fa_pts := PackedVector3Array([
			Vector3(0.0, 0.02, -0.02),
			Vector3(side * 0.03, -0.06, 0.14),
			Vector3(side * 0.02, -0.09, 0.30),
		])
		var fa_rads := PackedFloat32Array([0.094, 0.082, 0.072])
		MB.add_mesh(f_fore, MB.build_lofted_tube(fa_pts, fa_rads, 10, true, true), scale_mat)

		# Wrist flame ruff
		for wfi in 2:
			var wf_mesh: ArrayMesh = MB.build_curved_horn(0.20, 0.034, 0.006, side * 0.05, -0.08, 6, 6)
			MB.add_mesh(f_fore, wf_mesh, mane_mat, Vector3(side * 0.06, -0.06 + float(wfi) * 0.04, 0.22), Vector3(-68.0, 0.0, -side * 24.0))

		# Palm & 4 Curved Cream-Ivory Razor Claws (3 forward talons + 1 inner dewclaw)
		var f_hand := Node3D.new()
		f_hand.position = Vector3(side * 0.02, -0.09, 0.31)
		f_fore.add_child(f_hand)
		_build_dragon_claw_hand(f_hand, side, scale_mat, ivory_mat, 1.0)

		anim_parts["front_arm_" + tag] = f_arm
		anim_parts["front_fore_" + tag] = f_fore

		# --- Hind Dragon Leg (anchored to mid-body segment so it moves organically with coils) ---
		var h_leg := Node3D.new()
		h_leg.name = "DragonHindLeg_%s" % tag
		h_leg.position = Vector3(side * 0.22, -0.06, -0.14)
		hind_hip_parent.add_child(h_leg)

		var ht_pts := PackedVector3Array([
			Vector3(-side * 0.03, 0.03, 0.02),
			Vector3(side * 0.10, -0.11, -0.06),
			Vector3(side * 0.14, -0.24, -0.10),
			Vector3(side * 0.12, -0.34, 0.06),
		])
		var ht_rads := PackedFloat32Array([0.13, 0.105, 0.085, 0.068])
		MB.add_mesh(h_leg, MB.build_lofted_tube(ht_pts, ht_rads, 10, true, true), scale_mat)

		# Hock dark indigo mane tuft
		for hfi in 2:
			var hf_mesh: ArrayMesh = MB.build_curved_horn(0.22, 0.036, 0.006, side * 0.05, -0.09, 6, 7)
			MB.add_mesh(h_leg, hf_mesh, mane_mat, Vector3(side * 0.15, -0.24 + float(hfi) * 0.04, -0.12), Vector3(-78.0, 0.0, -side * 18.0))

		var h_foot := Node3D.new()
		h_foot.position = Vector3(side * 0.12, -0.35, 0.08)
		h_leg.add_child(h_foot)
		_build_dragon_claw_hand(h_foot, side, scale_mat, ivory_mat, 0.88)

		anim_parts["hind_leg_" + tag] = h_leg

	# =========================================================================
	# 6. SWIRLING HOMURAGUMO (BILLOWING DARK-SOOT CLOUD PUFFS W/ FIRE RIMS!)
	# =========================================================================
	for side_val in [-1.0, 1.0]:
		var side: float = float(side_val)
		var tag: String = "r" if side > 0.0 else "l"
		var ribbon := Node3D.new()
		ribbon.name = "HomuragumoRibbon_%s" % tag
		dragon_root.add_child(ribbon)

		# Sculpted organic curling flame-cloud clusters trailing cleanly from front shoulders & mid flanks!
		var cloud_anchors: Array = [
			[Vector3(side * 0.44, 0.14, 0.24), 0.145],
			[Vector3(side * 0.56, 0.22, -0.02), 0.175],
			[Vector3(side * 0.50, 0.18, -0.34), 0.160],
			[Vector3(side * 0.38, 0.08, -0.72), 0.140],
			[Vector3(side * 0.28, -0.02, -1.14), 0.115],
		]
		var cloud_pts := PackedVector3Array()
		var cloud_wids := PackedFloat32Array()
		for ci in cloud_anchors.size():
			var ca: Array = cloud_anchors[ci] as Array
			var c_pos := ca[0] as Vector3
			var c_rad := float(ca[1])
			MB.build_cloud_puff(ribbon, cloud_mat, c_pos, c_rad, 5, float(ci) * 1.7 + side * 0.9)
			cloud_pts.append(c_pos + Vector3(side * 0.04, 0.03, 0.0))
			cloud_wids.append(c_rad * 1.45)
		MB.add_mesh(ribbon, MB.build_ribbon_strip(cloud_pts, cloud_wids, true, true), cloud_mat)

		anim_parts["cloud_ribbon_" + tag] = ribbon

	return {
		"hide_human_body": true,
		"rig_scale": 1.72,
		"hover_y": 0.72,
		"chains": chains,
		"orbiters": orbiters,
		"anim_parts": anim_parts,
		"palette": {},
		"custom_animate": animate,
	}


static func _build_neck_segment(
	parent: Node3D,
	pts: PackedVector3Array,
	rads: PackedFloat32Array,
	scale_mat: Material,
	belly_mat: Material,
	mane_mat: Material,
	fin_mat: Material,
	detail_scale: float
) -> void:
	# Main scaled neck cylinder loft
	var neck_mesh: ArrayMesh = MB.build_lofted_tube(pts, rads, 12, true, true, Vector2(1.04, 0.96))
	MB.add_mesh(parent, neck_mesh, scale_mat)

	# Golden ventral throat ridge along front-underside of neck
	var belly_pts := PackedVector3Array()
	var belly_rads := PackedFloat32Array()
	for i in pts.size():
		var p: Vector3 = pts[i]
		var r: float = rads[i]
		belly_pts.append(p + Vector3(0.0, -r * 0.56, r * 0.58))
		belly_rads.append(r * 0.52)
	var belly_mesh: ArrayMesh = MB.build_lofted_tube(belly_pts, belly_rads, 8, true, true, Vector2(1.28, 0.45))
	MB.add_mesh(parent, belly_mesh, belly_mat)

	# Fiery mane spikes running along the back ridge of the neck
	for mi in 2:
		var idx: int = mi + 1
		var p: Vector3 = pts[idx]
		var r: float = rads[idx]
		var m_horn: ArrayMesh = MB.build_curved_horn(0.32 * detail_scale, 0.056 * detail_scale, 0.009, 0.0, -0.15, 7, 8)
		MB.add_mesh(parent, m_horn, mane_mat, p + Vector3(0.0, r * 0.52, -r * 0.56), Vector3(-54.0, 0.0, 0.0))
		for s_val in [-1.0, 1.0]:
			var s: float = float(s_val)
			var side_mane: ArrayMesh = MB.build_curved_horn(0.24 * detail_scale, 0.040 * detail_scale, 0.007, s * 0.08, -0.12, 6, 7)
			MB.add_mesh(
				parent, side_mane, mane_mat,
				p + Vector3(s * r * 0.55, r * 0.34, -r * 0.40),
				Vector3(-52.0, 0.0, -s * 34.0)
			)

	# Turquoise dorsal crest fin on upper back of neck segment
	var mid_p: Vector3 = pts[2]
	var mid_r: float = rads[2]
	var fin_mesh: ArrayMesh = MB.build_faceted_shard(0.24 * detail_scale, 0.048 * detail_scale, 6, 0.30)
	MB.add_mesh(parent, fin_mesh, fin_mat, mid_p + Vector3(0.0, mid_r * 0.65, -mid_r * 0.62), Vector3(-48.0, 0.0, 0.0))


static func _build_dragon_claw_hand(
	parent: Node3D,
	side: float,
	scale_mat: Material,
	fin_mat: Material,
	scl: float
) -> void:
	# Muscular scaled dragon palm
	MB.add_sphere(parent, 0.084 * scl, Vector3.ZERO, scale_mat, Vector3(1.18, 0.72, 1.12))

	# 3 forward-fanned razor dragon talons
	for ci in 3:
		var spread: float = float(ci) - 1.0
		var toe_x: float = spread * 0.058 * scl
		var toe_len: float = (0.31 - absf(spread) * 0.04) * scl
		var claw_mesh: ArrayMesh = MB.build_curved_horn(toe_len, 0.032 * scl, 0.004, spread * 0.025, 0.13 * scl, 7, 8)
		MB.add_mesh(
			parent, claw_mesh, fin_mat,
			Vector3(toe_x, -0.01 * scl, 0.05 * scl),
			Vector3(102.0, spread * 18.0, 0.0)
		)

	# 4th inner dewclaw / thumb talon
	var thumb_mesh: ArrayMesh = MB.build_curved_horn(0.22 * scl, 0.028 * scl, 0.004, -side * 0.04, 0.09 * scl, 6, 7)
	MB.add_mesh(
		parent, thumb_mesh, fin_mat,
		Vector3(-side * 0.072 * scl, -0.015 * scl, 0.015 * scl),
		Vector3(106.0, -side * 46.0, 0.0)
	)


static func animate(
	t: float,
	dt: float,
	state: int,
	attack_phase: String,
	attack_id: String,
	anim_parts: Dictionary
) -> void:
	var spd_ratio: float = float(anim_parts.get("_move_speed_ratio", 1.0 if state in [1, 2, 5] else 0.0))
	var on_floor: bool = bool(anim_parts.get("_is_on_floor", true))
	var atk_prog: float = float(anim_parts.get("_attack_progress", 0.5))
	var phase_prog: float = float(anim_parts.get("_phase_progress", 0.5))
	var hit_t: float = float(anim_parts.get("_hit_reaction_timer", 0.0))

	var dragon_root: Node3D = anim_parts.get("dragon_root") as Node3D
	var neck_0: Node3D = anim_parts.get("neck_0") as Node3D
	var neck_1: Node3D = anim_parts.get("neck_1") as Node3D
	var neck_2: Node3D = anim_parts.get("neck_2") as Node3D
	var head_pivot: Node3D = anim_parts.get("head_pivot") as Node3D
	var jaw_pivot: Node3D = anim_parts.get("jaw_pivot") as Node3D
	var breath_core: Node3D = anim_parts.get("breath_core") as Node3D
	var tail_root: Node3D = anim_parts.get("tail_root_pivot") as Node3D
	var tail_nodes: Array = anim_parts.get("tail_nodes", [])
	var tail_rots: Array = anim_parts.get("tail_rots", [])
	var f_arm_l: Node3D = anim_parts.get("front_arm_l") as Node3D
	var f_arm_r: Node3D = anim_parts.get("front_arm_r") as Node3D
	var f_fore_l: Node3D = anim_parts.get("front_fore_l") as Node3D
	var f_fore_r: Node3D = anim_parts.get("front_fore_r") as Node3D
	var h_leg_l: Node3D = anim_parts.get("hind_leg_l") as Node3D
	var h_leg_r: Node3D = anim_parts.get("hind_leg_r") as Node3D
	var cloud_l: Node3D = anim_parts.get("cloud_ribbon_l") as Node3D
	var cloud_r: Node3D = anim_parts.get("cloud_ribbon_r") as Node3D
	var whiskers: Array = anim_parts.get("whiskers", [])

	var blend: float = clampf(dt * 14.0, 0.0, 1.0)
	var breath_wave: float = sin(t * 2.6)
	var hover_wave: float = sin(t * 2.4)
	var fig_wave: float = sin(t * 1.9)
	var fig_cos: float = cos(t * 1.9)
	var p: float = clampf(phase_prog, 0.0, 1.0)
	var aid: String = attack_id.to_lower()

	# --- Target transforms (default: IDLE 0 - living, breathing, S-coiling Eastern dragon) ---
	var root_pos := Vector3(fig_wave * 0.20, 0.08 + hover_wave * 0.14, fig_cos * 0.08)
	var root_rot := Vector3(0.06 + hover_wave * 0.09, fig_wave * 0.26, fig_cos * 0.16)

	var n0_rot := Vector3(0.10 + hover_wave * 0.16, sin(t * 2.1 - 0.5) * 0.24, fig_wave * 0.08)
	var n1_rot := Vector3(-0.08 + sin(t * 2.4 - 0.9) * 0.18, sin(t * 2.1 - 1.2) * 0.28, fig_cos * 0.10)
	var n2_rot := Vector3(-0.06 + sin(t * 2.4 - 1.6) * 0.14, sin(t * 2.1 - 1.9) * 0.24, 0.0)
	var head_rot := Vector3(-0.10 - hover_wave * 0.08, -fig_wave * 0.22, -fig_cos * 0.12)

	var jaw_deg: float = 16.0 + breath_wave * 8.5 # 7.5..24.5 deg visible breathing snarl
	var breath_scale: float = 0.03
	var breath_vis: bool = false

	var tail_rot := Vector3.ZERO
	var tail_wave_freq: float = 3.4
	var tail_wave_amp_y: float = 0.42
	var tail_wave_amp_x: float = 0.22
	var tail_phase_step: float = 0.78
	var tail_pitch_bias: float = 0.0
	var tail_yaw_bias: float = 0.0
	var tail_roll_bias: float = 0.0
	var is_guard_coil: bool = false
	var keep_spin_angle: bool = false

	# Idle claw cloud-tread curl: -rot.x lifts forward, +side.y/+side.z flares outward, -side inward
	var arm_l_rot := Vector3(-0.12 + breath_wave * 0.22, 0.20, -0.18)
	var arm_r_rot := Vector3(-0.12 - breath_wave * 0.22, -0.20, 0.18)
	var fore_l_rot := Vector3(0.22 + sin(t * 2.8) * 0.16, 0.16, 0.0)
	var fore_r_rot := Vector3(0.22 - sin(t * 2.8) * 0.16, -0.16, 0.0)
	var hind_l_rot := Vector3(0.24 + sin(t * 2.8) * 0.20, 0.0, -0.14)
	var hind_r_rot := Vector3(0.24 - sin(t * 2.8) * 0.20, 0.0, 0.14)
	var whisker_sweep: float = 0.24
	var cloud_speed: float = 3.6
	var cloud_spread: float = 1.12

	if state == 10: # DOWNED: drop down onto floor rolled slightly onto side, limp tail
		blend = clampf(dt * 12.0, 0.0, 1.0)
		root_pos = Vector3(0.0, -0.58, -0.06)
		root_rot = Vector3(0.14, 0.12, 0.52)
		n0_rot = Vector3(0.32, 0.14, 0.12)
		n1_rot = Vector3(0.24, 0.10, 0.10)
		n2_rot = Vector3(0.16, 0.0, 0.0)
		head_rot = Vector3(0.20, 0.15, 0.22)
		jaw_deg = 20.0
		tail_rot = Vector3(-0.10, 0.08, 0.10)
		tail_wave_freq = 0.6
		tail_wave_amp_y = 0.02
		tail_wave_amp_x = 0.01
		tail_pitch_bias = -0.08
		tail_yaw_bias = 0.06
		tail_roll_bias = 0.04
		arm_l_rot = Vector3(0.35, -0.42, -0.45)
		arm_r_rot = Vector3(0.28, 0.36, 0.48)
		fore_l_rot = Vector3(0.22, 0.0, 0.0)
		fore_r_rot = Vector3(0.22, 0.0, 0.0)
		hind_l_rot = Vector3(0.45, 0.0, -0.28)
		hind_r_rot = Vector3(0.45, 0.0, 0.28)
		cloud_speed = 0.9
		cloud_spread = 1.10

	elif state == 9 or (hit_t > 0.0 and state != 4): # STUNNED / HIT REACTION
		blend = clampf(dt * 22.0, 0.0, 1.0)
		var tremor: float = sin(t * 38.0)
		var hit_amp: float = clampf(hit_t * 4.0, 0.80, 1.35) if hit_t > 0.0 else 1.0
		root_pos = Vector3(tremor * 0.06 * hit_amp, 0.08, -0.18)
		root_rot = Vector3(-0.32, tremor * 0.10, tremor * 0.14)
		n0_rot = Vector3(-0.42, tremor * 0.14, 0.0)
		n1_rot = Vector3(-0.30, -tremor * 0.12, 0.0)
		n2_rot = Vector3(-0.20, tremor * 0.10, 0.0)
		head_rot = Vector3(-0.38, tremor * 0.18, tremor * 0.14)
		jaw_deg = 42.0 + absf(tremor) * 6.0
		tail_rot = Vector3(-0.22, tremor * 0.12, 0.0)
		tail_wave_freq = 24.0
		tail_wave_amp_y = 0.22 * hit_amp
		tail_wave_amp_x = 0.14 * hit_amp
		tail_phase_step = 0.65
		tail_pitch_bias = -0.05
		# Claws splayed outward (-Y/-Z on left, +Y/+Z on right)
		arm_l_rot = Vector3(0.22, -0.58, -0.52)
		arm_r_rot = Vector3(0.22, 0.58, 0.52)
		fore_l_rot = Vector3(-0.22, -0.24, 0.0)
		fore_r_rot = Vector3(-0.22, 0.24, 0.0)
		hind_l_rot = Vector3(0.42, 0.0, -0.30)
		hind_r_rot = Vector3(0.42, 0.0, 0.30)
		whisker_sweep = 0.15
		cloud_speed = 6.0

	elif state == 4: # ATTACK (differentiated by attack_id + attack_phase + phase_prog)
		blend = clampf(dt * 24.0, 0.0, 1.0)
		var is_flame_dragon: bool = (
			aid.contains("flaming_dragon")
			or aid.contains("flame_dragon")
			or aid == "z_xc"
			or aid == "a_x"
		)
		var is_breath: bool = (
			is_flame_dragon
			or aid.contains("bolo")
			or aid.contains("boro")
			or aid == "z_c"
			or aid == "a_s"
			or aid == "c2"
			or aid == "x3"
			or aid == "air_c"
		)
		var is_twister_gust: bool = (
			aid.contains("twister")
			or aid.contains("gust")
			or aid.contains("bagua")
			or aid == "j_z"
			or aid == "j_xc"
			or aid == "a_b"
		)
		var is_ragnaraku_slam: bool = (
			aid.contains("ragnaraku")
			or aid == "d_z"
			or aid == "d_xc"
			or aid == "c5"
			or aid == "air_x"
			or aid == "x_chase"
			or aid == "charge_break"
		)
		var is_tail_kick: bool = (
			aid == "c4"
			or aid == "x2"
			or aid == "cx_branch"
			or aid == "c_chase"
			or aid.contains("tail")
		)

		if is_breath:
			if attack_phase == "windup" or attack_phase == "startup":
				# Dramatic neck rear-back windup & blazing chest heave
				root_pos = Vector3(0.0, lerpf(0.10, 0.28, p), lerpf(-0.06, -0.32, p))
				root_rot = Vector3(lerpf(-0.10, -0.36, p), sin(t * 14.0) * 0.06, 0.0)
				n0_rot = Vector3(lerpf(-0.18, -0.48, p), 0.0, 0.0)
				n1_rot = Vector3(lerpf(-0.12, -0.34, p), 0.0, 0.0)
				n2_rot = Vector3(lerpf(-0.08, -0.22, p), 0.0, 0.0)
				head_rot = Vector3(-0.18, 0.0, 0.0)
				jaw_deg = lerpf(28.0, 56.0, p) + sin(t * 28.0) * 3.0
				breath_vis = true
				breath_scale = lerpf(0.55, 1.38, p) + sin(t * 32.0) * 0.16
				arm_l_rot = Vector3(-0.46, -0.58, -0.44)
				arm_r_rot = Vector3(-0.46, 0.58, 0.44)
				fore_l_rot = Vector3(-0.24, -0.20, 0.0)
				fore_r_rot = Vector3(-0.24, 0.20, 0.0)
				tail_wave_freq = 10.0
				tail_wave_amp_y = 0.36
				tail_wave_amp_x = 0.20
				tail_pitch_bias = 0.08
				whisker_sweep = 0.36
				cloud_speed = 8.0
				cloud_spread = 1.24
			elif attack_phase == "recovery":
				var rec_ease: float = clampf((p - 0.55) / 0.45, 0.0, 1.0)
				root_pos = Vector3(0.0, lerpf(0.08, 0.14, rec_ease), lerpf(0.28, 0.04, rec_ease))
				root_rot = Vector3(lerpf(0.16, 0.04, rec_ease), 0.0, 0.0)
				n0_rot = Vector3(lerpf(0.28, 0.06, rec_ease), 0.0, 0.0)
				head_rot = Vector3(lerpf(-0.22, -0.08, rec_ease), 0.0, 0.0)
				jaw_deg = lerpf(42.0, 18.0, rec_ease)
				breath_scale = lerpf(0.50, 0.04, p)
				breath_vis = (p < 0.45)
				tail_wave_freq = 5.5
				tail_wave_amp_y = 0.32
				cloud_speed = 4.6
			else:
				# ACTIVE BREATH / FLAME DRAGON: snap neck forward, 62 deg jaw roar, flare breath_core
				var snap: float = clampf(p * 3.0, 0.0, 1.0)
				var roll_z: float = p * TAU if is_flame_dragon else sin(t * 26.0) * 0.06
				if is_flame_dragon:
					keep_spin_angle = true
				root_pos = Vector3(0.0, 0.14 + (sin(p * PI) * 0.24 if is_flame_dragon else sin(t * 18.0) * 0.05), lerpf(0.12, 0.42, snap))
				root_rot = Vector3(0.16, 0.0, roll_z)
				n0_rot = Vector3(lerpf(-0.18, 0.42, snap), 0.0, 0.0)
				n1_rot = Vector3(lerpf(-0.10, 0.26, snap), 0.0, 0.0)
				n2_rot = Vector3(-0.12, 0.0, 0.0)
				head_rot = Vector3(-0.34, 0.0, 0.0)
				jaw_deg = 62.0 + sin(t * 34.0) * 3.5
				breath_vis = true
				breath_scale = (1.92 + sin(t * 38.0) * 0.26) * (0.95 + atk_prog * 0.22)
				arm_l_rot = Vector3(-0.32, -0.72, -0.52)
				arm_r_rot = Vector3(-0.32, 0.72, 0.52)
				fore_l_rot = Vector3(-0.30, -0.26, 0.0)
				fore_r_rot = Vector3(-0.30, 0.26, 0.0)
				hind_l_rot = Vector3(0.72, 0.0, -0.22)
				hind_r_rot = Vector3(0.72, 0.0, 0.22)
				tail_wave_freq = 16.0 if is_flame_dragon else 12.0
				tail_wave_amp_y = 0.44 if is_flame_dragon else 0.36
				tail_wave_amp_x = 0.24 if is_flame_dragon else 0.16
				tail_roll_bias = 0.20 if is_flame_dragon else 0.0
				whisker_sweep = 0.52
				cloud_speed = 9.8
				cloud_spread = 1.36

		elif is_twister_gust:
			var is_twister: bool = (aid.contains("twister") or aid == "j_z" or aid == "j_xc")
			if attack_phase == "windup" or attack_phase == "startup":
				root_pos = Vector3(0.0, lerpf(0.08, 0.26, p), -0.14)
				root_rot = Vector3(-0.14, lerpf(-0.20, -0.82, p), -0.22)
				n0_rot = Vector3(-0.22, lerpf(-0.14, -0.34, p), 0.0)
				n1_rot = Vector3(-0.14, lerpf(-0.10, -0.26, p), 0.0)
				head_rot = Vector3(-0.14, 0.28, 0.0)
				jaw_deg = 36.0
				arm_l_rot = Vector3(-0.52, 0.38, 0.28)
				arm_r_rot = Vector3(-0.52, -0.38, -0.28)
				tail_wave_freq = 9.0
				tail_wave_amp_y = 0.38
				tail_wave_amp_x = 0.20
				tail_yaw_bias = lerpf(0.14, 0.32, p)
				whisker_sweep = 0.32
				cloud_speed = 6.8
			elif attack_phase == "recovery":
				var rec_tw: float = clampf((p - 0.58) / 0.42, 0.0, 1.0)
				root_pos = Vector3(0.0, lerpf(0.20, 0.10, rec_tw), lerpf(0.14, 0.04, rec_tw))
				root_rot = Vector3(0.06, lerpf(0.42, 0.0, rec_tw), 0.0)
				jaw_deg = lerpf(32.0, 14.0, rec_tw)
				tail_wave_freq = 6.5
				tail_wave_amp_y = 0.34
				cloud_speed = 4.6
			else:
				if is_twister:
					keep_spin_angle = true
					root_pos = Vector3(0.0, 0.24 + sin(p * PI) * 0.26, 0.12)
					root_rot = Vector3(0.18, p * TAU * 2.0, 0.34)
					n0_rot = Vector3(0.26, 0.34, 0.12)
					n1_rot = Vector3(0.16, 0.26, 0.08)
					n2_rot = Vector3(-0.10, 0.16, 0.0)
					head_rot = Vector3(-0.22, 0.14, 0.0)
					jaw_deg = 52.0 + sin(t * 24.0) * 5.0
					arm_l_rot = Vector3(-0.56, -0.86, -0.64)
					arm_r_rot = Vector3(-0.56, 0.86, 0.64)
					fore_l_rot = Vector3(-0.24, -0.28, 0.0)
					fore_r_rot = Vector3(-0.24, 0.28, 0.0)
					hind_l_rot = Vector3(0.52, 0.0, -0.36)
					hind_r_rot = Vector3(0.52, 0.0, 0.36)
					tail_wave_freq = 22.0
					tail_wave_amp_y = 0.48
					tail_wave_amp_x = 0.26
					tail_phase_step = 0.62
					tail_yaw_bias = -0.26
					tail_roll_bias = 0.20
					whisker_sweep = 0.50
					cloud_speed = 11.2
					cloud_spread = 1.40
				else:
					# Bagua swarm / demolition gust: explosive cyclonic lash across front
					root_pos = Vector3(lerpf(-0.18, 0.20, p), 0.16 + sin(p * PI) * 0.14, lerpf(0.04, 0.36, p))
					root_rot = Vector3(0.14, lerpf(-0.78, 0.96, p), lerpf(-0.26, 0.26, p))
					n0_rot = Vector3(0.24, lerpf(-0.36, 0.44, p), 0.0)
					n1_rot = Vector3(0.16, lerpf(-0.28, 0.38, p), 0.0)
					head_rot = Vector3(-0.24, -0.18, 0.0)
					jaw_deg = 54.0
					arm_l_rot = Vector3(-0.68, -0.62, -0.48)
					arm_r_rot = Vector3(-0.68, 0.62, 0.48)
					tail_wave_freq = 17.0
					tail_wave_amp_y = 0.46
					tail_wave_amp_x = 0.22
					tail_yaw_bias = lerpf(0.32, -0.34, p)
					whisker_sweep = 0.46
					cloud_speed = 9.0
					cloud_spread = 1.30

		elif is_ragnaraku_slam:
			if attack_phase == "windup" or attack_phase == "startup":
				root_pos = Vector3(0.0, lerpf(0.14, 0.46, p), lerpf(-0.04, -0.20, p))
				root_rot = Vector3(lerpf(-0.14, -0.56, p), 0.0, 0.0)
				n0_rot = Vector3(-0.34, 0.0, 0.0)
				n1_rot = Vector3(-0.24, 0.0, 0.0)
				head_rot = Vector3(-0.22, 0.0, 0.0)
				jaw_deg = 44.0
				arm_l_rot = Vector3(lerpf(-0.48, -1.36, p), -0.34, -0.34)
				arm_r_rot = Vector3(lerpf(-0.48, -1.36, p), 0.34, 0.34)
				fore_l_rot = Vector3(-0.38, -0.16, 0.0)
				fore_r_rot = Vector3(-0.38, 0.16, 0.0)
				tail_wave_freq = 8.0
				tail_wave_amp_y = 0.34
				tail_pitch_bias = 0.14
				cloud_speed = 6.2
			elif attack_phase == "recovery":
				var rec_sl: float = clampf((p - 0.62) / 0.38, 0.0, 1.0)
				root_pos = Vector3(0.0, lerpf(-0.12, 0.10, rec_sl), lerpf(0.36, 0.06, rec_sl))
				root_rot = Vector3(lerpf(0.34, 0.06, rec_sl), 0.0, 0.0)
				n0_rot = Vector3(lerpf(0.30, 0.04, rec_sl), 0.0, 0.0)
				head_rot = Vector3(-0.14, 0.0, 0.0)
				jaw_deg = lerpf(24.0, 14.0, rec_sl)
			else:
				# Massive rising-coil into downward full-body diving dragon slam
				root_pos = Vector3(0.0, lerpf(0.38, -0.14, p), lerpf(-0.04, 0.48, p))
				root_rot = Vector3(lerpf(-0.40, 0.48, p), 0.0, 0.0)
				n0_rot = Vector3(lerpf(-0.22, 0.46, p), 0.0, 0.0)
				n1_rot = Vector3(lerpf(-0.14, 0.30, p), 0.0, 0.0)
				n2_rot = Vector3(-0.16, 0.0, 0.0)
				head_rot = Vector3(-0.28, 0.0, 0.0)
				jaw_deg = lerpf(56.0, 22.0, p)
				arm_l_rot = Vector3(lerpf(-1.32, 0.38, p), 0.14, -0.20)
				arm_r_rot = Vector3(lerpf(-1.32, 0.38, p), -0.14, 0.20)
				fore_l_rot = Vector3(lerpf(-0.34, 0.34, p), 0.16, 0.0)
				fore_r_rot = Vector3(lerpf(-0.34, 0.34, p), -0.16, 0.0)
				hind_l_rot = Vector3(lerpf(-0.18, 0.72, p), 0.0, -0.16)
				hind_r_rot = Vector3(lerpf(-0.18, 0.72, p), 0.0, 0.16)
				tail_wave_freq = 14.0
				tail_wave_amp_y = 0.38
				tail_wave_amp_x = 0.26
				tail_pitch_bias = lerpf(0.14, -0.16, p)
				whisker_sweep = 0.44
				cloud_speed = 8.2
				cloud_spread = 1.28

		elif is_tail_kick:
			var is_rise: bool = (aid == "x2")
			if attack_phase == "windup" or attack_phase == "startup":
				root_pos = Vector3(-0.12, 0.06, -0.16)
				root_rot = Vector3(0.10 if is_rise else -0.10, lerpf(0.20, 0.74, p), 0.20)
				n0_rot = Vector3(-0.18, 0.28, 0.0)
				head_rot = Vector3(-0.16, -0.24, 0.0)
				jaw_deg = 34.0
				tail_wave_freq = 9.0
				tail_wave_amp_y = 0.36
				tail_yaw_bias = -0.28
			elif attack_phase == "recovery":
				var rec_tk: float = clampf((p - 0.60) / 0.40, 0.0, 1.0)
				root_pos = Vector3(0.0, 0.08, lerpf(0.22, 0.04, rec_tk))
				root_rot = Vector3(0.06, lerpf(-0.56, 0.0, rec_tk), 0.0)
				tail_rot = Vector3(0.08, lerpf(0.36, 0.0, rec_tk), 0.0)
				jaw_deg = 18.0
			else:
				root_pos = Vector3(0.14, lerpf(-0.02, 0.34, p) if is_rise else 0.10, lerpf(0.04, 0.34, p))
				root_rot = Vector3(lerpf(0.18, -0.40, p) if is_rise else 0.16, lerpf(0.66, -1.08, p), lerpf(0.20, -0.28, p))
				n0_rot = Vector3(0.18, lerpf(0.26, -0.42, p), 0.0)
				n1_rot = Vector3(0.12, -0.24, 0.0)
				head_rot = Vector3(-0.22, 0.30, 0.0)
				jaw_deg = 48.0
				arm_l_rot = Vector3(-0.62, -0.48, -0.38)
				arm_r_rot = Vector3(-0.62, 0.48, 0.38)
				hind_l_rot = Vector3(-0.62, 0.0, -0.28)
				hind_r_rot = Vector3(-0.62, 0.0, 0.28)
				tail_rot = Vector3(0.14, lerpf(-0.36, 0.52, p), 0.0)
				tail_wave_freq = 16.0
				tail_wave_amp_y = 0.48
				tail_wave_amp_x = 0.22
				tail_yaw_bias = lerpf(-0.28, 0.36, p)
				whisker_sweep = 0.42
				cloud_speed = 7.4

		else:
			# Awakened dragon basic/claw/jaw-bite & dash combos (c1, c3, x1, d_c, d_x, awk_kaido_basic):
			# Violent snapping 55 deg jaw lunge + head dart + sweeping tail-whip!
			var is_twin_flurry: bool = (aid == "c3" or aid == "x1")
			var claw_side: float = 1.0 if (aid == "c1" or aid == "d_x" or aid.ends_with("_1")) else -1.0

			if attack_phase == "windup" or attack_phase == "startup":
				# Dramatic rear-back coil + gaping 55 deg fangs ready to snap
				root_pos = Vector3(-claw_side * lerpf(0.04, 0.20, p), lerpf(0.08, 0.22, p), lerpf(-0.06, -0.28, p))
				root_rot = Vector3(lerpf(-0.10, -0.26, p), claw_side * lerpf(0.18, 0.62, p), claw_side * 0.16)
				n0_rot = Vector3(lerpf(-0.18, -0.42, p), claw_side * 0.26, 0.0)
				n1_rot = Vector3(-0.20, claw_side * 0.18, 0.0)
				head_rot = Vector3(-0.22, -claw_side * 0.22, 0.0)
				jaw_deg = lerpf(28.0, 55.0, p)
				arm_l_rot = Vector3(-0.78, -0.56, -0.44) if claw_side < 0.0 else Vector3(0.28, 0.24, 0.24)
				arm_r_rot = Vector3(-0.78, 0.56, 0.44) if claw_side > 0.0 else Vector3(0.28, -0.24, -0.24)
				fore_l_rot = Vector3(-0.42, -0.20, 0.0)
				fore_r_rot = Vector3(-0.42, 0.20, 0.0)
				tail_rot = Vector3(0.04, -claw_side * lerpf(0.12, 0.36, p), 0.0)
				tail_wave_freq = 9.0
				tail_wave_amp_y = 0.40
				tail_yaw_bias = -claw_side * 0.24
				whisker_sweep = 0.34
				cloud_speed = 6.2
			elif attack_phase == "recovery":
				# Hold follow-through lunge cleanly for the first 58% of recovery, then spring recoil back!
				var rec_b: float = clampf((p - 0.58) / 0.42, 0.0, 1.0)
				root_pos = Vector3(claw_side * lerpf(0.16, 0.0, rec_b), lerpf(0.06, 0.12, rec_b), lerpf(0.40, 0.04, rec_b))
				root_rot = Vector3(lerpf(0.18, 0.04, rec_b), lerpf(-claw_side * 0.52, 0.0, rec_b), lerpf(-claw_side * 0.16, 0.0, rec_b))
				n0_rot = Vector3(lerpf(0.32, 0.06, rec_b), lerpf(-claw_side * 0.24, 0.0, rec_b), 0.0)
				head_rot = Vector3(lerpf(-0.18, -0.08, rec_b), 0.0, 0.0)
				jaw_deg = lerpf(24.0, 14.0, rec_b)
				tail_rot = Vector3(0.08, claw_side * lerpf(0.34, 0.0, rec_b), 0.0)
				tail_wave_freq = 7.0
				tail_wave_amp_y = 0.36
			else:
				if is_twin_flurry:
					var swipe_osc: float = sin(t * 28.0)
					root_pos = Vector3(swipe_osc * 0.16, 0.12, 0.42)
					root_rot = Vector3(0.20, swipe_osc * 0.42, -swipe_osc * 0.18)
					n0_rot = Vector3(0.34, swipe_osc * 0.26, 0.0)
					n1_rot = Vector3(0.20, swipe_osc * 0.20, 0.0)
					n2_rot = Vector3(-0.12, 0.0, 0.0)
					head_rot = Vector3(-0.28, -swipe_osc * 0.20, 0.0)
					jaw_deg = 52.0 + absf(swipe_osc) * 8.0
					arm_l_rot = Vector3(-0.88 - swipe_osc * 0.52, 0.24 + swipe_osc * 0.40, -0.22)
					arm_r_rot = Vector3(-0.88 + swipe_osc * 0.52, -0.24 + swipe_osc * 0.40, 0.22)
					fore_l_rot = Vector3(0.24, 0.24, 0.0)
					fore_r_rot = Vector3(0.24, -0.24, 0.0)
					tail_rot = Vector3(0.12, -swipe_osc * 0.42, 0.0)
					tail_wave_freq = 16.0
					tail_wave_amp_y = 0.44
					tail_wave_amp_x = 0.22
				else:
					# Explosive dragon jaw-bite lunge + sweeping tail-whip!
					var lunge: float = clampf(p * 2.4, 0.0, 1.0)
					root_pos = Vector3(claw_side * lerpf(-0.14, 0.20, lunge), lerpf(0.18, 0.06, lunge), lerpf(-0.04, 0.50, lunge))
					root_rot = Vector3(lerpf(-0.10, 0.22, lunge), lerpf(claw_side * 0.56, -claw_side * 0.68, lunge), lerpf(claw_side * 0.18, -claw_side * 0.18, lunge))
					n0_rot = Vector3(lerpf(-0.16, 0.42, lunge), lerpf(claw_side * 0.24, -claw_side * 0.30, lunge), 0.0)
					n1_rot = Vector3(lerpf(0.0, 0.24, lunge), -claw_side * 0.18, 0.0)
					n2_rot = Vector3(-0.14, 0.0, 0.0)
					head_rot = Vector3(-0.28, claw_side * 0.22, 0.0)
					jaw_deg = lerpf(55.0, 16.0, clampf((p - 0.25) / 0.55, 0.0, 1.0))
					if claw_side < 0.0:
						arm_l_rot = Vector3(lerpf(-1.04, 0.34, lunge), lerpf(-0.58, 0.72, lunge), lerpf(-0.44, 0.32, lunge))
						fore_l_rot = Vector3(lerpf(-0.38, 0.26, lunge), 0.26, 0.0)
						arm_r_rot = Vector3(0.48, 0.26, 0.26)
						fore_r_rot = Vector3(0.26, 0.0, 0.0)
					else:
						arm_r_rot = Vector3(lerpf(-1.04, 0.34, lunge), lerpf(0.58, -0.72, lunge), lerpf(0.44, -0.32, lunge))
						fore_r_rot = Vector3(lerpf(-0.38, 0.26, lunge), -0.26, 0.0)
						arm_l_rot = Vector3(0.48, -0.26, -0.26)
						fore_l_rot = Vector3(0.26, 0.0, 0.0)
					tail_rot = Vector3(0.10, claw_side * lerpf(-0.28, 0.44, lunge), 0.0)
					tail_wave_freq = 15.0
					tail_wave_amp_y = 0.44
					tail_wave_amp_x = 0.22
					tail_yaw_bias = claw_side * lerpf(-0.18, 0.28, lunge)
				whisker_sweep = 0.44
				cloud_speed = 7.4
				cloud_spread = 1.24

		# Subtle hyper-armor hit tremor if hit during attack
		if hit_t > 0.0:
			var ht: float = sin(t * 40.0) * 0.05
			head_rot.z += ht
			root_rot.z += ht * 0.5

	elif state == 2 or state == 5: # DASH / CHASE_DASH: high-velocity streamlined dragon bullet charge
		blend = clampf(dt * 18.0, 0.0, 1.0)
		var dash_w: float = sin(t * 14.0)
		root_pos = Vector3(0.0, 0.03 + sin(t * 11.0) * 0.035, 0.22)
		root_rot = Vector3(0.15, dash_w * 0.05, dash_w * 0.06)
		n0_rot = Vector3(0.34, dash_w * 0.04, 0.0)
		n1_rot = Vector3(0.24, -dash_w * 0.04, 0.0)
		n2_rot = Vector3(-0.18, 0.0, 0.0)
		head_rot = Vector3(-0.42, 0.0, 0.0)
		jaw_deg = 26.0 + sin(t * 18.0) * 3.5
		tail_rot = Vector3(-0.10, 0.0, 0.0)
		tail_wave_freq = 13.5
		tail_wave_amp_y = 0.24
		tail_wave_amp_x = 0.09
		tail_phase_step = 0.92
		tail_pitch_bias = -0.04
		# All 4 limbs tucked tight back along flanks
		arm_l_rot = Vector3(1.32, 0.06, -0.14)
		arm_r_rot = Vector3(1.32, -0.06, 0.14)
		fore_l_rot = Vector3(0.38, 0.10, 0.0)
		fore_r_rot = Vector3(0.38, -0.10, 0.0)
		hind_l_rot = Vector3(0.95, 0.0, -0.06)
		hind_r_rot = Vector3(0.95, 0.0, 0.06)
		whisker_sweep = 0.56
		cloud_speed = 7.6
		cloud_spread = 0.88

	elif state == 8: # GUARD: tight armored defensive dragon coil
		blend = clampf(dt * 16.0, 0.0, 1.0)
		is_guard_coil = true
		root_pos = Vector3(0.0, -0.06, -0.10)
		root_rot = Vector3(-0.06, 0.0, 0.0)
		n0_rot = Vector3(-0.22, 0.0, 0.0)
		n1_rot = Vector3(0.36, 0.0, 0.0)
		n2_rot = Vector3(0.24, 0.0, 0.0)
		head_rot = Vector3(0.18, 0.0, 0.0)
		jaw_deg = 3.0
		# Front claws crossed tightly over chest (+Y/+Z on left, -Y/-Z on right)
		arm_l_rot = Vector3(-0.46, 0.64, 0.34)
		arm_r_rot = Vector3(-0.46, -0.64, -0.34)
		fore_l_rot = Vector3(-0.36, 0.42, 0.0)
		fore_r_rot = Vector3(-0.36, -0.42, 0.0)
		hind_l_rot = Vector3(-0.36, 0.0, 0.16)
		hind_r_rot = Vector3(-0.36, 0.0, -0.16)
		# Tail curled tightly forward around flanks
		tail_rot = Vector3(0.18, 0.24, 0.0)
		tail_wave_freq = 4.0
		tail_wave_amp_y = 0.05
		tail_wave_amp_x = 0.03
		tail_pitch_bias = -0.04
		tail_yaw_bias = 0.22
		cloud_speed = 3.2
		cloud_spread = 0.80

	elif state == 11: # CHARGING: coiled breath-building tremor
		blend = clampf(dt * 16.0, 0.0, 1.0)
		var vib: float = sin(t * 36.0) * 0.035
		root_pos = Vector3(vib, -0.06 + sin(t * 16.0) * 0.025, -0.12)
		root_rot = Vector3(-0.14, vib * 0.8, vib)
		n0_rot = Vector3(-0.28, vib, 0.0)
		n1_rot = Vector3(-0.18, -vib, 0.0)
		n2_rot = Vector3(-0.08, 0.0, 0.0)
		head_rot = Vector3(-0.16, 0.0, 0.0)
		jaw_deg = 24.0 + sin(t * 28.0) * 3.0
		breath_vis = true
		breath_scale = 0.48 + sin(t * 28.0) * 0.12
		arm_l_rot = Vector3(-0.28, -0.36, -0.32)
		arm_r_rot = Vector3(-0.28, 0.36, 0.32)
		tail_wave_freq = 18.0
		tail_wave_amp_y = 0.10
		tail_wave_amp_x = 0.06
		tail_pitch_bias = 0.06
		cloud_speed = 7.0
		cloud_spread = 1.18

	elif state == 15: # AIMING: focused snake-like targeting lock
		blend = clampf(dt * 16.0, 0.0, 1.0)
		root_pos = Vector3(0.0, 0.05 + sin(t * 5.0) * 0.02, 0.06)
		root_rot = Vector3(0.06, 0.0, 0.0)
		n0_rot = Vector3(-0.18, 0.0, 0.0)
		n1_rot = Vector3(0.28, 0.0, 0.0)
		n2_rot = Vector3(-0.08, 0.0, 0.0)
		head_rot = Vector3(-0.08, 0.0, 0.0)
		jaw_deg = 16.0
		breath_vis = true
		breath_scale = 0.24 + sin(t * 14.0) * 0.04
		arm_l_rot = Vector3(-0.34, -0.44, -0.32)
		arm_r_rot = Vector3(-0.34, 0.44, 0.32)
		tail_wave_freq = 5.0
		tail_wave_amp_y = 0.12
		tail_wave_amp_x = 0.05
		whisker_sweep = 0.24
		cloud_speed = 4.2

	elif not on_floor: # JUMP / AIRBORNE: ascending coiled spiral arch
		blend = clampf(dt * 14.0, 0.0, 1.0)
		var air_swirl: float = sin(t * 4.5)
		root_pos = Vector3(air_swirl * 0.06, 0.28 + sin(t * 3.8) * 0.06, -0.04)
		root_rot = Vector3(-0.24, air_swirl * 0.14, air_swirl * 0.10)
		n0_rot = Vector3(-0.22, air_swirl * 0.08, 0.0)
		n1_rot = Vector3(-0.18, -air_swirl * 0.06, 0.0)
		n2_rot = Vector3(0.08, 0.0, 0.0)
		head_rot = Vector3(-0.12, 0.0, 0.0)
		jaw_deg = 18.0 + sin(t * 6.0) * 4.0
		arm_l_rot = Vector3(-0.42, -0.45, -0.42)
		arm_r_rot = Vector3(-0.42, 0.45, 0.42)
		fore_l_rot = Vector3(-0.20, -0.18, 0.0)
		fore_r_rot = Vector3(-0.20, 0.18, 0.0)
		hind_l_rot = Vector3(-0.22, 0.0, -0.28)
		hind_r_rot = Vector3(-0.22, 0.0, 0.28)
		tail_wave_freq = 5.5
		tail_wave_amp_y = 0.26
		tail_wave_amp_x = 0.14
		tail_phase_step = 0.82
		tail_pitch_bias = 0.08
		tail_yaw_bias = sin(t * 2.0) * 0.06
		whisker_sweep = 0.26
		cloud_speed = 4.8
		cloud_spread = 1.15

	elif state == 3: # BRAKE: air-brake flare
		blend = clampf(dt * 16.0, 0.0, 1.0)
		root_pos = Vector3(0.0, 0.06, -0.12)
		root_rot = Vector3(-0.24, 0.0, 0.0)
		n0_rot = Vector3(0.12, 0.0, 0.0)
		n1_rot = Vector3(0.10, 0.0, 0.0)
		head_rot = Vector3(-0.14, 0.0, 0.0)
		jaw_deg = 22.0
		arm_l_rot = Vector3(-0.68, -0.42, -0.36)
		arm_r_rot = Vector3(-0.68, 0.42, 0.36)
		hind_l_rot = Vector3(-0.40, 0.0, -0.18)
		hind_r_rot = Vector3(-0.40, 0.0, 0.18)
		tail_wave_freq = 6.0
		tail_wave_amp_y = 0.24
		whisker_sweep = 0.12
		cloud_speed = 4.5

	elif state == 1: # MOVE: active Eastern dragon serpentine swimming
		var spd_c: float = clampf(spd_ratio, 0.5, 1.45)
		var swim_f: float = 5.6 * spd_c
		var swim_s: float = sin(t * swim_f)
		var swim_c: float = cos(t * swim_f)
		root_pos = Vector3(swim_s * 0.30 * spd_c, 0.14 + sin(t * swim_f * 2.0) * 0.16, 0.14)
		root_rot = Vector3(0.14 + cos(t * swim_f * 2.0) * 0.10, swim_s * 0.32, -swim_s * 0.22)
		n0_rot = Vector3(0.20 + sin(t * swim_f * 2.0) * 0.14, sin(t * swim_f - 0.6) * 0.34, swim_s * 0.08)
		n1_rot = Vector3(0.12 + sin(t * swim_f * 2.0 - 0.7) * 0.14, sin(t * swim_f - 1.2) * 0.38, swim_c * 0.08)
		n2_rot = Vector3(-0.08, sin(t * swim_f - 1.8) * 0.30, 0.0)
		head_rot = Vector3(-0.18 - sin(t * swim_f * 2.0) * 0.08, -swim_s * 0.26, swim_s * 0.12)
		jaw_deg = 22.0 + sin(t * swim_f * 2.0) * 8.0
		# Front arms & hind legs paddle alternately like a sky-dragon swimming through clouds
		arm_l_rot = Vector3(0.10 + swim_s * 0.52, -0.10 + swim_c * 0.18, -0.20)
		arm_r_rot = Vector3(0.10 - swim_s * 0.52, 0.10 + swim_c * 0.18, 0.20)
		fore_l_rot = Vector3(0.12 - swim_c * 0.30, 0.10, 0.0)
		fore_r_rot = Vector3(0.12 + swim_c * 0.30, -0.10, 0.0)
		hind_l_rot = Vector3(0.32 - swim_s * 0.52, 0.0, -0.16)
		hind_r_rot = Vector3(0.32 + swim_s * 0.52, 0.0, 0.16)
		tail_wave_freq = 6.4 * spd_c
		tail_wave_amp_y = 0.46 * clampf(spd_ratio, 0.75, 1.35)
		tail_wave_amp_x = 0.24
		tail_phase_step = 0.82
		whisker_sweep = 0.38 * spd_c
		cloud_speed = 5.4 * spd_c
		cloud_spread = 1.22

	# --- Apply Smooth Interpolations (keep dragon hovering cleanly above floor with 0 clipping at 2.73x!) ---
	if is_instance_valid(dragon_root):
		var grounded_offset := Vector3(0.0, 0.0, -0.22) if state == 10 else Vector3(0.0, -0.18, -0.34)
		var target_dp := root_pos + grounded_offset
		if state != 10:
			target_dp.y = maxf(target_dp.y, -0.22)
		dragon_root.position = dragon_root.position.lerp(target_dp, blend)
		if keep_spin_angle:
			dragon_root.rotation = dragon_root.rotation.lerp(root_rot, blend)
		else:
			dragon_root.rotation.y = wrapf(dragon_root.rotation.y, -PI, PI)
			dragon_root.rotation.z = wrapf(dragon_root.rotation.z, -PI, PI)
			dragon_root.rotation = dragon_root.rotation.lerp(root_rot, blend)
	if is_instance_valid(neck_0):
		neck_0.rotation = neck_0.rotation.lerp(n0_rot, blend)
	if is_instance_valid(neck_1):
		neck_1.rotation = neck_1.rotation.lerp(n1_rot, blend)
	if is_instance_valid(neck_2):
		neck_2.rotation = neck_2.rotation.lerp(n2_rot, blend)
	if is_instance_valid(head_pivot):
		head_pivot.rotation = head_pivot.rotation.lerp(head_rot, blend)
	if is_instance_valid(jaw_pivot):
		var target_jaw := Vector3(deg_to_rad(jaw_deg), 0.0, 0.0)
		jaw_pivot.rotation = jaw_pivot.rotation.lerp(target_jaw, blend)
	if is_instance_valid(breath_core):
		breath_core.visible = breath_vis or breath_core.scale.x > 0.07
		var target_bs := Vector3.ONE * breath_scale
		breath_core.scale = breath_core.scale.lerp(target_bs, clampf(dt * 18.0, 0.0, 1.0))
		breath_core.rotation.z += dt * (9.0 if breath_vis else 1.5)
		breath_core.rotation.y += dt * (6.0 if breath_vis else 1.0)
	if is_instance_valid(tail_root):
		tail_root.rotation = tail_root.rotation.lerp(tail_rot, blend)

	# State-driven propagating serpentine wave across all 10 tail segments
	for si in mini(tail_nodes.size(), tail_rots.size()):
		var seg: Node3D = tail_nodes[si] as Node3D
		if is_instance_valid(seg):
			var br: Vector3 = tail_rots[si] as Vector3
			var wave_u: float = 0.74 + 0.46 * (float(si) / 9.0)
			var w_sin: float = sin(t * tail_wave_freq - float(si) * tail_phase_step)
			var w_cos: float = cos(t * tail_wave_freq - float(si) * tail_phase_step)
			var bias_mask: float = 1.0 if (not is_guard_coil or si >= 3) else 0.35
			var seg_target := Vector3(
				br.x + tail_pitch_bias * bias_mask + w_cos * tail_wave_amp_x * wave_u,
				br.y + tail_yaw_bias * bias_mask + w_sin * tail_wave_amp_y * wave_u,
				br.z + tail_roll_bias * bias_mask + w_sin * tail_wave_amp_y * 0.26 * wave_u
			)
			seg.rotation = seg.rotation.lerp(seg_target, blend)

	if is_instance_valid(f_arm_l):
		f_arm_l.rotation = f_arm_l.rotation.lerp(arm_l_rot, blend)
	if is_instance_valid(f_arm_r):
		f_arm_r.rotation = f_arm_r.rotation.lerp(arm_r_rot, blend)
	if is_instance_valid(f_fore_l):
		f_fore_l.rotation = f_fore_l.rotation.lerp(fore_l_rot, blend)
	if is_instance_valid(f_fore_r):
		f_fore_r.rotation = f_fore_r.rotation.lerp(fore_r_rot, blend)
	if is_instance_valid(h_leg_l):
		h_leg_l.rotation = h_leg_l.rotation.lerp(hind_l_rot, blend)
	if is_instance_valid(h_leg_r):
		h_leg_r.rotation = h_leg_r.rotation.lerp(hind_r_rot, blend)

	# Whisker wind-flutter (+side sweeps whiskers backward -Z and inward)
	for wi in whiskers.size():
		var w_node: Node3D = whiskers[wi] as Node3D
		if is_instance_valid(w_node):
			var side: float = float(w_node.get_meta("side", 1.0))
			var w_flutter: float = sin(t * 5.2 + side * 1.1 + float(wi) * 0.45) * 0.26
			var target_w := Vector3(w_flutter * 0.55, side * whisker_sweep + w_flutter * 0.72, side * w_flutter * 0.58)
			w_node.rotation = w_node.rotation.lerp(target_w, blend)

	# Homuragumo cloud ribbon mystical billowing
	if is_instance_valid(cloud_l):
		var cl_target_rot := Vector3(sin(t * cloud_speed) * 0.16, sin(t * cloud_speed * 0.65) * 0.20, sin(t * cloud_speed * 0.85) * 0.24)
		cloud_l.rotation = cloud_l.rotation.lerp(cl_target_rot, blend)
		cloud_l.scale = cloud_l.scale.lerp(Vector3(cloud_spread, 1.0, 1.0), blend)
	if is_instance_valid(cloud_r):
		var cr_target_rot := Vector3(sin(t * cloud_speed + PI) * 0.16, sin(t * cloud_speed * 0.65 + PI) * 0.20, sin(t * cloud_speed * 0.85 + PI) * 0.24)
		cloud_r.rotation = cloud_r.rotation.lerp(cr_target_rot, blend)
		cloud_r.scale = cloud_r.scale.lerp(Vector3(cloud_spread, 1.0, 1.0), blend)
