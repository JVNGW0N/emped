extends RefCounted

# Itachi Mangekyo Awakening: Compact Full-Body Susanoo Samurai Warrior
# Playable GetAmped-proportioned (rig_scale = 1.15, hide_human_body = true) grounded bipedal
# armored samurai spirit gripping the Sake-Gourd Totsuka Blade & Hexagonal Yata Mirror Shield,
# with Tengu Kabuto helmet and compact twin ethereal flame wings.

const MB := preload("res://scripts/rig/rig_mesh_builder.gd")

const STATE_IDLE := 0
const STATE_MOVE := 1
const STATE_DASH := 2
const STATE_ATTACK := 4
const STATE_CHASE_DASH := 5
const STATE_GUARD := 8
const STATE_CHARGING := 11


static func build(
	root: Node3D,
	_rig: Node,
	_form_id: String,
	accent_col: Color,
	_accessory_id: int
) -> Dictionary:
	var orbiters: Array = []
	var anim_parts: Dictionary = {"form": "susanoo"}

	var flame_col: Color = Color(0.96, 0.28, 0.06).lerp(accent_col, 0.25)

	# --- WebGL2-safe Cel-Shaded Armor & Ethereal Chakra Materials ---
	var armor_main: ShaderMaterial = MB.make_toon_mat(
		flame_col,
		Color(1.0, 0.88, 0.42),
		0.72,
		0.016,
		Color(0.22, 0.03, 0.01, 1.0)
	)
	var armor_dark: ShaderMaterial = MB.make_toon_mat(
		Color(0.42, 0.09, 0.04),
		Color(1.0, 0.56, 0.16),
		0.48,
		0.014,
		Color(0.14, 0.02, 0.01, 1.0)
	)
	var armor_gold: ShaderMaterial = MB.make_toon_mat(
		Color(1.0, 0.72, 0.16),
		Color(1.0, 0.98, 0.65),
		0.82,
		0.012,
		Color(0.26, 0.06, 0.01, 1.0)
	)
	var aura_mat: ShaderMaterial = MB.make_aura_mat(
		Color(1.0, 0.34, 0.05),
		Color(1.0, 0.90, 0.38),
		0.78,
		2.2,
		3.0,
		4.8
	)
	var totsuka_aura: ShaderMaterial = MB.make_aura_mat(
		Color(1.0, 0.44, 0.06),
		Color(1.0, 0.98, 0.68),
		0.90,
		2.65,
		4.6,
		6.0
	)
	var core_glow: StandardMaterial3D = MB.make_glow_mat(Color(1.0, 0.95, 0.64), 3.0, 0.96)
	var yata_aura: ShaderMaterial = MB.make_aura_mat(
		Color(1.0, 0.36, 0.06),
		Color(1.0, 0.96, 0.62),
		0.84,
		2.4,
		3.2,
		5.0
	)

	var susanoo_root := Node3D.new()
	susanoo_root.name = "SusanooSamuraiRoot"
	root.add_child(susanoo_root)

	# ==========================================================================
	# 1. PELVIS & LAYERED SAMURAI KUSAZURI SKIRT (grounded hip center at y = -0.10)
	# ==========================================================================
	var pelvis_piv := Node3D.new()
	pelvis_piv.name = "SusanooPelvis"
	pelvis_piv.position = Vector3(0.0, -0.10, 0.0)
	susanoo_root.add_child(pelvis_piv)

	MB.add_cyl(pelvis_piv, 0.18, 0.16, 0.16, Vector3(0.0, 0.02, 0.0), armor_dark, Vector3.ZERO, 12)
	var belt_mesh: ArrayMesh = MB.build_band_ring(0.195, 0.195, 0.065, 0.026, 16)
	MB.add_mesh(pelvis_piv, belt_mesh, armor_gold, Vector3(0.0, 0.05, 0.0))

	# 6 angled Samurai Kusazuri tasset armor plates around hips
	var tasset_plate: ArrayMesh = MB.build_wing_feather(0.32, 0.15, 0.028, 0.04)
	for ti in 6:
		var tang: float = (float(ti) / 6.0) * TAU + 0.52
		var tpos := Vector3(sin(tang) * 0.19, 0.01, cos(tang) * 0.17)
		MB.add_mesh(
			pelvis_piv,
			tasset_plate,
			armor_main if (ti % 2 == 0) else armor_dark,
			tpos,
			Vector3(-68.0, rad_to_deg(tang), 0.0)
		)

	# ==========================================================================
	# 2. ARTICULATED BIPEDAL SAMURAI LEGS (soles touch y_local = -0.90 = ground 0.0)
	# ==========================================================================
	var thigh_pts := PackedVector3Array([
		Vector3(0.0, 0.0, 0.0),
		Vector3(0.0, -0.19, 0.02),
		Vector3(0.0, -0.38, 0.0),
	])
	var thigh_rads := PackedFloat32Array([0.115, 0.105, 0.088])
	var thigh_mesh: ArrayMesh = MB.build_lofted_tube(thigh_pts, thigh_rads, 10, true, true)

	var shin_pts := PackedVector3Array([
		Vector3(0.0, 0.0, 0.0),
		Vector3(0.0, -0.18, -0.02),
		Vector3(0.0, -0.36, 0.0),
	])
	var shin_rads := PackedFloat32Array([0.092, 0.106, 0.080])
	var shin_mesh: ArrayMesh = MB.build_lofted_tube(shin_pts, shin_rads, 10, true, true)
	var knee_guard_mesh: ArrayMesh = MB.build_faceted_shard(0.14, 0.055, 5, 0.45)

	var leg_pivs: Array = []
	var knee_pivs: Array = []
	for side_val in [-1.0, 1.0]:
		var side: float = float(side_val)
		var l_piv := Node3D.new()
		l_piv.name = "SusanooLegL" if side < 0.0 else "SusanooLegR"
		l_piv.position = Vector3(side * 0.155, 0.0, 0.0)
		var l_base_rot := Vector3(deg_to_rad(-10.0), 0.0, side * deg_to_rad(6.0))
		l_piv.rotation = l_base_rot
		pelvis_piv.add_child(l_piv)
		MB.add_mesh(l_piv, thigh_mesh, armor_dark)

		var k_piv := Node3D.new()
		k_piv.name = "SusanooKneeL" if side < 0.0 else "SusanooKneeR"
		k_piv.position = Vector3(0.0, -0.38, 0.0)
		var k_base_rot := Vector3(deg_to_rad(14.0), 0.0, 0.0)
		k_piv.rotation = k_base_rot
		l_piv.add_child(k_piv)
		MB.add_mesh(k_piv, shin_mesh, armor_main)
		MB.add_mesh(k_piv, knee_guard_mesh, armor_gold, Vector3(0.0, -0.02, 0.09), Vector3(18.0, 0.0, 0.0))

		# Armored Samurai War Boot resting cleanly at y = -0.42 -> total y = -0.90
		MB.add_cyl(k_piv, 0.085, 0.105, 0.065, Vector3(0.0, -0.388, 0.03), armor_dark, Vector3.ZERO, 10)
		MB.add_sphere(k_piv, 0.085, Vector3(0.0, -0.38, 0.09), armor_gold, Vector3(0.95, 0.55, 1.35))

		leg_pivs.append({"node": l_piv, "base": l_base_rot, "side": side})
		knee_pivs.append({"node": k_piv, "base": k_base_rot, "side": side})

	# ==========================================================================
	# 3. UPPER TORSO & SAMURAI CUIRASS + COMPACT CHAKRA RIBS
	# ==========================================================================
	var upper_piv := Node3D.new()
	upper_piv.name = "SusanooUpperTorso"
	upper_piv.position = Vector3(0.0, -0.04, 0.0)
	susanoo_root.add_child(upper_piv)

	# V-tapered Armored Samurai Breastplate (Do)
	MB.add_cyl(upper_piv, 0.255, 0.175, 0.50, Vector3(0.0, 0.27, 0.0), armor_main, Vector3.ZERO, 14)
	# Clavicle shoulder armor yoke + raised samurai collar
	var collar_ring: ArrayMesh = MB.build_band_ring(0.205, 0.230, 0.095, 0.028, 16)
	MB.add_mesh(upper_piv, collar_ring, armor_dark, Vector3(0.0, 0.53, -0.02), Vector3(-10.0, 0.0, 0.0))

	# Glowing Chakra Core Gem on sternum
	var chest_gem: ArrayMesh = MB.build_faceted_shard(0.16, 0.065, 6, 0.48)
	MB.add_mesh(upper_piv, chest_gem, core_glow, Vector3(0.0, 0.34, 0.22), Vector3(12.0, 0.0, 0.0))

	# 3 Pairs of Compact Etched Fiery Skeletal Ribs Hugging the Cuirass + Dorsal Spines
	var rib_ys: Array[float] = [0.14, 0.27, 0.40]
	var rib_ws: Array[float] = [0.24, 0.28, 0.27]
	for ri in 3:
		var ry: float = rib_ys[ri]
		var rw: float = rib_ws[ri]
		for side_val in [-1.0, 1.0]:
			var side: float = float(side_val)
			var r_pts := PackedVector3Array([
				Vector3(side * 0.04, ry + 0.02, -0.22),
				Vector3(side * (rw * 0.72), ry + 0.03, -0.17),
				Vector3(side * rw, ry, 0.02),
				Vector3(side * (rw * 0.74), ry - 0.02, 0.18),
				Vector3(side * 0.08, ry - 0.03, 0.23),
			])
			var r_rads := PackedFloat32Array([0.028, 0.034, 0.036, 0.030, 0.020])
			MB.add_mesh(upper_piv, MB.build_lofted_tube(r_pts, r_rads, 7, true, true), aura_mat)

	var dorsal_spike: ArrayMesh = MB.build_faceted_shard(0.16, 0.034, 5, 0.30)
	for vi in 4:
		MB.add_mesh(upper_piv, dorsal_spike, aura_mat, Vector3(0.0, 0.10 + float(vi) * 0.12, -0.22), Vector3(-102.0, 0.0, 0.0))

	# ==========================================================================
	# 4. SCULPTED TENGU SAMURAI HEAD & KABUTO HELMET
	# ==========================================================================
	var head_piv := Node3D.new()
	head_piv.name = "SusanooHead"
	head_piv.position = Vector3(0.0, 0.58, 0.0)
	upper_piv.add_child(head_piv)

	# Armored Cranium + Fierce Jaw + Samurai Cheek Guards (Shikoro)
	MB.add_sphere(head_piv, 0.165, Vector3(0.0, 0.15, 0.0), armor_main, Vector3(1.0, 1.04, 1.06))
	MB.add_cyl(head_piv, 0.125, 0.095, 0.11, Vector3(0.0, 0.04, 0.04), armor_dark, Vector3(12.0, 0.0, 0.0), 10)

	# Glowing Mangekyo Spirit Eyes
	var eye_mesh: ArrayMesh = MB.build_faceted_shard(0.095, 0.024, 4, 0.5)
	for side_val in [-1.0, 1.0]:
		var side: float = float(side_val)
		MB.add_mesh(head_piv, eye_mesh, core_glow, Vector3(side * 0.072, 0.155, 0.155), Vector3(0.0, side * 14.0, -side * 76.0))

	# Iconic Hooked Tengu Nose Bridge
	var tengu_nose: ArrayMesh = MB.build_curved_horn(0.14, 0.032, 0.008, 0.0, 0.07, 6, 8)
	MB.add_mesh(head_piv, tengu_nose, armor_gold, Vector3(0.0, 0.135, 0.155), Vector3(74.0, 0.0, 0.0))

	# Twin Sweeping Kabuto Crescent Horns + Blazing Forehead Crest Jewel
	var kabuto_horn: ArrayMesh = MB.build_curved_horn(0.42, 0.048, 0.007, 0.18, -0.05, 8, 8)
	for side_val in [-1.0, 1.0]:
		var side: float = float(side_val)
		MB.add_mesh(head_piv, kabuto_horn, armor_gold, Vector3(side * 0.11, 0.24, 0.08), Vector3(-12.0, 0.0, -side * 28.0), Vector3(side, 1.0, 1.0))
	var head_crest: ArrayMesh = MB.build_faceted_shard(0.20, 0.042, 6, 0.34)
	MB.add_mesh(head_piv, head_crest, totsuka_aura, Vector3(0.0, 0.26, 0.14), Vector3(14.0, 0.0, 0.0))

	# Side/Back Helmet Flaps (Shikoro) + 3 Sweeping Flame Plumes
	var shikoro_plate: ArrayMesh = MB.build_wing_feather(0.24, 0.12, 0.022, 0.05)
	for side_val in [-1.0, 1.0]:
		var side: float = float(side_val)
		MB.add_mesh(head_piv, shikoro_plate, armor_dark, Vector3(side * 0.16, 0.13, -0.04), Vector3(-36.0, side * 105.0, -side * 24.0))
	var mane_plume: ArrayMesh = MB.build_wing_feather(0.32, 0.09, 0.018, 0.08)
	for mi in 3:
		var mf: float = float(mi) - 1.0
		MB.add_mesh(head_piv, mane_plume, aura_mat, Vector3(mf * 0.08, 0.24 - absf(mf) * 0.02, -0.10), Vector3(-52.0, 180.0 - mf * 18.0, mf * 14.0))

	# ==========================================================================
	# 5. COMPACT TWIN ETHEREAL TENGU WINGS (~0.85m span per side)
	# ==========================================================================
	var wing_pivs: Array = []
	for side_val in [-1.0, 1.0]:
		var side: float = float(side_val)
		var w_piv := Node3D.new()
		w_piv.name = "SusanooWingL" if side < 0.0 else "SusanooWingR"
		w_piv.position = Vector3(side * 0.18, 0.42, -0.20)
		var w_base := Vector3(deg_to_rad(14.0), side * deg_to_rad(-24.0), -side * deg_to_rad(16.0))
		w_piv.rotation = w_base
		upper_piv.add_child(w_piv)

		for fi in 5:
			var ff: float = float(fi)
			var f_len: float = 0.78 - ff * 0.085
			var f_mesh: ArrayMesh = MB.build_wing_feather(f_len, 0.13 - ff * 0.010, 0.022, 0.08)
			MB.add_mesh(
				w_piv,
				f_mesh,
				aura_mat,
				Vector3(side * (0.04 + ff * 0.02), 0.12 - ff * 0.075, -0.02),
				Vector3(10.0 - ff * 6.0, side * (86.0 - ff * 6.0), -side * (22.0 - ff * 13.0))
			)
		wing_pivs.append({"node": w_piv, "base": w_base, "side": side})

	# ==========================================================================
	# 6. ARTICULATED SAMURAI ARMS + PAULDRONS + TOTSUKA BLADE & YATA SHIELD
	# ==========================================================================
	var sode_plate: ArrayMesh = MB.build_wing_feather(0.28, 0.13, 0.024, 0.06)
	var upper_arm_pts := PackedVector3Array([
		Vector3(0.0, 0.0, 0.0),
		Vector3(0.0, -0.14, 0.02),
		Vector3(0.0, -0.28, 0.04),
	])
	var upper_arm_rads := PackedFloat32Array([0.095, 0.086, 0.074])
	var upper_arm_mesh: ArrayMesh = MB.build_lofted_tube(upper_arm_pts, upper_arm_rads, 9, true, true)

	var forearm_pts := PackedVector3Array([
		Vector3(0.0, 0.0, 0.0),
		Vector3(0.0, -0.02, 0.14),
		Vector3(0.0, 0.0, 0.28),
	])
	var forearm_rads := PackedFloat32Array([0.078, 0.092, 0.068])
	var forearm_mesh: ArrayMesh = MB.build_lofted_tube(forearm_pts, forearm_rads, 9, true, true)
	var vambrace_plate: ArrayMesh = MB.build_wing_feather(0.24, 0.08, 0.018, 0.04)

	var pauldrons: Array = []

	# Right Arm (+X): Sake-Gourd Hilt + Blazing TOTSUKA SPIRIT BLADE
	var r_arm_piv := Node3D.new()
	r_arm_piv.name = "SusanooRightArm"
	r_arm_piv.position = Vector3(0.34, 0.44, 0.0)
	var r_arm_base := Vector3(deg_to_rad(-18.0), deg_to_rad(-16.0), deg_to_rad(-14.0))
	r_arm_piv.rotation = r_arm_base
	upper_piv.add_child(r_arm_piv)
	MB.add_mesh(r_arm_piv, upper_arm_mesh, armor_dark)

	var r_sode := Node3D.new()
	r_sode.position = Vector3(0.02, 0.06, 0.0)
	var r_sode_base := Vector3(0.0, 0.0, deg_to_rad(-12.0))
	r_sode.rotation = r_sode_base
	r_arm_piv.add_child(r_sode)
	for li in 3:
		var lf: float = float(li)
		MB.add_mesh(r_sode, sode_plate, armor_main if li != 1 else armor_gold, Vector3(0.04 + lf * 0.02, 0.04 - lf * 0.065, 0.0), Vector3(10.0, 88.0, -(26.0 + lf * 10.0)))
	pauldrons.append({"node": r_sode, "base": r_sode_base, "side": 1.0})

	var r_elbow_piv := Node3D.new()
	r_elbow_piv.name = "SusanooRightElbow"
	r_elbow_piv.position = Vector3(0.0, -0.26, 0.04)
	var r_elbow_base := Vector3(deg_to_rad(-14.0), deg_to_rad(12.0), 0.0)
	r_elbow_piv.rotation = r_elbow_base
	r_arm_piv.add_child(r_elbow_piv)
	MB.add_mesh(r_elbow_piv, forearm_mesh, armor_main)
	MB.add_mesh(r_elbow_piv, vambrace_plate, armor_gold, Vector3(0.065, 0.02, 0.08), Vector3(0.0, 12.0, -35.0))
	MB.add_sphere(r_elbow_piv, 0.082, Vector3(0.0, 0.0, 0.30), armor_dark, Vector3(1.05, 0.96, 1.15))

	var totsuka_root := Node3D.new()
	totsuka_root.name = "TotsukaBlade"
	totsuka_root.position = Vector3(0.0, 0.02, 0.32)
	totsuka_root.rotation_degrees = Vector3(-18.0, -6.0, 0.0)
	r_elbow_piv.add_child(totsuka_root)

	var gourd_pts := PackedVector3Array([
		Vector3(0.0, 0.0, -0.26),
		Vector3(0.0, 0.0, -0.19),
		Vector3(0.0, 0.0, -0.11),
		Vector3(0.0, 0.0, -0.05),
		Vector3(0.0, 0.0, 0.04),
	])
	var gourd_rads := PackedFloat32Array([0.026, 0.088, 0.042, 0.068, 0.052])
	MB.add_mesh(totsuka_root, MB.build_lofted_tube(gourd_pts, gourd_rads, 10, true, true), armor_gold)

	var totsuka_blade: ArrayMesh = MB.build_blade_mesh(1.18, 0.16, 0.044, 0.10, 10, false)
	var totsuka_core: ArrayMesh = MB.build_blade_mesh(1.08, 0.075, 0.022, 0.09, 8, false)
	MB.add_mesh(totsuka_root, totsuka_blade, totsuka_aura, Vector3(0.0, 0.0, 0.05))
	MB.add_mesh(totsuka_root, totsuka_core, core_glow, Vector3(0.0, 0.0, 0.07))

	# Left Arm (-X): Compact Curved Hexagonal YATA MIRROR SHIELD
	var l_arm_piv := Node3D.new()
	l_arm_piv.name = "SusanooLeftArm"
	l_arm_piv.position = Vector3(-0.34, 0.44, 0.0)
	var l_arm_base := Vector3(deg_to_rad(-14.0), deg_to_rad(-28.0), deg_to_rad(26.0))
	l_arm_piv.rotation = l_arm_base
	upper_piv.add_child(l_arm_piv)
	MB.add_mesh(l_arm_piv, upper_arm_mesh, armor_dark)

	var l_sode := Node3D.new()
	l_sode.position = Vector3(-0.02, 0.06, 0.0)
	var l_sode_base := Vector3(0.0, 0.0, deg_to_rad(12.0))
	l_sode.rotation = l_sode_base
	l_arm_piv.add_child(l_sode)
	for li in 3:
		var lf: float = float(li)
		MB.add_mesh(l_sode, sode_plate, armor_main if li != 1 else armor_gold, Vector3(-(0.04 + lf * 0.02), 0.04 - lf * 0.065, 0.0), Vector3(10.0, -88.0, 26.0 + lf * 10.0))
	pauldrons.append({"node": l_sode, "base": l_sode_base, "side": -1.0})

	var l_elbow_piv := Node3D.new()
	l_elbow_piv.name = "SusanooLeftElbow"
	l_elbow_piv.position = Vector3(0.0, -0.26, 0.04)
	var l_elbow_base := Vector3(deg_to_rad(-24.0), deg_to_rad(16.0), 0.0)
	l_elbow_piv.rotation = l_elbow_base
	l_arm_piv.add_child(l_elbow_piv)
	MB.add_mesh(l_elbow_piv, forearm_mesh, armor_main)
	MB.add_mesh(l_elbow_piv, vambrace_plate, armor_gold, Vector3(-0.065, 0.02, 0.08), Vector3(0.0, -12.0, 35.0))
	MB.add_sphere(l_elbow_piv, 0.082, Vector3(0.0, 0.0, 0.30), armor_dark, Vector3(1.05, 0.96, 1.15))

	var yata_root := Node3D.new()
	yata_root.name = "YataMirrorShield"
	yata_root.position = Vector3(-0.05, 0.02, 0.34)
	yata_root.rotation_degrees = Vector3(4.0, -24.0, 0.0)
	l_elbow_piv.add_child(yata_root)

	var yata_dome: ArrayMesh = _build_hex_mirror_mesh(0.34, 0.10)
	MB.add_mesh(yata_root, yata_dome, yata_aura)
	var yata_rim: ArrayMesh = MB.build_band_ring(0.33, 0.33, 0.048, 0.036, 6)
	MB.add_mesh(yata_root, yata_rim, armor_gold, Vector3(0.0, 0.0, 0.015), Vector3(90.0, 0.0, 0.0))
	var yata_inner: ArrayMesh = MB.build_band_ring(0.17, 0.17, 0.030, 0.022, 6)
	MB.add_mesh(yata_root, yata_inner, core_glow, Vector3(0.0, 0.0, 0.065), Vector3(90.0, 0.0, 0.0))

	var hex_spike: ArrayMesh = MB.build_curved_horn(0.16, 0.026, 0.004, 0.025, 0.035, 5, 6)
	for hi in 6:
		var hang: float = (float(hi) / 6.0) * TAU
		var hpos := Vector3(cos(hang) * 0.34, sin(hang) * 0.34, 0.01)
		MB.add_mesh(yata_root, hex_spike, totsuka_aura, hpos, Vector3(0.0, 0.0, rad_to_deg(hang) - 90.0))

	# ==========================================================================
	# 7. SUBTLE GROUNDED CHAKRA RING
	# ==========================================================================
	var floor_ring: MeshInstance3D = MB.add_torus(
		susanoo_root,
		0.48,
		0.54,
		Vector3(0.0, -0.86, 0.0),
		aura_mat
	)
	floor_ring.set_meta("orbit_spin", 1.6)
	floor_ring.set_meta("orbit_axis", "y")
	orbiters.append(floor_ring)

	anim_parts["susanoo_root"] = susanoo_root
	anim_parts["pelvis"] = pelvis_piv
	anim_parts["upper"] = upper_piv
	anim_parts["legs"] = leg_pivs
	anim_parts["knees"] = knee_pivs
	anim_parts["wings"] = wing_pivs
	anim_parts["pauldrons"] = pauldrons
	anim_parts["r_arm"] = r_arm_piv
	anim_parts["r_arm_base"] = r_arm_base
	anim_parts["r_elbow"] = r_elbow_piv
	anim_parts["r_elbow_base"] = r_elbow_base
	anim_parts["l_arm"] = l_arm_piv
	anim_parts["l_arm_base"] = l_arm_base
	anim_parts["l_elbow"] = l_elbow_piv
	anim_parts["l_elbow_base"] = l_elbow_base

	return {
		"hide_human_body": true,
		"rig_scale": 1.15,
		"hover_y": 0.0,
		"chains": [],
		"orbiters": orbiters,
		"anim_parts": anim_parts,
		"palette": {
			"primary_rim": Color(1.0, 0.44, 0.10),
			"iris": Color(1.0, 0.08, 0.08),
			"iris_emit": Color(1.0, 0.18, 0.06),
		},
		"custom_animate": Callable(load("res://scripts/rig/awakening_susanoo.gd"), "animate"),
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
	var is_moving: bool = (state == STATE_MOVE)
	var is_dashing: bool = (state == STATE_DASH or state == STATE_CHASE_DASH)
	var is_attacking: bool = (state == STATE_ATTACK)
	var is_guarding: bool = (state == STATE_GUARD)
	var breath: float = sin(t * 3.4)

	var susanoo_root: Node3D = anim_parts.get("susanoo_root") as Node3D
	var upper: Node3D = anim_parts.get("upper") as Node3D
	var r_arm: Node3D = anim_parts.get("r_arm") as Node3D
	var r_elbow: Node3D = anim_parts.get("r_elbow") as Node3D
	var l_arm: Node3D = anim_parts.get("l_arm") as Node3D
	var l_elbow: Node3D = anim_parts.get("l_elbow") as Node3D
	var r_base: Vector3 = anim_parts.get("r_arm_base", Vector3.ZERO)
	var r_ebase: Vector3 = anim_parts.get("r_elbow_base", Vector3.ZERO)
	var l_base: Vector3 = anim_parts.get("l_arm_base", Vector3.ZERO)
	var l_ebase: Vector3 = anim_parts.get("l_elbow_base", Vector3.ZERO)

	var root_rot := Vector3.ZERO
	var upper_rot := Vector3(breath * 0.025, 0.22, 0.0)
	var r_target: Vector3 = r_base + Vector3(breath * 0.05, 0.0, -breath * 0.03)
	var r_etarget: Vector3 = r_ebase + Vector3(breath * 0.04, 0.0, 0.0)
	var l_target: Vector3 = l_base + Vector3(-breath * 0.05, 0.0, breath * 0.03)
	var l_etarget: Vector3 = l_ebase + Vector3(-breath * 0.04, 0.0, 0.0)
	var wing_flare: float = breath * 0.06
	var wing_sweep: float = 0.0

	if is_moving:
		var stride: float = sin(t * 11.5)
		root_rot.x = 0.10
		upper_rot = Vector3(0.08, -stride * 0.14, 0.0)
		r_target = r_base + Vector3(-stride * 0.34, 0.0, 0.0)
		l_target = l_base + Vector3(stride * 0.24, 0.0, 0.0)
		wing_sweep = 0.16
	elif is_dashing:
		root_rot.x = 0.22
		upper_rot = Vector3(0.14, 0.18, 0.0)
		r_target = r_base + Vector3(deg_to_rad(28.0), deg_to_rad(-28.0), deg_to_rad(-16.0))
		l_target = l_base + Vector3(deg_to_rad(-34.0), deg_to_rad(-22.0), 0.0)
		wing_sweep = 0.44
	elif is_guarding:
		upper_rot = Vector3(-0.04, -0.34, 0.0)
		l_target = Vector3(deg_to_rad(-54.0), deg_to_rad(-42.0), deg_to_rad(4.0))
		l_etarget = Vector3(deg_to_rad(-12.0), deg_to_rad(-44.0), 0.0)
		r_target = Vector3(deg_to_rad(-36.0), deg_to_rad(-22.0), deg_to_rad(-18.0))
		r_etarget = Vector3(deg_to_rad(-24.0), deg_to_rad(10.0), 0.0)
		wing_flare = -0.22
	elif is_attacking:
		var is_heavy: bool = attack_id.begins_with("x") or attack_id.begins_with("z_") or attack_id.begins_with("a_b_")
		if attack_phase == "windup" or attack_phase == "startup":
			upper_rot = Vector3(-0.14, -0.46, 0.0)
			r_target = Vector3(deg_to_rad(-96.0), deg_to_rad(-36.0), deg_to_rad(-26.0))
			r_etarget = Vector3(deg_to_rad(-40.0), deg_to_rad(14.0), 0.0)
			l_target = Vector3(deg_to_rad(-36.0), deg_to_rad(30.0), deg_to_rad(16.0))
			l_etarget = Vector3(deg_to_rad(-18.0), deg_to_rad(-26.0), 0.0)
			wing_flare = 0.24
		elif attack_phase == "active":
			var slash_yaw: float = 54.0 if is_heavy else 36.0
			upper_rot = Vector3(0.18, 0.56 if is_heavy else 0.42, 0.0)
			r_target = Vector3(deg_to_rad(-42.0), deg_to_rad(slash_yaw), deg_to_rad(12.0))
			r_etarget = Vector3(deg_to_rad(10.0), deg_to_rad(26.0), 0.0)
			l_target = Vector3(deg_to_rad(-48.0), deg_to_rad(-18.0), deg_to_rad(6.0))
			l_etarget = Vector3(deg_to_rad(-8.0), deg_to_rad(-30.0), 0.0)
			wing_flare = 0.30
			blend = clampf(dt * 24.0, 0.0, 1.0)
		else:
			upper_rot = Vector3(0.06, 0.24, 0.0)
			r_target = Vector3(deg_to_rad(-26.0), deg_to_rad(18.0), deg_to_rad(-4.0))
			r_etarget = Vector3(deg_to_rad(-6.0), deg_to_rad(12.0), 0.0)

	if is_instance_valid(susanoo_root):
		susanoo_root.rotation = susanoo_root.rotation.lerp(root_rot, blend)
	if is_instance_valid(upper):
		upper.rotation = upper.rotation.lerp(upper_rot, blend)
	if is_instance_valid(r_arm):
		r_arm.rotation = r_arm.rotation.lerp(r_target, blend)
	if is_instance_valid(r_elbow):
		r_elbow.rotation = r_elbow.rotation.lerp(r_etarget, blend)
	if is_instance_valid(l_arm):
		l_arm.rotation = l_arm.rotation.lerp(l_target, blend)
	if is_instance_valid(l_elbow):
		l_elbow.rotation = l_elbow.rotation.lerp(l_etarget, blend)

	# Bipedal leg & knee animations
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
		if is_moving:
			var ph: float = sin(t * 11.5) * side
			lt.x = -0.06 + ph * 0.44
			kt.x = maxf(0.10, 0.34 - ph * 0.36)
		elif is_dashing:
			lt.x = 0.28 * side
			kt.x = 0.45
		elif is_attacking:
			lt.x = -0.22 if side < 0.0 else 0.24
			kt.x = 0.34
		else:
			lt.x = -0.14 if side < 0.0 else 0.16
			kt.x = 0.24
		if is_instance_valid(l_node):
			l_node.rotation = l_node.rotation.lerp(lt, blend)
		if is_instance_valid(k_node):
			k_node.rotation = k_node.rotation.lerp(kt, blend)

	# Compact Wing & Pauldron Flare
	var wings: Array = anim_parts.get("wings", [])
	for w_item in wings:
		var wd: Dictionary = w_item
		var w_node: Node3D = wd.get("node") as Node3D
		if is_instance_valid(w_node):
			var wbase: Vector3 = wd.get("base", Vector3.ZERO)
			var wside: float = float(wd.get("side", 1.0))
			var wt := Vector3(wbase.x + wing_sweep * 0.3, wbase.y - wside * (wing_sweep + wing_flare), wbase.z - wside * wing_flare * 0.4)
			w_node.rotation = w_node.rotation.lerp(wt, blend)

	var pauldrons: Array = anim_parts.get("pauldrons", [])
	for p_item in pauldrons:
		var pd: Dictionary = p_item
		var p_node: Node3D = pd.get("node") as Node3D
		if is_instance_valid(p_node):
			var pbase: Vector3 = pd.get("base", Vector3.ZERO)
			var pside: float = float(pd.get("side", 1.0))
			p_node.rotation = p_node.rotation.lerp(Vector3(pbase.x, pbase.y, pbase.z - pside * (0.14 if is_attacking else breath * 0.04)), blend)


static func _build_hex_mirror_mesh(radius: float = 0.34, depth: float = 0.10) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var center_front := Vector3(0.0, 0.0, depth)
	var center_back := Vector3(0.0, 0.0, -0.015)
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

		st.set_uv(Vector2(0.5, 0.5)); st.add_vertex(center_front)
		st.set_uv(Vector2(u0, 0.5)); st.add_vertex(inner_ring[i])
		st.set_uv(Vector2(u1, 0.5)); st.add_vertex(inner_ring[ni])

		st.set_uv(Vector2(u0, 0.5)); st.add_vertex(inner_ring[i])
		st.set_uv(Vector2(u0, 1.0)); st.add_vertex(outer_ring[i])
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(outer_ring[ni])

		st.set_uv(Vector2(u0, 0.5)); st.add_vertex(inner_ring[i])
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(outer_ring[ni])
		st.set_uv(Vector2(u1, 0.5)); st.add_vertex(inner_ring[ni])

		st.set_uv(Vector2(0.5, 0.5)); st.add_vertex(center_back)
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(outer_ring[ni])
		st.set_uv(Vector2(u0, 1.0)); st.add_vertex(outer_ring[i])

	st.generate_normals()
	return st.commit()
