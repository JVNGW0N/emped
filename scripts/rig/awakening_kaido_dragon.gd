extends RefCounted

# Kaido Stage 1 Awakening: Full Azure Dragon Form (Uo Uo no Mi / GetAmped Hell Kite homage)
# Complete sculpted Eastern Azure Dragon transformation (hide_human_body = true) built with
# RigMeshBuilder lofted organic tubes, curved horns, faceted dorsal crests, and swirling Homuragumo.

const MB := preload("res://scripts/rig/rig_mesh_builder.gd")


static func build(root: Node3D, _rig: Node, _form_id: String, _accent_col: Color, _accessory_id: int) -> Dictionary:
	var chains: Array = []
	var orbiters: Array = []
	var anim_parts: Dictionary = {}

	# --- Cel-Shaded + Ink-Outlined Dragon Materials ---
	var scale_mat: ShaderMaterial = MB.make_scale_mat(
		Color(0.06, 0.58, 0.80),
		Color(0.02, 0.24, 0.42),
		Color(0.32, 0.96, 1.0),
		14.0,
		0.022
	)
	var belly_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.94, 0.78, 0.30),
		Color(1.0, 0.94, 0.62),
		0.32,
		0.016
	)
	var mane_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.96, 0.28, 0.06),
		Color(1.0, 0.72, 0.22),
		0.52,
		0.016
	)
	var fin_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.16, 0.86, 0.96),
		Color(0.68, 1.0, 1.0),
		0.48,
		0.014
	)
	var ivory_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.92, 0.88, 0.76),
		Color(1.0, 0.98, 0.90),
		0.30,
		0.015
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
		Color(1.0, 0.86, 0.14),
		2.6,
		1.0,
		0.010
	)
	var cloud_mat: ShaderMaterial = MB.make_aura_mat(
		Color(1.0, 0.36, 0.08),
		Color(1.0, 0.82, 0.28),
		0.82,
		1.85,
		2.2,
		4.2
	)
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

		# Curved ivory upper saber fangs + side teeth
		var main_fang: ArrayMesh = MB.build_curved_horn(0.155, 0.026, 0.004, side * 0.012, -0.025, 6, 8)
		MB.add_mesh(head_pivot, main_fang, ivory_mat, Vector3(side * 0.105, -0.022, 0.445), Vector3(172.0, 0.0, side * 8.0))
		for ti in 2:
			var side_fang: ArrayMesh = MB.build_curved_horn(0.095 - float(ti) * 0.015, 0.018, 0.004, 0.0, -0.014, 5, 6)
			MB.add_mesh(head_pivot, side_fang, ivory_mat, Vector3(side * (0.125 + float(ti) * 0.015), -0.025, 0.34 - float(ti) * 0.10), Vector3(174.0, 0.0, side * 10.0))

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

		# Long sinuous flowing dragon whisker (S-curve lofted tube)
		var whisker_pivot := Node3D.new()
		whisker_pivot.name = "Whisker_%s" % ("R" if side > 0.0 else "L")
		whisker_pivot.position = Vector3(side * 0.135, 0.015, 0.475)
		head_pivot.add_child(whisker_pivot)
		var w_pts := PackedVector3Array([
			Vector3(0.0, 0.0, 0.0),
			Vector3(side * 0.18, 0.02, 0.05),
			Vector3(side * 0.38, -0.08, -0.08),
			Vector3(side * 0.56, 0.05, -0.24),
			Vector3(side * 0.74, -0.06, -0.44),
			Vector3(side * 0.88, 0.09, -0.66),
			Vector3(side * 0.96, 0.18, -0.84),
		])
		var w_rads := PackedFloat32Array([0.024, 0.021, 0.018, 0.015, 0.012, 0.008, 0.004])
		var w_mesh: ArrayMesh = MB.build_lofted_tube(w_pts, w_rads, 8, true, true)
		MB.add_mesh(whisker_pivot, w_mesh, mane_mat)
		whisker_pivot.set_meta("side", side)
		whiskers.append(whisker_pivot)

	anim_parts["whiskers"] = whiskers

	# Fiery Mane Collar Ruff framing back & sides of skull
	for mi in 9:
		var ang: float = lerpf(-1.95, 1.95, float(mi) / 8.0)
		var mx: float = sin(ang) * 0.21
		var my: float = cos(ang) * 0.19 + 0.05
		var mz: float = -0.06 - absf(sin(ang)) * 0.04
		var m_len: float = 0.42 - absf(sin(ang)) * 0.09
		var mane_lock: ArrayMesh = MB.build_curved_horn(m_len, 0.062, 0.010, sin(ang) * 0.10, -0.18, 7, 8)
		MB.add_mesh(
			head_pivot, mane_lock, mane_mat,
			Vector3(mx, my, mz),
			Vector3(-56.0, 0.0, -rad_to_deg(ang) * 0.48)
		)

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

	# --- Boro Breath Glowing Throat/Mouth Core ---
	var breath_core := Node3D.new()
	breath_core.name = "BoroBreathCore"
	breath_core.position = Vector3(0.0, -0.03, 0.28)
	breath_core.scale = Vector3.ONE * 0.04
	breath_core.visible = false
	head_pivot.add_child(breath_core)
	MB.add_sphere(breath_core, 0.18, Vector3.ZERO, breath_mat)
	MB.add_sphere(breath_core, 0.10, Vector3.ZERO, breath_inner_mat)
	MB.add_torus(breath_core, 0.19, 0.235, Vector3.ZERO, breath_mat, Vector3(90.0, 0.0, 0.0))
	MB.add_torus(breath_core, 0.16, 0.20, Vector3.ZERO, breath_mat, Vector3(32.0, 48.0, 0.0))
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

		# Overlapping curved golden belly scutes (2 ventral armor ribs per segment)
		var r_mid: float = (r_front + r_back) * 0.5
		for bi in 2:
			var bz: float = -seg_len * (0.28 + float(bi) * 0.44)
			var bw: float = r_mid * 0.76
			var by: float = -r_mid * 0.84
			var b_pts := PackedVector3Array([
				Vector3(-bw, by + r_mid * 0.28, bz),
				Vector3(0.0, by, bz + 0.015),
				Vector3(bw, by + r_mid * 0.28, bz),
			])
			var b_rads := PackedFloat32Array([r_mid * 0.14, r_mid * 0.26, r_mid * 0.14])
			var b_mesh: ArrayMesh = MB.build_lofted_tube(b_pts, b_rads, 7, true, true, Vector2(1.15, 0.62))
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

		# Dramatic fiery flame tail tuft at tip (si == 9)
		if si == 9:
			var tuft_root := Node3D.new()
			tuft_root.name = "DragonTailFlameTuft"
			tuft_root.position = Vector3(0.0, 0.0, -seg_len)
			jp.add_child(tuft_root)
			var core_tuft: ArrayMesh = MB.build_curved_horn(0.56, 0.088, 0.010, 0.0, -0.22, 8, 10)
			MB.add_mesh(tuft_root, core_tuft, mane_mat, Vector3.ZERO, Vector3(-86.0, 0.0, 0.0))
			for fi in 6:
				var fang: float = (float(fi) / 6.0) * TAU
				var f_len: float = 0.44 + 0.08 * sin(float(fi) * 1.7)
				var f_horn: ArrayMesh = MB.build_curved_horn(f_len, 0.056, 0.008, cos(fang) * 0.14, -0.16, 7, 8)
				MB.add_mesh(
					tuft_root, f_horn, mane_mat,
					Vector3(cos(fang) * 0.035, sin(fang) * 0.035, -0.02),
					Vector3(-82.0 + sin(fang) * 16.0, cos(fang) * 18.0, 0.0)
				)
			MB.build_cloud_puff(tuft_root, cloud_mat, Vector3(0.0, 0.02, -0.18), 0.12, 4, 1.3)

		if si == 3:
			hind_hip_parent = jp

		tail_nodes.append(jp)
		tail_rots.append(base_rot)
		parent_seg = jp

	chains.append({
		"nodes": tail_nodes,
		"base_rots": tail_rots,
		"phase": 0.0,
		"amp": 0.22,
		"speed": 4.6,
	})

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

		# Palm & 4 Curved Razor Claws (3 forward talons + 1 inner dewclaw)
		var f_hand := Node3D.new()
		f_hand.position = Vector3(side * 0.02, -0.09, 0.31)
		f_fore.add_child(f_hand)
		_build_dragon_claw_hand(f_hand, side, scale_mat, fin_mat, ivory_mat, 1.0)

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

		# Hock flame tuft
		for hfi in 2:
			var hf_mesh: ArrayMesh = MB.build_curved_horn(0.22, 0.036, 0.006, side * 0.05, -0.09, 6, 7)
			MB.add_mesh(h_leg, hf_mesh, mane_mat, Vector3(side * 0.15, -0.24 + float(hfi) * 0.04, -0.12), Vector3(-78.0, 0.0, -side * 18.0))

		var h_foot := Node3D.new()
		h_foot.position = Vector3(side * 0.12, -0.35, 0.08)
		h_leg.add_child(h_foot)
		_build_dragon_claw_hand(h_foot, side, scale_mat, fin_mat, ivory_mat, 0.88)

		anim_parts["hind_leg_" + tag] = h_leg

	# =========================================================================
	# 6. SWIRLING HOMURAGUMO (FLAME CLOUD RIBBONS + SCULPTED PUFF CLUSTERS)
	# =========================================================================
	var clouds_root := Node3D.new()
	clouds_root.name = "HomuragumoCloudsRoot"
	dragon_root.add_child(clouds_root)
	anim_parts["clouds_root"] = clouds_root

	for side_val in [-1.0, 1.0]:
		var side: float = float(side_val)
		var tag: String = "r" if side > 0.0 else "l"
		var ribbon := Node3D.new()
		ribbon.name = "HomuragumoRibbon_%s" % tag
		clouds_root.add_child(ribbon)

		# Sweeping 11-point helical Homuragumo flame-cloud trail coiling around forelimbs & waist
		var c_pts := PackedVector3Array()
		var c_rads := PackedFloat32Array()
		for k in 11:
			var tk: float = float(k) / 10.0
			var theta: float = tk * PI * 2.15 + (0.0 if side > 0.0 else PI)
			var rad_xz: float = 0.62 + sin(tk * PI) * 0.24
			var px: float = cos(theta) * rad_xz * 0.92 + side * 0.14
			var py: float = -0.18 + sin(tk * PI * 1.6 + side * 0.5) * 0.28 + tk * 0.12
			var pz: float = 0.52 - tk * 2.15 + sin(theta) * 0.22
			c_pts.append(Vector3(px, py, pz))
			var env: float = sin(tk * PI)
			var puff_mod: float = 0.78 + 0.26 * sin(tk * PI * 5.0)
			c_rads.append(maxf(0.018, 0.105 * env * puff_mod))

		var rib_mesh: ArrayMesh = MB.build_lofted_tube(c_pts, c_rads, 10, true, true, Vector2(1.45, 0.72))
		MB.add_mesh(ribbon, rib_mesh, cloud_mat)

		# Sculpted puffy Homuragumo cloud clusters nestled along ribbon crests
		for puff_idx in [2, 5, 8]:
			var p_pos: Vector3 = c_pts[puff_idx]
			var p_rad: float = 0.135 if puff_idx == 5 else 0.115
			MB.build_cloud_puff(ribbon, cloud_mat, p_pos, p_rad, 5, float(puff_idx) * 1.1 + side)

		anim_parts["cloud_ribbon_" + tag] = ribbon

	# 2 smaller floating Homuragumo wisps flanking the shoulders (gently bobbing orbiters)
	for side_val in [-1.0, 1.0]:
		var side: float = float(side_val)
		var wisp: Node3D = MB.build_cloud_puff(
			clouds_root, cloud_mat,
			Vector3(side * 0.72, 0.26, 0.28),
			0.11, 4, side * 2.1
		)
		wisp.set_meta("hover_y", 0.26)
		orbiters.append(wisp)

	return {
		"hide_human_body": true,
		"rig_scale": 1.16,
		"hover_y": 0.56,
		"chains": chains,
		"orbiters": orbiters,
		"anim_parts": anim_parts,
		"palette": {},
		"custom_animate": Callable(load("res://scripts/rig/awakening_kaido_dragon.gd"), "animate"),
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
	ivory_mat: Material,
	scl: float
) -> void:
	# Muscular scaled dragon palm
	MB.add_sphere(parent, 0.084 * scl, Vector3.ZERO, scale_mat, Vector3(1.18, 0.72, 1.12))

	# 3 forward-fanned razor dragon talons
	for ci in 3:
		var spread: float = float(ci) - 1.0
		var toe_x: float = spread * 0.058 * scl
		var toe_len: float = (0.28 - absf(spread) * 0.04) * scl
		# Azure-cyan knuckle base + razor curved claw talon hooking forward & down
		var claw_mesh: ArrayMesh = MB.build_curved_horn(toe_len, 0.032 * scl, 0.005, spread * 0.025, 0.11 * scl, 7, 8)
		MB.add_mesh(
			parent, claw_mesh, fin_mat,
			Vector3(toe_x, -0.01 * scl, 0.05 * scl),
			Vector3(102.0, spread * 18.0, 0.0)
		)
		var tip_mesh: ArrayMesh = MB.build_curved_horn(toe_len * 0.48, 0.016 * scl, 0.003, 0.0, 0.05 * scl, 5, 6)
		MB.add_mesh(
			parent, tip_mesh, ivory_mat,
			Vector3(toe_x * 1.18, -0.055 * scl, 0.18 * scl),
			Vector3(122.0, spread * 18.0, 0.0)
		)

	# 4th inner dewclaw / thumb talon
	var thumb_mesh: ArrayMesh = MB.build_curved_horn(0.21 * scl, 0.028 * scl, 0.005, -side * 0.04, 0.08 * scl, 6, 7)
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
	var dragon_root: Node3D = anim_parts.get("dragon_root") as Node3D
	var neck_0: Node3D = anim_parts.get("neck_0") as Node3D
	var neck_1: Node3D = anim_parts.get("neck_1") as Node3D
	var neck_2: Node3D = anim_parts.get("neck_2") as Node3D
	var head_pivot: Node3D = anim_parts.get("head_pivot") as Node3D
	var jaw_pivot: Node3D = anim_parts.get("jaw_pivot") as Node3D
	var breath_core: Node3D = anim_parts.get("breath_core") as Node3D
	var tail_root: Node3D = anim_parts.get("tail_root_pivot") as Node3D
	var f_arm_l: Node3D = anim_parts.get("front_arm_l") as Node3D
	var f_arm_r: Node3D = anim_parts.get("front_arm_r") as Node3D
	var f_fore_l: Node3D = anim_parts.get("front_fore_l") as Node3D
	var f_fore_r: Node3D = anim_parts.get("front_fore_r") as Node3D
	var h_leg_l: Node3D = anim_parts.get("hind_leg_l") as Node3D
	var h_leg_r: Node3D = anim_parts.get("hind_leg_r") as Node3D
	var cloud_l: Node3D = anim_parts.get("cloud_ribbon_l") as Node3D
	var cloud_r: Node3D = anim_parts.get("cloud_ribbon_r") as Node3D
	var whiskers: Array = anim_parts.get("whiskers", [])

	var blend: float = clampf(dt * 12.0, 0.0, 1.0)
	var breath_wave: float = sin(t * 2.8)
	var sway_wave: float = sin(t * 2.2)

	# --- Target transforms (default: regal hovering serpentine idle/move) ---
	var root_pos := Vector3(0.0, breath_wave * 0.055, 0.0)
	var root_rot := Vector3(0.04 + breath_wave * 0.03, sway_wave * 0.05, sway_wave * 0.04)

	var n0_rot := Vector3(breath_wave * 0.05, sway_wave * 0.08, 0.0)
	var n1_rot := Vector3(sin(t * 2.8 - 0.7) * 0.06, sin(t * 2.2 - 0.7) * 0.10, 0.0)
	var n2_rot := Vector3(sin(t * 2.8 - 1.4) * 0.05, sin(t * 2.2 - 1.4) * 0.08, 0.0)
	var head_rot := Vector3(-0.06 + breath_wave * 0.04, -sway_wave * 0.06, 0.0)

	var jaw_deg: float = 9.0 + breath_wave * 4.5
	var breath_scale: float = 0.03
	var breath_vis: bool = false

	var tail_rot := Vector3(0.0, 0.0, 0.0)
	var arm_l_rot := Vector3(-0.10 + breath_wave * 0.08, 0.12, 0.08)
	var arm_r_rot := Vector3(-0.10 - breath_wave * 0.08, -0.12, -0.08)
	var fore_l_rot := Vector3(-0.14, 0.08, 0.0)
	var fore_r_rot := Vector3(-0.14, -0.08, 0.0)
	var hind_l_rot := Vector3(0.18 + sin(t * 2.4) * 0.10, 0.0, 0.10)
	var hind_r_rot := Vector3(0.18 - sin(t * 2.4) * 0.10, 0.0, -0.10)
	var whisker_sweep: float = 0.0
	var cloud_speed: float = 2.6
	var cloud_spread: float = 1.0

	if state == 1: # MOVE: eager forward glide
		root_rot.x = 0.10 + breath_wave * 0.03
		n0_rot.x = 0.10
		n1_rot.x = 0.06
		head_rot.x = -0.12
		jaw_deg = 14.0 + breath_wave * 4.0
		whisker_sweep = 0.16

	elif state == 2 or state == 5: # DASH / CHASE_DASH: streamlined forward dragon charge!
		blend = clampf(dt * 16.0, 0.0, 1.0)
		root_pos = Vector3(0.0, 0.02 + sin(t * 9.0) * 0.03, 0.18)
		root_rot = Vector3(0.16, 0.0, sway_wave * 0.06)
		n0_rot = Vector3(0.28, sway_wave * 0.04, 0.0)
		n1_rot = Vector3(0.20, -sway_wave * 0.04, 0.0)
		n2_rot = Vector3(-0.12, 0.0, 0.0)
		head_rot = Vector3(-0.32, 0.0, 0.0)
		jaw_deg = 24.0 + sin(t * 14.0) * 4.0
		tail_rot = Vector3(-0.14, 0.0, 0.0)
		arm_l_rot = Vector3(0.58, -0.22, -0.18)
		arm_r_rot = Vector3(0.58, 0.22, 0.18)
		fore_l_rot = Vector3(0.28, 0.0, 0.0)
		fore_r_rot = Vector3(0.28, 0.0, 0.0)
		hind_l_rot = Vector3(0.62, 0.0, -0.06)
		hind_r_rot = Vector3(0.62, 0.0, 0.06)
		whisker_sweep = 0.45
		cloud_speed = 6.2
		cloud_spread = 0.92

	elif state == 4: # ATTACK
		blend = clampf(dt * 20.0, 0.0, 1.0)
		var is_breath: bool = (attack_id == "a_s_kaido_bolo" or attack_id == "z_kaido_flame_dragon")
		if is_breath:
			breath_vis = true
			if attack_phase == "windup":
				# Coil back & charge blazing Boro Breath plasma core
				root_pos = Vector3(0.0, 0.08, -0.10)
				root_rot = Vector3(-0.14, 0.0, 0.0)
				n0_rot = Vector3(-0.24, 0.0, 0.0)
				n1_rot = Vector3(-0.16, 0.0, 0.0)
				n2_rot = Vector3(-0.08, 0.0, 0.0)
				head_rot = Vector3(-0.14, 0.0, 0.0)
				jaw_deg = 42.0 + sin(t * 26.0) * 3.0
				breath_scale = 1.05 + sin(t * 30.0) * 0.18
				arm_l_rot = Vector3(-0.42, 0.45, 0.34)
				arm_r_rot = Vector3(-0.42, -0.45, -0.34)
				cloud_speed = 7.0
				cloud_spread = 1.18
			elif attack_phase == "recovery":
				root_pos = Vector3(0.0, 0.02, 0.06)
				n0_rot = Vector3(0.10, 0.0, 0.0)
				head_rot = Vector3(-0.08, 0.0, 0.0)
				jaw_deg = 22.0
				breath_scale = 0.32
				cloud_speed = 4.0
			else:
				# ACTIVE BORO BREATH: Snap head forward, jaw wide open 52 deg, flare breath_core!
				root_pos = Vector3(0.0, 0.04, 0.18)
				root_rot = Vector3(0.08, 0.0, sin(t * 24.0) * 0.03)
				n0_rot = Vector3(0.28, 0.0, 0.0)
				n1_rot = Vector3(0.14, 0.0, 0.0)
				n2_rot = Vector3(-0.10, 0.0, 0.0)
				head_rot = Vector3(-0.26, 0.0, 0.0)
				jaw_deg = 52.0 + sin(t * 32.0) * 3.5
				breath_scale = 1.65 + sin(t * 36.0) * 0.24
				arm_l_rot = Vector3(-0.24, 0.62, 0.42)
				arm_r_rot = Vector3(-0.24, -0.62, -0.42)
				fore_l_rot = Vector3(-0.26, 0.20, 0.0)
				fore_r_rot = Vector3(-0.26, -0.20, 0.0)
				whisker_sweep = 0.36
				cloud_speed = 8.4
				cloud_spread = 1.28
		else:
			# Melee dragon attacks: lunge head forward + aggressive claw swipes!
			var swipe_osc: float = sin(t * 18.0)
			if attack_phase == "windup":
				root_pos = Vector3(0.0, 0.06, -0.10)
				root_rot = Vector3(-0.10, -0.16, 0.0)
				n0_rot = Vector3(-0.20, -0.10, 0.0)
				n1_rot = Vector3(-0.12, -0.08, 0.0)
				head_rot = Vector3(-0.10, 0.12, 0.0)
				jaw_deg = 26.0
				arm_l_rot = Vector3(-0.78, 0.36, 0.28)
				arm_r_rot = Vector3(-0.55, -0.42, -0.22)
				fore_l_rot = Vector3(-0.48, 0.0, 0.0)
				fore_r_rot = Vector3(-0.36, 0.0, 0.0)
			elif attack_phase == "recovery":
				root_pos = Vector3(0.0, 0.02, 0.06)
				n0_rot = Vector3(0.08, 0.04, 0.0)
				head_rot = Vector3(-0.06, 0.0, 0.0)
				jaw_deg = 16.0
			else:
				# Active lunge & rending claw swipe!
				root_pos = Vector3(0.0, -0.02, 0.26)
				root_rot = Vector3(0.18, swipe_osc * 0.20, -swipe_osc * 0.08)
				n0_rot = Vector3(0.32, swipe_osc * 0.14, 0.0)
				n1_rot = Vector3(0.18, swipe_osc * 0.10, 0.0)
				n2_rot = Vector3(-0.12, 0.0, 0.0)
				head_rot = Vector3(-0.22, -swipe_osc * 0.12, 0.0)
				jaw_deg = 36.0 + absf(swipe_osc) * 6.0
				arm_l_rot = Vector3(-0.88 - swipe_osc * 0.32, -0.34, -0.18)
				arm_r_rot = Vector3(-0.88 + swipe_osc * 0.32, 0.34, 0.18)
				fore_l_rot = Vector3(0.24, -0.22, 0.0)
				fore_r_rot = Vector3(0.24, 0.22, 0.0)
				tail_rot = Vector3(0.12, -swipe_osc * 0.24, 0.0)
				whisker_sweep = 0.28
				cloud_speed = 5.4

	elif state == 8: # GUARD: coil claws & head defensively
		blend = clampf(dt * 15.0, 0.0, 1.0)
		root_pos = Vector3(0.0, -0.06, -0.12)
		root_rot = Vector3(-0.08, 0.0, 0.0)
		n0_rot = Vector3(-0.26, 0.0, 0.0)
		n1_rot = Vector3(0.32, 0.0, 0.0)
		n2_rot = Vector3(0.16, 0.0, 0.0)
		head_rot = Vector3(0.14, 0.0, 0.0)
		jaw_deg = 4.0
		tail_rot = Vector3(0.26, 0.14, 0.0)
		arm_l_rot = Vector3(-0.56, -0.68, -0.24)
		arm_r_rot = Vector3(-0.56, 0.68, 0.24)
		fore_l_rot = Vector3(-0.52, -0.45, 0.0)
		fore_r_rot = Vector3(-0.52, 0.45, 0.0)
		hind_l_rot = Vector3(-0.34, 0.0, -0.16)
		hind_r_rot = Vector3(-0.34, 0.0, 0.16)
		cloud_spread = 0.84

	elif state == 9 or state == 10: # STUNNED / DOWNED: recoil head upward
		blend = clampf(dt * 14.0, 0.0, 1.0)
		var jolt: float = sin(t * 28.0) * 0.07
		root_pos = Vector3(0.0, 0.02, -0.15)
		root_rot = Vector3(-0.24, jolt, jolt * 1.2)
		n0_rot = Vector3(-0.36, jolt * 1.4, 0.0)
		n1_rot = Vector3(-0.26, -jolt, 0.0)
		n2_rot = Vector3(-0.18, 0.0, 0.0)
		head_rot = Vector3(-0.30, jolt * 1.6, jolt)
		jaw_deg = 38.0
		tail_rot = Vector3(-0.22, 0.0, 0.0)
		arm_l_rot = Vector3(0.26, 0.48, 0.42)
		arm_r_rot = Vector3(0.26, -0.48, -0.42)
		hind_l_rot = Vector3(0.42, 0.0, 0.24)
		hind_r_rot = Vector3(0.42, 0.0, -0.24)

	# --- Apply Smooth Interpolations ---
	if is_instance_valid(dragon_root):
		dragon_root.position = dragon_root.position.lerp(root_pos, blend)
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

	# Whisker wind-flutter
	for wi in whiskers.size():
		var w_node: Node3D = whiskers[wi] as Node3D
		if is_instance_valid(w_node):
			var side: float = float(w_node.get_meta("side", 1.0))
			var w_flutter: float = sin(t * 4.4 + side * 1.1) * 0.16
			var target_w := Vector3(w_flutter * 0.45, -side * whisker_sweep + w_flutter * 0.65, side * w_flutter * 0.50)
			w_node.rotation = w_node.rotation.lerp(target_w, blend)

	# Homuragumo cloud ribbon mystical billowing
	if is_instance_valid(cloud_l):
		var cl_target_rot := Vector3(sin(t * cloud_speed) * 0.07, sin(t * cloud_speed * 0.6) * 0.10, sin(t * cloud_speed * 0.8) * 0.12)
		cloud_l.rotation = cloud_l.rotation.lerp(cl_target_rot, blend)
		cloud_l.scale = cloud_l.scale.lerp(Vector3(cloud_spread, 1.0, 1.0), blend)
	if is_instance_valid(cloud_r):
		var cr_target_rot := Vector3(sin(t * cloud_speed + PI) * 0.07, sin(t * cloud_speed * 0.6 + PI) * 0.10, sin(t * cloud_speed * 0.8 + PI) * 0.12)
		cloud_r.rotation = cloud_r.rotation.lerp(cr_target_rot, blend)
		cloud_r.scale = cloud_r.scale.lerp(Vector3(cloud_spread, 1.0, 1.0), blend)
