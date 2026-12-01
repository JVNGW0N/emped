extends RefCounted

# Naruto-series Awakening Transformations for EMPED (Godot 4.7 WebGL2 / gl_compatibility)
# 1. kurama_9tails : Kurama Nine-Tailed Chakra Beast — articulated quadruped spine/neck/head/jaw,
#                    4x 3-joint legs/paws, 9 2-joint S-curved flame tails, Bijuu-dama orb, 6 TSO
# 2. susanoo       : Itachi Mangekyo Armored Susanoo — arched 3D lofted ribcage + vertebral spine,
#                    layered samurai shoulder pauldrons, tengu spirit crown, colossal arms gripping
#                    Totsuka Spirit Blade (+X) & curved hexagonal Yata Mirror shield (-X)
# 3. curse_mark    : Sasuke Curse Mark Stage 2 — giant articulated clawed demon-hand wings
#                    (5 curved finger-blades + webbed membranes), crackling cyan/purple Chidori arcs,
#                    starry nose cross emblem & wild dark hair plumes
# 4. rinnegan_six  : Pain Six Paths Rinnegan — double concentric sacred violet Rinnegan halos,
#                    6 orbiting glossy obsidian Truth-Seeking Orbs, 6 floating black chakra receiver spears

const MB := preload("res://scripts/rig/rig_mesh_builder.gd")
const CSD := preload("res://scripts/character_style_data.gd")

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


static func build(
	root: Node3D,
	_rig: Node,
	form_id: String,
	accent_col: Color,
	accessory_id: int
) -> Dictionary:
	if form_id == "kurama_9tails":
		return _build_kurama_9tails(root)
	if form_id == "susanoo":
		return _build_susanoo(root, accent_col)
	if form_id == "curse_mark" or accessory_id == int(CSD.AccessoryId.LIGHTNING_CLAW):
		return _build_curse_mark(root)
	if form_id == "rinnegan_six" or accessory_id == int(CSD.AccessoryId.NARUTO_PAIN):
		return _build_rinnegan_six(root, accent_col)
	if accessory_id == int(CSD.AccessoryId.NARUTO_ITACHI):
		return _build_susanoo(root, accent_col)
	return _build_kurama_9tails(root)


# ==============================================================================
# 1. KURAMA NINE-TAILED CHAKRA BEAST (ref_kurama.png & VISUAL_SPEC 2-4)
#    Four-legged muscular golden chakra fox + bold black/crimson seal markings
#    + 9 S-curved flame tails fan + 6 matte obsidian Truth-Seeking Orbs (±18/48/78°)
# ==============================================================================
static func _build_kurama_9tails(root: Node3D) -> Dictionary:
	var chains: Array = []
	var orbiters: Array = []
	var anim_parts: Dictionary = {"form": "kurama_9tails"}

	var col_core := Color(0.88, 0.34, 0.04)
	var col_amber := Color(0.98, 0.56, 0.08)
	var col_gold := Color(1.00, 0.74, 0.14)
	var col_rim := Color(1.00, 0.96, 0.74)
	var col_seal := Color.html("#1C0A05")
	var col_seal_edge := Color.html("#9E280E")
	var col_tso := Color.html("#0B0C10")
	var col_tso_rim := Color.html("#C8D0DC")

	var body_chakra: ShaderMaterial = MB.make_kurama_mat(
		Color(col_core.r, col_core.g, col_core.b, 0.56),
		Color(col_gold.r, col_gold.g, col_gold.b, 0.80),
		col_rim,
		1.9,
		2.4,
		0.20,
		0.56,
		0.0,
		0.0
	)
	var limb_chakra: ShaderMaterial = MB.make_kurama_mat(
		Color(col_amber.r, col_amber.g, col_amber.b, 0.58),
		Color(col_gold.r, col_gold.g, col_gold.b, 0.78),
		col_rim,
		1.8,
		2.3,
		0.18,
		0.58,
		0.0,
		0.0
	)
	var skel_bone_mat: StandardMaterial3D = MB.make_glow_mat(
		Color(1.00, 0.84, 0.38), 1.35, 1.0, 0.0
	)
	var seal_mat: ShaderMaterial = MB.make_cel_mat(
		col_seal,
		Color(0.06, 0.02, 0.01),
		col_seal_edge,
		0.65,
		0.005,
		col_seal_edge,
		0.06
	)
	var mouth_glow_mat: StandardMaterial3D = MB.make_glow_mat(
		Color(1.0, 0.34, 0.08), 2.8, 1.0, 0.0
	)
	var fang_mat: ShaderMaterial = MB.make_cel_mat(
		Color.html("#FFFBE6"),
		Color.html("#D9BA6C"),
		Color.WHITE,
		0.55,
		0.004,
		col_seal,
		0.28
	)
	var eye_crimson_glow: StandardMaterial3D = MB.make_glow_mat(
		Color(1.0, 0.14, 0.06), 3.6, 1.0, 0.0
	)
	var eye_slit_mat: StandardMaterial3D = MB.make_glow_mat(
		Color(0.04, 0.01, 0.01), 0.1, 1.0, 0.0
	)
	var eye_shadow_mat: ShaderMaterial = MB.make_cel_mat(
		Color(0.06, 0.02, 0.02),
		Color(0.02, 0.01, 0.01),
		Color(0.75, 0.12, 0.05),
		0.55,
		0.0,
		Color.BLACK,
		0.04
	)
	var flame_fin_mat: ShaderMaterial = MB.make_flame_blade_mat(
		Color(1.0, 0.52, 0.08, 0.90),
		col_rim,
		2.7,
		0.045,
		8.2,
		0.0,
		col_core,
		0.22,
		0.44,
		0.86,
		Vector2(0.08, -1.65)
	)
	var tso_mat: ShaderMaterial = MB.make_cel_mat(
		col_tso,
		Color(0.02, 0.02, 0.03),
		col_tso_rim,
		1.35,
		0.010,
		col_tso_rim,
		0.04
	)
	tso_mat.set_shader_parameter("rim_power", 4.6)

	var bijuu_core_mat: ShaderMaterial = MB.make_cel_mat(
		Color.html("#1D0628"),
		Color.html("#09020D"),
		Color.html("#FF2A4A"),
		1.65,
		0.0,
		Color.BLACK,
		0.32
	)
	var bijuu_aura_mat: ShaderMaterial = MB.make_aura_mat(
		Color.html("#7A1044"),
		Color.html("#FFE4A8"),
		0.82,
		2.8,
		4.0,
		7.8
	)

	var fox_root := Node3D.new()
	fox_root.name = "KuramaFoxBeastRoot"
	root.add_child(fox_root)

	# --- A) Articulated Spine: spine_center -> spine_front (ribcage) + spine_rear (loins) ---
	var spine_center := Node3D.new()
	spine_center.name = "KuramaSpineCenter"
	spine_center.position = Vector3(0.0, -0.22, 0.02)
	fox_root.add_child(spine_center)
	MB.add_sphere(spine_center, 0.172, Vector3.ZERO, body_chakra, Vector3(0.95, 1.02, 1.15))
	MB.add_sphere(spine_center, 0.088, Vector3.ZERO, skel_bone_mat, Vector3(0.95, 0.95, 1.12))

	var spine_front := Node3D.new()
	spine_front.name = "KuramaSpineFront"
	spine_front.position = Vector3(0.0, 0.0, 0.02)
	spine_center.add_child(spine_front)

	var front_pts := PackedVector3Array([
		Vector3(0.0, -0.01, -0.02),
		Vector3(0.0, 0.02, 0.10),
		Vector3(0.0, 0.06, 0.26),
		Vector3(0.0, 0.14, 0.44),
	])
	var front_rads := PackedFloat32Array([0.176, 0.212, 0.268, 0.198])
	MB.add_mesh(spine_front, MB.build_lofted_tube(front_pts, front_rads, 14, true, true, Vector2(0.95, 1.05)), body_chakra)

	# Glowing Internal Chakra Skeleton inside Chest: Sternum, Spine Vertebrae & 5 Curved Rib Pairs!
	var inner_spine_f := PackedVector3Array([
		Vector3(0.0, 0.04, -0.02),
		Vector3(0.0, 0.10, 0.14),
		Vector3(0.0, 0.15, 0.30),
		Vector3(0.0, 0.20, 0.43),
	])
	MB.add_mesh(spine_front, MB.build_lofted_tube(inner_spine_f, PackedFloat32Array([0.036, 0.042, 0.044, 0.036]), 8, true, true), skel_bone_mat)
	for v_idx in 4:
		var vz: float = 0.04 + float(v_idx) * 0.11
		var vy: float = 0.08 + float(v_idx) * 0.034
		MB.add_sphere(spine_front, 0.046, Vector3(0.0, vy + 0.065, vz), skel_bone_mat, Vector3(0.65, 1.4, 0.85))
	for rib_i in 5:
		var rz: float = 0.04 + float(rib_i) * 0.088
		var ry: float = 0.04 + float(rib_i) * 0.024
		var rw: float = lerpf(0.145, 0.195, sin(float(rib_i) / 4.0 * PI * 0.85))
		for side_val in [-1.0, 1.0]:
			var sd: float = float(side_val)
			var rib_pts := PackedVector3Array([
				Vector3(sd * 0.02, ry + 0.11, rz - 0.01),
				Vector3(sd * rw, ry + 0.03, rz + 0.02),
				Vector3(sd * rw * 0.82, ry - 0.09, rz + 0.05),
				Vector3(0.0, ry - 0.12, rz + 0.07),
			])
			MB.add_mesh(spine_front, MB.build_lofted_tube(rib_pts, PackedFloat32Array([0.018, 0.022, 0.019, 0.016]), 6, true, true), skel_bone_mat)

	# Bold Black/Crimson V-Seal on Chest & Dorsal Crest Markings
	var chest_v_pts := PackedVector3Array([
		Vector3(0.0, -0.04, 0.48),
		Vector3(0.0, 0.12, 0.46),
		Vector3(0.0, 0.22, 0.40),
	])
	MB.add_mesh(spine_front, MB.build_lofted_tube(chest_v_pts, PackedFloat32Array([0.032, 0.044, 0.030]), 8, true, true, Vector2(1.4, 0.5)), seal_mat)
	for side_val in [-1.0, 1.0]:
		var side: float = float(side_val)
		var v_branch_pts := PackedVector3Array([
			Vector3(0.0, 0.06, 0.47),
			Vector3(side * 0.10, 0.16, 0.43),
			Vector3(side * 0.16, 0.24, 0.36),
		])
		MB.add_mesh(spine_front, MB.build_lofted_tube(v_branch_pts, PackedFloat32Array([0.022, 0.026, 0.016]), 7, true, true, Vector2(1.2, 0.55)), seal_mat)
	for fbi in 2:
		var fbz: float = 0.08 + float(fbi) * 0.15
		var fby: float = 0.18 + float(fbi) * 0.04
		var front_band := MB.build_curved_plate(0.16, 0.16, 110.0, 0.042, 0.012, 8, 2, 0.0)
		MB.add_mesh(spine_front, front_band, seal_mat, Vector3(0.0, fby, fbz), Vector3(-90.0, 0.0, 0.0))

	var spine_rear := Node3D.new()
	spine_rear.name = "KuramaSpineRear"
	spine_rear.position = Vector3(0.0, 0.0, -0.02)
	spine_center.add_child(spine_rear)

	var rear_pts := PackedVector3Array([
		Vector3(0.0, 0.00, 0.02),
		Vector3(0.0, 0.015, -0.14),
		Vector3(0.0, 0.02, -0.32),
		Vector3(0.0, -0.02, -0.50),
	])
	var rear_rads := PackedFloat32Array([0.176, 0.195, 0.215, 0.165])
	MB.add_mesh(spine_rear, MB.build_lofted_tube(rear_pts, rear_rads, 14, true, true, Vector2(0.95, 1.05)), body_chakra)

	# Glowing Internal Lumbar Vertebrae & Pelvis Core
	var inner_spine_r := PackedVector3Array([
		Vector3(0.0, 0.02, 0.02),
		Vector3(0.0, 0.045, -0.16),
		Vector3(0.0, 0.04, -0.34),
		Vector3(0.0, 0.0, -0.46),
	])
	MB.add_mesh(spine_rear, MB.build_lofted_tube(inner_spine_r, PackedFloat32Array([0.036, 0.040, 0.038, 0.030]), 8, true, true), skel_bone_mat)
	for rvi in 3:
		MB.add_sphere(spine_rear, 0.042, Vector3(0.0, 0.095, -0.10 - float(rvi) * 0.13), skel_bone_mat, Vector3(0.65, 1.35, 0.85))

	# Rear Back-Seal Bands along Loins
	for rbi in 2:
		var rbz: float = -0.10 - float(rbi) * 0.16
		var rear_band := MB.build_curved_plate(0.16, 0.16, 110.0, 0.044, 0.012, 8, 2, 0.0)
		MB.add_mesh(spine_rear, rear_band, seal_mat, Vector3(0.0, 0.15, rbz), Vector3(-90.0, 0.0, 0.0))

	# --- B) Sculpted Sharp Vulpine Neck, Head/Snout, Cheek Mane, Crimson Slit Eyes, Glowing Maw & Bijuu-Orb ---
	var neck_piv := Node3D.new()
	neck_piv.name = "KuramaNeck"
	neck_piv.position = Vector3(0.0, 0.14, 0.40)
	spine_front.add_child(neck_piv)

	var neck_pts := PackedVector3Array([
		Vector3(0.0, -0.04, -0.04),
		Vector3(0.0, 0.04, 0.06),
		Vector3(0.0, 0.12, 0.16),
	])
	var neck_rads := PackedFloat32Array([0.182, 0.168, 0.156])
	MB.add_mesh(neck_piv, MB.build_lofted_tube(neck_pts, neck_rads, 14, true, true, Vector2(1.02, 0.96)), body_chakra)
	MB.add_mesh(neck_piv, MB.build_lofted_tube(neck_pts, PackedFloat32Array([0.042, 0.038, 0.034]), 8, true, true), skel_bone_mat)
	for nm_s in [-1.0, 1.0]:
		var n_mane := MB.build_curved_horn(0.26, 0.046, 0.006, nm_s * 0.05, -0.08, 6, 7)
		MB.add_mesh(neck_piv, n_mane, body_chakra, Vector3(nm_s * 0.13, 0.06, 0.02), Vector3(-42.0, 0.0, -nm_s * 42.0))

	var head_piv := Node3D.new()
	head_piv.name = "KuramaHead"
	head_piv.position = Vector3(0.0, 0.10, 0.16)
	neck_piv.add_child(head_piv)

	# Sharp angular vulpine cranium & tapering fox muzzle bridge
	var head_pts := PackedVector3Array([
		Vector3(0.0, 0.02, -0.02),
		Vector3(0.0, 0.11, 0.12),
		Vector3(0.0, 0.14, 0.27),
		Vector3(0.0, 0.105, 0.43),
		Vector3(0.0, 0.082, 0.56),
	])
	var head_rads := PackedFloat32Array([0.162, 0.182, 0.132, 0.062, 0.024])
	MB.add_mesh(head_piv, MB.build_lofted_tube(head_pts, head_rads, 14, true, true, Vector2(1.10, 0.72)), body_chakra)
	# Internal glowing skull core showing through translucent chakra face
	MB.add_sphere(head_piv, 0.072, Vector3(0.0, 0.11, 0.14), skel_bone_mat, Vector3(1.02, 0.78, 1.24))

	# Glowing magma-orange upper mouth palate + sharp contoured black fox nose tip (NO round ball nose!)
	var palate_pts := PackedVector3Array([
		Vector3(0.0, 0.058, 0.21),
		Vector3(0.0, 0.062, 0.36),
		Vector3(0.0, 0.066, 0.49),
	])
	MB.add_mesh(head_piv, MB.build_lofted_tube(palate_pts, PackedFloat32Array([0.072, 0.052, 0.026]), 8, true, true, Vector2(1.06, 0.30)), mouth_glow_mat)
	MB.add_mesh(head_piv, MB.build_curved_horn(0.036, 0.016, 0.004, 0.0, -0.006, 4, 6), seal_mat, Vector3(0.0, 0.094, 0.548), Vector3(108.0, 0.0, 0.0))

	# Articulated Lower Jaw + Glowing Throat Interior + Fangs (jaw contract 100% preserved!)
	var jaw_piv := Node3D.new()
	jaw_piv.name = "KuramaJaw"
	jaw_piv.position = Vector3(0.0, 0.05, 0.18)
	head_piv.add_child(jaw_piv)

	var jaw_pts := PackedVector3Array([
		Vector3(0.0, 0.0, -0.02),
		Vector3(0.0, -0.012, 0.10),
		Vector3(0.0, -0.018, 0.22),
		Vector3(0.0, -0.014, 0.34),
	])
	var jaw_rads := PackedFloat32Array([0.088, 0.070, 0.046, 0.020])
	MB.add_mesh(jaw_piv, MB.build_lofted_tube(jaw_pts, jaw_rads, 10, true, true, Vector2(1.10, 0.48)), limb_chakra)
	var tongue_pts := PackedVector3Array([
		Vector3(0.0, 0.008, 0.04),
		Vector3(0.0, -0.002, 0.16),
		Vector3(0.0, -0.005, 0.26),
	])
	MB.add_mesh(jaw_piv, MB.build_lofted_tube(tongue_pts, PackedFloat32Array([0.048, 0.038, 0.018]), 8, true, true, Vector2(1.08, 0.32)), mouth_glow_mat)

	# Bijuu-dama / Breath Charge Orb inside Mouth/Snout Front
	var bijuu_orb := Node3D.new()
	bijuu_orb.name = "KuramaBijuuOrb"
	bijuu_orb.position = Vector3(0.0, 0.03, 0.36)
	bijuu_orb.scale = Vector3.ONE * 0.12
	bijuu_orb.visible = false
	head_piv.add_child(bijuu_orb)
	MB.add_sphere(bijuu_orb, 0.066, Vector3.ZERO, bijuu_core_mat)
	MB.add_sphere(bijuu_orb, 0.096, Vector3.ZERO, bijuu_aura_mat)
	MB.add_torus(bijuu_orb, 0.104, 0.120, Vector3.ZERO, bijuu_aura_mat, Vector3(72.0, 18.0, 0.0))

	# Swept-back cheek fur manes, Dark Chakra eye-shadow markings, Crimson Slit Glowing Eyes, Fangs, & Tall Pointed Fox Ears
	var fox_ears: Array = []
	var upper_fang_mesh: ArrayMesh = MB.build_curved_horn(0.048, 0.010, 0.002, 0.0, -0.008, 5, 6)
	var lower_fang_mesh: ArrayMesh = MB.build_curved_horn(0.042, 0.009, 0.002, 0.0, -0.006, 5, 6)
	for side_val in [-1.0, 1.0]:
		var side: float = float(side_val)
		# Upper & lower canine fangs
		MB.add_mesh(head_piv, upper_fang_mesh, fang_mat, Vector3(side * 0.036, 0.062, 0.45), Vector3(172.0, 0.0, side * 6.0))
		MB.add_mesh(head_piv, lower_fang_mesh, fang_mat, Vector3(side * 0.046, 0.066, 0.35), Vector3(174.0, 0.0, side * 8.0))
		MB.add_mesh(jaw_piv, lower_fang_mesh, fang_mat, Vector3(side * 0.026, -0.002, 0.27), Vector3(-10.0, 0.0, -side * 8.0))
		MB.add_mesh(jaw_piv, lower_fang_mesh, fang_mat, Vector3(side * 0.038, -0.004, 0.18), Vector3(-8.0, 0.0, -side * 10.0), Vector3(0.85, 0.78, 0.85))

		# Multi-tiered fierce swept cheek fur mane tufts framing fox head
		for ci in 3:
			var ruff := MB.build_curved_horn(0.24 - float(ci) * 0.035, 0.044 - float(ci) * 0.005, 0.005, side * 0.06, -0.06, 6, 8)
			MB.add_mesh(head_piv, ruff, body_chakra, Vector3(side * 0.155, 0.12 - float(ci) * 0.045, 0.18 - float(ci) * 0.02), Vector3(-32.0 - float(ci) * 10.0, side * 14.0, -side * (56.0 + float(ci) * 16.0)))

		# Dark chakra beast eye-shadow wing beneath/behind crimson slit eyes
		var mark_pts := PackedVector3Array([
			Vector3(side * 0.042, 0.146, 0.352),
			Vector3(side * 0.088, 0.168, 0.325),
			Vector3(side * 0.138, 0.202, 0.258),
		])
		MB.add_mesh(head_piv, MB.build_lofted_tube(mark_pts, PackedFloat32Array([0.016, 0.028, 0.010]), 6, true, true, Vector2(1.0, 0.55)), eye_shadow_mat)

		# Piercing Torn Crimson Glowing Eyes + Vertical Slit Beast Pupil!
		var eye_pts := PackedVector3Array([
			Vector3(side * 0.046, 0.156, 0.350),
			Vector3(side * 0.085, 0.174, 0.332),
			Vector3(side * 0.122, 0.194, 0.278),
		])
		MB.add_mesh(head_piv, MB.build_lofted_tube(eye_pts, PackedFloat32Array([0.008, 0.018, 0.005]), 6, true, true), eye_crimson_glow)
		MB.add_cyl(head_piv, 0.002, 0.0045, 0.026, Vector3(side * 0.084, 0.174, 0.344), eye_slit_mat, Vector3(0.0, side * 18.0, -side * 12.0), 6)

		# 3 bold black cheek whisker-stripes
		for wi in 3:
			var wy: float = 0.132 - float(wi) * 0.023
			var w_pts := PackedVector3Array([
				Vector3(side * 0.088, wy, 0.325 - float(wi) * 0.015),
				Vector3(side * 0.152, wy + 0.014, 0.252 - float(wi) * 0.015),
				Vector3(side * 0.172, wy + 0.025, 0.165 - float(wi) * 0.015),
			])
			MB.add_mesh(head_piv, MB.build_lofted_tube(w_pts, PackedFloat32Array([0.006, 0.010, 0.004]), 6, true, true), seal_mat)

		# Taller Pointed Fox Ear (0.54m) with glowing inner rim!
		var ear_piv := Node3D.new()
		ear_piv.name = "KuramaEarL" if side < 0.0 else "KuramaEarR"
		ear_piv.position = Vector3(side * 0.115, 0.22, 0.15)
		var base_ear_rot := Vector3(deg_to_rad(-28.0), deg_to_rad(side * 14.0), deg_to_rad(-side * 18.0))
		ear_piv.rotation = base_ear_rot
		head_piv.add_child(ear_piv)
		MB.add_mesh(ear_piv, MB.build_curved_horn(0.54, 0.076, 0.007, side * 0.02, -0.07, 8, 9), body_chakra)
		MB.add_mesh(ear_piv, MB.build_curved_horn(0.38, 0.036, 0.004, side * 0.01, -0.03, 6, 7), seal_mat, Vector3(0.0, 0.02, 0.038))
		fox_ears.append({"node": ear_piv, "base_rot": base_ear_rot, "side": side})

	# --- C) 4 Articulated Translucent Flame Fox Legs with Glowing Internal Bones (3 joints each, paws grounded at world y = -0.90!) ---
	var f_claw_mesh: ArrayMesh = MB.build_curved_horn(0.055, 0.011, 0.002, 0.0, 0.012, 4, 5)
	var h_claw_mesh: ArrayMesh = MB.build_curved_horn(0.048, 0.010, 0.002, 0.0, 0.010, 4, 5)
	for side_val in [-1.0, 1.0]:
		var side: float = float(side_val)
		var f_prefix: String = "fl" if side < 0.0 else "fr"
		var r_prefix: String = "rl" if side < 0.0 else "rr"

		# Front Leg: spine_front (y=-0.22) -> upper (y=-0.17) -> lower (-0.47) -> paw (-0.84, pad -0.90)
		var f_upper := Node3D.new()
		f_upper.name = "Kurama%sUpper" % f_prefix.to_upper()
		f_upper.position = Vector3(side * 0.21, 0.05, 0.28)
		spine_front.add_child(f_upper)

		var f_up_pts := PackedVector3Array([
			Vector3(-side * 0.03, 0.05, -0.02),
			Vector3(side * 0.02, -0.11, 0.02),
			Vector3(side * 0.05, -0.30, 0.04),
		])
		MB.add_mesh(f_upper, MB.build_lofted_tube(f_up_pts, PackedFloat32Array([0.138, 0.116, 0.094]), 12, true, true, Vector2(0.92, 1.08)), limb_chakra)
		# Glowing internal humerus bone + clean chakra shoulder node (replaces dark grey joint toruses!)
		MB.add_mesh(f_upper, MB.build_lofted_tube(f_up_pts, PackedFloat32Array([0.036, 0.024, 0.032]), 8, true, true), skel_bone_mat)
		MB.add_torus(f_upper, 0.062, 0.078, Vector3(side * 0.06, 0.0, 0.03), skel_bone_mat, Vector3(0.0, 0.0, 90.0))
		var elbow_fluff := MB.build_curved_horn(0.20, 0.038, 0.005, side * 0.03, -0.09, 6, 7)
		MB.add_mesh(f_upper, elbow_fluff, limb_chakra, Vector3(side * 0.05, -0.29, 0.01), Vector3(-68.0, 0.0, -side * 16.0))

		var f_lower := Node3D.new()
		f_lower.name = "Kurama%sLower" % f_prefix.to_upper()
		f_lower.position = Vector3(side * 0.05, -0.30, 0.04)
		f_upper.add_child(f_lower)
		MB.add_sphere(f_lower, 0.086, Vector3.ZERO, limb_chakra, Vector3(0.92, 1.0, 1.04))
		MB.add_sphere(f_lower, 0.034, Vector3.ZERO, skel_bone_mat)

		var f_lo_pts := PackedVector3Array([
			Vector3(0.0, 0.02, -0.01),
			Vector3(-side * 0.01, -0.18, 0.06),
			Vector3(-side * 0.02, -0.37, 0.14),
		])
		MB.add_mesh(f_lower, MB.build_lofted_tube(f_lo_pts, PackedFloat32Array([0.092, 0.072, 0.058]), 10, true, true, Vector2(0.92, 1.06)), limb_chakra)
		MB.add_mesh(f_lower, MB.build_lofted_tube(f_lo_pts, PackedFloat32Array([0.026, 0.018, 0.024]), 7, true, true), skel_bone_mat)

		var f_paw := Node3D.new()
		f_paw.name = "Kurama%sPaw" % f_prefix.to_upper()
		f_paw.position = Vector3(-side * 0.02, -0.37, 0.14)
		f_lower.add_child(f_paw)
		MB.add_sphere(f_paw, 0.054, Vector3.ZERO, limb_chakra)
		# Bottom pad sits at y_local = -0.0254 - 0.072*0.48 = -0.060 (world y = -0.90!)
		MB.add_sphere(f_paw, 0.072, Vector3(0.0, -0.0254, 0.04), body_chakra, Vector3(1.18, 0.48, 1.45))
		for ci in 4:
			var cx: float = (float(ci) - 1.5) * 0.030
			MB.add_mesh(f_paw, f_claw_mesh, skel_bone_mat, Vector3(cx, -0.038, 0.115), Vector3(95.0, 0.0, 0.0))

		anim_parts[f_prefix + "_upper"] = f_upper
		anim_parts[f_prefix + "_lower"] = f_lower
		anim_parts[f_prefix + "_paw"] = f_paw

		# Hind Leg: spine_rear (y=-0.22) -> upper (y=-0.19) -> lower (-0.51) -> paw (-0.84, pad -0.90)
		var h_upper := Node3D.new()
		h_upper.name = "Kurama%sUpper" % r_prefix.to_upper()
		h_upper.position = Vector3(side * 0.18, 0.03, -0.30)
		spine_rear.add_child(h_upper)

		var h_up_pts := PackedVector3Array([
			Vector3(-side * 0.03, 0.04, 0.03),
			Vector3(side * 0.04, -0.14, -0.08),
			Vector3(side * 0.08, -0.32, -0.18),
		])
		MB.add_mesh(h_upper, MB.build_lofted_tube(h_up_pts, PackedFloat32Array([0.148, 0.118, 0.078]), 12, true, true, Vector2(0.90, 1.12)), limb_chakra)
		MB.add_mesh(h_upper, MB.build_lofted_tube(h_up_pts, PackedFloat32Array([0.038, 0.024, 0.028]), 8, true, true), skel_bone_mat)

		var h_lower := Node3D.new()
		h_lower.name = "Kurama%sLower" % r_prefix.to_upper()
		h_lower.position = Vector3(side * 0.08, -0.32, -0.18)
		h_upper.add_child(h_lower)
		MB.add_sphere(h_lower, 0.074, Vector3.ZERO, limb_chakra, Vector3(0.92, 1.0, 1.06))
		MB.add_sphere(h_lower, 0.028, Vector3.ZERO, skel_bone_mat)

		var h_lo_pts := PackedVector3Array([
			Vector3(0.0, 0.02, -0.01),
			Vector3(0.0, -0.16, 0.09),
			Vector3(0.0, -0.33, 0.20),
		])
		MB.add_mesh(h_lower, MB.build_lofted_tube(h_lo_pts, PackedFloat32Array([0.076, 0.062, 0.056]), 10, true, true, Vector2(0.92, 1.08)), limb_chakra)
		MB.add_mesh(h_lower, MB.build_lofted_tube(h_lo_pts, PackedFloat32Array([0.022, 0.016, 0.020]), 7, true, true), skel_bone_mat)

		var h_paw := Node3D.new()
		h_paw.name = "Kurama%sPaw" % r_prefix.to_upper()
		h_paw.position = Vector3(0.0, -0.33, 0.20)
		h_lower.add_child(h_paw)
		MB.add_sphere(h_paw, 0.050, Vector3.ZERO, limb_chakra)
		# Bottom pad sits at y_local = -0.0287 - 0.068*0.46 = -0.060 (world y = -0.90!)
		MB.add_sphere(h_paw, 0.068, Vector3(0.0, -0.0287, 0.03), body_chakra, Vector3(1.12, 0.46, 1.38))
		for ci in 4:
			var cx: float = (float(ci) - 1.5) * 0.026
			MB.add_mesh(h_paw, h_claw_mesh, skel_bone_mat, Vector3(cx, -0.040, 0.095), Vector3(94.0, 0.0, 0.0))

		anim_parts[r_prefix + "_upper"] = h_upper
		anim_parts[r_prefix + "_lower"] = h_lower
		anim_parts[r_prefix + "_paw"] = h_paw

	# --- D) 9 Multi-Joint S-Curved Tapered Flame Tails + Fluttering Cross-Plane Flame Tip Ribbons ---
	var tail_fan_piv := Node3D.new()
	tail_fan_piv.name = "KuramaTailFan"
	tail_fan_piv.position = Vector3(0.0, 0.06, -0.46)
	spine_rear.add_child(tail_fan_piv)

	var tail_roots: Array = []
	for ti in 9:
		var t_norm: float = (float(ti) / 8.0) * 2.0 - 1.0 # -1.0 .. +1.0
		var center_w: float = 1.0 - absf(t_norm)
		var is_outer: bool = (absf(t_norm) > 0.45)

		var t_mat: ShaderMaterial = MB.make_kurama_mat(
			Color(col_core.r, col_core.g, col_core.b, 0.44),
			Color(col_gold.r, col_gold.g, col_gold.b, 0.74),
			col_rim,
			1.9,
			2.6,
			0.20,
			0.48,
			0.055,
			float(ti) * 0.78
		)

		var j0 := Node3D.new()
		j0.name = "KuramaTail_%d" % ti
		j0.position = Vector3(t_norm * 0.14, -0.02 + center_w * 0.08, 0.0)
		var r0 := Vector3(
			deg_to_rad(-18.0 + center_w * 42.0),
			deg_to_rad(-t_norm * 66.0),
			deg_to_rad(-t_norm * 24.0)
		)
		j0.rotation = r0
		tail_fan_piv.add_child(j0)

		var tail_len: float = lerpf(1.22, 1.72, center_w)
		var t_pts := PackedVector3Array()
		var t_rads := PackedFloat32Array()
		for k in 10:
			var u: float = float(k) / 9.0
			var sx: float = sin(u * PI * 1.45) * 0.14 * (-signf(t_norm) if absf(t_norm) > 0.05 else 1.0)
			var sy: float = pow(u, 1.15) * tail_len * 0.78 + sin(u * PI) * 0.12
			var sz: float = -sin(u * PI * 0.85) * (0.48 if is_outer else 0.34) - u * 0.25
			t_pts.append(Vector3(sx, sy, sz))
			var bell: float = sin(clampf(u, 0.08, 0.96) * PI * 0.86 + 0.14)
			t_rads.append(maxf(0.008, (0.048 + 0.145 * bell) * (1.0 - pow(u, 2.2) * 0.92)))

		# Base joint j0 (stations 0..4)
		var base_pts := PackedVector3Array()
		var base_rads := PackedFloat32Array()
		for k in 5:
			base_pts.append(t_pts[k])
			base_rads.append(t_rads[k])
		MB.add_mesh(j0, MB.build_lofted_tube(base_pts, base_rads, 10, true, true, Vector2(1.06, 0.96)), t_mat)

		# Mid/tip joint j1 (stations 4..9 relative to t_pts[4]) + twin crossed flame ribbons
		var j1 := Node3D.new()
		j1.name = "KuramaTailTip_%d" % ti
		j1.position = t_pts[4]
		j0.add_child(j1)
		MB.add_sphere(j1, t_rads[4] * 0.96, Vector3.ZERO, t_mat, Vector3(1.04, 0.98, 0.96))

		var tip_pts := PackedVector3Array()
		var tip_rads := PackedFloat32Array()
		for k in range(4, 10):
			tip_pts.append(t_pts[k] - t_pts[4])
			tip_rads.append(t_rads[k])
		MB.add_mesh(j1, MB.build_lofted_tube(tip_pts, tip_rads, 10, true, true, Vector2(1.06, 0.96)), t_mat)

		var fin_sheet: ArrayMesh = MB.build_flame_blade_sheet(tail_len * 0.70, 0.30, 0.18, 10)
		MB.add_mesh(j1, fin_sheet, flame_fin_mat, Vector3.ZERO, Vector3(-62.0, 0.0, 0.0))
		MB.add_mesh(j1, fin_sheet, flame_fin_mat, tip_pts[tip_pts.size() - 1] * 0.55, Vector3(-56.0, 0.0, 72.0))

		tail_roots.append({
			"j0": j0,
			"j1": j1,
			"base_rot": r0,
			"t_norm": t_norm,
			"center_w": center_w,
			"index": ti,
		})

	# --- E) EXACTLY 6 Matte Obsidian Truth-Seeking Orbs (symmetric semicircle ±18°, ±48°, ±78°!) ---
	var tso_arc_pivot := Node3D.new()
	tso_arc_pivot.name = "KuramaTSOArc"
	tso_arc_pivot.position = Vector3(0.0, 0.16, -0.44)
	fox_root.add_child(tso_arc_pivot)

	var tso_angles_deg: Array[float] = [-78.0, -48.0, -18.0, 18.0, 48.0, 78.0]
	var tso_orbs: Array = []
	var arc_rad: float = 1.05
	for oi in 6:
		var ang: float = deg_to_rad(tso_angles_deg[oi])
		var base_pos := Vector3(sin(ang) * arc_rad, cos(ang) * arc_rad - 0.02, -0.06)
		var orb_piv := Node3D.new()
		orb_piv.name = "KuramaTSO_%d" % oi
		orb_piv.position = base_pos
		tso_arc_pivot.add_child(orb_piv)
		# Pure matte obsidian sphere with crisp thin silver Fresnel rim (#C8D0DC), NO gold torus!
		MB.add_sphere(orb_piv, 0.105, Vector3.ZERO, tso_mat)
		tso_orbs.append({"node": orb_piv, "base_pos": base_pos, "angle": ang, "index": oi})

	anim_parts["fox_root"] = fox_root
	anim_parts["spine_center"] = spine_center
	anim_parts["spine_front"] = spine_front
	anim_parts["spine_rear"] = spine_rear
	anim_parts["neck"] = neck_piv
	anim_parts["head"] = head_piv
	anim_parts["jaw"] = jaw_piv
	anim_parts["bijuu_orb"] = bijuu_orb
	anim_parts["fox_ears"] = fox_ears
	anim_parts["tail_fan"] = tail_fan_piv
	anim_parts["tso_arc"] = tso_arc_pivot
	anim_parts["tso_orbs"] = tso_orbs
	anim_parts["tail_roots"] = tail_roots

	return {
		"hide_human_body": true,
		"rig_scale": 1.42,
		"hover_y": 0.0,
		"chains": chains,
		"orbiters": orbiters,
		"anim_parts": anim_parts,
		"palette": {},
		"custom_animate": animate,
	}


# ==============================================================================
# 2. ITACHI MANGEKYO ARMORED SUSANOO (Ribcage + Pauldrons + Totsuka + Yata Mirror)
# ==============================================================================
static func _build_susanoo(root: Node3D, accent_col: Color) -> Dictionary:
	var chains: Array = []
	var orbiters: Array = []
	var anim_parts: Dictionary = {"form": "susanoo"}

	var flame_core: Color = Color(1.0, 0.30, 0.04).lerp(accent_col, 0.25)
	var flame_rim: Color = Color(1.0, 0.88, 0.36)

	var rib_aura: ShaderMaterial = MB.make_aura_mat(flame_core, flame_rim, 0.72, 2.05, 2.8, 4.4)
	var armor_aura: ShaderMaterial = MB.make_aura_mat(Color(0.96, 0.22, 0.04), Color(1.0, 0.82, 0.26), 0.84, 2.25, 2.2, 3.8)
	var armor_toon: ShaderMaterial = MB.make_toon_mat(
		Color(1.0, 0.36, 0.08),
		Color(1.0, 0.92, 0.46),
		0.85,
		0.016,
		Color(0.28, 0.04, 0.02, 1.0)
	)
	var totsuka_aura: ShaderMaterial = MB.make_aura_mat(Color(1.0, 0.42, 0.05), Color(1.0, 0.98, 0.68), 0.90, 2.65, 4.6, 6.2)
	var totsuka_core_glow: StandardMaterial3D = MB.make_glow_mat(Color(1.0, 0.96, 0.72), 3.0, 0.92)
	var yata_aura: ShaderMaterial = MB.make_aura_mat(Color(1.0, 0.36, 0.06), Color(1.0, 0.96, 0.64), 0.84, 2.45, 3.2, 5.2)
	var eye_glow: StandardMaterial3D = MB.make_glow_mat(Color(1.0, 0.95, 0.58), 3.2, 1.0)

	var susanoo_shell := Node3D.new()
	susanoo_shell.name = "SusanooShell"
	root.add_child(susanoo_shell)

	# --- A) Articulated Spine + Vertebral Dorsal Spikes ---
	var spine_pts := PackedVector3Array([
		Vector3(0.0, -0.34, -0.52),
		Vector3(0.0, -0.06, -0.58),
		Vector3(0.0, 0.24, -0.60),
		Vector3(0.0, 0.56, -0.56),
		Vector3(0.0, 0.86, -0.44),
	])
	var spine_rads := PackedFloat32Array([0.075, 0.105, 0.115, 0.105, 0.078])
	var spine_mesh: ArrayMesh = MB.build_lofted_tube(spine_pts, spine_rads, 10, true, true, Vector2(1.15, 0.88))
	MB.add_mesh(susanoo_shell, spine_mesh, rib_aura)

	var vert_spike: ArrayMesh = MB.build_faceted_shard(0.24, 0.055, 6, 0.28)
	for vi in 6:
		var vy: float = -0.22 + float(vi) * 0.19
		var vz: float = -0.56 - sin(float(vi) / 5.0 * PI) * 0.06
		MB.add_mesh(susanoo_shell, vert_spike, armor_aura, Vector3(0.0, vy, vz), Vector3(-102.0, 0.0, 0.0))

	# --- B) 4 Pairs of Curved Arched 3D Skeletal Ribs (Spine -> Flanks -> Sternum) ---
	var rib_ys: Array[float] = [-0.14, 0.08, 0.30, 0.52]
	var rib_ws: Array[float] = [0.56, 0.72, 0.84, 0.76]
	var rib_front_zs: Array[float] = [0.32, 0.42, 0.46, 0.40]
	for ri in 4:
		var ry: float = rib_ys[ri]
		var rw: float = rib_ws[ri]
		var rfz: float = rib_front_zs[ri]
		for side_val in [-1.0, 1.0]:
			var side: float = float(side_val)
			var r_pts := PackedVector3Array([
				Vector3(side * 0.06, ry + 0.06, -0.56),
				Vector3(side * (rw * 0.56), ry + 0.08, -0.46),
				Vector3(side * (rw * 0.96), ry + 0.03, -0.18),
				Vector3(side * rw, ry - 0.03, 0.12),
				Vector3(side * (rw * 0.68), ry - 0.07, rfz * 0.82),
				Vector3(side * 0.20, ry - 0.09, rfz),
			])
			var r_rads := PackedFloat32Array([0.056, 0.064, 0.068, 0.062, 0.052, 0.036])
			var rib_mesh: ArrayMesh = MB.build_lofted_tube(r_pts, r_rads, 8, true, true, Vector2(0.72, 1.32))
			MB.add_mesh(susanoo_shell, rib_mesh, rib_aura)

	# Upper collarbone / clavicle armor arch connecting shoulders
	var clav_pts := PackedVector3Array([
		Vector3(-0.74, 0.62, -0.18),
		Vector3(-0.46, 0.70, -0.32),
		Vector3(0.0, 0.74, -0.38),
		Vector3(0.46, 0.70, -0.32),
		Vector3(0.74, 0.62, -0.18),
	])
	var clav_rads := PackedFloat32Array([0.068, 0.082, 0.092, 0.082, 0.068])
	MB.add_mesh(susanoo_shell, MB.build_lofted_tube(clav_pts, clav_rads, 10, true, true), armor_aura)

	# --- C) Dramatic Flaming Samurai Armor Shoulder Pauldrons (Layered Sode) ---
	var sode_plate: ArrayMesh = MB.build_wing_feather(0.56, 0.22, 0.036, 0.12)
	var pauldron_horn: ArrayMesh = MB.build_curved_horn(0.46, 0.072, 0.010, 0.14, -0.06, 8, 8)
	var pauldrons: Array = []
	for side_val in [-1.0, 1.0]:
		var side: float = float(side_val)
		var p_piv := Node3D.new()
		p_piv.name = "SusanooPauldronL" if side < 0.0 else "SusanooPauldronR"
		p_piv.position = Vector3(side * 0.74, 0.68, -0.08)
		var p_base_rot := Vector3(0.0, 0.0, -side * deg_to_rad(14.0))
		p_piv.rotation = p_base_rot
		susanoo_shell.add_child(p_piv)
		for li in 4:
			var lf: float = float(li)
			MB.add_mesh(
				p_piv,
				sode_plate,
				armor_aura if li % 2 == 0 else armor_toon,
				Vector3(side * (0.04 + lf * 0.06), 0.10 - lf * 0.11, -0.04 + lf * 0.02),
				Vector3(16.0 - lf * 8.0, side * (86.0 - lf * 4.0), -side * (24.0 + lf * 10.0)),
				Vector3(1.0, 1.0 - lf * 0.08, 1.0)
			)
		MB.add_mesh(
			p_piv,
			pauldron_horn,
			armor_aura,
			Vector3(side * 0.06, 0.12, -0.04),
			Vector3(-14.0, 0.0, -side * 28.0),
			Vector3(side, 1.0, 1.0)
		)
		pauldrons.append({"node": p_piv, "base_rot": p_base_rot, "side": side})

	# --- D) Fiery Tengu / Oni Spirit Crown Crest Behind & Above Head ---
	var crown_piv := Node3D.new()
	crown_piv.name = "SusanooCrown"
	crown_piv.position = Vector3(0.0, 0.94, -0.26)
	susanoo_shell.add_child(crown_piv)

	# Hooded tengu brow arch
	var brow_pts := PackedVector3Array([
		Vector3(-0.38, -0.06, -0.02),
		Vector3(-0.20, 0.08, 0.14),
		Vector3(0.0, 0.02, 0.22),
		Vector3(0.20, 0.08, 0.14),
		Vector3(0.38, -0.06, -0.02),
	])
	var brow_rads := PackedFloat32Array([0.048, 0.068, 0.076, 0.068, 0.048])
	MB.add_mesh(crown_piv, MB.build_lofted_tube(brow_pts, brow_rads, 8, true, true), armor_aura)

	# Fierce glowing Susanoo eyes + central tengu nose ridge
	var eye_mesh: ArrayMesh = MB.build_faceted_shard(0.14, 0.036, 4, 0.5)
	for side_val in [-1.0, 1.0]:
		var side: float = float(side_val)
		MB.add_mesh(
			crown_piv,
			eye_mesh,
			eye_glow,
			Vector3(side * 0.15, -0.02, 0.16),
			Vector3(0.0, side * 14.0, -side * 76.0)
		)
	var nose_mesh: ArrayMesh = MB.build_curved_horn(0.20, 0.045, 0.012, 0.0, 0.10, 6, 8)
	MB.add_mesh(crown_piv, nose_mesh, armor_toon, Vector3(0.0, -0.02, 0.16), Vector3(72.0, 0.0, 0.0))

	# Twin sweeping Kabuto / Oni crescent horns + central blazing crest jewel
	var kabuto_horn: ArrayMesh = MB.build_curved_horn(0.66, 0.082, 0.010, 0.28, -0.08, 10, 10)
	for side_val in [-1.0, 1.0]:
		var side: float = float(side_val)
		MB.add_mesh(
			crown_piv,
			kabuto_horn,
			armor_aura,
			Vector3(side * 0.22, 0.08, 0.02),
			Vector3(-10.0, 0.0, -side * 24.0),
			Vector3(side, 1.0, 1.0)
		)
	var crest_jewel: ArrayMesh = MB.build_faceted_shard(0.32, 0.068, 6, 0.34)
	MB.add_mesh(crown_piv, crest_jewel, totsuka_aura, Vector3(0.0, 0.08, 0.16), Vector3(12.0, 0.0, 0.0))

	# Flaming spirit mane plumes fanning upward behind crown
	var mane_plume: ArrayMesh = MB.build_wing_feather(0.56, 0.14, 0.026, 0.14)
	for mi in 5:
		var mf: float = float(mi) - 2.0
		MB.add_mesh(
			crown_piv,
			mane_plume,
			rib_aura,
			Vector3(mf * 0.14, 0.16 - absf(mf) * 0.04, -0.10),
			Vector3(-56.0, 180.0 - mf * 16.0, mf * 18.0)
		)

	# --- E) Two Colossal Ethereal Articulated Arms (+X = Totsuka Blade, -X = Yata Mirror) ---
	var upper_arm_pts := PackedVector3Array([
		Vector3(0.0, 0.0, 0.0),
		Vector3(0.0, -0.22, 0.04),
		Vector3(0.0, -0.46, 0.10),
	])
	var upper_arm_rads := PackedFloat32Array([0.155, 0.138, 0.118])
	var upper_arm_mesh: ArrayMesh = MB.build_lofted_tube(upper_arm_pts, upper_arm_rads, 10, true, true)

	var forearm_pts := PackedVector3Array([
		Vector3(0.0, 0.0, 0.0),
		Vector3(0.0, -0.05, 0.22),
		Vector3(0.0, -0.04, 0.48),
		Vector3(0.0, 0.0, 0.64),
	])
	var forearm_rads := PackedFloat32Array([0.125, 0.152, 0.126, 0.102])
	var forearm_mesh: ArrayMesh = MB.build_lofted_tube(forearm_pts, forearm_rads, 10, true, true)

	var finger_claw: ArrayMesh = MB.build_curved_horn(0.22, 0.032, 0.008, 0.02, 0.08, 6, 6)
	var vambrace_plate: ArrayMesh = MB.build_wing_feather(0.42, 0.13, 0.026, 0.06)

	# Right Arm (+X): Gripping Blazing TOTSUKA SPIRIT BLADE
	var r_arm_piv := Node3D.new()
	r_arm_piv.name = "SusanooRightArm"
	r_arm_piv.position = Vector3(0.86, 0.56, -0.04)
	var r_arm_base := Vector3(deg_to_rad(-16.0), deg_to_rad(-14.0), deg_to_rad(-12.0))
	r_arm_piv.rotation = r_arm_base
	susanoo_shell.add_child(r_arm_piv)
	MB.add_mesh(r_arm_piv, upper_arm_mesh, rib_aura)

	var r_elbow_piv := Node3D.new()
	r_elbow_piv.name = "SusanooRightElbow"
	r_elbow_piv.position = Vector3(0.0, -0.44, 0.10)
	var r_elbow_base := Vector3(deg_to_rad(-10.0), deg_to_rad(10.0), 0.0)
	r_elbow_piv.rotation = r_elbow_base
	r_arm_piv.add_child(r_elbow_piv)
	MB.add_mesh(r_elbow_piv, forearm_mesh, rib_aura)
	MB.add_mesh(r_elbow_piv, vambrace_plate, armor_aura, Vector3(0.11, 0.04, 0.14), Vector3(0.0, 12.0, -35.0))

	# Gripping spirit fist + claws
	MB.add_sphere(r_elbow_piv, 0.14, Vector3(0.0, 0.0, 0.68), armor_aura, Vector3(1.05, 0.96, 1.15))
	for fi in 4:
		var ff: float = (float(fi) - 1.5) * 0.045
		MB.add_mesh(r_elbow_piv, finger_claw, armor_toon, Vector3(-0.08, ff, 0.72), Vector3(84.0, -28.0, 0.0))

	# Totsuka Blade (Sake Gourd Hilt + Blazing Ethereal Katana)
	var totsuka_root := Node3D.new()
	totsuka_root.name = "TotsukaBlade"
	totsuka_root.position = Vector3(0.0, 0.02, 0.72)
	totsuka_root.rotation_degrees = Vector3(-18.0, -6.0, 0.0)
	r_elbow_piv.add_child(totsuka_root)

	# Sculpted Sake Gourd Hilt (pinched double-bulb lofted tube along -Z to 0)
	var gourd_pts := PackedVector3Array([
		Vector3(0.0, 0.0, -0.44),
		Vector3(0.0, 0.0, -0.34),
		Vector3(0.0, 0.0, -0.22),
		Vector3(0.0, 0.0, -0.12),
		Vector3(0.0, 0.0, -0.02),
		Vector3(0.0, 0.0, 0.08),
	])
	var gourd_rads := PackedFloat32Array([0.040, 0.145, 0.072, 0.112, 0.056, 0.088])
	MB.add_mesh(totsuka_root, MB.build_lofted_tube(gourd_pts, gourd_rads, 12, true, true), armor_toon)

	# Blazing Totsuka Spirit Blade (outer flame blade + incandescent inner core + hilt flames)
	var totsuka_blade_mesh: ArrayMesh = MB.build_blade_mesh(1.92, 0.24, 0.062, 0.16, 12, false)
	var totsuka_core_mesh: ArrayMesh = MB.build_blade_mesh(1.78, 0.11, 0.032, 0.14, 10, false)
	MB.add_mesh(totsuka_root, totsuka_blade_mesh, totsuka_aura, Vector3(0.0, 0.0, 0.08))
	MB.add_mesh(totsuka_root, totsuka_core_mesh, totsuka_core_glow, Vector3(0.0, 0.0, 0.10))

	var hilt_wisp: ArrayMesh = MB.build_curved_horn(0.36, 0.048, 0.006, 0.08, 0.14, 7, 8)
	for wi in 3:
		var wang: float = float(wi) * TAU / 3.0
		MB.add_mesh(
			totsuka_root,
			hilt_wisp,
			totsuka_aura,
			Vector3(cos(wang) * 0.06, sin(wang) * 0.06, 0.08),
			Vector3(65.0, 0.0, rad_to_deg(wang))
		)

	# Left Arm (-X): Gripping Curved Hexagonal YATA MIRROR SHIELD
	var l_arm_piv := Node3D.new()
	l_arm_piv.name = "SusanooLeftArm"
	l_arm_piv.position = Vector3(-0.86, 0.56, -0.04)
	var l_arm_base := Vector3(deg_to_rad(-18.0), deg_to_rad(18.0), deg_to_rad(14.0))
	l_arm_piv.rotation = l_arm_base
	susanoo_shell.add_child(l_arm_piv)
	MB.add_mesh(l_arm_piv, upper_arm_mesh, rib_aura)

	var l_elbow_piv := Node3D.new()
	l_elbow_piv.name = "SusanooLeftElbow"
	l_elbow_piv.position = Vector3(0.0, -0.44, 0.10)
	var l_elbow_base := Vector3(deg_to_rad(-12.0), deg_to_rad(-16.0), 0.0)
	l_elbow_piv.rotation = l_elbow_base
	l_arm_piv.add_child(l_elbow_piv)
	MB.add_mesh(l_elbow_piv, forearm_mesh, rib_aura)
	MB.add_mesh(l_elbow_piv, vambrace_plate, armor_aura, Vector3(-0.11, 0.04, 0.14), Vector3(0.0, -12.0, 35.0))
	MB.add_sphere(l_elbow_piv, 0.14, Vector3(0.0, 0.0, 0.66), armor_aura, Vector3(1.05, 0.96, 1.15))

	# Yata Mirror Hexagonal Curved Shield
	var yata_root := Node3D.new()
	yata_root.name = "YataMirrorShield"
	yata_root.position = Vector3(-0.08, 0.04, 0.72)
	yata_root.rotation_degrees = Vector3(4.0, -24.0, 0.0)
	l_elbow_piv.add_child(yata_root)

	var yata_dome: ArrayMesh = _build_hex_mirror_mesh(0.56, 0.16)
	MB.add_mesh(yata_root, yata_dome, yata_aura)
	var yata_rim: ArrayMesh = MB.build_band_ring(0.54, 0.54, 0.072, 0.055, 6)
	MB.add_mesh(yata_root, yata_rim, armor_toon, Vector3(0.0, 0.0, 0.02), Vector3(90.0, 0.0, 0.0))
	var yata_inner_ring: ArrayMesh = MB.build_band_ring(0.28, 0.28, 0.045, 0.032, 6)
	MB.add_mesh(yata_root, yata_inner_ring, totsuka_core_glow, Vector3(0.0, 0.0, 0.10), Vector3(90.0, 0.0, 0.0))

	# 6 corner flame spikes around the Yata Mirror hex frame
	var hex_spike: ArrayMesh = MB.build_curved_horn(0.26, 0.040, 0.006, 0.04, 0.06, 6, 6)
	for hi in 6:
		var hang: float = (float(hi) / 6.0) * TAU
		var hpos := Vector3(cos(hang) * 0.56, sin(hang) * 0.56, 0.02)
		MB.add_mesh(yata_root, hex_spike, totsuka_aura, hpos, Vector3(0.0, 0.0, rad_to_deg(hang) - 90.0))

	anim_parts["shell"] = susanoo_shell
	anim_parts["crown"] = crown_piv
	anim_parts["pauldrons"] = pauldrons
	anim_parts["r_arm"] = r_arm_piv
	anim_parts["r_arm_base"] = r_arm_base
	anim_parts["r_elbow"] = r_elbow_piv
	anim_parts["r_elbow_base"] = r_elbow_base
	anim_parts["l_arm"] = l_arm_piv
	anim_parts["l_arm_base"] = l_arm_base
	anim_parts["l_elbow"] = l_elbow_piv
	anim_parts["l_elbow_base"] = l_elbow_base
	anim_parts["totsuka"] = totsuka_root
	anim_parts["yata"] = yata_root

	return {
		"hide_human_body": false,
		"rig_scale": 1.0,
		"hover_y": 0.06,
		"chains": chains,
		"orbiters": orbiters,
		"anim_parts": anim_parts,
		"palette": {
			"primary_rim": Color(1.0, 0.44, 0.10),
			"iris": Color(1.0, 0.08, 0.08),
			"iris_emit": Color(1.0, 0.18, 0.06),
		},
		"custom_animate": animate,
	}


# ==============================================================================
# 3. SASUKE CURSE MARK STAGE 2 (Demon-Hand Wings + Chidori Arcs + Star Nose Mark)
# ==============================================================================
static func _build_curse_mark(root: Node3D) -> Dictionary:
	var chains: Array = []
	var orbiters: Array = []
	var anim_parts: Dictionary = {"form": "curse_mark"}

	var wing_skin: ShaderMaterial = MB.make_toon_mat(
		Color(0.32, 0.28, 0.38),
		Color(0.62, 0.52, 0.86),
		0.48,
		0.018,
		Color(0.03, 0.02, 0.06, 1.0)
	)
	var wing_web: ShaderMaterial = MB.make_toon_mat(
		Color(0.19, 0.16, 0.26),
		Color(0.50, 0.42, 0.78),
		0.44,
		0.016,
		Color(0.02, 0.02, 0.05, 1.0)
	)
	var claw_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.07, 0.06, 0.11),
		Color(0.68, 0.56, 0.96),
		0.55,
		0.014,
		Color(0.01, 0.01, 0.03, 1.0)
	)
	var dark_hair_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.09, 0.10, 0.22),
		Color(0.40, 0.52, 0.92),
		0.46,
		0.016,
		Color(0.02, 0.02, 0.05, 1.0)
	)
	var chidori_cyan: ShaderMaterial = MB.make_aura_mat(
		Color(0.20, 0.68, 1.0),
		Color(0.90, 0.98, 1.0),
		0.86,
		2.6,
		5.4,
		8.2
	)
	var chidori_dark: ShaderMaterial = MB.make_aura_mat(
		Color(0.42, 0.14, 0.86),
		Color(0.78, 0.54, 1.0),
		0.78,
		2.3,
		4.2,
		6.8
	)
	var mark_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.07, 0.05, 0.12),
		Color(0.55, 0.36, 0.94),
		0.45,
		0.008,
		Color(0.02, 0.01, 0.04, 1.0)
	)

	# --- A) Twin Massive Sculpted Clawed Demon-Hand Wings ---
	var wings: Array = []
	var stalk_pts := PackedVector3Array([
		Vector3(0.0, 0.0, 0.0),
		Vector3(0.20, 0.10, -0.08),
		Vector3(0.42, 0.22, -0.14),
		Vector3(0.58, 0.28, -0.12),
	])
	var stalk_rads := PackedFloat32Array([0.095, 0.088, 0.080, 0.105])
	var stalk_mesh: ArrayMesh = MB.build_lofted_tube(stalk_pts, stalk_rads, 10, true, true, Vector2(1.0, 0.82))

	var knuckle_ridge: ArrayMesh = MB.build_faceted_shard(0.16, 0.048, 6, 0.35)
	var web_blade_long: ArrayMesh = MB.build_wing_feather(0.98, 0.26, 0.026, 0.12)
	var web_blade_mid: ArrayMesh = MB.build_wing_feather(0.84, 0.24, 0.024, 0.10)
	var claw_tip_mesh: ArrayMesh = MB.build_curved_horn(0.20, 0.032, 0.005, 0.04, 0.06, 6, 8)

	# 5 finger-blade specs: [length, base_rad, z_angle_deg, y_sweep_deg, curve_x, curve_z]
	var finger_specs: Array = [
		[0.64, 0.048, -118.0, 14.0, 0.10, 0.08],  # Lower demonic thumb
		[1.10, 0.058, -32.0, -8.0, 0.18, -0.10],  # Upper leading index-blade
		[1.24, 0.062, -52.0, -14.0, 0.22, -0.14], # Longest middle wing-finger
		[1.06, 0.054, -74.0, -16.0, 0.18, -0.12], # Ring wing-finger
		[0.86, 0.046, -96.0, -12.0, 0.14, -0.08], # Lower pinky wing-finger
	]

	for side_val in [-1.0, 1.0]:
		var side: float = float(side_val)
		var wing_root := Node3D.new()
		wing_root.name = "CurseWingL" if side < 0.0 else "CurseWingR"
		wing_root.position = Vector3(side * 0.16, 0.28, -0.18)
		var base_root_rot := Vector3(deg_to_rad(6.0), deg_to_rad(-side * 22.0), deg_to_rad(side * 8.0))
		wing_root.rotation = base_root_rot
		root.add_child(wing_root)

		# Sculpted muscular wing stalk (mirrored along X via scale.x = side)
		MB.add_mesh(wing_root, stalk_mesh, wing_skin, Vector3.ZERO, Vector3.ZERO, Vector3(side, 1.0, 1.0))

		# Articulated giant clawed demon palm at end of stalk
		var palm_piv := Node3D.new()
		palm_piv.name = "CursePalmL" if side < 0.0 else "CursePalmR"
		palm_piv.position = Vector3(side * 0.56, 0.28, -0.12)
		var base_palm_rot := Vector3(deg_to_rad(-6.0), deg_to_rad(-side * 12.0), deg_to_rad(-side * 6.0))
		palm_piv.rotation = base_palm_rot
		wing_root.add_child(palm_piv)

		# Sculpted palm carapace (tapered organic cushion)
		var palm_pts := PackedVector3Array([
			Vector3(0.0, -0.04, 0.0),
			Vector3(side * 0.14, 0.02, -0.02),
			Vector3(side * 0.26, 0.06, -0.04),
		])
		var palm_rads := PackedFloat32Array([0.115, 0.142, 0.118])
		MB.add_mesh(palm_piv, MB.build_lofted_tube(palm_pts, palm_rads, 10, true, true, Vector2(0.76, 1.24)), wing_skin)

		# 5 sculpted curved finger-blades + razor black claws + webbed membranes
		for fi in finger_specs.size():
			var spec: Array = finger_specs[fi]
			var f_len: float = float(spec[0])
			var f_rad: float = float(spec[1])
			var f_zdeg: float = float(spec[2])
			var f_ydeg: float = float(spec[3])
			var f_cx: float = float(spec[4])
			var f_cz: float = float(spec[5])

			var finger_mesh: ArrayMesh = MB.build_curved_horn(f_len, f_rad, 0.012, f_cx, f_cz, 8, 8)
			var f_base_pos := Vector3(side * 0.22, 0.09 - float(fi) * 0.045, -0.02)
			var f_rot := Vector3(0.0, side * f_ydeg, side * f_zdeg)
			MB.add_mesh(palm_piv, finger_mesh, wing_skin, f_base_pos, f_rot, Vector3(side, 1.0, 1.0))

			# Knuckle spur
			MB.add_mesh(
				palm_piv,
				knuckle_ridge,
				wing_web,
				f_base_pos + Vector3(0.0, 0.0, -0.03),
				Vector3(-75.0, side * f_ydeg, side * (f_zdeg * 0.4))
			)

			# Obsidian razor claw continuing seamlessly out of finger tip
			var tip_local := Vector3(side * f_cx * sin(PI * 0.85), f_len * 0.96, f_cz)
			var f_basis := Basis.from_euler(Vector3(0.0, deg_to_rad(side * f_ydeg), deg_to_rad(side * f_zdeg)))
			var tip_pos: Vector3 = f_base_pos + f_basis * tip_local
			MB.add_mesh(
				palm_piv,
				claw_tip_mesh,
				claw_mat,
				tip_pos,
				Vector3(10.0, side * f_ydeg, side * (f_zdeg - 14.0)),
				Vector3(side, 1.0, 1.0)
			)

			# Webbing membrane blade bridging between fingers 1..4
			if fi >= 1 and fi < finger_specs.size() - 1:
				var web_m: ArrayMesh = web_blade_long if fi <= 2 else web_blade_mid
				MB.add_mesh(
					palm_piv,
					web_m,
					wing_web,
					f_base_pos + Vector3(side * 0.05, -0.04, -0.02),
					Vector3(12.0 + float(fi) * 14.0, side * 92.0, side * (16.0 - float(fi) * 18.0))
				)

		wings.append({
			"root": wing_root,
			"palm": palm_piv,
			"base_root_rot": base_root_rot,
			"base_palm_rot": base_palm_rot,
			"side": side,
		})

	# --- B) Crackling Dark Purple & Electric Cyan-White Chidori Lightning Arcs ---
	var lightning_arcs: Array = []
	for li in 8:
		var ang: float = (float(li) / 8.0) * TAU
		var arc_piv := Node3D.new()
		arc_piv.name = "ChidoriArc_%d" % li
		var base_pos := Vector3(cos(ang) * 0.56, 0.24 + sin(ang * 2.0) * 0.34, sin(ang) * 0.36 - 0.10)
		arc_piv.position = base_pos
		root.add_child(arc_piv)

		var bolt_pts := PackedVector3Array()
		var bolt_rads := PackedFloat32Array()
		var sgn: float = 1.0 if (li % 2 == 0) else -1.0
		for bi in 6:
			var bf: float = float(bi) / 5.0
			var jx: float = sin(float(bi) * 2.9 + float(li) * 1.7) * 0.14 * sgn
			var jy: float = (bf - 0.5) * 0.68
			var jz: float = cos(float(bi) * 2.4 + float(li) * 1.3) * 0.12
			bolt_pts.append(Vector3(jx, jy, jz))
			bolt_rads.append(0.026 * (1.0 - absf(bf - 0.5) * 1.4))
		var bolt_mesh: ArrayMesh = MB.build_lofted_tube(bolt_pts, bolt_rads, 6, true, true)
		var bolt_mat: ShaderMaterial = chidori_cyan if (li % 2 == 0) else chidori_dark
		MB.add_mesh(arc_piv, bolt_mesh, bolt_mat)
		lightning_arcs.append({
			"node": arc_piv,
			"base_pos": base_pos,
			"phase": float(li) * 1.37,
		})

	# --- C) Starry Nose Cross Mark + Wild Stage-2 Dark Spiked Hair Plumes ---
	var mark_bar: ArrayMesh = MB.build_faceted_shard(0.078, 0.012, 4, 0.5)
	MB.add_mesh(root, mark_bar, mark_mat, Vector3(0.0, 0.59, 0.206), Vector3(0.0, 0.0, 45.0))
	MB.add_mesh(root, mark_bar, mark_mat, Vector3(0.0, 0.59, 0.206), Vector3(0.0, 0.0, -45.0))

	# Sweeping wild Stage-2 hair spikes curving out behind crown
	var hair_spike: ArrayMesh = MB.build_curved_horn(0.36, 0.068, 0.008, 0.12, -0.14, 7, 8)
	for hi in 5:
		var hf: float = float(hi) - 2.0
		MB.add_mesh(
			root,
			hair_spike,
			dark_hair_mat,
			Vector3(hf * 0.09, 0.72 - absf(hf) * 0.04, -0.14),
			Vector3(-36.0 - absf(hf) * 8.0, -hf * 16.0, -hf * 26.0)
		)

	anim_parts["wings"] = wings
	anim_parts["lightning_arcs"] = lightning_arcs

	return {
		"hide_human_body": false,
		"rig_scale": 1.04,
		"hover_y": 0.04,
		"chains": chains,
		"orbiters": orbiters,
		"anim_parts": anim_parts,
		"palette": {
			"primary_rim": Color(0.42, 0.76, 1.0),
			"skin": Color(0.56, 0.52, 0.62),
			"hair": Color(0.09, 0.10, 0.24),
			"iris": Color(1.0, 0.76, 0.14),
			"iris_emit": Color(0.96, 0.44, 0.08),
		},
		"custom_animate": animate,
	}


# ==============================================================================
# 4. PAIN SIX PATHS RINNEGAN (Concentric Violet Halos + 6 TSO + 6 Black Spears)
# ==============================================================================
static func _build_rinnegan_six(root: Node3D, accent_col: Color) -> Dictionary:
	var chains: Array = []
	var orbiters: Array = []
	var anim_parts: Dictionary = {"form": "rinnegan_six"}

	var violet_core: Color = Color(0.56, 0.22, 0.96).lerp(accent_col, 0.30)
	var violet_rim: Color = Color(0.90, 0.74, 1.0)

	var halo_outer_aura: ShaderMaterial = MB.make_aura_mat(violet_core, violet_rim, 0.78, 2.25, 2.6, 4.2)
	var halo_inner_aura: ShaderMaterial = MB.make_aura_mat(Color(0.76, 0.44, 1.0), Color(0.98, 0.92, 1.0), 0.86, 2.55, -3.2, 5.2)
	var ripple_glow: StandardMaterial3D = MB.make_glow_mat(Color(0.84, 0.58, 1.0), 2.5, 0.85)
	var tso_obsidian: ShaderMaterial = MB.make_toon_mat(
		Color(0.04, 0.04, 0.07),
		Color(0.78, 0.44, 1.0),
		0.92,
		0.015,
		Color(0.01, 0.01, 0.03, 1.0)
	)
	var spear_metal: StandardMaterial3D = MB.make_metal_mat(
		Color(0.07, 0.06, 0.11),
		0.92,
		0.16,
		Color(0.58, 0.24, 0.98),
		0.72,
		0.012
	)

	# --- A) Double Concentric Sacred Rinnegan Chakra Halos Behind Back ---
	var halo_center := Node3D.new()
	halo_center.name = "RinneganHaloCenter"
	halo_center.position = Vector3(0.0, 0.42, -0.34)
	root.add_child(halo_center)

	var outer_piv := Node3D.new()
	outer_piv.name = "RinneHaloOuter"
	halo_center.add_child(outer_piv)
	var outer_ring_mesh: ArrayMesh = MB.build_band_ring(0.76, 0.76, 0.036, 0.038, 32)
	MB.add_mesh(outer_piv, outer_ring_mesh, halo_outer_aura, Vector3.ZERO, Vector3(90.0, 0.0, 0.0))

	# 6 sacred diamond spoke nodes on outer halo
	var spoke_mesh: ArrayMesh = MB.build_faceted_shard(0.22, 0.042, 6, 0.35)
	for si in 6:
		var sang: float = (float(si) / 6.0) * TAU
		var spos := Vector3(cos(sang) * 0.77, sin(sang) * 0.77, 0.0)
		MB.add_mesh(outer_piv, spoke_mesh, halo_inner_aura, spos, Vector3(0.0, 0.0, rad_to_deg(sang) - 90.0))

	var inner_piv := Node3D.new()
	inner_piv.name = "RinneHaloInner"
	halo_center.add_child(inner_piv)
	var mid_ring_mesh: ArrayMesh = MB.build_band_ring(0.50, 0.50, 0.030, 0.030, 28)
	MB.add_mesh(inner_piv, mid_ring_mesh, halo_inner_aura, Vector3.ZERO, Vector3(90.0, 0.0, 0.0))
	var core_ring_mesh: ArrayMesh = MB.build_band_ring(0.26, 0.26, 0.024, 0.024, 24)
	MB.add_mesh(inner_piv, core_ring_mesh, ripple_glow, Vector3.ZERO, Vector3(90.0, 0.0, 0.0))

	# --- B) 6 Orbiting Glossy Obsidian Truth-Seeking Orbs ---
	var tso_pivot := Node3D.new()
	tso_pivot.name = "RinneganTSOPivot"
	tso_pivot.position = Vector3(0.0, 0.42, -0.28)
	root.add_child(tso_pivot)

	var rinne_orbs: Array = []
	for oi in 6:
		var ang: float = (float(oi) / 6.0) * TAU + PI / 6.0
		var bpos := Vector3(cos(ang) * 0.64, sin(ang) * 0.64, 0.0)
		var orb_n := Node3D.new()
		orb_n.name = "RinneTSO_%d" % oi
		orb_n.position = bpos
		tso_pivot.add_child(orb_n)
		MB.add_sphere(orb_n, 0.084, Vector3.ZERO, tso_obsidian)
		MB.add_torus(orb_n, 0.102, 0.114, Vector3.ZERO, ripple_glow, Vector3(72.0, float(oi) * 35.0, 18.0))
		rinne_orbs.append({"node": orb_n, "angle": ang, "radius": 0.64, "index": oi})

	# --- C) 6 Floating Tapered Black Chakra Receiver Spears Orbiting Shoulders ---
	var spear_blade: ArrayMesh = MB.build_faceted_shard(0.88, 0.036, 6, 0.22)
	var spear_tail: ArrayMesh = MB.build_faceted_shard(0.26, 0.032, 6, 0.35)
	var spear_collar: ArrayMesh = MB.build_band_ring(0.044, 0.044, 0.036, 0.014, 12)
	var spears: Array = []

	for spi in 6:
		var side: float = -1.0 if spi < 3 else 1.0
		var tier: int = spi % 3 # 0 = lower flank, 1 = shoulder, 2 = upper crown flank
		var sx: float = side * (0.58 + float(tier) * 0.12 - (0.08 if tier == 2 else 0.0))
		var sy: float = 0.14 + float(tier) * 0.28
		var sz: float = -0.16 - float(tier) * 0.04
		var base_pos := Vector3(sx, sy, sz)
		var idle_rot := Vector3(
			deg_to_rad(-16.0 + float(tier) * 6.0),
			deg_to_rad(side * (16.0 - float(tier) * 4.0)),
			deg_to_rad(-side * 12.0)
		)

		var sp_piv := Node3D.new()
		sp_piv.name = "ChakraSpear_%d" % spi
		sp_piv.position = base_pos
		sp_piv.rotation = idle_rot
		root.add_child(sp_piv)

		# Point main faceted spear forward along +Z
		MB.add_mesh(sp_piv, spear_blade, spear_metal, Vector3(0.0, 0.0, -0.22), Vector3(90.0, 0.0, 0.0))
		MB.add_mesh(sp_piv, spear_tail, spear_metal, Vector3(0.0, 0.0, -0.22), Vector3(-90.0, 0.0, 0.0))
		MB.add_mesh(sp_piv, spear_collar, ripple_glow, Vector3(0.0, 0.0, -0.18), Vector3(90.0, 0.0, 0.0))

		spears.append({
			"node": sp_piv,
			"base_pos": base_pos,
			"idle_rot": idle_rot,
			"side": side,
			"tier": tier,
			"index": spi,
		})

	# --- D) Levitation Gravitational Wave Ring Beneath Waist ---
	var grav_piv := Node3D.new()
	grav_piv.name = "RinneGravityRing"
	grav_piv.position = Vector3(0.0, -0.62, 0.0)
	grav_piv.set_meta("orbit_spin", 1.6)
	grav_piv.set_meta("orbit_axis", "y")
	grav_piv.set_meta("base_hover_y", -0.62)
	root.add_child(grav_piv)
	var grav_ring: ArrayMesh = MB.build_band_ring(0.56, 0.56, 0.022, 0.026, 28)
	MB.add_mesh(grav_piv, grav_ring, halo_outer_aura)
	orbiters.append(grav_piv)

	anim_parts["halo_outer"] = outer_piv
	anim_parts["halo_inner"] = inner_piv
	anim_parts["halo_center"] = halo_center
	anim_parts["tso_pivot"] = tso_pivot
	anim_parts["tso_orbs"] = rinne_orbs
	anim_parts["spears"] = spears
	anim_parts["grav_ring"] = grav_piv

	return {
		"hide_human_body": false,
		"rig_scale": 1.0,
		"hover_y": 0.18,
		"chains": chains,
		"orbiters": orbiters,
		"anim_parts": anim_parts,
		"palette": {
			"primary_rim": Color(0.78, 0.46, 1.0),
			"iris": Color(0.78, 0.58, 1.0),
			"iris_emit": Color(0.74, 0.40, 1.0),
		},
		"custom_animate": animate,
	}


static func _lerp_rot(n: Node3D, target: Vector3, blend: float) -> void:
	if is_instance_valid(n):
		n.rotation = n.rotation.lerp(target, blend)


static func _lerp_pos(n: Node3D, target: Vector3, blend: float) -> void:
	if is_instance_valid(n):
		n.position = n.position.lerp(target, blend)


static func _lerp_scale(n: Node3D, target: Vector3, blend: float) -> void:
	if is_instance_valid(n):
		n.scale = n.scale.lerp(target, blend)


static func _apply_kurama_gait_leg(
	upper: Node3D,
	lower: Node3D,
	paw: Node3D,
	phase: float,
	spd: float,
	is_gallop: bool,
	is_hind: bool,
	blend: float
) -> void:
	var swing: float = sin(phase)
	var lift: float = maxf(0.0, cos(phase))
	var push: float = maxf(0.0, -swing)
	var ux: float = 0.0
	var lx: float = 0.0
	var px: float = 0.0
	if is_gallop:
		if not is_hind:
			ux = -0.78 * swing - 0.10
			lx = -0.68 * lift + 0.18 * push
			px = -(ux + lx) * (1.0 - lift * 0.85) + 0.42 * lift
		else:
			ux = -0.68 * swing + 0.10
			lx = -0.45 * lift + 0.34 * push
			px = -(ux + lx) * (1.0 - lift * 0.85) + 0.38 * lift
	else:
		if not is_hind:
			ux = (-0.44 * swing - 0.06) * spd
			lx = (-0.52 * lift + 0.14 * push) * spd
			px = -(ux + lx) * (1.0 - lift * 0.75) + 0.38 * spd * lift
		else:
			ux = (-0.44 * swing + 0.06) * spd
			lx = (-0.38 * lift + 0.22 * push) * spd
			px = -(ux + lx) * (1.0 - lift * 0.75) + 0.32 * spd * lift
	_lerp_rot(upper, Vector3(ux, 0.0, 0.0), blend)
	_lerp_rot(lower, Vector3(lx, 0.0, 0.0), blend)
	_lerp_rot(paw, Vector3(px, 0.0, 0.0), blend)


# ==============================================================================
# CUSTOM STATE-AWARE ANIMATION FOR ALL 4 NARUTO AWAKENINGS
# ==============================================================================
static func animate(
	t: float,
	dt: float,
	state: int,
	attack_phase: String,
	attack_id: String,
	anim_parts: Dictionary
) -> void:
	var form: String = str(anim_parts.get("form", ""))
	if form == "kurama_9tails":
		_animate_kurama(t, dt, state, attack_phase, attack_id, anim_parts)
	elif form == "susanoo":
		_animate_susanoo(t, dt, state, attack_phase, attack_id, anim_parts)
	elif form == "curse_mark":
		_animate_curse_mark(t, dt, state, attack_phase, attack_id, anim_parts)
	elif form == "rinnegan_six":
		_animate_rinnegan(t, dt, state, attack_phase, attack_id, anim_parts)


static func _animate_kurama(
	t: float,
	dt: float,
	state: int,
	attack_phase: String,
	attack_id: String,
	anim_parts: Dictionary
) -> void:
	var spd_ratio: float = float(anim_parts.get("_move_speed_ratio", 1.0 if state in [1, 2, 5] else 0.0))
	var on_floor: bool = bool(anim_parts.get("_is_on_floor", true))
	var _atk_prog: float = float(anim_parts.get("_attack_progress", 0.5))
	var phase_prog: float = float(anim_parts.get("_phase_progress", 0.5))
	var hit_t: float = float(anim_parts.get("_hit_reaction_timer", 0.0))

	var blend: float = clampf(dt * 14.0, 0.0, 1.0)
	var is_downed: bool = (state == STATE_DOWNED)
	var is_stunned: bool = (state == STATE_STUNNED) or (hit_t > 0.0 and not is_downed)
	var is_attacking: bool = (state == STATE_ATTACK) and not is_downed and not is_stunned
	var is_guarding: bool = (state == STATE_GUARD) and not is_downed and not is_stunned
	var is_dashing: bool = (state == STATE_DASH or state == STATE_CHASE_DASH) and not is_downed and not is_stunned
	var is_moving: bool = (state == STATE_MOVE) and not is_downed and not is_stunned
	var is_braking: bool = (state == STATE_BRAKE) and not is_downed and not is_stunned
	var is_charging: bool = (state == STATE_CHARGING) and not is_downed and not is_stunned
	var is_aiming: bool = (state == STATE_AIMING) and not is_downed and not is_stunned
	var is_airborne: bool = (not on_floor) and not is_attacking and not is_downed and not is_stunned and not is_guarding

	var fox_root: Node3D = anim_parts.get("fox_root") as Node3D
	var spine_center: Node3D = anim_parts.get("spine_center") as Node3D
	var spine_front: Node3D = anim_parts.get("spine_front") as Node3D
	var spine_rear: Node3D = anim_parts.get("spine_rear") as Node3D
	var neck: Node3D = anim_parts.get("neck") as Node3D
	var head: Node3D = anim_parts.get("head") as Node3D
	var jaw: Node3D = anim_parts.get("jaw") as Node3D
	var bijuu_orb: Node3D = anim_parts.get("bijuu_orb") as Node3D
	var tail_fan: Node3D = anim_parts.get("tail_fan") as Node3D

	var fl_up: Node3D = anim_parts.get("fl_upper") as Node3D
	var fl_lo: Node3D = anim_parts.get("fl_lower") as Node3D
	var fl_pw: Node3D = anim_parts.get("fl_paw") as Node3D
	var fr_up: Node3D = anim_parts.get("fr_upper") as Node3D
	var fr_lo: Node3D = anim_parts.get("fr_lower") as Node3D
	var fr_pw: Node3D = anim_parts.get("fr_paw") as Node3D
	var rl_up: Node3D = anim_parts.get("rl_upper") as Node3D
	var rl_lo: Node3D = anim_parts.get("rl_lower") as Node3D
	var rl_pw: Node3D = anim_parts.get("rl_paw") as Node3D
	var rr_up: Node3D = anim_parts.get("rr_upper") as Node3D
	var rr_lo: Node3D = anim_parts.get("rr_lower") as Node3D
	var rr_pw: Node3D = anim_parts.get("rr_paw") as Node3D

	var breath: float = sin(t * 2.8)
	var tremor: float = sin(t * 42.0)

	# Default resting targets (paws grounded cleanly at world y >= -0.90!)
	var root_pos := Vector3(0.0, 0.02, 0.0)
	var root_rot := Vector3.ZERO
	var sc_pos := Vector3(0.0, -0.215 + breath * 0.014, 0.02)
	var sc_rot := Vector3(0.0, sin(t * 1.4) * 0.03, 0.0)
	var sf_rot := Vector3(-breath * 0.025, 0.0, 0.0)
	var sr_rot := Vector3(breath * 0.020, 0.0, 0.0)
	var neck_rot := Vector3(-0.04 + sin(t * 2.8 - 0.5) * 0.035, 0.0, 0.0)
	var head_rot := Vector3(0.04 + sin(t * 2.8 - 0.9) * 0.04, sin(t * 1.6) * 0.07, 0.0)
	var jaw_deg: float = 6.5 + sin(t * 3.4) * 2.5

	var bijuu_vis: bool = false
	var bijuu_scl: float = 0.10

	var use_gait: bool = false
	var gait_gallop: bool = false
	var gait_spd: float = 1.0
	var gait_p_fl: float = 0.0
	var gait_p_fr: float = 0.0
	var gait_p_rl: float = 0.0
	var gait_p_rr: float = 0.0

	var fl_u_rot := Vector3.ZERO; var fl_l_rot := Vector3.ZERO; var fl_p_rot := Vector3.ZERO
	var fr_u_rot := Vector3.ZERO; var fr_l_rot := Vector3.ZERO; var fr_p_rot := Vector3.ZERO
	var rl_u_rot := Vector3.ZERO; var rl_l_rot := Vector3.ZERO; var rl_p_rot := Vector3.ZERO
	var rr_u_rot := Vector3.ZERO; var rr_l_rot := Vector3.ZERO; var rr_p_rot := Vector3.ZERO
	var fl_paw_scl := Vector3.ONE
	var fr_paw_scl := Vector3.ONE

	var ear_dash_tilt: float = 0.0
	var ear_twitch_amp: float = 0.06
	var tail_mode: int = 0 # 0=idle, 1=move, 2=dash, 3=jump, 4=guard, 5=stun, 6=down, 7=bijuu, 8=tail_atk, 9=atk_flare
	var tail_fan_rot := Vector3(sin(t * 2.2) * 0.03, sin(t * 1.4) * 0.04, 0.0)
	var tso_mode: int = 0 # 0=idle, 1=atk_surge, 2=bijuu_blast, 3=guard_shield, 4=stun, 5=down

	if is_downed:
		blend = clampf(dt * 12.0, 0.0, 1.0)
		root_pos = Vector3(0.0, -0.32, 0.0)
		root_rot = Vector3(-0.08, 0.12, 1.18)
		sc_pos = Vector3(0.0, -0.22, 0.02)
		sc_rot = Vector3.ZERO
		sf_rot = Vector3(0.08, 0.0, 0.0)
		sr_rot = Vector3(-0.08, 0.0, 0.0)
		neck_rot = Vector3(0.24, 0.0, -0.20)
		head_rot = Vector3(0.18, 0.0, -0.45)
		jaw_deg = 24.0
		fl_u_rot = Vector3(-0.35, 0.0, -0.45); fl_l_rot = Vector3(-0.15, 0.0, 0.0); fl_p_rot = Vector3(0.25, 0.0, 0.0)
		fr_u_rot = Vector3(-0.22, 0.0, 0.45);  fr_l_rot = Vector3(-0.12, 0.0, 0.0); fr_p_rot = Vector3(0.20, 0.0, 0.0)
		rl_u_rot = Vector3(0.28, 0.0, -0.40);  rl_l_rot = Vector3(0.15, 0.0, 0.0);  rl_p_rot = Vector3(0.25, 0.0, 0.0)
		rr_u_rot = Vector3(0.20, 0.0, 0.40);   rr_l_rot = Vector3(0.12, 0.0, 0.0);  rr_p_rot = Vector3(0.20, 0.0, 0.0)
		ear_dash_tilt = -0.58
		ear_twitch_amp = 0.0
		tail_mode = 6
		tail_fan_rot = Vector3(deg_to_rad(-48.0), 0.0, -0.25)
		tso_mode = 5

	elif is_stunned:
		blend = clampf(dt * 24.0, 0.0, 1.0)
		root_pos = Vector3(tremor * 0.032, 0.04, -0.10)
		root_rot = Vector3(-0.16, tremor * 0.08, tremor * 0.06)
		sf_rot = Vector3(-0.26, tremor * 0.08, 0.0)
		sr_rot = Vector3(0.14, -tremor * 0.06, 0.0)
		neck_rot = Vector3(-0.34 + tremor * 0.08, 0.0, 0.0)
		head_rot = Vector3(-0.32, tremor * 0.16, tremor * 0.14)
		jaw_deg = 30.0 + absf(tremor) * 6.0
		fl_u_rot = Vector3(-0.46 + tremor * 0.10, 0.0, -0.16); fl_l_rot = Vector3(-0.40, 0.0, 0.0); fl_p_rot = Vector3(0.45, 0.0, 0.0)
		fr_u_rot = Vector3(-0.42 - tremor * 0.10, 0.0, 0.16);  fr_l_rot = Vector3(-0.38, 0.0, 0.0); fr_p_rot = Vector3(0.42, 0.0, 0.0)
		rl_u_rot = Vector3(-0.22, 0.0, -0.14); rl_l_rot = Vector3(-0.18, 0.0, 0.0); rl_p_rot = Vector3(0.35, 0.0, 0.0)
		rr_u_rot = Vector3(-0.22, 0.0, 0.14);  rr_l_rot = Vector3(-0.18, 0.0, 0.0); rr_p_rot = Vector3(0.35, 0.0, 0.0)
		ear_dash_tilt = -0.68
		ear_twitch_amp = 0.08
		tail_mode = 5
		tail_fan_rot = Vector3(deg_to_rad(-22.0), tremor * 0.16, tremor * 0.12)
		tso_mode = 4

	elif is_attacking:
		blend = clampf(dt * 22.0, 0.0, 1.0)
		var is_bijuu: bool = attack_id in ["z_bijuu_beam", "a_b_rasengan", "z_rasenshuriken", "a_s_clone", "d_z_rasengan", "j_z_oodama"]
		var is_tail_atk: bool = attack_id in ["c3", "x2", "cx_branch", "charge_break"]
		var is_double_slam: bool = attack_id in ["x3", "c5", "air_x"]

		if is_bijuu:
			tail_mode = 7
			if attack_phase == "windup":
				root_pos = Vector3(0.0, -0.09, -0.14)
				root_rot = Vector3(-0.14, 0.0, 0.0)
				sf_rot = Vector3(-0.12, 0.0, 0.0)
				sr_rot = Vector3(0.10, 0.0, 0.0)
				neck_rot = Vector3(-0.14, 0.0, 0.0)
				head_rot = Vector3(-0.12, 0.0, 0.0)
				jaw_deg = lerpf(26.0, 42.0, phase_prog)
				bijuu_vis = true
				bijuu_scl = lerpf(0.38, 1.20, phase_prog)
				fl_u_rot = Vector3(-0.36, 0.0, -0.18); fl_l_rot = Vector3(-0.42, 0.0, 0.0); fl_p_rot = Vector3(0.65, 0.0, 0.0)
				fr_u_rot = Vector3(-0.36, 0.0, 0.18);  fr_l_rot = Vector3(-0.42, 0.0, 0.0); fr_p_rot = Vector3(0.65, 0.0, 0.0)
				rl_u_rot = Vector3(-0.32, 0.0, -0.14); rl_l_rot = Vector3(-0.24, 0.0, 0.0); rl_p_rot = Vector3(0.48, 0.0, 0.0)
				rr_u_rot = Vector3(-0.32, 0.0, 0.14);  rr_l_rot = Vector3(-0.24, 0.0, 0.0); rr_p_rot = Vector3(0.48, 0.0, 0.0)
				tail_fan_rot = Vector3(deg_to_rad(10.0), 0.0, 0.0)
				ear_dash_tilt = -0.30
			elif attack_phase == "active":
				root_pos = Vector3(tremor * 0.018, -0.02, 0.24)
				root_rot = Vector3(0.08, 0.0, 0.0)
				sf_rot = Vector3(0.08, 0.0, 0.0)
				neck_rot = Vector3(0.26, 0.0, 0.0)
				head_rot = Vector3(-0.24, 0.0, 0.0)
				jaw_deg = 56.0 + sin(t * 34.0) * 3.0
				bijuu_vis = true
				bijuu_scl = 1.65 + sin(t * 38.0) * 0.22
				fl_u_rot = Vector3(-0.32, 0.0, -0.24); fl_l_rot = Vector3(0.12, 0.0, 0.0); fl_p_rot = Vector3(0.16, 0.0, 0.0)
				fr_u_rot = Vector3(-0.32, 0.0, 0.24);  fr_l_rot = Vector3(0.12, 0.0, 0.0); fr_p_rot = Vector3(0.16, 0.0, 0.0)
				rl_u_rot = Vector3(0.28, 0.0, -0.18);  rl_l_rot = Vector3(0.18, 0.0, 0.0); rl_p_rot = Vector3(-0.42, 0.0, 0.0)
				rr_u_rot = Vector3(0.28, 0.0, 0.18);   rr_l_rot = Vector3(0.18, 0.0, 0.0); rr_p_rot = Vector3(-0.42, 0.0, 0.0)
				tail_fan_rot = Vector3(deg_to_rad(-16.0), 0.0, 0.0)
				ear_dash_tilt = -0.45
				tso_mode = 2
			else:
				root_pos = Vector3(0.0, 0.0, 0.06 * (1.0 - phase_prog))
				jaw_deg = lerpf(40.0, 10.0, phase_prog)
				bijuu_vis = phase_prog < 0.40
				bijuu_scl = lerpf(0.75, 0.10, phase_prog)
				tail_fan_rot = Vector3(deg_to_rad(-8.0), 0.0, 0.0)

		elif is_tail_atk:
			tail_mode = 8
			if attack_phase == "windup":
				root_pos = Vector3(0.0, 0.02, -0.08)
				root_rot = Vector3(0.04, -0.48, 0.0)
				sr_rot = Vector3(-0.14, -0.36, 0.0)
				neck_rot = Vector3(0.08, 0.34, 0.0)
				head_rot = Vector3(-0.08, 0.22, 0.0)
				jaw_deg = 18.0
				fl_u_rot = Vector3(-0.24, 0.0, -0.14); fl_l_rot = Vector3(-0.24, 0.0, 0.0); fl_p_rot = Vector3(0.42, 0.0, 0.0)
				fr_u_rot = Vector3(-0.24, 0.0, 0.14);  fr_l_rot = Vector3(-0.24, 0.0, 0.0); fr_p_rot = Vector3(0.42, 0.0, 0.0)
				rl_u_rot = Vector3(-0.26, 0.0, -0.14); rl_l_rot = Vector3(-0.24, 0.0, 0.0); rl_p_rot = Vector3(0.48, 0.0, 0.0)
				rr_u_rot = Vector3(-0.26, 0.0, 0.14);  rr_l_rot = Vector3(-0.24, 0.0, 0.0); rr_p_rot = Vector3(0.48, 0.0, 0.0)
				tail_fan_rot = Vector3(deg_to_rad(-28.0), -0.45, 0.0)
			elif attack_phase == "active":
				var lash_yaw: float = lerpf(-0.30, 0.72, phase_prog)
				root_pos = Vector3(0.0, 0.06, 0.12)
				root_rot = Vector3(0.10, lash_yaw, 0.0)
				sr_rot = Vector3(0.38, 0.45, 0.0)
				neck_rot = Vector3(0.16, -lash_yaw * 0.65, 0.0)
				head_rot = Vector3(-0.18, -lash_yaw * 0.25, 0.0)
				jaw_deg = 32.0
				fl_u_rot = Vector3(-0.32, 0.0, -0.18); fl_l_rot = Vector3(0.10, 0.0, 0.0); fl_p_rot = Vector3(0.18, 0.0, 0.0)
				fr_u_rot = Vector3(-0.32, 0.0, 0.18);  fr_l_rot = Vector3(0.10, 0.0, 0.0); fr_p_rot = Vector3(0.18, 0.0, 0.0)
				rl_u_rot = Vector3(0.62, 0.0, -0.12);  rl_l_rot = Vector3(0.32, 0.0, 0.0); rl_p_rot = Vector3(-0.55, 0.0, 0.0)
				rr_u_rot = Vector3(0.62, 0.0, 0.12);   rr_l_rot = Vector3(0.32, 0.0, 0.0); rr_p_rot = Vector3(-0.55, 0.0, 0.0)
				tail_fan_rot = Vector3(deg_to_rad(52.0), lash_yaw * 0.65, 0.0)
				ear_dash_tilt = -0.35
				tso_mode = 1
			else:
				root_rot = Vector3(0.0, lerpf(0.45, 0.0, phase_prog), 0.0)
				jaw_deg = 12.0

		elif is_double_slam:
			tail_mode = 9
			if attack_phase == "windup":
				# Rear high onto hind legs, raising BOTH colossal clawed front paws overhead!
				root_pos = Vector3(0.0, 0.12, -0.10)
				root_rot = Vector3(-0.48, 0.0, 0.0)
				sf_rot = Vector3(-0.22, 0.0, 0.0)
				sr_rot = Vector3(0.10, 0.0, 0.0)
				neck_rot = Vector3(0.22, 0.0, 0.0)
				head_rot = Vector3(0.12, 0.0, 0.0)
				jaw_deg = 36.0
				fl_u_rot = Vector3(-1.42, 0.0, -0.24); fl_l_rot = Vector3(-0.45, 0.0, 0.0); fl_p_rot = Vector3(0.32, 0.0, 0.0)
				fr_u_rot = Vector3(-1.42, 0.0, 0.24);  fr_l_rot = Vector3(-0.45, 0.0, 0.0); fr_p_rot = Vector3(0.32, 0.0, 0.0)
				rl_u_rot = Vector3(-0.16, 0.0, -0.16); rl_l_rot = Vector3(-0.22, 0.0, 0.0); rl_p_rot = Vector3(0.44, 0.0, 0.0)
				rr_u_rot = Vector3(-0.16, 0.0, 0.16);  rr_l_rot = Vector3(-0.22, 0.0, 0.0); rr_p_rot = Vector3(0.44, 0.0, 0.0)
				tail_fan_rot = Vector3(deg_to_rad(-22.0), 0.0, 0.0)
			elif attack_phase == "active":
				# Slam both colossal paws ONTO the arena floor without punching below y=0!
				root_pos = Vector3(0.0, 0.08, 0.26)
				root_rot = Vector3(0.14, 0.0, 0.0)
				sf_rot = Vector3(0.12, 0.0, 0.0)
				sr_rot = Vector3(-0.08, 0.0, 0.0)
				neck_rot = Vector3(0.10, 0.0, 0.0)
				head_rot = Vector3(-0.22, 0.0, 0.0)
				jaw_deg = 44.0
				fl_u_rot = Vector3(-0.56, 0.0, -0.16); fl_l_rot = Vector3(-0.18, 0.0, 0.0); fl_p_rot = Vector3(0.46, 0.0, 0.0)
				fr_u_rot = Vector3(-0.56, 0.0, 0.16);  fr_l_rot = Vector3(-0.18, 0.0, 0.0); fr_p_rot = Vector3(0.46, 0.0, 0.0)
				rl_u_rot = Vector3(0.28, 0.0, -0.14);  rl_l_rot = Vector3(0.14, 0.0, 0.0);  rl_p_rot = Vector3(-0.42, 0.0, 0.0)
				rr_u_rot = Vector3(0.28, 0.0, 0.14);   rr_l_rot = Vector3(0.14, 0.0, 0.0);  rr_p_rot = Vector3(-0.42, 0.0, 0.0)
				var slam_scl: float = 1.18 if phase_prog < 0.55 else 1.0
				fl_paw_scl = Vector3.ONE * slam_scl
				fr_paw_scl = Vector3.ONE * slam_scl
				tail_fan_rot = Vector3(deg_to_rad(24.0), 0.0, 0.0)
				ear_dash_tilt = -0.34
				tso_mode = 1
			else:
				root_pos = Vector3(0.0, 0.02, lerpf(0.14, 0.0, phase_prog))
				jaw_deg = 16.0

		else:
			# Alternating Front Claw Slashes (c1/d_c/air_c = fl, c2/c4/x1/d_x = fr)
			tail_mode = 9
			var use_left: bool = attack_id in ["c1", "d_c", "air_c"]
			var s_dir: float = -1.0 if use_left else 1.0
			if attack_phase == "windup":
				root_pos = Vector3(0.0, 0.02, -0.10)
				root_rot = Vector3(-0.08, s_dir * 0.16, 0.0)
				sc_rot = Vector3(0.0, s_dir * 0.24, 0.0)
				sf_rot = Vector3(-0.10, s_dir * 0.22, 0.0)
				neck_rot = Vector3(-0.04, -s_dir * 0.22, 0.0)
				head_rot = Vector3(-0.08, -s_dir * 0.18, 0.0)
				jaw_deg = 26.0
				var slash_up := Vector3(-1.45, s_dir * 0.42, s_dir * 0.34)
				var slash_lo := Vector3(-0.55, 0.0, 0.0)
				var slash_pw := Vector3(0.28, 0.0, 0.0)
				var brace_up := Vector3(-0.22, 0.0, -s_dir * 0.14)
				var brace_lo := Vector3(-0.26, 0.0, 0.0)
				var brace_pw := Vector3(0.42, 0.0, 0.0)
				if use_left:
					fl_u_rot = slash_up; fl_l_rot = slash_lo; fl_p_rot = slash_pw
					fr_u_rot = brace_up; fr_l_rot = brace_lo; fr_p_rot = brace_pw
				else:
					fr_u_rot = slash_up; fr_l_rot = slash_lo; fr_p_rot = slash_pw
					fl_u_rot = brace_up; fl_l_rot = brace_lo; fl_p_rot = brace_pw
				rl_u_rot = Vector3(-0.18, 0.0, -0.14); rl_l_rot = Vector3(-0.22, 0.0, 0.0); rl_p_rot = Vector3(0.42, 0.0, 0.0)
				rr_u_rot = Vector3(-0.18, 0.0, 0.14);  rr_l_rot = Vector3(-0.22, 0.0, 0.0); rr_p_rot = Vector3(0.42, 0.0, 0.0)
				tail_fan_rot = Vector3(deg_to_rad(-14.0), s_dir * 0.24, 0.0)
			elif attack_phase == "active":
				root_pos = Vector3(0.0, 0.06, 0.24)
				root_rot = Vector3(0.08, -s_dir * 0.20, 0.0)
				sc_rot = Vector3(0.0, -s_dir * 0.28, 0.0)
				sf_rot = Vector3(0.06, -s_dir * 0.28, 0.0)
				neck_rot = Vector3(0.16, s_dir * 0.22, 0.0)
				head_rot = Vector3(-0.22, s_dir * 0.18, 0.0)
				jaw_deg = 38.0
				var sw_x: float = lerpf(-1.25, -0.30, phase_prog)
				var sw_y: float = lerpf(s_dir * 0.45, -s_dir * 0.58, phase_prog)
				var act_up := Vector3(sw_x, sw_y, s_dir * 0.18)
				var act_lo := Vector3(0.18, 0.0, 0.0)
				var act_pw := Vector3(-0.25, 0.0, 0.0)
				var paw_flare: float = 1.24 if phase_prog < 0.65 else 1.0
				var brace_up := Vector3(0.16, 0.0, -s_dir * 0.18)
				var brace_lo := Vector3(0.06, 0.0, 0.0)
				var brace_pw := Vector3(-0.26, 0.0, 0.0)
				if use_left:
					fl_u_rot = act_up; fl_l_rot = act_lo; fl_p_rot = act_pw; fl_paw_scl = Vector3.ONE * paw_flare
					fr_u_rot = brace_up; fr_l_rot = brace_lo; fr_p_rot = brace_pw
				else:
					fr_u_rot = act_up; fr_l_rot = act_lo; fr_p_rot = act_pw; fr_paw_scl = Vector3.ONE * paw_flare
					fl_u_rot = brace_up; fl_l_rot = brace_lo; fl_p_rot = brace_pw
				rl_u_rot = Vector3(0.24, 0.0, -0.14); rl_l_rot = Vector3(0.14, 0.0, 0.0); rl_p_rot = Vector3(-0.38, 0.0, 0.0)
				rr_u_rot = Vector3(0.24, 0.0, 0.14);  rr_l_rot = Vector3(0.14, 0.0, 0.0); rr_p_rot = Vector3(-0.38, 0.0, 0.0)
				tail_fan_rot = Vector3(deg_to_rad(10.0), -s_dir * 0.30, 0.0)
				ear_dash_tilt = -0.32
				tso_mode = 1
			else:
				root_pos = Vector3(0.0, 0.02, lerpf(0.14, 0.0, phase_prog))
				sc_rot = Vector3(0.0, lerpf(-s_dir * 0.18, 0.0, phase_prog), 0.0)
				jaw_deg = 14.0

	elif is_guarding:
		blend = clampf(dt * 16.0, 0.0, 1.0)
		root_pos = Vector3(0.0, 0.0, -0.04)
		root_rot = Vector3(0.04, 0.0, 0.0)
		sc_pos = Vector3(0.0, -0.22, 0.02)
		sf_rot = Vector3(0.06, 0.0, 0.0)
		sr_rot = Vector3(0.06, 0.0, 0.0)
		neck_rot = Vector3(0.22, 0.0, 0.0)
		head_rot = Vector3(0.08, 0.0, 0.0)
		jaw_deg = 2.0
		fl_u_rot = Vector3(-0.28, 0.0, -0.22); fl_l_rot = Vector3(-0.34, 0.0, 0.0); fl_p_rot = Vector3(0.52, 0.0, 0.0)
		fr_u_rot = Vector3(-0.28, 0.0, 0.22);  fr_l_rot = Vector3(-0.34, 0.0, 0.0); fr_p_rot = Vector3(0.52, 0.0, 0.0)
		rl_u_rot = Vector3(-0.28, 0.0, -0.18); rl_l_rot = Vector3(-0.22, 0.0, 0.0); rl_p_rot = Vector3(0.46, 0.0, 0.0)
		rr_u_rot = Vector3(-0.28, 0.0, 0.18);  rr_l_rot = Vector3(-0.22, 0.0, 0.0); rr_p_rot = Vector3(0.46, 0.0, 0.0)
		ear_dash_tilt = -0.52
		tail_mode = 4
		tail_fan_rot = Vector3(deg_to_rad(28.0), 0.0, 0.0)
		tso_mode = 3

	elif is_airborne:
		blend = clampf(dt * 12.0, 0.0, 1.0)
		root_pos = Vector3(0.0, 0.06, 0.0)
		root_rot = Vector3(-0.10 + sin(t * 5.0) * 0.04, 0.0, 0.0)
		sf_rot = Vector3(-0.14, 0.0, 0.0)
		sr_rot = Vector3(0.16, 0.0, 0.0)
		neck_rot = Vector3(0.12, 0.0, 0.0)
		head_rot = Vector3(-0.08, 0.0, 0.0)
		jaw_deg = 18.0
		fl_u_rot = Vector3(-0.84, 0.0, -0.12); fl_l_rot = Vector3(-0.50, 0.0, 0.0); fl_p_rot = Vector3(0.36, 0.0, 0.0)
		fr_u_rot = Vector3(-0.72, 0.0, 0.12);  fr_l_rot = Vector3(-0.44, 0.0, 0.0); fr_p_rot = Vector3(0.32, 0.0, 0.0)
		rl_u_rot = Vector3(0.58, 0.0, -0.10);  rl_l_rot = Vector3(0.34, 0.0, 0.0);  rl_p_rot = Vector3(0.42, 0.0, 0.0)
		rr_u_rot = Vector3(0.54, 0.0, 0.10);   rr_l_rot = Vector3(0.30, 0.0, 0.0);  rr_p_rot = Vector3(0.40, 0.0, 0.0)
		ear_dash_tilt = -0.36
		tail_mode = 3
		tail_fan_rot = Vector3(deg_to_rad(-34.0), 0.0, 0.0)

	elif is_dashing:
		blend = clampf(dt * 18.0, 0.0, 1.0)
		var g: float = t * 14.5
		var ext: float = sin(g)
		root_pos = Vector3(0.0, 0.05 + absf(ext) * 0.08, 0.08)
		root_rot = Vector3(0.14, 0.0, 0.0)
		sc_rot = Vector3(0.0, cos(g) * 0.05, 0.0)
		sf_rot = Vector3(-0.16 * ext, 0.0, 0.0)
		sr_rot = Vector3(0.18 * ext, 0.0, 0.0)
		neck_rot = Vector3(0.20 - 0.08 * ext, 0.0, 0.0)
		head_rot = Vector3(-0.24 + 0.06 * ext, 0.0, 0.0)
		jaw_deg = 20.0 + sin(t * 16.0) * 3.0
		use_gait = true
		gait_gallop = true
		gait_spd = 1.0
		gait_p_fl = g
		gait_p_fr = g + 0.55
		gait_p_rl = g + PI
		gait_p_rr = g + PI + 0.50
		ear_dash_tilt = -0.42
		tail_mode = 2
		tail_fan_rot = Vector3(deg_to_rad(-42.0), 0.0, 0.0)

	elif is_moving:
		var spd: float = clampf(spd_ratio, 0.35, 1.35)
		var cyc: float = t * 9.5
		root_pos = Vector3(0.0, 0.03 * spd + absf(sin(cyc)) * 0.045 * spd, 0.0)
		root_rot = Vector3(0.06 * spd, 0.0, 0.0)
		sc_rot = Vector3(0.0, cos(cyc) * 0.07 * spd, 0.0)
		sf_rot = Vector3((0.05 + sin(cyc * 2.0) * 0.04) * spd, -sin(cyc) * 0.09 * spd, 0.0)
		sr_rot = Vector3(sin(cyc * 2.0 + 0.6) * 0.05 * spd, sin(cyc) * 0.09 * spd, 0.0)
		neck_rot = Vector3((0.08 - sin(cyc * 2.0) * 0.03) * spd, 0.0, 0.0)
		head_rot = Vector3(-0.10 * spd, 0.0, 0.0)
		jaw_deg = 10.0 + 3.0 * spd
		use_gait = true
		gait_gallop = false
		gait_spd = spd
		gait_p_fl = cyc
		gait_p_rr = cyc + 0.25
		gait_p_fr = cyc + PI
		gait_p_rl = cyc + PI + 0.25
		ear_dash_tilt = -0.14 * spd
		tail_mode = 1
		tail_fan_rot = Vector3(deg_to_rad(-18.0 * spd), 0.0, 0.0)

	elif is_braking:
		blend = clampf(dt * 16.0, 0.0, 1.0)
		root_pos = Vector3(0.0, 0.01, 0.04)
		root_rot = Vector3(-0.12, 0.0, 0.0)
		sf_rot = Vector3(-0.10, 0.0, 0.0)
		neck_rot = Vector3(0.14, 0.0, 0.0)
		head_rot = Vector3(-0.08, 0.0, 0.0)
		jaw_deg = 14.0
		fl_u_rot = Vector3(-0.46, 0.0, -0.14); fl_l_rot = Vector3(0.24, 0.0, 0.0); fl_p_rot = Vector3(0.22, 0.0, 0.0)
		fr_u_rot = Vector3(-0.46, 0.0, 0.14);  fr_l_rot = Vector3(0.24, 0.0, 0.0); fr_p_rot = Vector3(0.22, 0.0, 0.0)
		rl_u_rot = Vector3(-0.34, 0.0, -0.12); rl_l_rot = Vector3(-0.22, 0.0, 0.0); rl_p_rot = Vector3(0.50, 0.0, 0.0)
		rr_u_rot = Vector3(-0.34, 0.0, 0.12);  rr_l_rot = Vector3(-0.22, 0.0, 0.0); rr_p_rot = Vector3(0.50, 0.0, 0.0)
		ear_dash_tilt = -0.26
		tail_mode = 7
		tail_fan_rot = Vector3(deg_to_rad(8.0), 0.0, 0.0)

	elif is_charging:
		root_pos = Vector3(tremor * 0.014, 0.01, 0.0)
		root_rot = Vector3(0.05, 0.0, 0.0)
		sf_rot = Vector3(-0.08, tremor * 0.03, 0.0)
		neck_rot = Vector3(-0.14, 0.0, 0.0)
		head_rot = Vector3(-0.12, 0.0, 0.0)
		jaw_deg = 22.0 + sin(t * 28.0) * 3.0
		fl_u_rot = Vector3(-0.28, 0.0, -0.16); fl_l_rot = Vector3(-0.36, 0.0, 0.0); fl_p_rot = Vector3(0.58, 0.0, 0.0)
		fr_u_rot = Vector3(-0.28, 0.0, 0.16);  fr_l_rot = Vector3(-0.36, 0.0, 0.0); fr_p_rot = Vector3(0.58, 0.0, 0.0)
		rl_u_rot = Vector3(-0.28, 0.0, -0.14); rl_l_rot = Vector3(-0.28, 0.0, 0.0); rl_p_rot = Vector3(0.52, 0.0, 0.0)
		rr_u_rot = Vector3(-0.28, 0.0, 0.14);  rr_l_rot = Vector3(-0.28, 0.0, 0.0); rr_p_rot = Vector3(0.52, 0.0, 0.0)
		ear_dash_tilt = -0.22
		tail_mode = 7
		tail_fan_rot = Vector3(deg_to_rad(12.0), 0.0, 0.0)

	elif is_aiming:
		root_pos = Vector3(0.0, 0.02, 0.0)
		sf_rot = Vector3(0.08, 0.0, 0.0)
		neck_rot = Vector3(0.16, 0.0, 0.0)
		head_rot = Vector3(-0.18, 0.0, 0.0)
		jaw_deg = 12.0
		fl_u_rot = Vector3(-0.22, 0.0, -0.14); fl_l_rot = Vector3(-0.24, 0.0, 0.0); fl_p_rot = Vector3(0.46, 0.0, 0.0)
		fr_u_rot = Vector3(-0.22, 0.0, 0.14);  fr_l_rot = Vector3(-0.24, 0.0, 0.0); fr_p_rot = Vector3(0.46, 0.0, 0.0)
		rl_u_rot = Vector3(-0.18, 0.0, -0.14); rl_l_rot = Vector3(-0.22, 0.0, 0.0); rl_p_rot = Vector3(0.42, 0.0, 0.0)
		rr_u_rot = Vector3(-0.18, 0.0, 0.14);  rr_l_rot = Vector3(-0.22, 0.0, 0.0); rr_p_rot = Vector3(0.42, 0.0, 0.0)
		ear_dash_tilt = 0.12
		tail_fan_rot = Vector3(deg_to_rad(-18.0), 0.0, 0.0)

	# --- Apply Body, Spine, Neck, Head, Jaw, Bijuu Orb ---
	_lerp_pos(fox_root, root_pos, blend)
	_lerp_rot(fox_root, root_rot, blend)
	_lerp_pos(spine_center, sc_pos, blend)
	_lerp_rot(spine_center, sc_rot, blend)
	_lerp_rot(spine_front, sf_rot, blend)
	_lerp_rot(spine_rear, sr_rot, blend)
	_lerp_rot(neck, neck_rot, blend)
	_lerp_rot(head, head_rot, blend)
	_lerp_rot(jaw, Vector3(deg_to_rad(jaw_deg), 0.0, 0.0), blend)

	if is_instance_valid(bijuu_orb):
		bijuu_orb.visible = bijuu_vis or (bijuu_orb.scale.x > 0.16)
		_lerp_scale(bijuu_orb, Vector3.ONE * bijuu_scl, clampf(dt * 20.0, 0.0, 1.0))
		bijuu_orb.rotation.z += dt * (11.0 if bijuu_vis else 2.0)
		bijuu_orb.rotation.y += dt * (7.5 if bijuu_vis else 1.2)

	# --- Apply 4 Articulated Legs ---
	if use_gait:
		_apply_kurama_gait_leg(fl_up, fl_lo, fl_pw, gait_p_fl, gait_spd, gait_gallop, false, blend)
		_apply_kurama_gait_leg(fr_up, fr_lo, fr_pw, gait_p_fr, gait_spd, gait_gallop, false, blend)
		_apply_kurama_gait_leg(rl_up, rl_lo, rl_pw, gait_p_rl, gait_spd, gait_gallop, true, blend)
		_apply_kurama_gait_leg(rr_up, rr_lo, rr_pw, gait_p_rr, gait_spd, gait_gallop, true, blend)
	else:
		_lerp_rot(fl_up, fl_u_rot, blend); _lerp_rot(fl_lo, fl_l_rot, blend); _lerp_rot(fl_pw, fl_p_rot, blend)
		_lerp_rot(fr_up, fr_u_rot, blend); _lerp_rot(fr_lo, fr_l_rot, blend); _lerp_rot(fr_pw, fr_p_rot, blend)
		_lerp_rot(rl_up, rl_u_rot, blend); _lerp_rot(rl_lo, rl_l_rot, blend); _lerp_rot(rl_pw, rl_p_rot, blend)
		_lerp_rot(rr_up, rr_u_rot, blend); _lerp_rot(rr_lo, rr_l_rot, blend); _lerp_rot(rr_pw, rr_p_rot, blend)
	_lerp_scale(fl_pw, fl_paw_scl, blend)
	_lerp_scale(fr_pw, fr_paw_scl, blend)

	# --- Apply 9 Multi-Joint Articulated Flame Tails ---
	_lerp_rot(tail_fan, tail_fan_rot, blend)
	var tail_roots: Array = anim_parts.get("tail_roots", [])
	for t_item in tail_roots:
		var td: Dictionary = t_item as Dictionary
		var j0: Node3D = td.get("j0") as Node3D
		var j1: Node3D = td.get("j1") as Node3D
		var br0: Vector3 = td.get("base_rot", Vector3.ZERO)
		var t_norm: float = float(td.get("t_norm", 0.0))
		var center_w: float = float(td.get("center_w", 0.5))
		var idx: int = int(td.get("index", 0))
		var ph: float = float(idx) * 0.65

		var j0_t := br0
		var j1_t := Vector3.ZERO
		if tail_mode == 1: # MOVE
			var spd_m: float = clampf(spd_ratio, 0.35, 1.35)
			j0_t = br0 + Vector3(-0.14 * spd_m + sin(t * 6.0 + ph) * 0.09 * spd_m, -t_norm * 0.12 * spd_m + sin(t * 5.2 + ph) * 0.12 * spd_m, 0.0)
			j1_t = Vector3(-0.10 * spd_m + sin(t * 6.0 + ph - 1.0) * 0.22 * spd_m, sin(t * 5.2 + ph - 1.0) * 0.20 * spd_m, 0.0)
		elif tail_mode == 2: # DASH gallop flame stream
			j0_t = Vector3(br0.x * 0.72 + sin(t * 14.5 + ph) * 0.08, br0.y * 0.68 + sin(t * 11.0 + ph) * 0.08, br0.z * 0.75)
			j1_t = Vector3(-0.18 + sin(t * 14.5 + ph - 0.9) * 0.28, sin(t * 11.0 + ph - 0.9) * 0.22, 0.0)
		elif tail_mode == 3: # JUMP streaming
			j0_t = Vector3(br0.x * 0.85, br0.y * 0.78, br0.z * 0.85) + Vector3(sin(t * 8.0 + ph) * 0.08, cos(t * 6.5 + ph) * 0.10, 0.0)
			j1_t = Vector3(-0.16 + sin(t * 8.0 + ph - 0.9) * 0.24, cos(t * 6.5 + ph - 0.9) * 0.20, 0.0)
		elif tail_mode == 4: # GUARD flank shield wrap
			j0_t = Vector3(deg_to_rad(18.0 + center_w * 24.0), deg_to_rad(-t_norm * 92.0), deg_to_rad(-t_norm * 14.0))
			j1_t = Vector3(0.52, -signf(t_norm) * 0.28, 0.0)
		elif tail_mode == 5: # STUN / HIT scatter/droop
			j0_t = br0 + Vector3(-0.32 + sin(float(idx) * 2.1) * 0.14, tremor * 0.18, cos(float(idx) * 1.7) * 0.12)
			j1_t = Vector3(-0.42, tremor * 0.22, 0.0)
		elif tail_mode == 6: # DOWNED limp
			j0_t = Vector3(deg_to_rad(-34.0), br0.y * 0.90, br0.z)
			j1_t = Vector3(-0.38, 0.0, 0.0)
		elif tail_mode == 7: # Bijuu / Energy huge fan
			j0_t = Vector3(br0.x + 0.16, br0.y * 1.24, br0.z * 1.15)
			j1_t = Vector3(0.18 + sin(t * 16.0 + ph) * 0.14, sin(t * 12.0 + ph) * 0.16, 0.0)
		elif tail_mode == 8: # Tail launcher lash
			if attack_phase == "active":
				j0_t = Vector3(br0.x + 0.45, br0.y * 1.18, br0.z)
				j1_t = Vector3(0.62, -t_norm * 0.22, 0.0)
			else:
				j0_t = Vector3(br0.x - 0.25, br0.y * 0.90, br0.z)
				j1_t = Vector3(-0.35, 0.0, 0.0)
		elif tail_mode == 9: # Melee attack flare
			j0_t = br0 + Vector3(0.08 + sin(t * 10.0 + ph) * 0.08, sin(t * 8.0 + ph) * 0.10, 0.0)
			j1_t = Vector3(0.14 + sin(t * 10.0 + ph - 0.8) * 0.18, sin(t * 8.0 + ph - 0.8) * 0.16, 0.0)
		else: # IDLE majestic S-wave fan
			j0_t = br0 + Vector3(sin(t * 3.4 + ph) * 0.07, sin(t * 2.8 + ph) * 0.09, cos(t * 2.6 + ph) * 0.05)
			j1_t = Vector3(sin(t * 3.4 + ph - 0.9) * 0.14, sin(t * 2.8 + ph - 0.9) * 0.16, cos(t * 2.6 + ph - 0.9) * 0.08)

		_lerp_rot(j0, j0_t, blend)
		_lerp_rot(j1, j1_t, blend)

	# --- Pulse & Position 6 Matte Obsidian Truth-Seeking Orbs ---
	var orbs: Array = anim_parts.get("tso_orbs", [])
	for item in orbs:
		var d: Dictionary = item as Dictionary
		var orb: Node3D = d.get("node") as Node3D
		if not is_instance_valid(orb):
			continue
		var idx: int = int(d.get("index", 0))
		var bpos: Vector3 = d.get("base_pos", Vector3.ZERO)
		var ang: float = float(d.get("angle", 0.0))
		var pulse: float = 1.0 + sin(t * 4.8 + float(idx) * 1.05) * 0.08
		var target_pos := Vector3(bpos.x, bpos.y + sin(t * 3.8 + float(idx) * 0.9) * 0.045, bpos.z)
		if tso_mode == 1:
			pulse += 0.16
			target_pos.z = bpos.z + 0.28
		elif tso_mode == 2:
			pulse += 0.24
			target_pos = Vector3(bpos.x * 0.84, bpos.y * 0.88, bpos.z + 0.58)
		elif tso_mode == 3:
			target_pos = Vector3(sin(ang) * 0.54, cos(ang) * 0.44 - 0.10, 1.36)
		elif tso_mode == 4:
			target_pos = bpos * 1.18 + Vector3(sin(t * 31.0 + float(idx)) * 0.08, cos(t * 29.0 + float(idx)) * 0.08, -0.10)
		elif tso_mode == 5:
			target_pos = Vector3(bpos.x * 1.15, bpos.y * 0.45 - 0.18, bpos.z)
		orb.scale = orb.scale.lerp(Vector3.ONE * pulse, blend)
		orb.position = orb.position.lerp(target_pos, blend)

	# --- Fox Ears ---
	var ears: Array = anim_parts.get("fox_ears", [])
	for e_item in ears:
		var ed: Dictionary = e_item as Dictionary
		var ear: Node3D = ed.get("node") as Node3D
		if not is_instance_valid(ear):
			continue
		var brot: Vector3 = ed.get("base_rot", Vector3.ZERO)
		var side: float = float(ed.get("side", 1.0))
		var twitch: float = sin(t * 6.5 + side * 1.8) * ear_twitch_amp
		if tail_mode == 0:
			twitch += pow(maxf(0.0, sin(t * 1.7 + side)), 8.0) * 0.14
		ear.rotation = ear.rotation.lerp(Vector3(brot.x + ear_dash_tilt, brot.y, brot.z + twitch), blend)


static func _animate_susanoo(
	t: float,
	dt: float,
	state: int,
	attack_phase: String,
	attack_id: String,
	anim_parts: Dictionary
) -> void:
	var blend: float = clampf(dt * 12.0, 0.0, 1.0)
	var is_attacking: bool = (state == STATE_ATTACK)
	var is_guarding: bool = (state == STATE_GUARD)
	var is_dashing: bool = (state == STATE_DASH or state == STATE_CHASE_DASH)
	var breath: float = sin(t * 3.2)

	var r_arm: Node3D = anim_parts.get("r_arm") as Node3D
	var r_elbow: Node3D = anim_parts.get("r_elbow") as Node3D
	var l_arm: Node3D = anim_parts.get("l_arm") as Node3D
	var l_elbow: Node3D = anim_parts.get("l_elbow") as Node3D
	var r_base: Vector3 = anim_parts.get("r_arm_base", Vector3.ZERO)
	var r_ebase: Vector3 = anim_parts.get("r_elbow_base", Vector3.ZERO)
	var l_base: Vector3 = anim_parts.get("l_arm_base", Vector3.ZERO)
	var l_ebase: Vector3 = anim_parts.get("l_elbow_base", Vector3.ZERO)

	var r_target: Vector3 = r_base + Vector3(breath * 0.06, 0.0, -breath * 0.04)
	var r_etarget: Vector3 = r_ebase + Vector3(breath * 0.05, 0.0, 0.0)
	var l_target: Vector3 = l_base + Vector3(-breath * 0.06, 0.0, breath * 0.04)
	var l_etarget: Vector3 = l_ebase + Vector3(-breath * 0.04, 0.0, 0.0)

	if is_attacking:
		var is_heavy: bool = attack_id.begins_with("x") or attack_id.begins_with("z_") or attack_id.begins_with("a_b_")
		if attack_phase == "windup":
			# Raise colossal Totsuka Blade arm high & draw back!
			r_target = Vector3(deg_to_rad(-92.0), deg_to_rad(-36.0), deg_to_rad(-28.0))
			r_etarget = Vector3(deg_to_rad(-42.0), deg_to_rad(14.0), 0.0)
			l_target = Vector3(deg_to_rad(-36.0), deg_to_rad(32.0), deg_to_rad(18.0))
			l_etarget = Vector3(deg_to_rad(-18.0), deg_to_rad(-26.0), 0.0)
		elif attack_phase == "active":
			# Colossal sweeping slash / thrust forward with Totsuka Blade!
			var slash_yaw: float = 52.0 if is_heavy else 34.0
			r_target = Vector3(deg_to_rad(-44.0), deg_to_rad(slash_yaw), deg_to_rad(12.0))
			r_etarget = Vector3(deg_to_rad(10.0), deg_to_rad(28.0), 0.0)
			# Left arm braces Yata Mirror forward
			l_target = Vector3(deg_to_rad(-52.0), deg_to_rad(-18.0), deg_to_rad(6.0))
			l_etarget = Vector3(deg_to_rad(-8.0), deg_to_rad(-32.0), 0.0)
			blend = clampf(dt * 22.0, 0.0, 1.0)
		else: # recovery
			r_target = Vector3(deg_to_rad(-28.0), deg_to_rad(18.0), deg_to_rad(-4.0))
			r_etarget = Vector3(deg_to_rad(-6.0), deg_to_rad(12.0), 0.0)
	elif is_guarding:
		# Raise Yata Mirror squarely in front of fighter for invincible shield stance!
		l_target = Vector3(deg_to_rad(-56.0), deg_to_rad(-42.0), deg_to_rad(4.0))
		l_etarget = Vector3(deg_to_rad(-12.0), deg_to_rad(-46.0), 0.0)
		r_target = Vector3(deg_to_rad(-42.0), deg_to_rad(-26.0), deg_to_rad(-18.0))
		r_etarget = Vector3(deg_to_rad(-24.0), deg_to_rad(10.0), 0.0)
	elif is_dashing:
		r_target = r_base + Vector3(deg_to_rad(14.0), deg_to_rad(-24.0), deg_to_rad(-12.0))
		l_target = l_base + Vector3(deg_to_rad(-34.0), deg_to_rad(-22.0), 0.0)

	if is_instance_valid(r_arm):
		r_arm.rotation = r_arm.rotation.lerp(r_target, blend)
	if is_instance_valid(r_elbow):
		r_elbow.rotation = r_elbow.rotation.lerp(r_etarget, blend)
	if is_instance_valid(l_arm):
		l_arm.rotation = l_arm.rotation.lerp(l_target, blend)
	if is_instance_valid(l_elbow):
		l_elbow.rotation = l_elbow.rotation.lerp(l_etarget, blend)

	# Subtle fiery hover/breathing of the tengu crown & samurai pauldrons
	var crown: Node3D = anim_parts.get("crown") as Node3D
	if is_instance_valid(crown):
		crown.position.y = 0.94 + breath * 0.025
	var pauldrons: Array = anim_parts.get("pauldrons", [])
	for p_item in pauldrons:
		var pd: Dictionary = p_item as Dictionary
		var p_node: Node3D = pd.get("node") as Node3D
		if is_instance_valid(p_node):
			var pbase: Vector3 = pd.get("base_rot", Vector3.ZERO)
			var side: float = float(pd.get("side", 1.0))
			var flare: float = -side * (0.14 if is_attacking else breath * 0.05)
			p_node.rotation = p_node.rotation.lerp(Vector3(pbase.x, pbase.y, pbase.z + flare), blend)


static func _animate_curse_mark(
	t: float,
	dt: float,
	state: int,
	attack_phase: String,
	attack_id: String,
	anim_parts: Dictionary
) -> void:
	var spd_ratio: float = float(anim_parts.get("_move_speed_ratio", 1.0 if state in [1, 2, 5] else 0.0))
	var on_floor: bool = bool(anim_parts.get("_is_on_floor", true))
	var _atk_prog: float = float(anim_parts.get("_attack_progress", 0.5))
	var phase_prog: float = float(anim_parts.get("_phase_progress", 0.5))
	var hit_t: float = float(anim_parts.get("_hit_reaction_timer", 0.0))

	var blend: float = clampf(dt * 14.0, 0.0, 1.0)
	var is_downed: bool = (state == STATE_DOWNED)
	var is_stunned: bool = (state == STATE_STUNNED) or (hit_t > 0.0 and not is_downed)
	var is_attacking: bool = (state == STATE_ATTACK) and not is_downed and not is_stunned
	var is_guarding: bool = (state == STATE_GUARD) and not is_downed and not is_stunned
	var is_dashing: bool = (state == STATE_DASH or state == STATE_CHASE_DASH) and not is_downed and not is_stunned
	var is_moving: bool = (state == STATE_MOVE) and not is_downed and not is_stunned
	var is_braking: bool = (state == STATE_BRAKE) and not is_downed and not is_stunned
	var is_charging: bool = (state == STATE_CHARGING) and not is_downed and not is_stunned
	var is_aiming: bool = (state == STATE_AIMING) and not is_downed and not is_stunned
	var is_airborne: bool = (not on_floor) and not is_attacking and not is_downed and not is_stunned and not is_guarding

	var is_lightning_atk: bool = is_attacking and (attack_id in ["z_kirin", "a_b_chidori", "d_z_lightning", "j_z_thunder", "a_s_hiraishin"])
	var tremor: float = sin(t * 42.0)

	# Massive clawed demon-hand wings: state-aware articulation
	var wings: Array = anim_parts.get("wings", [])
	for w_item in wings:
		var wd: Dictionary = w_item as Dictionary
		var w_root: Node3D = wd.get("root") as Node3D
		var w_palm: Node3D = wd.get("palm") as Node3D
		var r_base: Vector3 = wd.get("base_root_rot", Vector3.ZERO)
		var p_base: Vector3 = wd.get("base_palm_rot", Vector3.ZERO)
		var side: float = float(wd.get("side", 1.0))

		var r_target: Vector3 = r_base
		var p_target: Vector3 = p_base
		var w_blend: float = blend

		if is_downed:
			r_target = Vector3(r_base.x + 0.35, r_base.y - side * 0.22, r_base.z - side * 0.35)
			p_target = Vector3(p_base.x + 0.30, p_base.y, p_base.z - side * 0.24)
		elif is_stunned:
			w_blend = clampf(dt * 24.0, 0.0, 1.0)
			r_target = Vector3(r_base.x + 0.22 + tremor * 0.12, r_base.y - side * 0.45 + tremor * 0.14, r_base.z + side * (0.24 + tremor * 0.10))
			p_target = Vector3(p_base.x + tremor * 0.16, p_base.y - side * 0.28 + tremor * 0.18, p_base.z)
		elif is_attacking:
			if is_lightning_atk:
				var is_kirin: bool = (attack_id == "z_kirin" or attack_id == "j_z_thunder")
				if attack_phase == "windup":
					var lift_z: float = -0.34 if is_kirin else 0.20
					r_target = Vector3(r_base.x + (0.20 if not is_kirin else -0.18), r_base.y - side * 0.38, r_base.z + side * lift_z)
					p_target = Vector3(p_base.x - (0.25 if is_kirin else 0.0), p_base.y - side * 0.28, p_base.z)
				elif attack_phase == "active":
					var flare_amt: float = 0.54 + 0.22 * sin(phase_prog * PI)
					r_target = Vector3(r_base.x - 0.16, r_base.y + side * flare_amt, r_base.z - side * 0.24)
					p_target = Vector3(p_base.x + 0.12, p_base.y + side * 0.38, p_base.z - side * 0.18)
					w_blend = clampf(dt * 22.0, 0.0, 1.0)
				else:
					r_target = Vector3(r_base.x, r_base.y + side * lerpf(0.26, 0.06, phase_prog), r_base.z)
					p_target = Vector3(p_base.x, p_base.y + side * lerpf(0.18, 0.04, phase_prog), p_base.z)
			else:
				var is_heavy_slam: bool = attack_id in ["x3", "c5", "air_x"]
				var left_lead: bool = (attack_id == "x2")
				var lead_sgn: float = 1.0 if ((left_lead and side < 0.0) or (not left_lead and side > 0.0)) else -0.55
				if attack_phase == "windup":
					if is_heavy_slam:
						r_target = Vector3(r_base.x - 0.22, r_base.y - side * 0.26, r_base.z - side * 0.34)
						p_target = Vector3(p_base.x - 0.15, p_base.y - side * 0.20, p_base.z)
					else:
						r_target = Vector3(r_base.x + 0.14, r_base.y - side * 0.38 * lead_sgn, r_base.z + side * 0.18)
						p_target = Vector3(p_base.x, p_base.y - side * 0.30 * lead_sgn, p_base.z)
				elif attack_phase == "active":
					w_blend = clampf(dt * 22.0, 0.0, 1.0)
					var sweep: float = lerpf(-0.24, 0.62, phase_prog)
					if is_heavy_slam:
						r_target = Vector3(r_base.x + 0.14, r_base.y + side * 0.56, r_base.z + side * 0.22)
						p_target = Vector3(p_base.x + 0.20, p_base.y + side * 0.36, p_base.z + side * 0.14)
					else:
						r_target = Vector3(r_base.x - 0.12, r_base.y + side * sweep * lead_sgn, r_base.z - side * 0.18 * lead_sgn)
						p_target = Vector3(p_base.x + 0.10, p_base.y + side * 0.34 * lead_sgn, p_base.z - side * 0.12)
				else:
					r_target = Vector3(r_base.x, r_base.y + side * lerpf(0.18, 0.0, phase_prog), r_base.z)
					p_target = Vector3(p_base.x, p_base.y + side * lerpf(0.12, 0.0, phase_prog), p_base.z)
		elif is_guarding:
			# Wrap giant clawed demon-hand wings forward across chest as protective shield!
			w_blend = clampf(dt * 18.0, 0.0, 1.0)
			r_target = Vector3(r_base.x - 0.16, r_base.y + side * 0.92, r_base.z - side * 0.14)
			p_target = Vector3(p_base.x + 0.18, p_base.y + side * 0.68, p_base.z + side * 0.10)
		elif is_airborne:
			# Wide soaring demon-glider wing spread!
			var glide: float = sin(t * 4.5) * 0.06
			r_target = Vector3(r_base.x - 0.10, r_base.y + side * 0.18, r_base.z - side * (0.28 + glide))
			p_target = Vector3(p_base.x - 0.08, p_base.y + side * 0.16, p_base.z - side * (0.14 + glide))
		elif is_dashing:
			var flap: float = sin(t * 13.5)
			r_target = Vector3(r_base.x + 0.18, r_base.y - side * (0.26 - flap * 0.32), r_base.z + side * flap * 0.24)
			p_target = Vector3(p_base.x, p_base.y + side * flap * 0.26, p_base.z + side * flap * 0.16)
		elif is_moving:
			var spd: float = clampf(spd_ratio, 0.35, 1.35)
			var stride: float = sin(t * 8.2)
			r_target = Vector3(r_base.x + 0.09 * spd, r_base.y - side * 0.10 * spd + side * stride * 0.18 * spd, r_base.z + side * stride * 0.10 * spd)
			p_target = Vector3(p_base.x, p_base.y + side * stride * 0.14 * spd, p_base.z)
		elif is_braking:
			r_target = Vector3(r_base.x - 0.12, r_base.y + side * 0.26, r_base.z - side * 0.22)
			p_target = Vector3(p_base.x, p_base.y + side * 0.22, p_base.z)
		elif is_charging:
			r_target = Vector3(r_base.x + 0.12, r_base.y - side * 0.30 + tremor * 0.05, r_base.z + side * 0.18)
			p_target = Vector3(p_base.x, p_base.y - side * 0.18 + tremor * 0.06, p_base.z)
		elif is_aiming:
			r_target = Vector3(r_base.x - 0.06, r_base.y + side * 0.12, r_base.z - side * 0.16)
			p_target = Vector3(p_base.x, p_base.y + side * 0.10, p_base.z)
		else:
			var sway: float = sin(t * 3.0)
			r_target = Vector3(r_base.x + sway * 0.05, r_base.y + side * sway * 0.12, r_base.z + side * sway * 0.06)
			p_target = Vector3(p_base.x, p_base.y + side * sin(t * 3.0 - 0.6) * 0.10, p_base.z)

		_lerp_rot(w_root, r_target, w_blend)
		_lerp_rot(w_palm, p_target, w_blend)

	# High-frequency electric Chidori lightning arc flicker & crackle
	var arcs: Array = anim_parts.get("lightning_arcs", [])
	var boost: float = 1.0
	if is_downed:
		boost = 0.55
	elif is_lightning_atk:
		boost = (1.85 + sin(phase_prog * PI) * 0.85) if attack_phase == "active" else 1.55
	elif is_attacking or is_dashing or is_charging:
		boost = 1.42
	elif is_airborne:
		boost = 1.22
	elif is_moving:
		boost = 1.0 + clampf(spd_ratio, 0.0, 1.2) * 0.22
	for a_item in arcs:
		var ad: Dictionary = a_item as Dictionary
		var arc: Node3D = ad.get("node") as Node3D
		if not is_instance_valid(arc):
			continue
		var ph: float = float(ad.get("phase", 0.0))
		var bpos: Vector3 = ad.get("base_pos", Vector3.ZERO)
		var flick: float = sin(t * 26.0 + ph * 4.1) * cos(t * 17.0 - ph * 2.3)
		arc.visible = is_lightning_atk or is_attacking or is_charging or (flick > (-0.10 if is_downed else -0.35))
		var scl: float = (0.78 + absf(flick) * 0.55) * boost
		arc.scale = Vector3(scl, scl * 1.12, scl)
		arc.rotation = Vector3(
			sin(t * 19.0 + ph) * 0.5,
			t * 3.4 + ph,
			cos(t * 23.0 + ph) * 0.45
		)
		arc.position = bpos + Vector3(0.0, sin(t * 9.0 + ph) * 0.06, 0.0)


static func _animate_rinnegan(
	t: float,
	dt: float,
	state: int,
	attack_phase: String,
	attack_id: String,
	anim_parts: Dictionary
) -> void:
	var spd_ratio: float = float(anim_parts.get("_move_speed_ratio", 1.0 if state in [1, 2, 5] else 0.0))
	var on_floor: bool = bool(anim_parts.get("_is_on_floor", true))
	var _atk_prog: float = float(anim_parts.get("_attack_progress", 0.5))
	var phase_prog: float = float(anim_parts.get("_phase_progress", 0.5))
	var hit_t: float = float(anim_parts.get("_hit_reaction_timer", 0.0))

	var blend: float = clampf(dt * 14.0, 0.0, 1.0)
	var is_downed: bool = (state == STATE_DOWNED)
	var is_stunned: bool = (state == STATE_STUNNED) or (hit_t > 0.0 and not is_downed)
	var is_attacking: bool = (state == STATE_ATTACK) and not is_downed and not is_stunned
	var is_guarding: bool = (state == STATE_GUARD) and not is_downed and not is_stunned
	var is_charging: bool = (state == STATE_CHARGING) and not is_downed and not is_stunned
	var is_dashing: bool = (state == STATE_DASH or state == STATE_CHASE_DASH) and not is_downed and not is_stunned
	var is_moving: bool = (state == STATE_MOVE) and not is_downed and not is_stunned
	var is_braking: bool = (state == STATE_BRAKE) and not is_downed and not is_stunned
	var is_aiming: bool = (state == STATE_AIMING) and not is_downed and not is_stunned
	var is_airborne: bool = (not on_floor) and not is_attacking and not is_downed and not is_stunned and not is_guarding

	var is_shinra: bool = is_attacking and (attack_id == "a_b_shinra" or attack_id == "j_z_shinra" or attack_id == "c5" or attack_id == "x3")
	var is_pull: bool = is_attacking and (attack_id == "a_s_bansho" or attack_id == "z_chibaku" or attack_id == "x2" or attack_id == "cx_branch")
	var tremor: float = sin(t * 42.0)

	# Counter-rotating double sacred Rinnegan chakra halos
	var halo_outer: Node3D = anim_parts.get("halo_outer") as Node3D
	var halo_inner: Node3D = anim_parts.get("halo_inner") as Node3D
	var halo_center: Node3D = anim_parts.get("halo_center") as Node3D
	var grav_ring: Node3D = anim_parts.get("grav_ring") as Node3D

	var spin_mult: float = 1.0
	if is_downed:
		spin_mult = 0.25
	elif is_stunned:
		spin_mult = -1.6
	elif is_attacking or is_charging:
		spin_mult = 2.8
	elif is_dashing:
		spin_mult = 1.9
	elif is_moving:
		spin_mult = 1.0 + clampf(spd_ratio, 0.0, 1.3) * 0.65

	if is_instance_valid(halo_outer):
		halo_outer.rotation.z += dt * 1.15 * spin_mult
	if is_instance_valid(halo_inner):
		halo_inner.rotation.z -= dt * 1.85 * spin_mult

	var halo_scl: float = 1.0 + sin(t * 3.8) * 0.04
	var halo_rot := Vector3.ZERO
	var grav_scl: float = 1.0 + sin(t * 3.8) * 0.04
	var grav_y_off: float = 0.0

	if is_downed:
		halo_scl = 0.78
		halo_rot = Vector3(0.55, 0.0, -0.20)
		grav_scl = 0.65
		grav_y_off = -0.14
	elif is_stunned:
		halo_scl = 0.92
		halo_rot = Vector3(0.28 + tremor * 0.12, tremor * 0.10, tremor * 0.12)
		grav_scl = 0.85
	elif is_shinra:
		if attack_phase == "windup":
			halo_scl = lerpf(1.0, 0.74, phase_prog)
			grav_scl = lerpf(1.0, 0.70, phase_prog)
		elif attack_phase == "active":
			halo_scl = 1.45 + sin(phase_prog * PI) * 0.35
			grav_scl = 1.85
		else:
			halo_scl = lerpf(1.30, 1.0, phase_prog)
			grav_scl = lerpf(1.40, 1.0, phase_prog)
	elif is_pull:
		if attack_phase == "windup":
			halo_scl = 1.28
			grav_scl = 1.35
		elif attack_phase == "active":
			halo_scl = lerpf(1.22, 0.74, phase_prog)
			grav_scl = lerpf(1.25, 0.68, phase_prog)
		else:
			halo_scl = lerpf(0.84, 1.0, phase_prog)
	elif is_attacking:
		halo_scl = 1.22 if attack_phase == "active" else 1.06
		grav_scl = 1.18 if attack_phase == "active" else 1.05
	elif is_guarding:
		halo_scl = 1.12
		halo_rot = Vector3(0.10, 0.0, 0.0)
		grav_scl = 1.16
	elif is_airborne:
		halo_scl = 1.16
		halo_rot = Vector3(0.18, 0.0, 0.0)
		grav_scl = 1.28 + sin(t * 4.5) * 0.08
		grav_y_off = 0.10
	elif is_dashing:
		halo_scl = 1.04
		halo_rot = Vector3(-0.32, 0.0, 0.0)
		grav_scl = 1.12
	elif is_moving:
		var spd_h: float = clampf(spd_ratio, 0.0, 1.35)
		halo_rot = Vector3(-0.14 * spd_h, 0.0, 0.0)
		grav_scl = 1.0 + 0.08 * spd_h
	elif is_braking:
		halo_rot = Vector3(0.18, 0.0, 0.0)

	_lerp_scale(halo_center, Vector3.ONE * halo_scl, blend)
	_lerp_rot(halo_center, halo_rot, blend)
	if is_instance_valid(grav_ring):
		grav_ring.scale = grav_ring.scale.lerp(Vector3.ONE * grav_scl, blend)
		var base_grav_y: float = float(grav_ring.get_meta("base_hover_y", -0.62))
		grav_ring.position.y = lerpf(grav_ring.position.y, base_grav_y + sin(t * 4.2) * 0.045 + grav_y_off, blend)

	# 6 Orbiting Glossy Obsidian Truth-Seeking Orbs
	var tso_pivot: Node3D = anim_parts.get("tso_pivot") as Node3D
	if is_instance_valid(tso_pivot):
		var orb_spin: float = 0.95
		if is_downed:
			orb_spin = 0.2
		elif is_stunned:
			orb_spin = -1.4
		elif is_attacking or is_charging:
			orb_spin = 2.6
		elif is_guarding:
			orb_spin = 0.75
		tso_pivot.rotation.z += dt * orb_spin

	var tso_orbs: Array = anim_parts.get("tso_orbs", [])
	for o_item in tso_orbs:
		var od: Dictionary = o_item as Dictionary
		var orb: Node3D = od.get("node") as Node3D
		if not is_instance_valid(orb):
			continue
		var ang: float = float(od.get("angle", 0.0))
		var base_r: float = float(od.get("radius", 0.64))
		var idx: int = int(od.get("index", 0))
		var r_cur: float = base_r + sin(t * 3.4 + float(idx)) * 0.04
		var z_off: float = sin(t * 2.8 + float(idx) * 1.1) * 0.07
		var y_shift: float = 0.0
		var pulse: float = 1.0 + sin(t * 5.2 + float(idx)) * 0.10

		if is_downed:
			r_cur = base_r * 1.12
			y_shift = -0.34
			z_off = 0.10
			pulse = 0.85
		elif is_stunned:
			r_cur = base_r * 1.26 + sin(float(idx) * 2.3) * 0.12
			z_off = -0.14 + tremor * 0.10
		elif is_shinra:
			if attack_phase == "windup":
				r_cur = lerpf(base_r, 0.34, phase_prog)
				z_off = 0.08
			elif attack_phase == "active":
				r_cur = lerpf(0.60, 1.38, sqrt(phase_prog))
				z_off = 0.14
				pulse = 1.24
			else:
				r_cur = lerpf(1.10, base_r, phase_prog)
		elif is_pull:
			if attack_phase == "windup":
				r_cur = 1.06
				z_off = 0.24
			elif attack_phase == "active":
				r_cur = lerpf(0.95, 0.24, phase_prog)
				z_off = 0.62
				pulse = 1.18
			else:
				r_cur = lerpf(0.38, base_r, phase_prog)
				z_off = lerpf(0.42, 0.0, phase_prog)
		elif is_attacking:
			r_cur = base_r + 0.14
			z_off = 0.36 if attack_phase == "active" else 0.10
		elif is_guarding:
			# Converge 6 TSO orbs in front (+Z) defensive barrier!
			r_cur = 0.44
			z_off = 0.88
			pulse = 1.14
		elif is_airborne:
			r_cur = base_r + 0.14
			y_shift = 0.14
			z_off = 0.04
		elif is_dashing:
			r_cur = base_r * 0.90
			z_off = -0.10

		var target_pos := Vector3(cos(ang) * r_cur, sin(ang) * r_cur + y_shift, z_off)
		orb.position = orb.position.lerp(target_pos, blend)
		orb.scale = orb.scale.lerp(Vector3.ONE * pulse, blend)

	# 6 Floating Black Chakra Receiver Spears
	var spears: Array = anim_parts.get("spears", [])
	for s_item in spears:
		var sd: Dictionary = s_item as Dictionary
		var sp: Node3D = sd.get("node") as Node3D
		if not is_instance_valid(sp):
			continue
		var bpos: Vector3 = sd.get("base_pos", Vector3.ZERO)
		var irot: Vector3 = sd.get("idle_rot", Vector3.ZERO)
		var side: float = float(sd.get("side", 1.0))
		var idx: int = int(sd.get("index", 0))
		var tier: int = int(sd.get("tier", 0))

		var hover_y: float = sin(t * 4.2 + float(idx) * 1.15) * 0.05
		var target_pos: Vector3 = bpos + Vector3(0.0, hover_y, 0.0)
		var target_rot: Vector3 = irot + Vector3(sin(t * 3.0 + float(idx)) * 0.05, 0.0, 0.0)
		var sp_blend: float = blend

		if is_downed:
			target_pos = Vector3(bpos.x * 1.12, bpos.y - 0.36, bpos.z + 0.12)
			target_rot = Vector3(0.65, side * 0.35, -side * 0.45)
		elif is_stunned:
			sp_blend = clampf(dt * 24.0, 0.0, 1.0)
			target_pos = bpos + Vector3(side * 0.18 + tremor * 0.06, hover_y + tremor * 0.06, -0.18)
			target_rot = irot + Vector3(-0.35 + tremor * 0.18, side * 0.45, -side * 0.32 + tremor * 0.16)
		elif is_shinra:
			# 360-degree radial repulsion burst!
			var rad_ang: float = (float(idx) / 6.0) * TAU + 0.35
			if attack_phase == "windup":
				sp_blend = clampf(dt * 18.0, 0.0, 1.0)
				target_pos = Vector3(cos(rad_ang) * 0.34, 0.38 + sin(rad_ang) * 0.24, -0.18)
				target_rot = Vector3(-sin(rad_ang) * 0.85, cos(rad_ang) * 0.85, 0.0)
			elif attack_phase == "active":
				sp_blend = clampf(dt * 24.0, 0.0, 1.0)
				var burst_r: float = lerpf(0.55, 1.25, phase_prog)
				target_pos = Vector3(cos(rad_ang) * burst_r, 0.38 + sin(rad_ang) * burst_r * 0.72, 0.12)
				target_rot = Vector3(-sin(rad_ang) * 1.15, cos(rad_ang) * 1.15, 0.0)
			else:
				target_rot = irot * 0.5
				target_pos = bpos + Vector3(0.0, hover_y, 0.06)
		elif is_pull:
			# Inward gravitational pull toward focal center!
			if attack_phase == "windup":
				sp_blend = clampf(dt * 18.0, 0.0, 1.0)
				target_pos = Vector3(bpos.x * 1.42, bpos.y + 0.12, 0.04)
				target_rot = Vector3(deg_to_rad(10.0 - float(tier) * 10.0), deg_to_rad(-side * 28.0), 0.0)
			elif attack_phase == "active":
				sp_blend = clampf(dt * 24.0, 0.0, 1.0)
				target_pos = Vector3(side * lerpf(0.75, 0.22, phase_prog), lerpf(bpos.y, 0.42, phase_prog * 0.5), lerpf(0.05, 0.55, phase_prog))
				target_rot = Vector3(deg_to_rad(6.0 - float(tier) * 6.0), deg_to_rad(-side * 16.0), 0.0)
			else:
				target_rot = irot * 0.4
				target_pos = bpos + Vector3(0.0, hover_y, 0.10)
		elif is_attacking:
			# Forward spear barrage using phase_prog
			if attack_phase == "windup":
				target_rot = Vector3.ZERO
				target_pos = bpos + Vector3(0.0, hover_y * 0.4, -0.18)
				sp_blend = clampf(dt * 16.0, 0.0, 1.0)
			elif attack_phase == "active":
				var wave_t: float = clampf(phase_prog * 1.5 - float(idx) * 0.07, 0.0, 1.0)
				target_rot = Vector3.ZERO
				target_pos = bpos + Vector3(0.0, hover_y * 0.2, lerpf(0.04, 0.58 + float(tier) * 0.10, wave_t))
				sp_blend = clampf(dt * 24.0, 0.0, 1.0)
			else:
				target_rot = irot * 0.4
				target_pos = bpos + Vector3(0.0, hover_y, 0.08)
		elif is_guarding:
			# Converge all 6 spears in front (+Z) interlocking defensive lattice!
			sp_blend = clampf(dt * 18.0, 0.0, 1.0)
			target_pos = Vector3(side * (0.28 + float(tier) * 0.11), 0.16 + float(tier) * 0.22, 0.46)
			target_rot = Vector3(deg_to_rad(14.0 - float(tier) * 14.0), deg_to_rad(-side * 34.0), deg_to_rad(side * 24.0))
		elif is_airborne:
			target_pos = Vector3(bpos.x * 1.14, bpos.y + 0.12 + hover_y, bpos.z - 0.04)
			target_rot = Vector3(irot.x - 0.14, irot.y * 1.2, irot.z)
		elif is_dashing:
			target_rot = Vector3(deg_to_rad(-6.0), 0.0, 0.0)
			target_pos = bpos + Vector3(0.0, hover_y, 0.14)
		elif is_moving:
			var spd_s: float = clampf(spd_ratio, 0.0, 1.35)
			target_rot = irot.lerp(Vector3(deg_to_rad(-8.0), 0.0, 0.0), clampf(spd_s * 0.7, 0.0, 1.0))
			target_pos = bpos + Vector3(0.0, hover_y, 0.08 * spd_s)
		elif is_aiming:
			target_rot = Vector3.ZERO
			target_pos = bpos + Vector3(0.0, hover_y * 0.5, 0.10)
		elif is_braking:
			target_rot = irot + Vector3(0.22, side * 0.18, 0.0)
			target_pos = bpos + Vector3(side * 0.08, hover_y, -0.06)

		sp.position = sp.position.lerp(target_pos, sp_blend)
		sp.rotation = sp.rotation.lerp(target_rot, sp_blend)


# ==============================================================================
# HELPER: Curved Convex Hexagonal Shield Dome for Susanoo's Yata Mirror
# ==============================================================================
static var _hex_mirror_cache: Dictionary = {}

static func _build_hex_mirror_mesh(radius: float = 0.56, depth: float = 0.16) -> ArrayMesh:
	var ckey := "hm:%.4f:%.4f" % [radius, depth]
	if _hex_mirror_cache.has(ckey):
		return _hex_mirror_cache[ckey]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var center_front := Vector3(0.0, 0.0, depth)
	var center_back := Vector3(0.0, 0.0, -0.02)
	var mid_r: float = radius * 0.56
	var mid_z: float = depth * 0.68

	var inner_ring := PackedVector3Array()
	var outer_ring := PackedVector3Array()
	for i in 6:
		var a: float = (float(i) / 6.0) * TAU
		inner_ring.append(Vector3(cos(a) * mid_r, sin(a) * mid_r, mid_z))
		outer_ring.append(Vector3(cos(a) * radius, sin(a) * radius, 0.0))

	for i in 6:
		var ni: int = (i + 1) % 6
		var u0: float = float(i) / 6.0
		var u1: float = float(i + 1) / 6.0

		# Front inner dome fan
		st.set_uv(Vector2(0.5, 0.5)); st.add_vertex(center_front)
		st.set_uv(Vector2(u0, 0.5)); st.add_vertex(inner_ring[i])
		st.set_uv(Vector2(u1, 0.5)); st.add_vertex(inner_ring[ni])

		# Front outer curved bevel
		st.set_uv(Vector2(u0, 0.5)); st.add_vertex(inner_ring[i])
		st.set_uv(Vector2(u0, 1.0)); st.add_vertex(outer_ring[i])
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(outer_ring[ni])

		st.set_uv(Vector2(u0, 0.5)); st.add_vertex(inner_ring[i])
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(outer_ring[ni])
		st.set_uv(Vector2(u1, 0.5)); st.add_vertex(inner_ring[ni])

		# Back closing plate (so shield is never paper-thin from behind)
		st.set_uv(Vector2(0.5, 0.5)); st.add_vertex(center_back)
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(outer_ring[ni])
		st.set_uv(Vector2(u0, 1.0)); st.add_vertex(outer_ring[i])

	st.generate_normals()
	var res := st.commit()
	_hex_mirror_cache[ckey] = res
	return res
