extends RefCounted

# Sculpted, cel-shaded + ink-outlined 3D visuals for 5 One Piece powerhouse accessories:
# 1. ADMIRAL_MAGMA (Admiral Akainu)
# 2. ADMIRAL_ICE (Admiral Aokiji)
# 3. ADMIRAL_LIGHT (Admiral Kizaru)
# 4. GRAVITY_HAMMER (Emperor Gravity Hammer)
# 5. OP_KAIDO (Emperor Kaido — Base Human Form with Hassaikai Kanabo, horns & feathered cloak)

const MB := preload("res://scripts/rig/rig_mesh_builder.gd")
const CSD := preload("res://scripts/character_style_data.gd")

static func build(acc_id: int, color: Color, sockets: Dictionary) -> bool:
	var left_hand: Node3D = sockets.get("left_hand") as Node3D
	var right_hand: Node3D = sockets.get("right_hand") as Node3D
	var head_root: Node3D = sockets.get("head") as Node3D
	var back_root: Node3D = sockets.get("back") as Node3D
	var torso_root: Node3D = sockets.get("torso") as Node3D

	match acc_id:
		CSD.AccessoryId.ADMIRAL_MAGMA:
			_build_admiral_magma(left_hand, right_hand, head_root, back_root, torso_root)
			return true
		CSD.AccessoryId.ADMIRAL_ICE:
			_build_admiral_ice(left_hand, right_hand, head_root, back_root, torso_root)
			return true
		CSD.AccessoryId.ADMIRAL_LIGHT:
			_build_admiral_light(left_hand, right_hand, head_root, back_root, torso_root)
			return true
		CSD.AccessoryId.GRAVITY_HAMMER:
			_build_gravity_hammer(color, left_hand, right_hand, head_root, back_root, torso_root)
			return true
		CSD.AccessoryId.OP_KAIDO:
			_build_kaido_base(left_hand, right_hand, head_root, back_root, torso_root)
			return true
	return false

# ==============================================================================
# SHARED MARINE ADMIRAL JUSTICE COAT
# ==============================================================================

static func _add_marine_justice_coat(back_root: Node3D, torso_root: Node3D, trim_col: Color) -> void:
	var white_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.95, 0.96, 0.99), Color(1.0, 1.0, 1.0), 0.34, 0.018, Color(0.05, 0.06, 0.12, 1.0)
	)
	var trim_mat: ShaderMaterial = MB.make_toon_mat(
		trim_col, trim_col.lightened(0.45), 0.42, 0.014, Color(0.04, 0.04, 0.08, 1.0)
	)
	var navy_ink_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.08, 0.13, 0.28), Color(0.26, 0.38, 0.64), 0.25, 0.0
	)
	var gold_mat: StandardMaterial3D = MB.make_metal_mat(
		Color(0.98, 0.80, 0.20), 0.88, 0.18, Color(0.95, 0.72, 0.12), 0.22, 0.012
	)

	if back_root != null:
		# Main billowing white Marine Justice Coat
		var coat_mesh: ArrayMesh = MB.build_curved_cape(0.62, 1.15, 1.12, 0.24, -0.34)
		MB.add_mesh(back_root, coat_mesh, white_mat, Vector3(0.0, -0.07, -0.01))

		# Colored inner lining & lower hem peek
		var inner_mesh: ArrayMesh = MB.build_curved_cape(0.56, 1.08, 1.09, 0.22, -0.32, 8, 7, 0.016)
		MB.add_mesh(back_root, inner_mesh, trim_mat, Vector3(0.0, -0.085, 0.016))

		# Stylized dark-navy "正義" (Justice) brush-crest strokes hugging the outer coat curve
		_add_justice_back_crest(back_root, navy_ink_mat, trim_mat)

		# Dangling empty white Admiral coat sleeves billowing beside the cloak
		for side: float in [-1.0, 1.0]:
			var sleeve_pts: PackedVector3Array = PackedVector3Array([
				Vector3(side * 0.35, 0.14, 0.06),
				Vector3(side * 0.44, -0.02, -0.02),
				Vector3(side * 0.50, -0.22, -0.10),
				Vector3(side * 0.54, -0.43, -0.18),
				Vector3(side * 0.56, -0.55, -0.22),
			])
			var sleeve_rads: PackedFloat32Array = PackedFloat32Array([
				0.095, 0.092, 0.088, 0.096, 0.104,
			])
			var sleeve_mesh: ArrayMesh = MB.build_lofted_tube(
				sleeve_pts, sleeve_rads, 10, true, true, Vector2(0.84, 1.12)
			)
			MB.add_mesh(back_root, sleeve_mesh, white_mat)

			# Colored Admiral sleeve cuff & golden stripe
			var cuff_pts: PackedVector3Array = PackedVector3Array([
				Vector3(side * 0.535, -0.42, -0.175),
				Vector3(side * 0.558, -0.545, -0.218),
			])
			var cuff_rads: PackedFloat32Array = PackedFloat32Array([0.102, 0.112])
			var cuff_mesh: ArrayMesh = MB.build_lofted_tube(
				cuff_pts, cuff_rads, 10, true, true, Vector2(0.86, 1.12)
			)
			MB.add_mesh(back_root, cuff_mesh, trim_mat)
			MB.add_torus(
				back_root, 0.086, 0.108,
				Vector3(side * 0.540, -0.435, -0.180), gold_mat,
				Vector3(18.0, 0.0, side * 12.0)
			)

	if torso_root != null:
		# High standing open-front white Admiral collar + colored inner trim
		var outer_collar: ArrayMesh = _build_open_collar_mesh(0.20, 0.255, 0.19, 0.024, 130.0, 14)
		MB.add_mesh(torso_root, outer_collar, white_mat, Vector3(0.0, 0.45, -0.02))
		var trim_collar: ArrayMesh = _build_open_collar_mesh(0.186, 0.236, 0.175, 0.016, 124.0, 14)
		MB.add_mesh(torso_root, trim_collar, trim_mat, Vector3(0.0, 0.465, -0.015))

		# Bold golden Admiral epaulettes at (±0.34, 0.45, -0.02) with golden fringe tassels
		var tassel_mesh: ArrayMesh = MB.build_curved_horn(0.155, 0.018, 0.008, 0.02, -0.01, 5, 6)
		for side: float in [-1.0, 1.0]:
			var ep_pts: PackedVector3Array = PackedVector3Array([
				Vector3(side * 0.21, 0.485, -0.02),
				Vector3(side * 0.34, 0.465, -0.02),
				Vector3(side * 0.445, 0.432, -0.02),
			])
			var ep_rads: PackedFloat32Array = PackedFloat32Array([0.054, 0.068, 0.072])
			var ep_mesh: ArrayMesh = MB.build_lofted_tube(
				ep_pts, ep_rads, 10, true, true, Vector2(1.45, 0.44)
			)
			MB.add_mesh(torso_root, ep_mesh, gold_mat)

			# Colored inner trim bar inset on epaulette
			var bar_pts: PackedVector3Array = PackedVector3Array([
				Vector3(side * 0.24, 0.495, -0.02),
				Vector3(side * 0.40, 0.465, -0.02),
			])
			var bar_rads: PackedFloat32Array = PackedFloat32Array([0.036, 0.044])
			MB.add_mesh(
				torso_root,
				MB.build_lofted_tube(bar_pts, bar_rads, 8, true, true, Vector2(1.25, 0.36)),
				trim_mat
			)

			# Epaulette collar stud button
			MB.add_sphere(torso_root, 0.024, Vector3(side * 0.23, 0.505, -0.01), gold_mat)

			# 5 Golden fringe tassels cascading off the outer epaulette rim
			for ti: int in 5:
				var tz: float = -0.072 + float(ti) * 0.036
				MB.add_mesh(
					torso_root,
					tassel_mesh,
					gold_mat,
					Vector3(side * 0.445, 0.425, tz),
					Vector3(0.0, 0.0, 180.0 - side * 14.0)
				)

		# Draped golden chest clasp cord linking the coat lapels
		for side: float in [-1.0, 1.0]:
			MB.add_sphere(torso_root, 0.028, Vector3(side * 0.165, 0.415, 0.165), gold_mat)
		var cord_pts: PackedVector3Array = PackedVector3Array([
			Vector3(-0.16, 0.415, 0.175),
			Vector3(-0.08, 0.378, 0.205),
			Vector3(0.0, 0.365, 0.215),
			Vector3(0.08, 0.378, 0.205),
			Vector3(0.16, 0.415, 0.175),
		])
		var cord_rads: PackedFloat32Array = PackedFloat32Array([0.015, 0.017, 0.018, 0.017, 0.015])
		MB.add_mesh(torso_root, MB.build_lofted_tube(cord_pts, cord_rads, 8, true, true), gold_mat)

static func _add_justice_back_crest(back_root: Node3D, ink_mat: Material, trim_mat: Material) -> void:
	# Curve-hugging stylized vertical "正義" calligraphy bars on outer coat back
	var spine_pts: PackedVector3Array = PackedVector3Array()
	var spine_rads: PackedFloat32Array = PackedFloat32Array()
	for i: int in 6:
		var ty: float = 0.20 + float(i) * 0.095
		var y: float = 0.21 - ty * 1.12
		var z: float = -0.01 - 0.34 * pow(ty, 1.25) - sin(ty * PI) * 0.06 - 0.026
		spine_pts.append(Vector3(0.0, y, z))
		spine_rads.append(0.020 if (i == 0 or i == 5) else 0.024)
	MB.add_mesh(
		back_root,
		MB.build_lofted_tube(spine_pts, spine_rads, 6, true, true, Vector2(1.1, 0.45)),
		ink_mat
	)

	# 4 bold horizontal kanji strokes + lower trim bar following the coat sweep
	var stroke_specs: Array = [
		[0.24, 0.145, 0.022],
		[0.35, 0.105, 0.020],
		[0.47, 0.165, 0.022],
		[0.60, 0.185, 0.022],
	]
	for spec_var: Variant in stroke_specs:
		var spec: Array = spec_var as Array
		var ty: float = float(spec[0])
		var hw: float = float(spec[1])
		var rad: float = float(spec[2])
		var y: float = 0.21 - ty * 1.12
		var z_c: float = -0.01 - 0.34 * pow(ty, 1.25) - sin(ty * PI) * 0.06 - 0.025
		var h_pts: PackedVector3Array = PackedVector3Array([
			Vector3(-hw, y, z_c + 0.012),
			Vector3(0.0, y, z_c),
			Vector3(hw, y, z_c + 0.012),
		])
		var h_rads: PackedFloat32Array = PackedFloat32Array([rad * 0.85, rad, rad * 0.85])
		MB.add_mesh(
			back_root,
			MB.build_lofted_tube(h_pts, h_rads, 6, true, true, Vector2(0.5, 1.1)),
			ink_mat
		)

	# Colored decorative emblem chevron above the calligraphy
	var ty_top: float = 0.14
	var y_top: float = 0.21 - ty_top * 1.12
	var z_top: float = -0.01 - 0.34 * pow(ty_top, 1.25) - sin(ty_top * PI) * 0.06 - 0.024
	var chev_pts: PackedVector3Array = PackedVector3Array([
		Vector3(-0.15, y_top + 0.02, z_top + 0.018),
		Vector3(0.0, y_top - 0.025, z_top),
		Vector3(0.15, y_top + 0.02, z_top + 0.018),
	])
	var chev_rads: PackedFloat32Array = PackedFloat32Array([0.016, 0.022, 0.016])
	MB.add_mesh(back_root, MB.build_lofted_tube(chev_pts, chev_rads, 6, true, true), trim_mat)

# ==============================================================================
# 1. ADMIRAL AKAINU (ADMIRAL_MAGMA)
# ==============================================================================

static func _build_admiral_magma(
	left_hand: Node3D,
	right_hand: Node3D,
	head_root: Node3D,
	back_root: Node3D,
	torso_root: Node3D
) -> void:
	var crimson: Color = Color(0.90, 0.14, 0.12)
	_add_marine_justice_coat(back_root, torso_root, crimson)

	if head_root != null:
		var white_mat: ShaderMaterial = MB.make_toon_mat(
			Color(0.96, 0.97, 0.99), Color(1.0, 1.0, 1.0), 0.36, 0.016, Color(0.04, 0.05, 0.10, 1.0)
		)
		var red_band_mat: ShaderMaterial = MB.make_toon_mat(
			crimson, Color(1.0, 0.48, 0.36), 0.42, 0.012
		)
		var visor_navy_mat: ShaderMaterial = MB.make_toon_mat(
			Color(0.06, 0.09, 0.18), Color(0.28, 0.38, 0.62), 0.44, 0.015, Color(0.02, 0.03, 0.06, 1.0)
		)
		var gold_mat: StandardMaterial3D = MB.make_metal_mat(
			Color(0.98, 0.80, 0.22), 0.90, 0.18, Color(0.95, 0.72, 0.14), 0.20, 0.010
		)

		# Fitted white Marine Officer Cap base band + crimson stripe band
		MB.add_mesh(
			head_root,
			MB.build_band_ring(0.258, 0.258, 0.082, 0.022, 24),
			white_mat,
			Vector3(0.0, 0.468, 0.0)
		)
		MB.add_mesh(
			head_root,
			MB.build_band_ring(0.274, 0.274, 0.030, 0.012, 24),
			red_band_mat,
			Vector3(0.0, 0.448, 0.0)
		)

		# Tapered military officer cap crown (angled rakishly forward)
		var crown: MeshInstance3D = MB.add_cyl(
			head_root, 0.320, 0.272, 0.155,
			Vector3(0.0, 0.568, -0.012), white_mat,
			Vector3(7.0, 0.0, 0.0), 20
		)
		crown.scale = Vector3(1.02, 1.0, 1.08)
		MB.add_sphere(
			head_root, 0.312,
			Vector3(0.0, 0.635, -0.002), white_mat,
			Vector3(1.02, 0.20, 1.08)
		)

		# Curved dark-navy sculpted peak visor casting a stern shadow over the brow
		var visor_mesh: ArrayMesh = _build_cap_visor_mesh(0.262, 0.465, 0.095, 0.022, 14)
		MB.add_mesh(head_root, visor_mesh, visor_navy_mat, Vector3(0.0, 0.440, 0.01))

		# Front golden Marine gull emblem on cap crown
		var wing_mesh: ArrayMesh = MB.build_curved_horn(0.115, 0.018, 0.006, 0.04, -0.02, 5, 6)
		for side: float in [-1.0, 1.0]:
			MB.add_mesh(
				head_root, wing_mesh, gold_mat,
				Vector3(side * 0.025, 0.525, 0.282),
				Vector3(10.0, 0.0, -side * 72.0)
			)
		MB.add_sphere(head_root, 0.026, Vector3(0.0, 0.530, 0.292), gold_mat, Vector3(1.0, 1.15, 0.65))

	# Volcanic obsidian-crusted magma gauntlets on both hands
	if left_hand != null:
		_add_magma_gauntlet(left_hand, -1.0)
	if right_hand != null:
		_add_magma_gauntlet(right_hand, 1.0)

static func _add_magma_gauntlet(hand_root: Node3D, side: float) -> void:
	var lava_aura: ShaderMaterial = MB.make_aura_mat(
		Color(1.0, 0.26, 0.02), Color(1.0, 0.85, 0.22), 0.88, 2.2, 2.8, 4.0
	)
	var lava_core_mat: StandardMaterial3D = MB.make_glow_mat(
		Color(1.0, 0.36, 0.04), 2.5, 1.0, 0.010
	)
	var ember_mat: StandardMaterial3D = MB.make_glow_mat(
		Color(1.0, 0.82, 0.20), 3.0, 1.0, 0.0
	)
	var basalt_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.10, 0.08, 0.09), Color(1.0, 0.36, 0.06), 0.56, 0.016, Color(0.02, 0.02, 0.04, 1.0)
	)

	# Sculpted angular volcanic obsidian-magma fist gauntlet (NO bulky ball!)
	var m_palm := BoxMesh.new()
	m_palm.size = Vector3(0.125, 0.110, 0.105)
	MB.add_mesh(hand_root, m_palm, lava_core_mat, Vector3(0.0, 0.0, 0.012))
	var m_aura := BoxMesh.new()
	m_aura.size = Vector3(0.155, 0.136, 0.138)
	MB.add_mesh(hand_root, m_aura, lava_aura, Vector3(0.0, 0.004, 0.018))
	for k: int in 4:
		var kx: float = lerpf(-0.044, 0.044, float(k) / 3.0)
		MB.add_capsule(hand_root, 0.017, 0.068, Vector3(kx, -0.054, 0.032), basalt_mat, Vector3(72.0, 0.0, 0.0))

	# Layered jagged obsidian basalt crust plates ringing the fist & wrist
	var plate_mesh: ArrayMesh = MB.build_faceted_shard(0.24, 0.064, 5, 0.34)
	for i: int in 7:
		var ang: float = (float(i) / 7.0) * TAU + side * 0.25
		var rx: float = cos(ang) * 0.135
		var ry: float = sin(ang) * 0.125
		MB.add_mesh(
			hand_root,
			plate_mesh,
			basalt_mat,
			Vector3(rx, ry, -0.02),
			Vector3(78.0, rad_to_deg(ang) * 0.18, rad_to_deg(ang) - 90.0),
			Vector3(1.0, 0.92 + 0.18 * sin(float(i) * 1.9), 0.72)
		)

	# Forearm volcanic basalt collar plates
	var cuff_plate: ArrayMesh = MB.build_faceted_shard(0.22, 0.055, 5, 0.30)
	for j: int in 5:
		var ang_c: float = (float(j) / 5.0) * TAU + 0.4
		MB.add_mesh(
			hand_root,
			cuff_plate,
			basalt_mat,
			Vector3(cos(ang_c) * 0.095, 0.07, sin(ang_c) * 0.095 - 0.02),
			Vector3(-18.0 * sin(ang_c), 0.0, 18.0 * cos(ang_c)),
			Vector3(0.95, 1.0, 0.78)
		)

	# Surging molten magma flame-tendrils licking forward & upward
	var flame_horn: ArrayMesh = MB.build_curved_horn(0.30, 0.052, 0.008, side * 0.08, 0.12, 7, 8)
	MB.add_mesh(hand_root, flame_horn, lava_aura, Vector3(side * 0.08, 0.04, 0.06), Vector3(58.0, 0.0, -side * 22.0))
	MB.add_mesh(hand_root, flame_horn, lava_aura, Vector3(-side * 0.07, 0.08, 0.02), Vector3(32.0, 0.0, side * 26.0))

	# Rising glowing volcanic ember shards around the magma fist
	var ember_mesh: ArrayMesh = MB.build_faceted_shard(0.078, 0.022, 5, 0.44)
	var ember_offsets: Array = [
		Vector3(side * 0.21, 0.14, 0.14),
		Vector3(-side * 0.18, 0.19, 0.08),
		Vector3(side * 0.12, 0.25, -0.04),
		Vector3(-side * 0.14, -0.10, 0.22),
		Vector3(side * 0.22, -0.06, 0.02),
		Vector3(0.02, 0.18, 0.26),
	]
	for e_idx: int in ember_offsets.size():
		var epos: Vector3 = ember_offsets[e_idx] as Vector3
		MB.add_mesh(
			hand_root,
			ember_mesh,
			ember_mat,
			epos,
			Vector3(24.0 * float(e_idx), 45.0 * float(e_idx), 15.0)
		)

# ==============================================================================
# 2. ADMIRAL AOKIJI (ADMIRAL_ICE)
# ==============================================================================

static func _build_admiral_ice(
	left_hand: Node3D,
	right_hand: Node3D,
	head_root: Node3D,
	back_root: Node3D,
	torso_root: Node3D
) -> void:
	var arctic_blue: Color = Color(0.22, 0.72, 0.96)
	_add_marine_justice_coat(back_root, torso_root, arctic_blue)

	if head_root != null:
		# Fitted cyan-green forehead sleep mask (contoured rounded cushion, NOT a box!)
		var strap_mat: ShaderMaterial = MB.make_toon_mat(
			Color(0.08, 0.22, 0.26), Color(0.28, 0.62, 0.68), 0.34, 0.012
		)
		var mask_mat: ShaderMaterial = MB.make_toon_mat(
			Color(0.22, 0.80, 0.68), Color(0.68, 1.0, 0.94), 0.44, 0.015, Color(0.03, 0.10, 0.12, 1.0)
		)
		var pipe_mat: ShaderMaterial = MB.make_toon_mat(
			Color(0.11, 0.48, 0.46), Color(0.45, 0.88, 0.82), 0.36, 0.010
		)

		# Elastic strap snugly encircling the forehead
		MB.add_mesh(
			head_root,
			MB.build_band_ring(0.258, 0.256, 0.044, 0.015, 24),
			strap_mat,
			Vector3(0.0, 0.445, 0.0)
		)

		# Sculpted rounded contoured binocular sleep-mask cushion
		var cushion_mesh: ArrayMesh = _build_sleep_mask_mesh(0.235, 0.108, 0.044, 0.262, 16)
		MB.add_mesh(head_root, cushion_mesh, mask_mat, Vector3(0.0, 0.455, 0.012))

		# Contoured outer piping rim + soft stitched eye-pad ovals on the sleep mask
		var piping_mesh: ArrayMesh = _build_sleep_mask_mesh(0.246, 0.118, 0.032, 0.256, 16)
		MB.add_mesh(head_root, piping_mesh, pipe_mat, Vector3(0.0, 0.455, 0.008))
		for side: float in [-1.0, 1.0]:
			var pad: MeshInstance3D = MB.add_sphere(
				head_root, 0.044,
				Vector3(side * 0.086, 0.458, 0.276),
				mask_mat,
				Vector3(1.25, 0.78, 0.42)
			)
			pad.rotation_degrees = Vector3(-8.0, side * 16.0, 0.0)

	var ice_solid_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.56, 0.92, 1.0), Color(0.95, 1.0, 1.0), 0.60, 0.014, Color(0.04, 0.18, 0.32, 1.0)
	)
	var ice_deep_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.20, 0.68, 0.96), Color(0.76, 0.98, 1.0), 0.50, 0.013, Color(0.03, 0.12, 0.26, 1.0)
	)
	var ice_aura_mat: ShaderMaterial = MB.make_aura_mat(
		Color(0.32, 0.86, 1.0), Color(0.92, 1.0, 1.0), 0.74, 1.9, 1.5, 3.2
	)

	# Right Hand: Ice Saber + Crystalline Frost Gauntlet
	if right_hand != null:
		_add_frost_gauntlet_cluster(right_hand, 1.0, ice_solid_mat, ice_deep_mat, ice_aura_mat)

		# Sculpted Ice Saber blade extending along +Z
		var saber_blade: ArrayMesh = MB.build_blade_mesh(1.55, 0.112, 0.036, 0.075, 10, false)
		MB.add_mesh(right_hand, saber_blade, ice_solid_mat, Vector3(0.0, 0.0, 0.12))

		# Frosted translucent cyan aura sheath enveloping the blade
		var saber_aura: ArrayMesh = MB.build_blade_mesh(1.62, 0.146, 0.052, 0.078, 8, false)
		MB.add_mesh(right_hand, saber_aura, ice_aura_mat, Vector3(0.0, 0.0, 0.10))

		# Multi-faceted crystalline crossguard spikes
		var guard_shard: ArrayMesh = MB.build_faceted_shard(0.26, 0.046, 6, 0.30)
		for side: float in [-1.0, 1.0]:
			MB.add_mesh(
				right_hand, guard_shard, ice_deep_mat,
				Vector3(0.0, 0.0, 0.12),
				Vector3(24.0, 0.0, -side * 76.0)
			)
			MB.add_mesh(
				right_hand, guard_shard, ice_solid_mat,
				Vector3(0.0, 0.02, 0.15),
				Vector3(46.0, 0.0, -side * 58.0),
				Vector3(0.72, 0.72, 0.72)
			)
		# Frozen icicle pommel crystal
		var pommel_shard: ArrayMesh = MB.build_faceted_shard(0.24, 0.044, 6, 0.28)
		MB.add_mesh(right_hand, pommel_shard, ice_deep_mat, Vector3(0.0, 0.0, -0.06), Vector3(-90.0, 0.0, 0.0))

	# Left Hand: Crystalline Frost Gauntlet with aggressive overlapping ice crystal spikes
	if left_hand != null:
		_add_frost_gauntlet_cluster(left_hand, -1.0, ice_solid_mat, ice_deep_mat, ice_aura_mat)

		var claw_shard: ArrayMesh = MB.build_faceted_shard(0.42, 0.052, 6, 0.26)
		for k: int in 4:
			var kx: float = -0.075 + float(k) * 0.050
			var ky: float = 0.035 if (k == 1 or k == 2) else -0.015
			var s_len: float = 1.08 if (k == 1 or k == 2) else 0.85
			MB.add_mesh(
				left_hand,
				claw_shard,
				ice_solid_mat if (k % 2 == 0) else ice_deep_mat,
				Vector3(kx, ky, 0.07),
				Vector3(86.0 - ky * 120.0, kx * 80.0, 0.0),
				Vector3(0.88, s_len, 0.88)
			)

static func _add_frost_gauntlet_cluster(
	hand_root: Node3D,
	side: float,
	ice_solid_mat: Material,
	ice_deep_mat: Material,
	ice_aura_mat: Material
) -> void:
	# Frosted translucent cyan aura shell around fist
	MB.add_sphere(hand_root, 0.175, Vector3(0.0, 0.01, 0.04), ice_aura_mat, Vector3(1.16, 1.12, 1.30))

	# Overlapping multi-faceted frost crystals encasing wrist & knuckles
	var shard_big: ArrayMesh = MB.build_faceted_shard(0.29, 0.056, 6, 0.28)
	var shard_mid: ArrayMesh = MB.build_faceted_shard(0.21, 0.044, 5, 0.32)
	for i: int in 6:
		var ang: float = (float(i) / 6.0) * TAU + side * 0.3
		var cx: float = cos(ang) * 0.115
		var cy: float = sin(ang) * 0.105
		MB.add_mesh(
			hand_root,
			shard_big if (i % 2 == 0) else shard_mid,
			ice_solid_mat if (i % 2 == 0) else ice_deep_mat,
			Vector3(cx, cy + 0.03, -0.02),
			Vector3(-42.0, rad_to_deg(ang) * 0.25, rad_to_deg(ang) - 90.0)
		)
	# Floating ambient ice crystal splinters
	var splinter: ArrayMesh = MB.build_faceted_shard(0.11, 0.024, 5, 0.38)
	for j: int in 3:
		var fang: float = float(j) * 2.1 + side
		MB.add_mesh(
			hand_root,
			splinter,
			ice_aura_mat,
			Vector3(cos(fang) * 0.21, 0.12 + float(j) * 0.05, sin(fang) * 0.16 + 0.05),
			Vector3(25.0, fang * 40.0, 18.0)
		)

# ==============================================================================
# 3. ADMIRAL KIZARU (ADMIRAL_LIGHT)
# ==============================================================================

static func _build_admiral_light(
	left_hand: Node3D,
	right_hand: Node3D,
	head_root: Node3D,
	back_root: Node3D,
	torso_root: Node3D
) -> void:
	var kizaru_gold: Color = Color(1.0, 0.82, 0.14)
	_add_marine_justice_coat(back_root, torso_root, kizaru_gold)

	var gold_frame_mat: StandardMaterial3D = MB.make_metal_mat(
		Color(0.98, 0.82, 0.24), 0.92, 0.15, Color(1.0, 0.86, 0.28), 0.28, 0.008
	)
	var light_core_mat: StandardMaterial3D = MB.make_glow_mat(
		Color(1.0, 0.97, 0.72), 3.0, 1.0, 0.0
	)
	var light_aura_mat: ShaderMaterial = MB.make_aura_mat(
		Color(1.0, 0.86, 0.16), Color(1.0, 1.0, 0.88), 0.82, 2.3, 3.2, 5.2
	)
	var prism_gold_mat: StandardMaterial3D = MB.make_metal_mat(
		Color(1.0, 0.86, 0.24), 0.90, 0.14, Color(1.0, 0.88, 0.28), 0.85, 0.010
	)

	if head_root != null:
		# Stylish curved amber-gold tinted aviator sunglasses over eyes (±0.095, 0.305, 0.26)
		var lens_mat: StandardMaterial3D = MB.make_metal_mat(
			Color(0.84, 0.52, 0.06), 0.52, 0.08, Color(1.0, 0.70, 0.10), 0.46, 0.009
		)
		var glint_mat: StandardMaterial3D = MB.make_glow_mat(
			Color(1.0, 0.96, 0.74), 1.8, 0.85, 0.0
		)
		var lens_mesh: ArrayMesh = _build_curved_lens_mesh(0.072, 0.056, 0.016, 14)

		for side: float in [-1.0, 1.0]:
			var lens_pivot := Node3D.new()
			lens_pivot.position = Vector3(side * 0.095, 0.305, 0.262)
			lens_pivot.rotation_degrees = Vector3(-4.0, side * 14.0, -side * 4.0)
			head_root.add_child(lens_pivot)

			# Curved tinted aviator lens
			MB.add_mesh(lens_pivot, lens_mesh, lens_mat)

			# Slim golden aviator rim encircling the lens
			var rim: MeshInstance3D = MB.add_torus(
				lens_pivot, 0.056, 0.066, Vector3(0.0, 0.0, 0.002),
				gold_frame_mat, Vector3(90.0, 0.0, 0.0)
			)
			rim.scale = Vector3(1.16, 1.0, 0.92)

			# Crisp anime specular lens glint
			var glint: MeshInstance3D = MB.add_capsule(
				lens_pivot, 0.007, 0.048,
				Vector3(-0.016 * side, 0.015, 0.016),
				glint_mat, Vector3(0.0, 0.0, 34.0)
			)
			glint.scale = Vector3(1.0, 1.0, 0.35)

			# Sleek golden side temple sweeping neatly back to the ear
			var temple_pts: PackedVector3Array = PackedVector3Array([
				Vector3(side * 0.165, 0.318, 0.244),
				Vector3(side * 0.242, 0.316, 0.140),
				Vector3(side * 0.258, 0.308, 0.010),
				Vector3(side * 0.248, 0.268, -0.055),
			])
			var temple_rads: PackedFloat32Array = PackedFloat32Array([0.008, 0.007, 0.007, 0.006])
			MB.add_mesh(head_root, MB.build_lofted_tube(temple_pts, temple_rads, 6, true, true), gold_frame_mat)

		# Twin thin golden aviator nose-bridge & brow bars
		var brow_pts: PackedVector3Array = PackedVector3Array([
			Vector3(-0.075, 0.340, 0.270),
			Vector3(0.0, 0.344, 0.282),
			Vector3(0.075, 0.340, 0.270),
		])
		var bridge_pts: PackedVector3Array = PackedVector3Array([
			Vector3(-0.032, 0.312, 0.274),
			Vector3(0.0, 0.320, 0.282),
			Vector3(0.032, 0.312, 0.274),
		])
		var bar_rads: PackedFloat32Array = PackedFloat32Array([0.006, 0.007, 0.006])
		MB.add_mesh(head_root, MB.build_lofted_tube(brow_pts, bar_rads, 6, true, true), gold_frame_mat)
		MB.add_mesh(head_root, MB.build_lofted_tube(bridge_pts, bar_rads, 6, true, true), gold_frame_mat)

	# Right Hand: Radiant Ama-no-Murakumo Light Sword
	if right_hand != null:
		# Sculpted radiant double-edged light blade
		var core_blade: ArrayMesh = MB.build_blade_mesh(1.75, 0.10, 0.028, 0.06, 10, true)
		MB.add_mesh(right_hand, core_blade, light_core_mat, Vector3(0.0, 0.0, 0.12))

		# Luminous outer photon aura sheath
		var aura_blade: ArrayMesh = MB.build_blade_mesh(1.84, 0.148, 0.054, 0.062, 10, true)
		MB.add_mesh(right_hand, aura_blade, light_aura_mat, Vector3(0.0, 0.0, 0.10))

		# Golden star-prism crossguard (faceted shard wings + diagonal photon rays)
		var wing_prism: ArrayMesh = MB.build_faceted_shard(0.30, 0.048, 6, 0.26)
		var ray_prism: ArrayMesh = MB.build_faceted_shard(0.20, 0.028, 4, 0.25)
		for side: float in [-1.0, 1.0]:
			MB.add_mesh(
				right_hand, wing_prism, prism_gold_mat,
				Vector3(0.0, 0.0, 0.12), Vector3(16.0, 0.0, -side * 90.0)
			)
			MB.add_mesh(
				right_hand, ray_prism, light_aura_mat,
				Vector3(0.0, 0.0, 0.12), Vector3(22.0, 0.0, -side * 45.0)
			)
			MB.add_mesh(
				right_hand, ray_prism, light_aura_mat,
				Vector3(0.0, 0.0, 0.12), Vector3(22.0, 0.0, -side * 135.0)
			)
		MB.add_sphere(right_hand, 0.065, Vector3(0.0, 0.0, 0.12), light_core_mat, Vector3(1.1, 1.1, 0.72))

		# Sleek luminous photon grip & crystal pommel
		MB.add_cyl(
			right_hand, 0.032, 0.036, 0.32,
			Vector3(0.0, 0.0, -0.05), prism_gold_mat, Vector3(90.0, 0.0, 0.0), 12
		)
		MB.add_mesh(
			right_hand,
			MB.build_faceted_shard(0.16, 0.042, 6, 0.35),
			light_core_mat,
			Vector3(0.0, 0.0, -0.20),
			Vector3(-90.0, 0.0, 0.0)
		)

	# Left Hand: Brilliant Golden Photon Star-Spark Orb
	if left_hand != null:
		var orb_pos: Vector3 = Vector3(0.0, 0.0, 0.08)
		MB.add_sphere(left_hand, 0.105, orb_pos, light_core_mat)
		MB.add_sphere(left_hand, 0.182, orb_pos, light_aura_mat)

		# 6 sharp star-burst photon rays radiating from the orb
		var star_ray: ArrayMesh = MB.build_faceted_shard(0.32, 0.030, 4, 0.22)
		var ray_rots: Array = [
			Vector3(0.0, 0.0, 0.0),
			Vector3(180.0, 0.0, 0.0),
			Vector3(0.0, 0.0, 90.0),
			Vector3(0.0, 0.0, -90.0),
			Vector3(90.0, 0.0, 0.0),
			Vector3(-90.0, 0.0, 0.0),
		]
		for r_var: Variant in ray_rots:
			var r_deg: Vector3 = r_var as Vector3
			MB.add_mesh(left_hand, star_ray, light_aura_mat, orb_pos, r_deg)

		# Tilted photon energy halo ring framing the spark orb
		MB.add_torus(
			left_hand, 0.165, 0.192, orb_pos, light_aura_mat, Vector3(52.0, 28.0, 14.0)
		)

# ==============================================================================
# 4. EMPEROR GRAVITY HAMMER (GRAVITY_HAMMER)
# ==============================================================================

static func _build_gravity_hammer(
	color: Color,
	left_hand: Node3D,
	right_hand: Node3D,
	head_root: Node3D,
	back_root: Node3D,
	torso_root: Node3D
) -> void:
	var grav_col: Color = color if (color.r + color.g + color.b > 0.1) else Color(0.72, 0.26, 1.0)
	var titanium_mat: StandardMaterial3D = MB.make_metal_mat(
		Color(0.22, 0.15, 0.34), 0.88, 0.24, Color(-1.0, 0.0, 0.0), 0.0, 0.014
	)
	var dark_plate_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.12, 0.08, 0.20), grav_col.lightened(0.25), 0.44, 0.016, Color(0.02, 0.02, 0.05, 1.0)
	)
	var gold_mat: StandardMaterial3D = MB.make_metal_mat(
		Color(0.94, 0.76, 0.26), 0.90, 0.18, Color(0.92, 0.70, 0.18), 0.20, 0.011
	)
	var grav_core_mat: StandardMaterial3D = MB.make_glow_mat(
		grav_col.lightened(0.25), 2.8, 1.0, 0.010
	)
	var grav_aura_mat: ShaderMaterial = MB.make_aura_mat(
		grav_col, Color(0.96, 0.74, 1.0), 0.84, 2.25, 2.8, 4.6
	)

	# Right Hand: Massive Octagonal-Head Emperor War Hammer
	if right_hand != null:
		# Tapered dark titanium-violet haft extending along +Z
		var shaft_pts: PackedVector3Array = PackedVector3Array([
			Vector3(0.0, 0.0, -0.34),
			Vector3(0.0, 0.0, -0.14),
			Vector3(0.0, 0.0, 0.26),
			Vector3(0.0, 0.0, 0.82),
			Vector3(0.0, 0.0, 1.18),
			Vector3(0.0, 0.0, 1.44),
		])
		var shaft_rads: PackedFloat32Array = PackedFloat32Array([
			0.052, 0.038, 0.040, 0.052, 0.068, 0.058,
		])
		MB.add_mesh(right_hand, MB.build_lofted_tube(shaft_pts, shaft_rads, 8, true, true), titanium_mat)

		# Golden grip guard rings & spiked pommel crystal
		MB.add_torus(right_hand, 0.040, 0.056, Vector3(0.0, 0.0, 0.24), gold_mat, Vector3(90.0, 0.0, 0.0))
		MB.add_torus(right_hand, 0.038, 0.052, Vector3(0.0, 0.0, -0.22), gold_mat, Vector3(90.0, 0.0, 0.0))
		MB.add_mesh(
			right_hand,
			MB.build_faceted_shard(0.18, 0.054, 6, 0.34),
			grav_core_mat,
			Vector3(0.0, 0.0, -0.34),
			Vector3(-90.0, 0.0, 0.0)
		)

		var head_z: float = 1.24
		# Central octagonal anvil housing
		MB.add_cyl(
			right_hand, 0.225, 0.225, 0.36,
			Vector3(0.0, 0.0, head_z), dark_plate_mat,
			Vector3(0.0, 0.0, 90.0), 8
		)

		# Twin beveled octagonal striking heads on -X and +X
		for side: float in [-1.0, 1.0]:
			# Inner flared bevel collar
			MB.add_cyl(
				right_hand,
				0.285 if side > 0.0 else 0.225,
				0.225 if side > 0.0 else 0.285,
				0.16,
				Vector3(side * 0.24, 0.0, head_z),
				titanium_mat,
				Vector3(0.0, 0.0, 90.0),
				8
			)
			# Heavy outer octagonal striking face (beveled edge)
			MB.add_cyl(
				right_hand,
				0.245 if side > 0.0 else 0.305,
				0.305 if side > 0.0 else 0.245,
				0.18,
				Vector3(side * 0.40, 0.0, head_z),
				titanium_mat,
				Vector3(0.0, 0.0, 90.0),
				8
			)
			# Gold reinforcement trim rings around each hammer neck
			MB.add_cyl(
				right_hand, 0.255, 0.255, 0.045,
				Vector3(side * 0.19, 0.0, head_z), gold_mat,
				Vector3(0.0, 0.0, 90.0), 8
			)
			# Recessed glowing gravity impact seal on each striking face
			MB.add_cyl(
				right_hand, 0.145, 0.145, 0.028,
				Vector3(side * 0.495, 0.0, head_z), grav_core_mat,
				Vector3(0.0, 0.0, 90.0), 8
			)

		# Glowing purple gravity core crystal embedded in the anvil heart
		var core_crystal: ArrayMesh = MB.build_faceted_shard(0.32, 0.095, 6, 0.46)
		MB.add_mesh(right_hand, core_crystal, grav_core_mat, Vector3(0.0, 0.0, head_z + 0.14), Vector3(90.0, 0.0, 0.0))
		MB.add_mesh(right_hand, core_crystal, grav_core_mat, Vector3(0.0, -0.16, head_z), Vector3(0.0, 0.0, 0.0))
		MB.add_sphere(right_hand, 0.185, Vector3(0.0, 0.0, head_z), grav_aura_mat, Vector3(1.35, 1.08, 1.08))

		# Tilted micro gravity ring + orbiting crystal debris around the hammer head
		var grav_ring_root := Node3D.new()
		grav_ring_root.position = Vector3(0.0, 0.0, head_z)
		grav_ring_root.rotation_degrees = Vector3(26.0, 18.0, -24.0)
		grav_ring_root.set_meta("orbit_spin", 3.6)
		right_hand.add_child(grav_ring_root)

		MB.add_torus(grav_ring_root, 0.43, 0.475, Vector3.ZERO, grav_aura_mat)
		MB.add_torus(grav_ring_root, 0.37, 0.392, Vector3.ZERO, gold_mat, Vector3(16.0, 0.0, 32.0))
		var orb_shard: ArrayMesh = MB.build_faceted_shard(0.11, 0.028, 5, 0.42)
		for oi: int in 4:
			var oang: float = (float(oi) / 4.0) * TAU + 0.4
			MB.add_mesh(
				grav_ring_root,
				orb_shard,
				grav_core_mat,
				Vector3(cos(oang) * 0.455, 0.0, sin(oang) * 0.455),
				Vector3(0.0, -rad_to_deg(oang), 38.0)
			)

	# Left Hand: Matching dark titanium-violet gravity bracer with inlaid crystal
	if left_hand != null:
		MB.add_cyl(left_hand, 0.095, 0.082, 0.19, Vector3(0.0, 0.08, -0.01), titanium_mat, Vector3.ZERO, 8)
		MB.add_torus(left_hand, 0.082, 0.098, Vector3(0.0, 0.01, -0.01), gold_mat)
		MB.add_mesh(
			left_hand,
			MB.build_faceted_shard(0.14, 0.042, 6, 0.40),
			grav_core_mat,
			Vector3(0.0, 0.02, 0.095),
			Vector3(82.0, 0.0, 0.0)
		)

	# Head: Sculpted curved ivory-obsidian twin warlord horns
	if head_root != null:
		var ivory_mat: ShaderMaterial = MB.make_toon_mat(
			Color(0.90, 0.85, 0.76), Color(1.0, 0.96, 0.88), 0.38, 0.015, Color(0.04, 0.03, 0.07, 1.0)
		)
		var obsidian_mat: ShaderMaterial = MB.make_toon_mat(
			Color(0.13, 0.09, 0.22), grav_col.lightened(0.28), 0.50, 0.015, Color(0.02, 0.02, 0.05, 1.0)
		)
		for side: float in [-1.0, 1.0]:
			var horn_base: ArrayMesh = MB.build_curved_horn(0.28, 0.074, 0.046, side * 0.11, 0.07, 7, 10)
			MB.add_mesh(
				head_root, horn_base, ivory_mat,
				Vector3(side * 0.175, 0.455, 0.065),
				Vector3(14.0, 0.0, -side * 42.0)
			)
			var horn_tip: ArrayMesh = MB.build_curved_horn(0.27, 0.047, 0.009, -side * 0.06, 0.09, 7, 10)
			MB.add_mesh(
				head_root, horn_tip, obsidian_mat,
				Vector3(side * 0.390, 0.602, 0.168),
				Vector3(18.0, 0.0, -side * 12.0)
			)
			# Golden horn root collar band
			MB.add_torus(
				head_root, 0.054, 0.078,
				Vector3(side * 0.188, 0.468, 0.072), gold_mat,
				Vector3(14.0, 0.0, -side * 42.0)
			)

	# Back & Torso: Shorter heroic dark-violet battle mantle scarf-cape
	if back_root != null:
		var mantle_mat: ShaderMaterial = MB.make_toon_mat(
			Color(0.20, 0.10, 0.34), grav_col.lightened(0.32), 0.42, 0.018, Color(0.03, 0.02, 0.06, 1.0)
		)
		var lining_mat: ShaderMaterial = MB.make_toon_mat(
			grav_col.darkened(0.22), Color(0.95, 0.72, 1.0), 0.44, 0.012
		)
		MB.add_mesh(
			back_root,
			MB.build_curved_cape(0.56, 0.94, 0.84, 0.22, -0.30),
			mantle_mat,
			Vector3(0.0, -0.07, -0.01)
		)
		MB.add_mesh(
			back_root,
			MB.build_curved_cape(0.50, 0.86, 0.80, 0.20, -0.28, 8, 6, 0.014),
			lining_mat,
			Vector3(0.0, -0.082, 0.014)
		)

	if torso_root != null:
		var collar_mesh: ArrayMesh = _build_open_collar_mesh(0.20, 0.245, 0.145, 0.022, 136.0, 14)
		MB.add_mesh(torso_root, collar_mesh, dark_plate_mat, Vector3(0.0, 0.455, -0.015))
		for side: float in [-1.0, 1.0]:
			MB.add_sphere(
				torso_root, 0.125,
				Vector3(side * 0.33, 0.445, -0.01),
				dark_plate_mat, Vector3(1.18, 0.78, 1.12)
			)
			MB.add_torus(
				torso_root, 0.095, 0.118,
				Vector3(side * 0.33, 0.425, -0.01), gold_mat,
				Vector3(0.0, 0.0, -side * 16.0)
			)

# ==============================================================================
# 5. EMPEROR KAIDO — BASE HUMAN FORM (OP_KAIDO)
# ==============================================================================

static func _build_kaido_base(
	left_hand: Node3D,
	right_hand: Node3D,
	head_root: Node3D,
	back_root: Node3D,
	torso_root: Node3D
) -> void:
	var iron_mat: StandardMaterial3D = MB.make_metal_mat(
		Color(0.14, 0.15, 0.20), 0.86, 0.28, Color(-1.0, 0.0, 0.0), 0.0, 0.014
	)
	var spike_mat: StandardMaterial3D = MB.make_metal_mat(
		Color(0.32, 0.35, 0.44), 0.90, 0.19, Color(-1.0, 0.0, 0.0), 0.0, 0.010
	)
	var leather_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.36, 0.11, 0.14), Color(0.66, 0.28, 0.30), 0.34, 0.012
	)
	var haki_ring_mat: StandardMaterial3D = MB.make_glow_mat(
		Color(0.88, 0.14, 0.54), 2.7, 1.0, 0.010
	)
	var haki_aura_mat: ShaderMaterial = MB.make_aura_mat(
		Color(0.68, 0.06, 0.36), Color(0.96, 0.30, 1.0), 0.84, 2.3, 3.2, 5.2
	)

	# Right Hand: Iconic Massive Spiked Iron Kanabo — Hassaikai (팔재계)
	if right_hand != null:
		# Tapered dark-iron octagonal kanabo body (z = -0.25 .. +1.75)
		var club_pts: PackedVector3Array = PackedVector3Array([
			Vector3(0.0, 0.0, -0.25),
			Vector3(0.0, 0.0, 0.08),
			Vector3(0.0, 0.0, 0.36),
			Vector3(0.0, 0.0, 0.72),
			Vector3(0.0, 0.0, 1.10),
			Vector3(0.0, 0.0, 1.48),
			Vector3(0.0, 0.0, 1.66),
			Vector3(0.0, 0.0, 1.75),
		])
		var club_rads: PackedFloat32Array = PackedFloat32Array([
			0.044, 0.042, 0.056, 0.094, 0.126, 0.148, 0.132, 0.072,
		])
		MB.add_mesh(right_hand, MB.build_lofted_tube(club_pts, club_rads, 8, true, true), iron_mat)

		# Leather-wrapped grip with diagonal wrap ribs + iron pommel ring
		MB.add_cyl(
			right_hand, 0.049, 0.050, 0.46,
			Vector3(0.0, 0.0, 0.04), leather_mat, Vector3(90.0, 0.0, 0.0), 12
		)
		for gi: int in 6:
			var gz: float = -0.15 + float(gi) * 0.076
			MB.add_torus(
				right_hand, 0.044, 0.057, Vector3(0.0, 0.0, gz), leather_mat, Vector3(80.0, 0.0, 12.0)
			)
		MB.add_torus(right_hand, 0.048, 0.068, Vector3(0.0, 0.0, -0.27), iron_mat, Vector3(0.0, 90.0, 0.0))

		# Forged iron collar & Glowing Violet-Crimson Conqueror's Haki Ring Band
		MB.add_cyl(
			right_hand, 0.088, 0.072, 0.11,
			Vector3(0.0, 0.0, 0.36), iron_mat, Vector3(90.0, 0.0, 0.0), 8
		)
		MB.add_torus(right_hand, 0.074, 0.104, Vector3(0.0, 0.0, 0.42), haki_ring_mat, Vector3(90.0, 0.0, 0.0))
		MB.add_torus(right_hand, 0.155, 0.195, Vector3(0.0, 0.0, 1.18), haki_aura_mat, Vector3(78.0, 18.0, 0.0))

		# 18 Sharp Conical Iron Studs in 3 staggered rows (6 studs x 3 rows = 18!)
		var row_zs: PackedFloat32Array = PackedFloat32Array([0.84, 1.18, 1.50])
		var row_rads: PackedFloat32Array = PackedFloat32Array([0.106, 0.132, 0.148])
		for r_idx: int in 3:
			var z_pos: float = row_zs[r_idx]
			var barrel_r: float = row_rads[r_idx]
			var phase: float = (PI / 6.0) if (r_idx % 2 == 1) else 0.0
			for k: int in 6:
				var ang: float = (float(k) / 6.0) * TAU + phase
				var dx: float = cos(ang)
				var dy: float = sin(ang)
				var stud_r: float = barrel_r + 0.036
				MB.add_cyl(
					right_hand,
					0.005, 0.036, 0.098,
					Vector3(dx * stud_r, dy * stud_r, z_pos),
					spike_mat,
					Vector3(0.0, 0.0, rad_to_deg(ang) - 90.0),
					8
				)
		# Heavy nose iron cap stud at kanabo tip
		MB.add_cyl(
			right_hand, 0.008, 0.048, 0.105,
			Vector3(0.0, 0.0, 1.79), spike_mat, Vector3(90.0, 0.0, 0.0), 8
		)

		# Crackling Conqueror's Haki lightning crystal arcs near the club head
		var haki_arc: ArrayMesh = MB.build_faceted_shard(0.32, 0.022, 4, 0.35)
		for hi: int in 3:
			var hang: float = float(hi) * (TAU / 3.0) + 0.5
			MB.add_mesh(
				right_hand,
				haki_arc,
				haki_aura_mat,
				Vector3(cos(hang) * 0.18, sin(hang) * 0.18, 1.05 + float(hi) * 0.14),
				Vector3(64.0, rad_to_deg(hang), 22.0)
			)

	# Left Hand: Heavy Spiked Iron Warlord Bracer
	if left_hand != null:
		MB.add_cyl(left_hand, 0.104, 0.094, 0.22, Vector3(0.0, 0.09, -0.015), iron_mat, Vector3.ZERO, 10)
		MB.add_torus(left_hand, 0.088, 0.112, Vector3(0.0, 0.18, -0.015), spike_mat)
		MB.add_torus(left_hand, 0.086, 0.108, Vector3(0.0, 0.00, -0.015), spike_mat)
		for bi: int in 6:
			var bang: float = (float(bi) / 6.0) * TAU
			var bx: float = cos(bang) * 0.125
			var bz: float = sin(bang) * 0.125 - 0.015
			MB.add_cyl(
				left_hand,
				0.005, 0.026, 0.078,
				Vector3(bx, 0.095, bz),
				spike_mat,
				Vector3(90.0, -rad_to_deg(bang) + 90.0, 0.0),
				8
			)

	# Head: Massive Curved Kaido Bull-Dragon Horns + Wild Long Black Mane Tufts
	if head_root != null:
		var ivory_mat: ShaderMaterial = MB.make_toon_mat(
			Color(0.89, 0.83, 0.72), Color(1.0, 0.96, 0.88), 0.38, 0.016, Color(0.04, 0.03, 0.05, 1.0)
		)
		var charcoal_mat: ShaderMaterial = MB.make_toon_mat(
			Color(0.12, 0.12, 0.16), Color(0.38, 0.34, 0.48), 0.44, 0.016, Color(0.02, 0.02, 0.04, 1.0)
		)
		var mane_mat: ShaderMaterial = MB.make_toon_mat(
			Color(0.06, 0.06, 0.09), Color(0.28, 0.22, 0.44), 0.36, 0.016, Color(0.02, 0.02, 0.03, 1.0)
		)

		# Iconic Bull-Dragon Horns (thick ivory base curving wide outward -> sweeping skyward into dark charcoal tips)
		for side: float in [-1.0, 1.0]:
			var base_horn: ArrayMesh = MB.build_curved_horn(0.46, 0.098, 0.056, side * 0.14, 0.06, 8, 12)
			MB.add_mesh(
				head_root, base_horn, ivory_mat,
				Vector3(side * 0.165, 0.445, 0.055),
				Vector3(8.0, 0.0, -side * 58.0)
			)
			# Sculpted horn growth rings near ivory root
			MB.add_torus(
				head_root, 0.072, 0.100,
				Vector3(side * 0.215, 0.470, 0.062), ivory_mat,
				Vector3(8.0, 0.0, -side * 58.0)
			)
			var tip_horn: ArrayMesh = MB.build_curved_horn(0.44, 0.058, 0.009, -side * 0.10, -0.08, 8, 12)
			MB.add_mesh(
				head_root, tip_horn, charcoal_mat,
				Vector3(side * 0.578, 0.620, 0.138),
				Vector3(-4.0, 0.0, -side * 12.0)
			)
			MB.add_sphere(head_root, 0.056, Vector3(side * 0.580, 0.622, 0.139), charcoal_mat)

		# Wild long black Beast-Emperor mane tufts cascading down the back
		var mane_specs: Array = [
			[Vector3(0.0, 0.42, -0.22), Vector3(-134.0, 0.0, 0.0), 0.68, 0.095],
			[Vector3(-0.13, 0.40, -0.20), Vector3(-138.0, -14.0, 14.0), 0.62, 0.082],
			[Vector3(0.13, 0.40, -0.20), Vector3(-138.0, 14.0, -14.0), 0.62, 0.082],
			[Vector3(-0.22, 0.34, -0.14), Vector3(-148.0, -26.0, 22.0), 0.54, 0.072],
			[Vector3(0.22, 0.34, -0.14), Vector3(-148.0, 26.0, -22.0), 0.54, 0.072],
			[Vector3(-0.08, 0.52, -0.16), Vector3(-116.0, -8.0, 10.0), 0.46, 0.078],
			[Vector3(0.08, 0.52, -0.16), Vector3(-116.0, 8.0, -10.0), 0.46, 0.078],
		]
		for m_var: Variant in mane_specs:
			var ms: Array = m_var as Array
			var mpos: Vector3 = ms[0] as Vector3
			var mrot: Vector3 = ms[1] as Vector3
			var mlen: float = float(ms[2])
			var mrad: float = float(ms[3])
			var lock_mesh: ArrayMesh = MB.build_curved_horn(mlen, mrad, 0.010, 0.04, -0.09, 7, 8)
			MB.add_mesh(head_root, lock_mesh, mane_mat, mpos, mrot)

	# Back: Sculpted Dark Plum-Purple Feathered Emperor Cloak
	if back_root != null:
		var cloak_mat: ShaderMaterial = MB.make_toon_mat(
			Color(0.24, 0.09, 0.32), Color(0.64, 0.28, 0.80), 0.40, 0.018, Color(0.03, 0.02, 0.06, 1.0)
		)
		var cloak_inner_mat: ShaderMaterial = MB.make_toon_mat(
			Color(0.42, 0.08, 0.22), Color(0.84, 0.24, 0.46), 0.38, 0.012
		)
		MB.add_mesh(
			back_root,
			MB.build_curved_cape(0.66, 1.24, 1.15, 0.24, -0.34),
			cloak_mat,
			Vector3(0.0, -0.07, -0.01)
		)
		MB.add_mesh(
			back_root,
			MB.build_curved_cape(0.60, 1.15, 1.10, 0.22, -0.32, 8, 7, 0.015),
			cloak_inner_mat,
			Vector3(0.0, -0.085, 0.016)
		)

	# Torso: Layered Dark-Feather Shoulder Mantle Tufts + Braided White-Purple Shimenawa Rope Belt
	if torso_root != null:
		var feather_dark_mat: ShaderMaterial = MB.make_toon_mat(
			Color(0.11, 0.06, 0.16), Color(0.44, 0.22, 0.62), 0.42, 0.015, Color(0.02, 0.02, 0.04, 1.0)
		)
		var feather_plum_mat: ShaderMaterial = MB.make_toon_mat(
			Color(0.28, 0.10, 0.36), Color(0.68, 0.30, 0.84), 0.44, 0.015, Color(0.03, 0.02, 0.05, 1.0)
		)

		# Two layered tiers of sculpted feathered shoulder mantle plumes (16 curved plumes)
		var plume_upper: ArrayMesh = MB.build_curved_horn(0.32, 0.068, 0.010, 0.05, -0.08, 7, 8)
		var plume_lower: ArrayMesh = MB.build_curved_horn(0.40, 0.074, 0.010, 0.07, -0.10, 7, 8)
		for fi: int in 9:
			var t: float = float(fi) / 8.0
			var ang: float = lerpf(-2.35, 2.35, t)
			var px: float = sin(ang) * 0.32
			var pz: float = -cos(ang) * 0.21 - 0.01
			var yaw: float = rad_to_deg(ang)
			MB.add_mesh(
				torso_root,
				plume_upper,
				feather_dark_mat if (fi % 2 == 0) else feather_plum_mat,
				Vector3(px, 0.475, pz),
				Vector3(-34.0, yaw, -sin(ang) * 38.0)
			)
		for fj: int in 7:
			var t2: float = float(fj) / 6.0
			var ang2: float = lerpf(-2.05, 2.05, t2)
			var px2: float = sin(ang2) * 0.38
			var pz2: float = -cos(ang2) * 0.23 - 0.03
			var yaw2: float = rad_to_deg(ang2)
			MB.add_mesh(
				torso_root,
				plume_lower,
				feather_plum_mat if (fj % 2 == 0) else feather_dark_mat,
				Vector3(px2, 0.425, pz2),
				Vector3(-124.0, yaw2, -sin(ang2) * 30.0)
			)

		# Thick Braided White-Purple Shimenawa Rope Belt around the waist (y = 0.02)
		_add_shimenawa_rope_belt(torso_root)

static func _add_shimenawa_rope_belt(torso_root: Node3D) -> void:
	var rope_white_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.93, 0.90, 0.85), Color(1.0, 0.98, 0.94), 0.36, 0.015, Color(0.05, 0.04, 0.08, 1.0)
	)
	var rope_purple_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.46, 0.16, 0.68), Color(0.80, 0.46, 1.0), 0.42, 0.015, Color(0.04, 0.02, 0.08, 1.0)
	)
	var shide_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.96, 0.96, 0.98), Color(1.0, 1.0, 1.0), 0.32, 0.011
	)

	# Twin interwoven helical rope strands wrapping 360° around the waist
	var segs: int = 44
	var base_r: float = 0.236
	var twist_cycles: float = 8.0
	var strand_a_pts: PackedVector3Array = PackedVector3Array()
	var strand_b_pts: PackedVector3Array = PackedVector3Array()
	var strand_rads: PackedFloat32Array = PackedFloat32Array()

	for i: int in segs + 1:
		var t: float = float(i) / float(segs)
		var ang: float = t * TAU
		var twist: float = ang * twist_cycles
		var ca: float = cos(ang)
		var sa: float = sin(ang)
		var r_off: float = 0.026 * cos(twist)
		var y_off: float = 0.028 * sin(twist)

		strand_a_pts.append(Vector3(ca * (base_r + r_off), 0.02 + y_off, sa * (base_r + r_off) * 0.96))
		strand_b_pts.append(Vector3(ca * (base_r - r_off), 0.02 - y_off, sa * (base_r - r_off) * 0.96))
		strand_rads.append(0.042)

	MB.add_mesh(torso_root, MB.build_lofted_tube(strand_a_pts, strand_rads, 8, false, false), rope_white_mat)
	MB.add_mesh(torso_root, MB.build_lofted_tube(strand_b_pts, strand_rads, 8, false, false), rope_purple_mat)

	# Heavy ceremonial front Shimenawa knot + hanging rope tails
	MB.add_sphere(torso_root, 0.068, Vector3(-0.052, 0.022, 0.248), rope_white_mat, Vector3(1.15, 0.96, 0.92))
	MB.add_sphere(torso_root, 0.068, Vector3(0.052, 0.022, 0.248), rope_purple_mat, Vector3(1.15, 0.96, 0.92))

	for side: float in [-1.0, 1.0]:
		var tail_pts: PackedVector3Array = PackedVector3Array([
			Vector3(side * 0.055, 0.00, 0.245),
			Vector3(side * 0.115, -0.10, 0.255),
			Vector3(side * 0.145, -0.23, 0.238),
			Vector3(side * 0.165, -0.32, 0.215),
		])
		var tail_rads: PackedFloat32Array = PackedFloat32Array([0.044, 0.040, 0.034, 0.018])
		MB.add_mesh(
			torso_root,
			MB.build_lofted_tube(tail_pts, tail_rads, 8, true, true),
			rope_white_mat if side < 0.0 else rope_purple_mat
		)

	# 3 Ceremonial white Shide zigzag paper streamers hanging around the front belt
	var shide_mesh: ArrayMesh = MB.build_faceted_shard(0.18, 0.042, 4, 0.38)
	for sx: float in [-0.17, 0.0, 0.17]:
		var sz: float = 0.255 if absf(sx) < 0.05 else 0.215
		MB.add_mesh(
			torso_root,
			shide_mesh,
			shide_mat,
			Vector3(sx, -0.02, sz),
			Vector3(172.0, sx * 90.0, sx * 45.0),
			Vector3(1.0, 1.0, 0.24)
		)

# ==============================================================================
# SCULPTED ORGANIC SURFACE HELPERS (ZERO BOXES)
# ==============================================================================

# High standing open-front anime coat collar spanning around the back & sides of the neck.
static func _build_open_collar_mesh(
	rad_bot: float,
	rad_top: float,
	height: float,
	thickness: float,
	half_arc_deg: float,
	segs: int
) -> ArrayMesh:
	var ckey := "emp_col:%.4f:%.4f:%.4f:%.4f:%.2f:%d" % [rad_bot, rad_top, height, thickness, half_arc_deg, segs]
	if MB._proc_mesh_cache.has(ckey):
		return MB._proc_mesh_cache[ckey]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var half_arc: float = deg_to_rad(half_arc_deg)
	for i: int in segs:
		var t0: float = float(i) / float(segs)
		var t1: float = float(i + 1) / float(segs)
		# Centered on -Z (back of neck = angle PI)
		var a0: float = PI + lerpf(-half_arc, half_arc, t0)
		var a1: float = PI + lerpf(-half_arc, half_arc, t1)
		var s0: float = sin(a0)
		var c0: float = cos(a0)
		var s1: float = sin(a1)
		var c1: float = cos(a1)
		# Taper height down smoothly near the open front lapel ends
		var h0: float = height * (0.55 + 0.45 * sin(t0 * PI))
		var h1: float = height * (0.55 + 0.45 * sin(t1 * PI))

		var ob0: Vector3 = Vector3(s0 * (rad_bot + thickness), 0.0, c0 * (rad_bot + thickness))
		var ot0: Vector3 = Vector3(s0 * (rad_top + thickness), h0, c0 * (rad_top + thickness))
		var ob1: Vector3 = Vector3(s1 * (rad_bot + thickness), 0.0, c1 * (rad_bot + thickness))
		var ot1: Vector3 = Vector3(s1 * (rad_top + thickness), h1, c1 * (rad_top + thickness))

		var ib0: Vector3 = Vector3(s0 * rad_bot, 0.0, c0 * rad_bot)
		var it0: Vector3 = Vector3(s0 * rad_top, h0, c0 * rad_top)
		var ib1: Vector3 = Vector3(s1 * rad_bot, 0.0, c1 * rad_bot)
		var it1: Vector3 = Vector3(s1 * rad_top, h1, c1 * rad_top)

		# Outer face (CW when viewed from outside)
		st.set_uv(Vector2(t0, 0.0)); st.add_vertex(ot0)
		st.set_uv(Vector2(t1, 0.0)); st.add_vertex(ot1)
		st.set_uv(Vector2(t1, 1.0)); st.add_vertex(ob1)
		st.set_uv(Vector2(t0, 0.0)); st.add_vertex(ot0)
		st.set_uv(Vector2(t1, 1.0)); st.add_vertex(ob1)
		st.set_uv(Vector2(t0, 1.0)); st.add_vertex(ob0)

		# Inner face
		st.set_uv(Vector2(t0, 0.0)); st.add_vertex(it0)
		st.set_uv(Vector2(t0, 1.0)); st.add_vertex(ib0)
		st.set_uv(Vector2(t1, 1.0)); st.add_vertex(ib1)
		st.set_uv(Vector2(t0, 0.0)); st.add_vertex(it0)
		st.set_uv(Vector2(t1, 1.0)); st.add_vertex(ib1)
		st.set_uv(Vector2(t1, 0.0)); st.add_vertex(it1)

		# Top rim (+Y outward normal)
		st.set_uv(Vector2(t0, 0.0)); st.add_vertex(it0)
		st.set_uv(Vector2(t1, 0.0)); st.add_vertex(it1)
		st.set_uv(Vector2(t1, 1.0)); st.add_vertex(ot1)
		st.set_uv(Vector2(t0, 0.0)); st.add_vertex(it0)
		st.set_uv(Vector2(t1, 1.0)); st.add_vertex(ot1)
		st.set_uv(Vector2(t0, 1.0)); st.add_vertex(ot0)

	st.generate_normals()
	var m_res := st.commit()
	MB._proc_mesh_cache[ckey] = m_res
	return m_res

# Sculpted curved Marine Officer Cap peak visor curving forward (+Z) and dipping down over the brow.
static func _build_cap_visor_mesh(
	inner_r: float,
	outer_r: float,
	dip_y: float,
	thickness: float,
	segs: int
) -> ArrayMesh:
	var ckey := "emp_vis:%.4f:%.4f:%.4f:%.4f:%d" % [inner_r, outer_r, dip_y, thickness, segs]
	if MB._proc_mesh_cache.has(ckey):
		return MB._proc_mesh_cache[ckey]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var half_ang: float = deg_to_rad(64.0)
	for i: int in segs:
		var t0: float = float(i) / float(segs)
		var t1: float = float(i + 1) / float(segs)
		var a0: float = lerpf(-half_ang, half_ang, t0)
		var a1: float = lerpf(-half_ang, half_ang, t1)
		# Visor projects furthest at center (a = 0 -> +Z) and tapers smoothly to cap sides
		var ext0: float = lerpf(inner_r + 0.015, outer_r, pow(cos(a0 * 1.15), 1.25))
		var ext1: float = lerpf(inner_r + 0.015, outer_r, pow(cos(a1 * 1.15), 1.25))
		var y0: float = -dip_y * cos(a0 * 1.2)
		var y1: float = -dip_y * cos(a1 * 1.2)

		var it0: Vector3 = Vector3(sin(a0) * inner_r, 0.0, cos(a0) * inner_r)
		var ot0: Vector3 = Vector3(sin(a0) * ext0, y0, cos(a0) * ext0)
		var it1: Vector3 = Vector3(sin(a1) * inner_r, 0.0, cos(a1) * inner_r)
		var ot1: Vector3 = Vector3(sin(a1) * ext1, y1, cos(a1) * ext1)

		var ib0: Vector3 = it0 - Vector3(0.0, thickness, 0.0)
		var ob0: Vector3 = ot0 - Vector3(0.0, thickness * 0.72, 0.0)
		var ib1: Vector3 = it1 - Vector3(0.0, thickness, 0.0)
		var ob1: Vector3 = ot1 - Vector3(0.0, thickness * 0.72, 0.0)

		# Top visor surface
		st.set_uv(Vector2(t0, 0.0)); st.add_vertex(it0)
		st.set_uv(Vector2(t1, 0.0)); st.add_vertex(it1)
		st.set_uv(Vector2(t1, 1.0)); st.add_vertex(ot1)
		st.set_uv(Vector2(t0, 0.0)); st.add_vertex(it0)
		st.set_uv(Vector2(t1, 1.0)); st.add_vertex(ot1)
		st.set_uv(Vector2(t0, 1.0)); st.add_vertex(ot0)

		# Underside visor surface
		st.set_uv(Vector2(t0, 0.0)); st.add_vertex(ib0)
		st.set_uv(Vector2(t0, 1.0)); st.add_vertex(ob0)
		st.set_uv(Vector2(t1, 1.0)); st.add_vertex(ob1)
		st.set_uv(Vector2(t0, 0.0)); st.add_vertex(ib0)
		st.set_uv(Vector2(t1, 1.0)); st.add_vertex(ob1)
		st.set_uv(Vector2(t1, 0.0)); st.add_vertex(ib1)

		# Curved outer front edge lip
		st.set_uv(Vector2(t0, 0.0)); st.add_vertex(ot0)
		st.set_uv(Vector2(t1, 0.0)); st.add_vertex(ot1)
		st.set_uv(Vector2(t1, 1.0)); st.add_vertex(ob1)
		st.set_uv(Vector2(t0, 0.0)); st.add_vertex(ot0)
		st.set_uv(Vector2(t1, 1.0)); st.add_vertex(ob1)
		st.set_uv(Vector2(t0, 1.0)); st.add_vertex(ob0)

	st.generate_normals()
	var m_res := st.commit()
	MB._proc_mesh_cache[ckey] = m_res
	return m_res

# Sculpted rounded contoured binocular sleep-mask cushion curving around the forehead.
static func _build_sleep_mask_mesh(
	half_width: float,
	height: float,
	depth: float,
	wrap_radius: float,
	segs_x: int
) -> ArrayMesh:
	var ckey := "emp_msk:%.4f:%.4f:%.4f:%.4f:%d" % [half_width, height, depth, wrap_radius, segs_x]
	if MB._proc_mesh_cache.has(ckey):
		return MB._proc_mesh_cache[ckey]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var segs_y: int = 8
	var front_grid: Array = []
	var back_grid: Array = []

	for iy: int in segs_y + 1:
		var ty: float = float(iy) / float(segs_y)
		var sy: float = (ty - 0.5) * 2.0
		var f_row: PackedVector3Array = PackedVector3Array()
		var b_row: PackedVector3Array = PackedVector3Array()
		for ix: int in segs_x + 1:
			var tx: float = float(ix) / float(segs_x)
			var sx: float = (tx - 0.5) * 2.0
			# Classic rounded sleep-mask silhouette: wide smooth lobes + nose notch at bottom center
			var lobe_env: float = sqrt(maxf(0.02, 1.0 - sx * sx * 0.94))
			var center_pinch: float = 0.24 * exp(-sx * sx * 10.0)
			var y_top: float = (height * 0.52) * lobe_env * (1.0 - center_pinch * 0.35)
			var y_bot: float = -(height * 0.50) * lobe_env * (1.0 - center_pinch * 1.45)
			var y: float = lerpf(y_bot, y_top, ty)

			var ang: float = sx * (half_width / wrap_radius)
			var base_x: float = sin(ang) * wrap_radius
			var base_z: float = cos(ang) * wrap_radius
			# Pillowy dome puff in front, smooth forehead contour in back
			var pillow: float = sqrt(maxf(0.0, 1.0 - sy * sy)) * lobe_env
			var nx: float = sin(ang)
			var nz: float = cos(ang)
			f_row.append(Vector3(base_x + nx * depth * pillow, y, base_z + nz * depth * pillow))
			b_row.append(Vector3(base_x - nx * 0.008, y, base_z - nz * 0.008))
		front_grid.append(f_row)
		back_grid.append(b_row)

	for iy: int in segs_y:
		var v0: float = float(iy) / float(segs_y)
		var v1: float = float(iy + 1) / float(segs_y)
		var fr0: PackedVector3Array = front_grid[iy] as PackedVector3Array
		var fr1: PackedVector3Array = front_grid[iy + 1] as PackedVector3Array
		var br0: PackedVector3Array = back_grid[iy] as PackedVector3Array
		var br1: PackedVector3Array = back_grid[iy + 1] as PackedVector3Array
		for ix: int in segs_x:
			var u0: float = float(ix) / float(segs_x)
			var u1: float = float(ix + 1) / float(segs_x)
			# Front pillow face (+Z outward -> CW from front: fr1[ix], fr1[ix+1], fr0[ix+1])
			st.set_uv(Vector2(u0, v1)); st.add_vertex(fr1[ix])
			st.set_uv(Vector2(u1, v1)); st.add_vertex(fr1[ix + 1])
			st.set_uv(Vector2(u1, v0)); st.add_vertex(fr0[ix + 1])
			st.set_uv(Vector2(u0, v1)); st.add_vertex(fr1[ix])
			st.set_uv(Vector2(u1, v0)); st.add_vertex(fr0[ix + 1])
			st.set_uv(Vector2(u0, v0)); st.add_vertex(fr0[ix])

			# Back contour face (-Z inward)
			st.set_uv(Vector2(u0, v1)); st.add_vertex(br1[ix])
			st.set_uv(Vector2(u0, v0)); st.add_vertex(br0[ix])
			st.set_uv(Vector2(u1, v0)); st.add_vertex(br0[ix + 1])
			st.set_uv(Vector2(u0, v1)); st.add_vertex(br1[ix])
			st.set_uv(Vector2(u1, v0)); st.add_vertex(br0[ix + 1])
			st.set_uv(Vector2(u1, v1)); st.add_vertex(br1[ix + 1])

	st.generate_normals()
	var m_res := st.commit()
	MB._proc_mesh_cache[ckey] = m_res
	return m_res

# Stylish slightly domed aviator teardrop-oval lens mesh.
static func _build_curved_lens_mesh(
	rad_x: float,
	rad_y: float,
	bulge_z: float,
	segs: int
) -> ArrayMesh:
	var ckey := "emp_lens:%.4f:%.4f:%.4f:%d" % [rad_x, rad_y, bulge_z, segs]
	if MB._proc_mesh_cache.has(ckey):
		return MB._proc_mesh_cache[ckey]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var center_f: Vector3 = Vector3(0.0, 0.0, bulge_z)
	var center_b: Vector3 = Vector3(0.0, 0.0, -0.004)
	var rim: PackedVector3Array = PackedVector3Array()
	for i: int in segs:
		var a: float = (float(i) / float(segs)) * TAU
		var ca: float = cos(a)
		var sa: float = sin(a)
		# Subtle aviator teardrop taper toward bottom outer corner
		var y_mod: float = 1.08 if sa < 0.0 else 0.92
		rim.append(Vector3(ca * rad_x, sa * rad_y * y_mod, 0.0))

	for i: int in segs:
		var ni: int = (i + 1) % segs
		var p0: Vector3 = rim[i]
		var p1: Vector3 = rim[ni]
		# Front curved face (+Z -> CW: center_f, p1, p0)
		st.set_uv(Vector2(0.5, 0.5)); st.add_vertex(center_f)
		st.set_uv(Vector2(1.0, 0.5)); st.add_vertex(p1)
		st.set_uv(Vector2(0.0, 0.5)); st.add_vertex(p0)
		# Back face (-Z -> CW: center_b, p0, p1)
		st.set_uv(Vector2(0.5, 0.5)); st.add_vertex(center_b)
		st.set_uv(Vector2(0.0, 0.5)); st.add_vertex(p0)
		st.set_uv(Vector2(1.0, 0.5)); st.add_vertex(p1)

	st.generate_normals()
	var m_res := st.commit()
	MB._proc_mesh_cache[ckey] = m_res
	return m_res
