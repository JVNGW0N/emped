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
		Color(0.90, 0.92, 0.95), Color(0.98, 0.99, 1.0), 0.30, 0.016, Color(0.05, 0.06, 0.12, 1.0)
	)
	var trim_mat: ShaderMaterial = MB.make_toon_mat(
		trim_col, trim_col.lightened(0.36), 0.36, 0.014, Color(0.04, 0.04, 0.08, 1.0)
	)
	var navy_ink_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.08, 0.12, 0.24), Color(0.24, 0.34, 0.56), 0.24, 0.0
	)
	var gold_mat: StandardMaterial3D = MB.make_metal_mat(
		Color(0.88, 0.72, 0.22), 0.84, 0.22, Color(0.80, 0.62, 0.14), 0.14, 0.011
	)

	if back_root != null:
		# Main billowing white Marine Justice Coat
		var coat_mesh: ArrayMesh = MB.build_curved_cape(0.56, 1.08, 1.12, 0.22, -0.36)
		MB.add_mesh(back_root, coat_mesh, white_mat, Vector3(0.0, -0.09, -0.01))

		# Colored inner lining & lower hem peek
		var inner_mesh: ArrayMesh = MB.build_curved_cape(0.51, 1.02, 1.09, 0.20, -0.33, 8, 7, 0.015)
		MB.add_mesh(back_root, inner_mesh, trim_mat, Vector3(0.0, -0.105, 0.015))

		# Stylized dark-navy "正義" (Justice) brush-crest strokes hugging the outer coat curve
		_add_justice_back_crest(back_root, navy_ink_mat, trim_mat)

		# Sleek backward-billowing empty Admiral coat sleeves draping naturally beside cape
		for side: float in [-1.0, 1.0]:
			var sleeve_pts: PackedVector3Array = PackedVector3Array([
				Vector3(side * 0.27, 0.11, 0.01),
				Vector3(side * 0.30, -0.07, -0.11),
				Vector3(side * 0.33, -0.27, -0.22),
				Vector3(side * 0.35, -0.45, -0.31),
				Vector3(side * 0.36, -0.53, -0.35),
			])
			var sleeve_rads: PackedFloat32Array = PackedFloat32Array([
				0.062, 0.058, 0.058, 0.062, 0.068,
			])
			var sleeve_mesh: ArrayMesh = MB.build_lofted_tube(
				sleeve_pts, sleeve_rads, 10, true, true, Vector2(1.18, 0.50)
			)
			MB.add_mesh(back_root, sleeve_mesh, white_mat)

			var cuff_pts: PackedVector3Array = PackedVector3Array([
				Vector3(side * 0.346, -0.44, -0.305),
				Vector3(side * 0.362, -0.535, -0.352),
			])
			var cuff_rads: PackedFloat32Array = PackedFloat32Array([0.064, 0.070])
			var cuff_mesh: ArrayMesh = MB.build_lofted_tube(
				cuff_pts, cuff_rads, 10, true, true, Vector2(1.18, 0.50)
			)
			MB.add_mesh(back_root, cuff_mesh, trim_mat)
			MB.add_torus(
				back_root, 0.052, 0.068,
				Vector3(side * 0.348, -0.448, -0.310), gold_mat,
				Vector3(-32.0, 0.0, side * 10.0)
			)

	if torso_root != null:
		# Snug standing open-front white Admiral collar + colored inner trim
		var outer_collar: ArrayMesh = _build_open_collar_mesh(0.174, 0.222, 0.155, 0.020, 138.0, 14)
		MB.add_mesh(torso_root, outer_collar, white_mat, Vector3(0.0, 0.44, -0.02))
		var trim_collar: ArrayMesh = _build_open_collar_mesh(0.162, 0.208, 0.142, 0.014, 132.0, 14)
		MB.add_mesh(torso_root, trim_collar, trim_mat, Vector3(0.0, 0.452, -0.015))

		# Refined golden Admiral epaulettes hugging shoulders
		var tassel_mesh: ArrayMesh = MB.build_curved_horn(0.125, 0.015, 0.006, 0.015, -0.01, 5, 6)
		for side: float in [-1.0, 1.0]:
			var ep_pts: PackedVector3Array = PackedVector3Array([
				Vector3(side * 0.19, 0.465, -0.02),
				Vector3(side * 0.29, 0.445, -0.02),
				Vector3(side * 0.375, 0.415, -0.02),
			])
			var ep_rads: PackedFloat32Array = PackedFloat32Array([0.044, 0.056, 0.060])
			var ep_mesh: ArrayMesh = MB.build_lofted_tube(
				ep_pts, ep_rads, 10, true, true, Vector2(1.35, 0.40)
			)
			MB.add_mesh(torso_root, ep_mesh, gold_mat)

			var bar_pts: PackedVector3Array = PackedVector3Array([
				Vector3(side * 0.22, 0.475, -0.02),
				Vector3(side * 0.34, 0.448, -0.02),
			])
			var bar_rads: PackedFloat32Array = PackedFloat32Array([0.030, 0.036])
			MB.add_mesh(
				torso_root,
				MB.build_lofted_tube(bar_pts, bar_rads, 8, true, true, Vector2(1.20, 0.34)),
				trim_mat
			)

			MB.add_sphere(torso_root, 0.020, Vector3(side * 0.21, 0.485, -0.01), gold_mat)

			for ti: int in 4:
				var tz: float = -0.054 + float(ti) * 0.036
				MB.add_mesh(
					torso_root,
					tassel_mesh,
					gold_mat,
					Vector3(side * 0.375, 0.408, tz),
					Vector3(0.0, 0.0, 180.0 - side * 14.0)
				)

		# Draped golden chest clasp cord linking the coat lapels
		for side: float in [-1.0, 1.0]:
			MB.add_sphere(torso_root, 0.024, Vector3(side * 0.155, 0.410, 0.155), gold_mat)
		var cord_pts: PackedVector3Array = PackedVector3Array([
			Vector3(-0.152, 0.410, 0.162),
			Vector3(-0.078, 0.376, 0.190),
			Vector3(0.0, 0.364, 0.198),
			Vector3(0.078, 0.376, 0.190),
			Vector3(0.152, 0.410, 0.162),
		])
		var cord_rads: PackedFloat32Array = PackedFloat32Array([0.013, 0.015, 0.016, 0.015, 0.013])
		MB.add_mesh(torso_root, MB.build_lofted_tube(cord_pts, cord_rads, 8, true, true), gold_mat)

static func _add_justice_back_crest(back_root: Node3D, ink_mat: Material, trim_mat: Material) -> void:
	# Curve-hugging stylized "正義" brush crest on outer coat back (y = 0.21 - ty * 1.12)
	var eval_coat_z := func(ty: float) -> float:
		return -0.01 - 0.36 * pow(ty, 1.25) - sin(ty * PI) * 0.06 - 0.025
	var spine_pts := PackedVector3Array()
	var spine_rads := PackedFloat32Array()
	for i: int in 6:
		var ty: float = 0.24 + float(i) * 0.095
		var y: float = 0.19 - ty * 1.12
		spine_pts.append(Vector3(0.0, y, eval_coat_z.call(ty)))
		spine_rads.append(0.016 if (i == 0 or i == 5) else 0.022)
	MB.add_mesh(back_root, MB.build_lofted_tube(spine_pts, spine_rads, 6, true, true, Vector2(1.0, 0.45)), ink_mat)

	# Upper "正" top bar, middle right-branch bar, and base "義" sweeping strokes
	var stroke_specs: Array = [
		[0.24, 0.125, 0.020],
		[0.37, 0.095, 0.018],
		[0.50, 0.145, 0.019],
		[0.64, 0.165, 0.020],
	]
	for spec_var: Variant in stroke_specs:
		var spec: Array = spec_var as Array
		var ty: float = float(spec[0])
		var hw: float = float(spec[1])
		var rad: float = float(spec[2])
		var y: float = 0.19 - ty * 1.12
		var z_c: float = eval_coat_z.call(ty)
		var h_pts := PackedVector3Array([
			Vector3(-hw, y + 0.008, z_c + 0.012),
			Vector3(0.0, y, z_c),
			Vector3(hw, y + 0.012, z_c + 0.012),
		])
		MB.add_mesh(back_root, MB.build_lofted_tube(h_pts, PackedFloat32Array([rad * 0.72, rad, rad * 0.78]), 6, true, true, Vector2(0.5, 1.1)), ink_mat)
	# Subtle left vertical stroke of "正" for authentic kanji silhouette
	var v_left := PackedVector3Array([
		Vector3(-0.085, 0.19 - 0.34 * 1.12, eval_coat_z.call(0.34) + 0.005),
		Vector3(-0.085, 0.19 - 0.46 * 1.12, eval_coat_z.call(0.46) + 0.005),
	])
	MB.add_mesh(back_root, MB.build_lofted_tube(v_left, PackedFloat32Array([0.015, 0.017]), 6, true, true), ink_mat)

	var ty_top: float = 0.14
	var y_top: float = 0.19 - ty_top * 1.12
	var z_top: float = eval_coat_z.call(ty_top)
	var chev_pts: PackedVector3Array = PackedVector3Array([
		Vector3(-0.13, y_top + 0.018, z_top + 0.015),
		Vector3(0.0, y_top - 0.022, z_top),
		Vector3(0.13, y_top + 0.018, z_top + 0.015),
	])
	MB.add_mesh(back_root, MB.build_lofted_tube(chev_pts, PackedFloat32Array([0.014, 0.019, 0.014]), 6, true, true), trim_mat)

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
		var hat_root := Node3D.new()
		hat_root.name = "AkainuMarineCap"
		hat_root.position = Vector3(0.0, 0.415, -0.008)
		hat_root.rotation_degrees = Vector3(1.5, 0.0, 0.0)
		head_root.add_child(hat_root)

		var cap_white_mat: ShaderMaterial = MB.make_toon_mat(
			Color(0.94, 0.95, 0.97), Color(1.0, 0.98, 0.92), 0.30, 0.014
		)
		var cap_navy_mat: ShaderMaterial = MB.make_toon_mat(
			Color(0.08, 0.10, 0.16), Color(0.26, 0.32, 0.46), 0.32, 0.013
		)
		var cap_gold_mat: StandardMaterial3D = MB.make_metal_mat(
			Color(0.92, 0.74, 0.22), 0.85, 0.22, Color(-1.0, 0.0, 0.0), 0.0, 0.010
		)
		MB.add_cyl(hat_root, 0.225, 0.205, 0.125, Vector3(0.0, 0.055, -0.006), cap_white_mat, Vector3.ZERO, 20)
		MB.add_sphere(hat_root, 0.228, Vector3(0.0, 0.105, -0.006), cap_white_mat, Vector3(1.04, 0.26, 1.12))
		MB.add_mesh(hat_root, MB.build_band_ring(0.212, 0.206, 0.036, 0.012, 20), cap_navy_mat, Vector3(0.0, 0.006, -0.006))
		MB.add_sphere(hat_root, 0.175, Vector3(0.0, -0.004, 0.175), cap_navy_mat, Vector3(1.05, 0.10, 0.88))
		MB.add_sphere(hat_root, 0.034, Vector3(0.0, 0.062, 0.212), cap_gold_mat, Vector3(1.15, 0.90, 0.38))

		# Sleek dark cropped hair trim at temples & nape underneath the Marine cap brim
		var hair_mat: ShaderMaterial = MB.make_toon_mat(
			Color(0.07, 0.07, 0.09), Color(0.22, 0.22, 0.28), 0.30, 0.013
		)
		for side: float in [-1.0, 1.0]:
			MB.add_mesh(
				head_root,
				MB.build_curved_horn(0.14, 0.032, 0.006, side * 0.02, -0.02, 6, 7),
				hair_mat,
				Vector3(side * 0.165, 0.345, -0.025),
				Vector3(165.0, side * 12.0, side * 10.0)
			)
		MB.add_mesh(
			head_root,
			MB.build_curved_horn(0.16, 0.044, 0.008, 0.0, -0.05, 6, 7),
			hair_mat,
			Vector3(0.0, 0.335, -0.188),
			Vector3(-156.0, 0.0, 0.0)
		)

	# Volcanic obsidian-crusted magma gauntlets on both hands
	if left_hand != null:
		_add_magma_gauntlet(left_hand, -1.0)
	if right_hand != null:
		_add_magma_gauntlet(right_hand, 1.0)

static func _add_magma_gauntlet(hand_root: Node3D, side: float) -> void:
	var lava_aura: ShaderMaterial = MB.make_aura_mat(
		Color(1.0, 0.26, 0.02), Color(1.0, 0.85, 0.22), 0.84, 2.2, 2.8, 4.0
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

	# Sculpted sleek volcanic magma gauntlet sheathing wrist & knuckles (no BoxMesh blocks)
	var core_pts := PackedVector3Array([
		Vector3(0.0, 0.038, 0.026),
		Vector3(0.0, -0.008, 0.022),
		Vector3(0.0, -0.068, -0.012),
		Vector3(0.0, -0.140, -0.020),
	])
	var core_rads := PackedFloat32Array([0.036, 0.056, 0.054, 0.040])
	MB.add_mesh(hand_root, MB.build_lofted_tube(core_pts, core_rads, 12, true, true), lava_core_mat)
	var aura_rads := PackedFloat32Array([0.046, 0.072, 0.068, 0.048])
	MB.add_mesh(hand_root, MB.build_lofted_tube(core_pts, aura_rads, 12, true, true), lava_aura)

	# Sculpted knuckle lava studs along fist
	for k: int in 4:
		var kx: float = lerpf(-0.036, 0.036, float(k) / 3.0)
		MB.add_capsule(hand_root, 0.013, 0.050, Vector3(kx, -0.012, 0.056), basalt_mat, Vector3(72.0, 0.0, 0.0))

	# Layered jagged obsidian basalt crust plates ringing the knuckles & wrist
	var plate_mesh: ArrayMesh = MB.build_faceted_shard(0.165, 0.042, 5, 0.34)
	for i: int in 6:
		var ang: float = (float(i) / 6.0) * TAU + side * 0.25
		MB.add_mesh(
			hand_root,
			plate_mesh,
			basalt_mat,
			Vector3(cos(ang) * 0.052, -0.055, -0.012 + sin(ang) * 0.052),
			Vector3(-125.0 + sin(ang) * 18.0, rad_to_deg(ang) * 0.18, rad_to_deg(ang) - 90.0),
			Vector3(0.95, 0.92 + 0.15 * sin(float(i) * 1.9), 0.72)
		)

	# Surging molten magma flame-tendrils licking along forearm & fist
	var flame_horn: ArrayMesh = MB.build_curved_horn(0.22, 0.036, 0.006, side * 0.05, 0.08, 7, 8)
	MB.add_mesh(hand_root, flame_horn, lava_aura, Vector3(side * 0.048, -0.03, 0.036), Vector3(-125.0, 0.0, -side * 22.0))
	MB.add_mesh(hand_root, flame_horn, lava_aura, Vector3(-side * 0.045, -0.04, 0.015), Vector3(-135.0, 0.0, side * 24.0))

	# Rising glowing volcanic ember shards around the magma fist
	var ember_mesh: ArrayMesh = MB.build_faceted_shard(0.064, 0.018, 5, 0.44)
	var ember_offsets: Array = [
		Vector3(side * 0.12, -0.02, 0.09),
		Vector3(-side * 0.11, -0.05, 0.06),
		Vector3(side * 0.09, -0.11, -0.03),
		Vector3(-side * 0.10, -0.10, 0.08),
		Vector3(side * 0.11, 0.03, 0.02),
		Vector3(0.01, -0.02, 0.12),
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
	var arctic_blue: Color = Color(0.20, 0.64, 0.88)
	_add_marine_justice_coat(back_root, torso_root, arctic_blue)

	if head_root != null:
		# Fitted calm dark-emerald-teal quilted sleep mask + full voluminous Kuzan wavy-curly hair!
		var strap_mat: ShaderMaterial = MB.make_toon_mat(
			Color(0.08, 0.22, 0.22), Color(0.22, 0.48, 0.48), 0.30, 0.012
		)
		var mask_mat: ShaderMaterial = MB.make_toon_mat(
			Color(0.14, 0.44, 0.38), Color(0.36, 0.70, 0.62), 0.36, 0.014, Color(0.03, 0.10, 0.10, 1.0)
		)
		var pipe_mat: ShaderMaterial = MB.make_toon_mat(
			Color(0.09, 0.30, 0.28), Color(0.26, 0.56, 0.52), 0.30, 0.010
		)
		var curly_hair_mat: ShaderMaterial = MB.make_toon_mat(
			Color(0.055, 0.062, 0.090), Color(0.20, 0.24, 0.34), 0.34, 0.014
		)

		# Voluminous Kuzan wavy-curly afro/hair covering 100% of crown, temples & nape (zero bald scalp/sea-urchins!)
		var hair_root := Node3D.new()
		hair_root.name = "AokijiCurlyHair"
		head_root.add_child(hair_root)
		MB.add_sphere(hair_root, 0.198, Vector3(0.0, 0.415, -0.022), curly_hair_mat, Vector3(1.06, 0.90, 1.15))
		MB.add_sphere(hair_root, 0.184, Vector3(0.0, 0.312, -0.092), curly_hair_mat, Vector3(1.04, 1.02, 1.02))
		MB.add_sphere(hair_root, 0.144, Vector3(0.0, 0.225, -0.118), curly_hair_mat, Vector3(0.98, 0.86, 0.88))

		# Soft layered curly puffs forming Aokiji's signature fluffy silhouette around crown, temples & nape
		var curl_puffs: Array = [
			[Vector3(0.0, 0.548, 0.005), 0.092, Vector3(1.25, 0.85, 1.15)],
			[Vector3(-0.095, 0.525, 0.020), 0.084, Vector3(1.12, 0.90, 1.08)],
			[Vector3(0.095, 0.525, 0.020), 0.084, Vector3(1.12, 0.90, 1.08)],
			[Vector3(-0.155, 0.465, -0.010), 0.078, Vector3(1.02, 0.96, 1.08)],
			[Vector3(0.155, 0.465, -0.010), 0.078, Vector3(1.02, 0.96, 1.08)],
			[Vector3(-0.105, 0.485, -0.125), 0.086, Vector3(1.08, 0.96, 1.08)],
			[Vector3(0.105, 0.485, -0.125), 0.086, Vector3(1.08, 0.96, 1.08)],
			[Vector3(0.0, 0.515, -0.115), 0.094, Vector3(1.20, 0.92, 1.12)],
			[Vector3(-0.085, 0.365, -0.175), 0.078, Vector3(1.06, 1.02, 0.95)],
			[Vector3(0.085, 0.365, -0.175), 0.078, Vector3(1.06, 1.02, 0.95)],
			[Vector3(0.0, 0.355, -0.188), 0.082, Vector3(1.14, 1.05, 0.96)],
			[Vector3(-0.068, 0.460, 0.135), 0.066, Vector3(1.08, 0.78, 0.92)],
			[Vector3(0.068, 0.460, 0.135), 0.066, Vector3(1.08, 0.78, 0.92)],
			[Vector3(0.0, 0.468, 0.148), 0.068, Vector3(1.15, 0.76, 0.92)],
		]
		for cp: Array in curl_puffs:
			MB.add_sphere(hair_root, float(cp[1]), cp[0] as Vector3, curly_hair_mat, cp[2] as Vector3)

		# Sleek temple & nape wavy tendrils framing jawline without blocking eyes
		for side: float in [-1.0, 1.0]:
			MB.add_mesh(
				hair_root,
				MB.build_curved_horn(0.17, 0.032, 0.008, side * 0.03, 0.02, 6, 7),
				curly_hair_mat,
				Vector3(side * 0.162, 0.360, 0.045),
				Vector3(152.0, side * 14.0, side * 18.0)
			)
			MB.add_mesh(
				hair_root,
				MB.build_curved_horn(0.18, 0.036, 0.009, side * 0.03, -0.05, 6, 7),
				curly_hair_mat,
				Vector3(side * 0.092, 0.255, -0.168),
				Vector3(-144.0, side * 12.0, side * 12.0)
			)

		# Snug dark-teal strap encircling the curly crown
		MB.add_mesh(
			head_root,
			MB.build_band_ring(0.208, 0.204, 0.032, 0.010, 24),
			strap_mat,
			Vector3(0.0, 0.432, -0.010),
			Vector3(-12.0, 0.0, 0.0),
			Vector3(0.96, 1.0, 1.14)
		)

		# Sleek, contoured quilted sleep-mask resting snugly against hairline (harmonizes with cool half-lidded eyes)
		var cushion_mesh: ArrayMesh = _build_sleep_mask_mesh(0.172, 0.072, 0.024, 0.206, 16)
		MB.add_mesh(head_root, cushion_mesh, mask_mat, Vector3(0.0, 0.442, 0.002), Vector3(-12.0, 0.0, 0.0))

		var piping_mesh: ArrayMesh = _build_sleep_mask_mesh(0.178, 0.078, 0.018, 0.202, 16)
		MB.add_mesh(head_root, piping_mesh, pipe_mat, Vector3(0.0, 0.442, -0.002), Vector3(-12.0, 0.0, 0.0))
		for side: float in [-1.0, 1.0]:
			var pad: MeshInstance3D = MB.add_sphere(
				head_root, 0.030,
				Vector3(side * 0.064, 0.442, 0.208),
				mask_mat,
				Vector3(1.18, 0.72, 0.34)
			)
			pad.rotation_degrees = Vector3(-12.0, side * 15.0, 0.0)

	# --- TORSO: Crisp Open White Dress Shirt Collar + Navy Vest Front inside Justice Coat ---
	if torso_root != null:
		var shirt_white_mat: ShaderMaterial = MB.make_toon_mat(
			Color(0.92, 0.94, 0.98), Color(1.0, 1.0, 1.0), 0.30, 0.013
		)
		var vest_navy_mat: ShaderMaterial = MB.make_toon_mat(
			Color(0.10, 0.16, 0.34), Color(0.28, 0.42, 0.72), 0.34, 0.013
		)
		for side: float in [-1.0, 1.0]:
			var lapel := PackedVector3Array([
				Vector3(side * 0.088, 0.43, 0.122),
				Vector3(side * 0.058, 0.33, 0.160),
				Vector3(0.0, 0.23, 0.172),
			])
			MB.add_mesh(torso_root, MB.build_lofted_tube(lapel, PackedFloat32Array([0.014, 0.017, 0.012]), 7, true, true, Vector2(1.3, 0.45)), shirt_white_mat)
		var tie_pts := PackedVector3Array([
			Vector3(0.0, 0.36, 0.158),
			Vector3(0.0, 0.24, 0.168),
			Vector3(0.0, 0.11, 0.158),
		])
		MB.add_mesh(torso_root, MB.build_lofted_tube(tie_pts, PackedFloat32Array([0.017, 0.015, 0.011]), 6, true, true, Vector2(1.4, 0.42)), vest_navy_mat)

	var ice_solid_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.44, 0.80, 0.95), Color(0.86, 0.98, 1.0), 0.52, 0.013, Color(0.04, 0.18, 0.32, 1.0)
	)
	var ice_deep_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.18, 0.56, 0.84), Color(0.64, 0.92, 1.0), 0.46, 0.012, Color(0.03, 0.12, 0.26, 1.0)
	)
	var ice_aura_mat: ShaderMaterial = MB.make_aura_mat(
		Color(0.26, 0.78, 0.98), Color(0.84, 0.98, 1.0), 0.56, 1.55, 1.5, 3.2
	)

	# Right Hand: Sleek Razor-Faceted Crystalline Ice Saber + Frost Wrist Armor
	if right_hand != null:
		_add_frost_gauntlet_cluster(right_hand, 1.0, ice_solid_mat, ice_deep_mat, ice_aura_mat)

		var saber_blade: ArrayMesh = MB.build_blade_mesh(1.38, 0.068, 0.020, 0.058, 12, false)
		MB.add_mesh(right_hand, saber_blade, ice_solid_mat, Vector3(0.0, 0.0, 0.075))

		var saber_core: ArrayMesh = MB.build_blade_mesh(1.24, 0.036, 0.010, 0.042, 10, false)
		MB.add_mesh(right_hand, saber_core, ice_deep_mat, Vector3(0.0, 0.0, 0.095))

		var saber_aura: ArrayMesh = MB.build_blade_mesh(1.42, 0.082, 0.026, 0.060, 8, false)
		MB.add_mesh(right_hand, saber_aura, ice_aura_mat, Vector3(0.0, 0.0, 0.070))

		var guard_shard: ArrayMesh = MB.build_faceted_shard(0.16, 0.028, 6, 0.28)
		for side: float in [-1.0, 1.0]:
			MB.add_mesh(
				right_hand, guard_shard, ice_deep_mat,
				Vector3(0.0, 0.0, 0.075),
				Vector3(24.0, 0.0, -side * 76.0)
			)
		MB.add_cyl(right_hand, 0.020, 0.022, 0.20, Vector3(0.0, 0.0, -0.04), ice_deep_mat, Vector3(90.0, 0.0, 0.0), 10)
		var pommel_shard: ArrayMesh = MB.build_faceted_shard(0.13, 0.026, 6, 0.28)
		MB.add_mesh(right_hand, pommel_shard, ice_deep_mat, Vector3(0.0, 0.0, -0.13), Vector3(-90.0, 0.0, 0.0))

	# Left Hand: Sleek Frost Wrist Armor + Swirling Hie-Hie Arctic Mist Ribbon (clean silhouette!)
	if left_hand != null:
		_add_frost_gauntlet_cluster(left_hand, -1.0, ice_solid_mat, ice_deep_mat, ice_aura_mat)

		var mist_pts := PackedVector3Array()
		var mist_rads := PackedFloat32Array()
		for k: int in 14:
			var u: float = float(k) / 13.0
			var ang: float = u * TAU * 1.4
			var rad: float = lerpf(0.068, 0.048, u)
			mist_pts.append(Vector3(cos(ang) * rad, lerpf(0.035, -0.145, u), sin(ang) * rad + 0.015))
			mist_rads.append(maxf(0.004, 0.014 * sin(u * PI)))
		MB.add_mesh(left_hand, MB.build_lofted_tube(mist_pts, mist_rads, 6, true, true, Vector2(1.4, 0.45)), ice_aura_mat)
		MB.add_sphere(left_hand, 0.034, Vector3(0.0, 0.018, 0.042), ice_aura_mat)

static func _add_frost_gauntlet_cluster(
	hand_root: Node3D,
	side: float,
	ice_solid_mat: Material,
	ice_deep_mat: Material,
	ice_aura_mat: Material
) -> void:
	# Streamlined frosted cyan dorsal shell wrapping wrist & knuckles (no bulky sphere!)
	var env_pts := PackedVector3Array([
		Vector3(0.0, 0.034, 0.028),
		Vector3(0.0, -0.008, 0.024),
		Vector3(0.0, -0.068, -0.012),
		Vector3(0.0, -0.140, -0.020),
	])
	var env_rads := PackedFloat32Array([0.032, 0.058, 0.054, 0.038])
	MB.add_mesh(hand_root, MB.build_lofted_tube(env_pts, env_rads, 10, true, true), ice_aura_mat)

	# Sleek backward-swept frost crystals ringing wrist & lower forearm
	var shard_big: ArrayMesh = MB.build_faceted_shard(0.135, 0.028, 6, 0.28)
	var shard_mid: ArrayMesh = MB.build_faceted_shard(0.102, 0.022, 5, 0.32)
	for i: int in 6:
		var ang: float = (float(i) / 6.0) * TAU + side * 0.3
		MB.add_mesh(
			hand_root,
			shard_big if (i % 2 == 0) else shard_mid,
			ice_solid_mat if (i % 2 == 0) else ice_deep_mat,
			Vector3(cos(ang) * 0.052, -0.065, -0.014 + sin(ang) * 0.052),
			Vector3(-130.0, rad_to_deg(ang) * 0.25, rad_to_deg(ang) - 90.0)
		)
	# Floating ambient ice crystal splinters
	var splinter: ArrayMesh = MB.build_faceted_shard(0.075, 0.016, 5, 0.38)
	for j: int in 3:
		var fang: float = float(j) * 2.1 + side
		MB.add_mesh(
			hand_root,
			splinter,
			ice_aura_mat,
			Vector3(cos(fang) * 0.115, -0.04 + float(j) * 0.03, sin(fang) * 0.095 + 0.02),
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
		# Neat combed-back black hair + translucent amber aviator sunglasses framing eyes
		var hair_mat: ShaderMaterial = MB.make_toon_mat(
			Color(0.08, 0.08, 0.11), Color(0.24, 0.25, 0.30), 0.30, 0.014
		)
		var hair_root := Node3D.new()
		hair_root.name = "KizaruNeatHair"
		head_root.add_child(hair_root)
		MB.add_sphere(hair_root, 0.184, Vector3(0.0, 0.398, -0.020), hair_mat, Vector3(0.95, 0.86, 1.12))
		MB.add_sphere(hair_root, 0.156, Vector3(0.0, 0.464, -0.018), hair_mat, Vector3(1.04, 0.56, 1.14))
		for side: float in [-1.0, 1.0]:
			MB.add_mesh(
				hair_root,
				MB.build_curved_horn(0.14, 0.028, 0.005, side * 0.015, 0.01, 6, 7),
				hair_mat,
				Vector3(side * 0.164, 0.360, 0.036),
				Vector3(162.0, side * 12.0, side * 12.0)
			)
		MB.add_mesh(
			hair_root,
			MB.build_curved_horn(0.15, 0.040, 0.007, 0.0, -0.04, 6, 7),
			hair_mat,
			Vector3(0.0, 0.340, -0.186),
			Vector3(-156.0, 0.0, 0.0)
		)

		var lens_mat := StandardMaterial3D.new()
		lens_mat.albedo_color = Color(0.95, 0.68, 0.12, 0.32)
		lens_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		lens_mat.metallic = 0.25
		lens_mat.roughness = 0.14
		lens_mat.emission_enabled = true
		lens_mat.emission = Color(1.0, 0.74, 0.16)
		lens_mat.emission_energy_multiplier = 0.22
		lens_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

		var glint_mat: StandardMaterial3D = MB.make_glow_mat(
			Color(1.0, 0.96, 0.74), 1.4, 0.65, 0.0
		)
		var lens_mesh: ArrayMesh = _build_curved_lens_mesh(0.056, 0.044, 0.012, 14)

		for side: float in [-1.0, 1.0]:
			var lens_pivot := Node3D.new()
			lens_pivot.position = Vector3(side * 0.072, 0.300, 0.236)
			lens_pivot.rotation_degrees = Vector3(-4.0, side * 14.0, -side * 4.0)
			head_root.add_child(lens_pivot)

			# Translucent curved amber aviator lens showing face_kizaru.png eyes underneath
			MB.add_mesh(lens_pivot, lens_mesh, lens_mat)

			# Slim golden aviator rim encircling the lens
			var rim: MeshInstance3D = MB.add_torus(
				lens_pivot, 0.043, 0.051, Vector3(0.0, 0.0, 0.002),
				gold_frame_mat, Vector3(90.0, 0.0, 0.0)
			)
			rim.scale = Vector3(1.15, 1.0, 0.92)

			# Crisp anime specular lens glint
			var glint: MeshInstance3D = MB.add_capsule(
				lens_pivot, 0.005, 0.036,
				Vector3(-0.012 * side, 0.012, 0.012),
				glint_mat, Vector3(0.0, 0.0, 34.0)
			)
			glint.scale = Vector3(1.0, 1.0, 0.35)

			# Sleek golden side temple sweeping back snugly along skull temple to ear
			var temple_pts: PackedVector3Array = PackedVector3Array([
				Vector3(side * 0.125, 0.312, 0.214),
				Vector3(side * 0.172, 0.310, 0.120),
				Vector3(side * 0.180, 0.300, 0.010),
				Vector3(side * 0.174, 0.264, -0.050),
			])
			var temple_rads: PackedFloat32Array = PackedFloat32Array([0.006, 0.006, 0.005, 0.005])
			MB.add_mesh(head_root, MB.build_lofted_tube(temple_pts, temple_rads, 6, true, true), gold_frame_mat)

		# Twin thin golden aviator nose-bridge & brow bars
		var brow_pts: PackedVector3Array = PackedVector3Array([
			Vector3(-0.062, 0.330, 0.242),
			Vector3(0.0, 0.334, 0.252),
			Vector3(0.062, 0.330, 0.242),
		])
		var bridge_pts: PackedVector3Array = PackedVector3Array([
			Vector3(-0.024, 0.304, 0.246),
			Vector3(0.0, 0.310, 0.254),
			Vector3(0.024, 0.304, 0.246),
		])
		var bar_rads: PackedFloat32Array = PackedFloat32Array([0.005, 0.006, 0.005])
		MB.add_mesh(head_root, MB.build_lofted_tube(brow_pts, bar_rads, 6, true, true), gold_frame_mat)
		MB.add_mesh(head_root, MB.build_lofted_tube(bridge_pts, bar_rads, 6, true, true), gold_frame_mat)

	# Right Hand: Radiant Ama-no-Murakumo Golden Light Sword
	if right_hand != null:
		# Sculpted radiant double-edged golden light blade extending from palm guard
		var core_blade: ArrayMesh = MB.build_blade_mesh(1.58, 0.078, 0.022, 0.055, 10, true)
		MB.add_mesh(right_hand, core_blade, light_core_mat, Vector3(0.0, 0.0, 0.09))

		# Luminous outer photon aura sheath
		var aura_blade: ArrayMesh = MB.build_blade_mesh(1.66, 0.114, 0.040, 0.058, 10, true)
		MB.add_mesh(right_hand, aura_blade, light_aura_mat, Vector3(0.0, 0.0, 0.075))

		# Golden star-prism crossguard (faceted shard wings + diagonal photon rays)
		var wing_prism: ArrayMesh = MB.build_faceted_shard(0.24, 0.036, 6, 0.26)
		var ray_prism: ArrayMesh = MB.build_faceted_shard(0.16, 0.022, 4, 0.25)
		for side: float in [-1.0, 1.0]:
			MB.add_mesh(
				right_hand, wing_prism, prism_gold_mat,
				Vector3(0.0, 0.0, 0.09), Vector3(16.0, 0.0, -side * 90.0)
			)
			MB.add_mesh(
				right_hand, ray_prism, light_aura_mat,
				Vector3(0.0, 0.0, 0.09), Vector3(22.0, 0.0, -side * 45.0)
			)
			MB.add_mesh(
				right_hand, ray_prism, light_aura_mat,
				Vector3(0.0, 0.0, 0.09), Vector3(22.0, 0.0, -side * 135.0)
			)
		MB.add_sphere(right_hand, 0.048, Vector3(0.0, 0.0, 0.09), light_core_mat, Vector3(1.1, 1.1, 0.72))

		# Sleek luminous photon grip anchored through palm & crystal pommel
		MB.add_cyl(
			right_hand, 0.024, 0.026, 0.26,
			Vector3(0.0, 0.0, -0.05), prism_gold_mat, Vector3(90.0, 0.0, 0.0), 12
		)
		MB.add_mesh(
			right_hand,
			MB.build_faceted_shard(0.13, 0.032, 6, 0.35),
			light_core_mat,
			Vector3(0.0, 0.0, -0.17),
			Vector3(-90.0, 0.0, 0.0)
		)

	# Left Hand: Crisp Golden Photon Star-Spark Orb
	if left_hand != null:
		var orb_pos: Vector3 = Vector3(0.0, 0.0, 0.068)
		MB.add_sphere(left_hand, 0.056, orb_pos, light_core_mat)
		MB.add_sphere(left_hand, 0.096, orb_pos, light_aura_mat)

		# 6 sharp star-burst photon rays radiating cleanly from the spark core
		var star_ray: ArrayMesh = MB.build_faceted_shard(0.22, 0.018, 4, 0.22)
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
			left_hand, 0.102, 0.118, orb_pos, light_aura_mat, Vector3(52.0, 28.0, 14.0)
		)

# ==============================================================================
# 4. ASTRAL GRAVITY PALADIN EMPEROR (GRAVITY_HAMMER)
# ==============================================================================

static func _apply_hammer_cel_materials(
	node: Node,
	cobalt_mat: Material,
	steel_mat: Material,
	gold_mat: Material,
	glow_mat: Material
) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			var sc: int = mi.mesh.get_surface_count()
			if sc >= 1:
				mi.set_surface_override_material(0, cobalt_mat)
			if sc >= 2:
				mi.set_surface_override_material(1, steel_mat)
			if sc >= 3:
				mi.set_surface_override_material(2, gold_mat)
			if sc >= 4:
				mi.set_surface_override_material(3, glow_mat)
	for ch in node.get_children():
		_apply_hammer_cel_materials(ch, cobalt_mat, steel_mat, gold_mat, glow_mat)

static func _build_gravity_hammer(
	color: Color,
	left_hand: Node3D,
	right_hand: Node3D,
	head_root: Node3D,
	back_root: Node3D,
	torso_root: Node3D
) -> void:
	var astral_cyan: Color = color if (color.b > 0.55 and color.r < 0.45) else Color(0.24, 0.80, 1.0)
	var celestial_cobalt_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.10, 0.24, 0.60), Color(0.38, 0.84, 1.0), 0.46, 0.015, Color(0.02, 0.04, 0.12, 1.0)
	)
	var silver_steel_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.46, 0.56, 0.76), Color(0.84, 0.94, 1.0), 0.40, 0.014, Color(0.03, 0.06, 0.14, 1.0)
	)
	var ivory_mantle_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.76, 0.82, 0.92), Color(1.0, 0.96, 0.80), 0.34, 0.015, Color(0.04, 0.07, 0.16, 1.0)
	)
	var gold_mat: StandardMaterial3D = MB.make_metal_mat(
		Color(0.98, 0.78, 0.20), 0.88, 0.18, Color(0.94, 0.70, 0.14), 0.22, 0.011
	)
	var cyan_core_mat: StandardMaterial3D = MB.make_glow_mat(
		Color(0.22, 0.90, 1.0), 2.3, 1.0, 0.010
	)
	var astral_aura_mat: ShaderMaterial = MB.make_aura_mat(
		astral_cyan, Color(1.0, 0.90, 0.48), 0.78, 1.9, 2.4, 4.0
	)

	# Right Hand: Open-Frame Hexagonal Astrolabe War Hammer (.glb) + Compact Gyro Bezel
	if right_hand != null:
		var hammer_glb := MB.instantiate_weapon_glb("res://assets/models/weapons/hammer_gravity_core.glb", false)
		if hammer_glb != null:
			hammer_glb.name = "AstralGravityHammer"
			hammer_glb.rotation_degrees = Vector3(90.0, 0.0, 0.0)
			_apply_hammer_cel_materials(hammer_glb, celestial_cobalt_mat, silver_steel_mat, gold_mat, cyan_core_mat)
			right_hand.add_child(hammer_glb)

		var head_z: float = 1.22
		var grav_ring_root := Node3D.new()
		grav_ring_root.name = "HammerGyroRing"
		grav_ring_root.position = Vector3(0.0, 0.0, head_z)
		grav_ring_root.rotation_degrees = Vector3(24.0, 16.0, -20.0)
		grav_ring_root.set_meta("orbit_spin", 3.6)
		right_hand.add_child(grav_ring_root)

		MB.add_torus(grav_ring_root, 0.172, 0.194, Vector3.ZERO, astral_aura_mat)
		MB.add_torus(grav_ring_root, 0.142, 0.156, Vector3.ZERO, gold_mat, Vector3(22.0, 0.0, 34.0))
		var orb_shard: ArrayMesh = MB.build_faceted_shard(0.062, 0.018, 4, 0.42)
		for oi: int in 3:
			var oang: float = (float(oi) / 3.0) * TAU + 0.35
			MB.add_mesh(
				grav_ring_root,
				orb_shard,
				cyan_core_mat,
				Vector3(cos(oang) * 0.198, 0.0, sin(oang) * 0.198),
				Vector3(0.0, -rad_to_deg(oang), 42.0)
			)

	# Left Hand: Cobalt-Silver Paladin Gauntlet Vambrace with Gold Trim & Cyan Core Gem
	if left_hand != null:
		MB.add_cyl(left_hand, 0.052, 0.046, 0.135, Vector3(0.0, -0.095, -0.016), celestial_cobalt_mat, Vector3.ZERO, 8)
		MB.add_torus(left_hand, 0.046, 0.058, Vector3(0.0, -0.036, -0.016), gold_mat)
		MB.add_torus(left_hand, 0.043, 0.053, Vector3(0.0, -0.152, -0.016), gold_mat)
		MB.add_mesh(
			left_hand,
			MB.build_faceted_shard(0.092, 0.024, 4, 0.42),
			cyan_core_mat,
			Vector3(0.0, -0.092, 0.042),
			Vector3(82.0, 0.0, 0.0)
		)

	# Head: Sleek Celestial Gold & Cobalt Brow Circlet + Swept Winged Paladin Temple Fins (ZERO horns!)
	if head_root != null:
		MB.add_mesh(
			head_root,
			MB.build_band_ring(0.208, 0.218, 0.030, 0.014, 20),
			gold_mat,
			Vector3(0.0, 0.398, -0.008)
		)
		MB.add_mesh(
			head_root,
			MB.build_band_ring(0.202, 0.212, 0.018, 0.012, 20),
			celestial_cobalt_mat,
			Vector3(0.0, 0.388, -0.006)
		)
		# Sharp golden royal V-crest + glowing cyan star gem centered cleanly on brow circlet
		MB.add_mesh(
			head_root,
			MB.build_faceted_shard(0.145, 0.036, 4, 0.28),
			gold_mat,
			Vector3(0.0, 0.392, 0.218),
			Vector3(10.0, 0.0, 0.0)
		)
		MB.add_mesh(
			head_root,
			MB.build_faceted_shard(0.088, 0.020, 4, 0.36),
			cyan_core_mat,
			Vector3(0.0, 0.404, 0.236),
			Vector3(10.0, 0.0, 0.0)
		)
		# Swept Golden & Cobalt Paladin Winged Temple Fins
		var upper_fin: ArrayMesh = MB.build_wing_feather(0.32, 0.086, 0.016, 0.05)
		var lower_fin: ArrayMesh = MB.build_wing_feather(0.22, 0.064, 0.014, 0.03)
		for side: float in [-1.0, 1.0]:
			MB.add_mesh(
				head_root, upper_fin, gold_mat,
				Vector3(side * 0.205, 0.375, -0.010),
				Vector3(-34.0, 180.0 - side * 28.0, side * 14.0)
			)
			MB.add_mesh(
				head_root, lower_fin, celestial_cobalt_mat,
				Vector3(side * 0.200, 0.334, -0.016),
				Vector3(-16.0, 180.0 - side * 34.0, side * 18.0)
			)

	# Back: Iconic Golden Astrolabe Halo Ring Assembly + Split Swallowtail Cobalt & Silver Mantle
	if back_root != null:
		var astrolabe_root := Node3D.new()
		astrolabe_root.name = "BackAstrolabeHalo"
		astrolabe_root.position = Vector3(0.0, 0.16, -0.10)
		back_root.add_child(astrolabe_root)

		MB.add_torus(astrolabe_root, 0.42, 0.462, Vector3.ZERO, gold_mat, Vector3(90.0, 0.0, 0.0))
		MB.add_torus(astrolabe_root, 0.33, 0.354, Vector3.ZERO, astral_aura_mat, Vector3(76.0, 18.0, 14.0))

		var star_prong: ArrayMesh = MB.build_faceted_shard(0.14, 0.026, 4, 0.32)
		var prong_angles: Array[float] = [0.0, 90.0, 180.0, 270.0]
		for pang_deg: float in prong_angles:
			var rad: float = deg_to_rad(pang_deg)
			var px: float = sin(rad) * 0.460
			var py: float = cos(rad) * 0.460
			MB.add_mesh(
				astrolabe_root,
				star_prong,
				gold_mat,
				Vector3(px, py, 0.0),
				Vector3(0.0, 0.0, -pang_deg)
			)

		# Sleek split swallowtail twin-pennant royal cloak (cobalt outer + silver-ivory inner)
		var tail_outer: ArrayMesh = MB.build_curved_cape(0.24, 0.34, 0.88, 0.08, -0.26, 5, 6, 0.020)
		var tail_inner: ArrayMesh = MB.build_curved_cape(0.20, 0.30, 0.82, 0.06, -0.24, 5, 5, 0.012)
		for side: float in [-1.0, 1.0]:
			MB.add_mesh(
				back_root, tail_outer, celestial_cobalt_mat,
				Vector3(side * 0.165, -0.05, 0.005),
				Vector3(0.0, -side * 10.0, side * 9.0)
			)
			MB.add_mesh(
				back_root, tail_inner, ivory_mantle_mat,
				Vector3(side * 0.165, -0.06, 0.020),
				Vector3(0.0, -side * 10.0, side * 9.0)
			)

	# Torso: Silver-Cobalt Paladin Collar Gorget, Winged Cobalt-Gold Pauldrons & Chest Star Crest
	if torso_root != null:
		var collar_mesh: ArrayMesh = _build_open_collar_mesh(0.185, 0.230, 0.135, 0.020, 140.0, 14)
		MB.add_mesh(torso_root, collar_mesh, celestial_cobalt_mat, Vector3(0.0, 0.455, -0.018))

		var lower_pauldron: ArrayMesh = MB.build_curved_plate(0.118, 0.148, 130.0, 0.110, 0.022, 8, 4, 0.014)
		var upper_pauldron: ArrayMesh = MB.build_curved_plate(0.128, 0.095, 124.0, 0.122, 0.018, 8, 3, 0.010)
		var pauldron_wing: ArrayMesh = MB.build_faceted_shard(0.135, 0.030, 4, 0.34)
		for side: float in [-1.0, 1.0]:
			var shoulder_pos := Vector3(side * 0.228, 0.435, -0.020)
			var rot_y: float = -90.0 if side > 0.0 else 90.0
			MB.add_mesh(
				torso_root, lower_pauldron, silver_steel_mat,
				shoulder_pos, Vector3(0.0, rot_y, -side * 24.0)
			)
			MB.add_mesh(
				torso_root, upper_pauldron, celestial_cobalt_mat,
				shoulder_pos + Vector3(side * 0.008, 0.036, 0.0), Vector3(0.0, rot_y, -side * 16.0)
			)
			MB.add_mesh(
				torso_root, pauldron_wing, gold_mat,
				shoulder_pos + Vector3(side * 0.085, 0.068, -0.010),
				Vector3(-8.0, 0.0, -side * 52.0)
			)
			MB.add_mesh(
				torso_root, MB.build_faceted_shard(0.082, 0.024, 4, 0.38), cyan_core_mat,
				shoulder_pos + Vector3(side * 0.122, 0.026, 0.0),
				Vector3(0.0, 0.0, -side * 74.0)
			)

		# Draped golden chest shoulder-sash + star medallion clasp
		for side: float in [-1.0, 1.0]:
			var sash_pts := PackedVector3Array([
				Vector3(side * 0.175, 0.440, 0.140),
				Vector3(side * 0.090, 0.395, 0.175),
				Vector3(0.0, 0.370, 0.185),
			])
			MB.add_mesh(torso_root, MB.build_lofted_tube(sash_pts, PackedFloat32Array([0.014, 0.016, 0.018]), 6, true, true), gold_mat)
		MB.add_sphere(torso_root, 0.044, Vector3(0.0, 0.370, 0.185), gold_mat, Vector3(1.15, 1.15, 0.48))
		MB.add_mesh(
			torso_root,
			MB.build_faceted_shard(0.072, 0.022, 4, 0.45),
			cyan_core_mat,
			Vector3(0.0, 0.336, 0.198),
			Vector3(-6.0, 0.0, 0.0)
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
	var haki_core_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.03, 0.015, 0.05), Color(0.95, 0.16, 0.28), 0.92, 0.015, Color(0.72, 0.06, 0.20, 1.0)
	)
	var scale_tattoo_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.68, 0.14, 0.16), Color(0.94, 0.42, 0.26), 0.36, 0.012, Color(0.18, 0.03, 0.05, 1.0)
	)
	var scar_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.62, 0.24, 0.22), Color(0.84, 0.46, 0.40), 0.22, 0.008, Color(0.20, 0.07, 0.08, 1.0)
	)

	# Right Hand: Procedural Spiked Heavy Iron War Club + Black-Crimson Lightning Arcs
	if right_hand != null:
		var club_root := Node3D.new()
		club_root.name = "HeavyWarClub"
		right_hand.add_child(club_root)
		var club_pts: PackedVector3Array = PackedVector3Array([
			Vector3(0.0, 0.0, -0.25), Vector3(0.0, 0.0, 0.50), Vector3(0.0, 0.0, 1.48), Vector3(0.0, 0.0, 1.75),
		])
		var club_rads: PackedFloat32Array = PackedFloat32Array([0.044, 0.075, 0.148, 0.072])
		MB.add_mesh(club_root, MB.build_lofted_tube(club_pts, club_rads, 8, true, true), iron_mat)
		MB.add_torus(club_root, 0.044, 0.064, Vector3(0.0, 0.0, -0.26), spike_mat, Vector3(0.0, 90.0, 0.0))
		MB.add_sphere(club_root, 0.088, Vector3(0.0, 0.0, 1.74), iron_mat, Vector3(1.0, 1.0, 0.72))

		# Heavy iron reinforcement collars & bold protruding spiked studs amplifying kanabo silhouette
		MB.add_mesh(right_hand, MB.build_band_ring(0.082, 0.086, 0.042, 0.016, 12), spike_mat, Vector3(0.0, 0.0, 0.48), Vector3(90.0, 0.0, 0.0))
		for ring_z: float in [0.92, 1.24, 1.54]:
			var stud_r: float = lerpf(0.118, 0.168, (ring_z - 0.80) / 0.80)
			for si: int in 6:
				var sang: float = (float(si) / 6.0) * TAU + ring_z * 0.65
				MB.add_cyl(
					right_hand, 0.004, 0.022, 0.072,
					Vector3(cos(sang) * stud_r, sin(sang) * stud_r, ring_z),
					spike_mat,
					Vector3(0.0, 0.0, rad_to_deg(sang) - 90.0),
					6
				)

		# 3 jagged black-core crimson-edged Conqueror's Haki lightning arcs crackling off the kanabo barrel (NO blurry toruses!)
		for hi: int in 3:
			var hang: float = float(hi) * (TAU / 3.0) + 0.45
			var ca: float = cos(hang)
			var sa: float = sin(hang)
			var ta: float = -sa
			var tb: float = ca
			var z0: float = 0.72 + float(hi) * 0.18
			var bolt_pts := PackedVector3Array([
				Vector3(ca * 0.13, sa * 0.13, z0),
				Vector3(ca * 0.24 + ta * 0.06, sa * 0.24 + tb * 0.06, z0 + 0.16),
				Vector3(ca * 0.17 - ta * 0.08, sa * 0.17 - tb * 0.08, z0 + 0.34),
				Vector3(ca * 0.28 + ta * 0.05, sa * 0.28 + tb * 0.05, z0 + 0.52),
				Vector3(ca * 0.14, sa * 0.14, z0 + 0.68),
			])
			MB.add_mesh(right_hand, MB.build_lofted_tube(bolt_pts, PackedFloat32Array([0.007, 0.015, 0.012, 0.014, 0.004]), 5, true, true), haki_core_mat)

	# Left Hand: Heavy Spiked Iron Warlord Bracer + Crimson Dragon-Scale Forearm Tattoo Band
	if left_hand != null:
		MB.add_cyl(left_hand, 0.078, 0.084, 0.19, Vector3(0.0, -0.095, -0.016), iron_mat, Vector3.ZERO, 12)
		MB.add_mesh(left_hand, MB.build_band_ring(0.072, 0.068, 0.125, 0.010, 12), scale_tattoo_mat, Vector3(0.0, -0.235, -0.016))
		MB.add_torus(left_hand, 0.072, 0.090, Vector3(0.0, -0.175, -0.016), spike_mat)
		MB.add_torus(left_hand, 0.070, 0.088, Vector3(0.0, -0.015, -0.016), spike_mat)
		for bi: int in 6:
			var bang: float = (float(bi) / 6.0) * TAU
			var bx: float = cos(bang) * 0.096
			var bz: float = sin(bang) * 0.096 - 0.016
			MB.add_cyl(
				left_hand,
				0.004, 0.022, 0.068,
				Vector3(bx, -0.095, bz),
				spike_mat,
				Vector3(90.0, -rad_to_deg(bang) + 90.0, 0.0),
				8
			)

	# Head: Massive Curved Kaido Bull-Dragon Horns + Drooping Dragon Mustache + Wild Long Black Mane Tufts
	if head_root != null:
		var ivory_mat: ShaderMaterial = MB.make_toon_mat(
			Color(0.89, 0.83, 0.72), Color(0.96, 0.92, 0.84), 0.38, 0.018, Color(0.04, 0.03, 0.05, 1.0)
		)
		var charcoal_mat: ShaderMaterial = MB.make_toon_mat(
			Color(0.12, 0.12, 0.16), Color(0.38, 0.34, 0.48), 0.44, 0.018, Color(0.02, 0.02, 0.04, 1.0)
		)
		var mane_mat: ShaderMaterial = MB.make_toon_mat(
			Color(0.09, 0.09, 0.13), Color(0.32, 0.24, 0.48), 0.36, 0.016, Color(0.02, 0.02, 0.04, 1.0)
		)

		# Iconic Bull-Dragon Horns (extra-bold ivory base curving wide outward -> sweeping skyward into dark charcoal tips)
		for side: float in [-1.0, 1.0]:
			var base_horn: ArrayMesh = MB.build_curved_horn(0.52, 0.112, 0.064, side * 0.16, 0.07, 8, 12)
			MB.add_mesh(
				head_root, base_horn, ivory_mat,
				Vector3(side * 0.165, 0.445, 0.055),
				Vector3(8.0, 0.0, -side * 58.0)
			)
			# Sculpted horn growth rings near ivory root
			MB.add_torus(
				head_root, 0.078, 0.112,
				Vector3(side * 0.215, 0.470, 0.062), ivory_mat,
				Vector3(8.0, 0.0, -side * 58.0)
			)
			var tip_horn: ArrayMesh = MB.build_curved_horn(0.50, 0.064, 0.010, -side * 0.12, -0.09, 8, 12)
			MB.add_mesh(
				head_root, tip_horn, charcoal_mat,
				Vector3(side * 0.618, 0.645, 0.148),
				Vector3(-4.0, 0.0, -side * 12.0)
			)
			MB.add_sphere(head_root, 0.062, Vector3(side * 0.620, 0.648, 0.150), charcoal_mat)

			# Iconic Kaido long drooping black mustache whiskers framing jawline
			var kw_pts := PackedVector3Array([
				Vector3(side * 0.022, 0.228, 0.244),
				Vector3(side * 0.145, 0.212, 0.242),
				Vector3(side * 0.248, 0.125, 0.215),
				Vector3(side * 0.305, -0.015, 0.185),
				Vector3(side * 0.335, -0.155, 0.165),
			])
			MB.add_mesh(head_root, MB.build_lofted_tube(kw_pts, PackedFloat32Array([0.020, 0.026, 0.024, 0.018, 0.007]), 7, true, true), mane_mat)
		# Fierce spiky black chin goatee
		MB.add_mesh(head_root, MB.build_curved_horn(0.24, 0.042, 0.008, 0.0, 0.03, 6, 8), mane_mat, Vector3(0.0, 0.155, 0.225), Vector3(172.0, 0.0, 0.0))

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

		# Two layered tiers of sculpted feathered shoulder mantle plumes fanning cleanly over shoulders & back (16 plumes)
		var plume_upper: ArrayMesh = MB.build_curved_horn(0.30, 0.062, 0.010, 0.05, -0.10, 7, 8)
		var plume_lower: ArrayMesh = MB.build_curved_horn(0.38, 0.068, 0.010, 0.07, -0.12, 7, 8)
		for fi: int in 9:
			var t: float = float(fi) / 8.0
			var ang: float = lerpf(-1.68, 1.68, t)
			var px: float = sin(ang) * 0.30
			var pz: float = -cos(ang) * 0.19 - 0.03
			var yaw: float = rad_to_deg(ang)
			MB.add_mesh(
				torso_root,
				plume_upper,
				feather_dark_mat if (fi % 2 == 0) else feather_plum_mat,
				Vector3(px, 0.475, pz),
				Vector3(-38.0, yaw, -sin(ang) * 38.0)
			)
		for fj: int in 7:
			var t2: float = float(fj) / 6.0
			var ang2: float = lerpf(-1.52, 1.52, t2)
			var px2: float = sin(ang2) * 0.35
			var pz2: float = -cos(ang2) * 0.21 - 0.05
			var yaw2: float = rad_to_deg(ang2)
			MB.add_mesh(
				torso_root,
				plume_lower,
				feather_plum_mat if (fj % 2 == 0) else feather_dark_mat,
				Vector3(px2, 0.425, pz2),
				Vector3(-126.0, yaw2, -sin(ang2) * 32.0)
			)

		# Iconic Kaido crimson dragon-scale left shoulder tattoo arc + cruciform X-scar on right ribcage
		var scale_arc := PackedVector3Array([
			Vector3(-0.085, 0.385, 0.162),
			Vector3(-0.165, 0.360, 0.142),
			Vector3(-0.228, 0.320, 0.075),
			Vector3(-0.235, 0.265, -0.025),
		])
		MB.add_mesh(torso_root, MB.build_lofted_tube(scale_arc, PackedFloat32Array([0.032, 0.044, 0.046, 0.036]), 8, true, true, Vector2(1.25, 0.42)), scale_tattoo_mat)
		for sc_diag: int in 2:
			var sgn: float = -1.0 if sc_diag == 0 else 1.0
			var xscar := PackedVector3Array([
				Vector3(0.055 - sgn * 0.055, 0.255, 0.184),
				Vector3(0.095, 0.205, 0.194),
				Vector3(0.135 + sgn * 0.055, 0.155, 0.178),
			])
			MB.add_mesh(torso_root, MB.build_lofted_tube(xscar, PackedFloat32Array([0.006, 0.014, 0.006]), 6, true, true, Vector2(1.0, 0.40)), scar_mat)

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
