extends RefCounted

# Sculpted, cel-shaded + ink-outlined 3D crossover accessories for:
# - LoL Classic: Yasuo, Lee Sin, Zed, Lux
# - Original SF: Cyber Phantom Blade
# WebGL2 (gl_compatibility) safe: procedural ArrayMesh + toon/outline/aura shaders.

const MB := preload("res://scripts/rig/rig_mesh_builder.gd")
const CSD := preload("res://scripts/character_style_data.gd")


static func build(acc_id: int, color: Color, sockets: Dictionary) -> bool:
	match acc_id:
		CSD.AccessoryId.LOL_YASUO:
			_build_yasuo(color, sockets)
			return true
		CSD.AccessoryId.LOL_LEESIN:
			_build_leesin(color, sockets)
			return true
		CSD.AccessoryId.LOL_ZED:
			_build_zed(color, sockets)
			return true
		CSD.AccessoryId.LOL_LUX:
			_build_lux(color, sockets)
			return true
		CSD.AccessoryId.CYBER_BLADE:
			_build_cyber_blade(color, sockets)
			return true
	return false


# ==============================================================================
# 1. YASUO — The Unforgiven (Ionian Wind Katana + High Spiky Topknot + Sode + Hakama Sash)
# ==============================================================================
static func _build_yasuo(color: Color, sockets: Dictionary) -> void:
	var right_hand: Node3D = sockets.get("right_hand", null) as Node3D
	var head_root: Node3D = sockets.get("head", null) as Node3D
	var back_root: Node3D = sockets.get("back", null) as Node3D
	var torso_root: Node3D = sockets.get("torso", null) as Node3D

	var wind_col: Color = color.lerp(Color(0.24, 0.88, 1.0), 0.5)
	var brass_mat: StandardMaterial3D = MB.make_metal_mat(
		Color(0.88, 0.68, 0.24), 0.88, 0.20, Color(-1.0, 0.0, 0.0), 0.0, 0.012
	)
	var cobalt_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.12, 0.24, 0.52), Color(0.42, 0.72, 1.0), 0.40, 0.015
	)
	var dark_navy_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.08, 0.12, 0.22), Color(0.28, 0.44, 0.72), 0.32, 0.015
	)
	var leather_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.22, 0.15, 0.12), Color(0.46, 0.34, 0.26), 0.30, 0.014
	)
	var ivory_cloth_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.92, 0.93, 0.95), Color(0.76, 0.92, 1.0), 0.32, 0.014
	)
	var hair_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.08, 0.09, 0.14), Color(0.32, 0.48, 0.72), 0.36, 0.015
	)
	var wind_aura_mat: ShaderMaterial = MB.make_aura_mat(
		wind_col, Color(0.88, 0.99, 1.0), 0.42, 1.45, 2.4, 4.2
	)

	# --- RIGHT HAND: Procedural Curved Wind Blade + Sleek Gossamer Wind Ribbon ---
	if right_hand != null:
		var katana_root := Node3D.new()
		katana_root.name = "YasuoKatana"
		right_hand.add_child(katana_root)

		var blade_mat: StandardMaterial3D = MB.make_metal_mat(
			Color(0.86, 0.92, 0.98), 0.90, 0.16, wind_col, 0.22, 0.012
		)
		MB.add_cyl(katana_root, 0.020, 0.018, 0.34, Vector3(0.0, 0.0, -0.10), leather_mat, Vector3(90.0, 0.0, 0.0), 10)
		MB.add_sphere(katana_root, 0.024, Vector3(0.0, 0.0, -0.27), brass_mat)
		MB.add_cyl(katana_root, 0.062, 0.062, 0.018, Vector3(0.0, 0.0, 0.070), brass_mat, Vector3(90.0, 0.0, 0.0), 14)
		MB.add_mesh(katana_root, MB.build_blade_mesh(1.42, 0.068, 0.020, 0.075, 10, false), blade_mat, Vector3(0.0, 0.0, 0.080))

		var wind_pts := PackedVector3Array()
		var wind_rads := PackedFloat32Array()
		for si: int in 14:
			var t: float = float(si) / 13.0
			var ang: float = t * TAU * 1.45
			var rad: float = lerpf(0.028, 0.048, sin(t * PI))
			var z_pos: float = 0.24 + t * 0.96
			wind_pts.append(Vector3(cos(ang) * rad, sin(ang) * rad * 0.85, z_pos))
			wind_rads.append(lerpf(0.002, 0.006, sin(t * PI)))
		MB.add_mesh(katana_root, MB.build_lofted_tube(wind_pts, wind_rads, 7, true, true), wind_aura_mat)

	# --- HEAD: Full Skull-Covering Ronin Hair + Swept Flat-Ribbon Bangs + Wild Ponytail ---
	if head_root != null:
		# Full skull-covering ronin hair with fuller temple volume + layered windswept anime bangs
		MB.add_sphere(head_root, 0.200, Vector3(0.0, 0.415, -0.020), hair_mat, Vector3(1.04, 0.88, 1.15))
		MB.add_sphere(head_root, 0.178, Vector3(0.0, 0.342, -0.095), hair_mat, Vector3(1.04, 1.05, 0.96))

		# Rich layered windswept anime bangs framing forehead & brows cleanly
		var front_bangs: Array = [
			[Vector3(-0.115, 0.448, 0.132), Vector3(132.0, -28.0, -26.0), 0.205, 0.042, -0.04, 0.02],
			[Vector3(-0.056, 0.464, 0.156), Vector3(128.0, -14.0, -14.0), 0.195, 0.044, -0.02, 0.02],
			[Vector3(0.004, 0.470, 0.164), Vector3(126.0, 6.0, 10.0), 0.188, 0.046, 0.02, 0.02],
			[Vector3(0.062, 0.460, 0.152), Vector3(128.0, 16.0, 18.0), 0.196, 0.042, 0.03, 0.02],
			[Vector3(0.118, 0.444, 0.128), Vector3(134.0, 28.0, 28.0), 0.205, 0.040, 0.04, 0.02],
		]
		for fb: Array in front_bangs:
			MB.add_mesh(
				head_root,
				MB.build_curved_horn(float(fb[2]), float(fb[3]), 0.004, float(fb[4]), float(fb[5]), 6, 8),
				hair_mat,
				fb[0] as Vector3,
				fb[1] as Vector3,
				Vector3(1.48, 1.0, 0.46)
			)

		for side: float in [-1.0, 1.0]:
			MB.add_mesh(
				head_root,
				MB.build_curved_horn(0.25, 0.038, 0.005, side * 0.025, 0.02, 7, 8),
				hair_mat,
				Vector3(side * 0.166, 0.395, 0.065),
				Vector3(156.0, side * 12.0, side * 10.0),
				Vector3(1.38, 1.0, 0.48)
			)

		# Bold Signature High Samurai Ponytail arching clearly UP & BACK above crown
		var topknot_root := Node3D.new()
		topknot_root.name = "YasuoTopknot"
		topknot_root.position = Vector3(0.0, 0.495, -0.075)
		head_root.add_child(topknot_root)

		MB.add_mesh(topknot_root, MB.build_band_ring(0.060, 0.060, 0.056, 0.014, 16), brass_mat, Vector3(0.0, 0.015, 0.0), Vector3(-50.0, 0.0, 0.0))
		MB.add_sphere(topknot_root, 0.078, Vector3(0.0, 0.024, -0.018), hair_mat, Vector3(1.08, 1.06, 1.15))

		var tail_specs: Array = [
			[Vector3(0.0, 0.036, -0.022), Vector3(-76.0, 0.0, 0.0), 0.72, 0.088, 0.0, -0.38, Vector3(1.58, 1.0, 0.52)],
			[Vector3(-0.024, 0.032, -0.026), Vector3(-84.0, 7.0, 7.0), 0.62, 0.074, -0.05, -0.34, Vector3(1.45, 1.0, 0.48)],
			[Vector3(0.024, 0.032, -0.026), Vector3(-84.0, -7.0, -7.0), 0.62, 0.074, 0.05, -0.34, Vector3(1.45, 1.0, 0.48)],
			[Vector3(-0.018, 0.014, -0.036), Vector3(-106.0, 9.0, 9.0), 0.54, 0.060, -0.04, -0.28, Vector3(1.38, 1.0, 0.46)],
			[Vector3(0.018, 0.014, -0.036), Vector3(-106.0, -9.0, -9.0), 0.54, 0.060, 0.04, -0.28, Vector3(1.38, 1.0, 0.46)],
			[Vector3(0.0, 0.048, -0.012), Vector3(-52.0, 0.0, 0.0), 0.48, 0.062, 0.0, -0.32, Vector3(1.50, 1.0, 0.48)],
		]
		for ts: Array in tail_specs:
			MB.add_mesh(
				topknot_root,
				MB.build_curved_horn(float(ts[2]), float(ts[3]), 0.007, float(ts[4]), float(ts[5]), 8, 9),
				hair_mat,
				ts[0] as Vector3,
				ts[1] as Vector3,
				ts[6] as Vector3
			)

	# --- TORSO: Sculpted Samurai Sode Pauldron + Open-V Ronin Collar Scarf + Hakama Skirt ---
	if torso_root != null:
		var pauldron_root := Node3D.new()
		pauldron_root.name = "YasuoPauldron"
		pauldron_root.position = Vector3(0.184, 0.420, -0.015)
		pauldron_root.rotation_degrees = Vector3(-4.0, 92.0, 0.0)
		pauldron_root.scale = Vector3.ONE * 1.02
		torso_root.add_child(pauldron_root)

		MB.add_mesh(pauldron_root, _build_curved_plate(0.128, 0.118, 128.0, 0.112, 0.016, 8, 3, 0.022), dark_navy_mat, Vector3(0.0, 0.018, 0.0), Vector3(-22.0, 0.0, 0.0))
		MB.add_mesh(pauldron_root, _build_curved_plate(0.136, 0.124, 122.0, 0.088, 0.015, 8, 2, 0.016), cobalt_mat, Vector3(0.0, -0.056, 0.018), Vector3(-16.0, 0.0, 0.0))
		MB.add_mesh(pauldron_root, _build_curved_plate(0.140, 0.128, 118.0, 0.026, 0.017, 8, 2, 0.010), brass_mat, Vector3(0.0, -0.104, 0.028), Vector3(-12.0, 0.0, 0.0))

		# Diagonal Ionian leather chest harness hugging chest cleanly
		var strap_pts := PackedVector3Array([
			Vector3(0.182, 0.43, 0.03),
			Vector3(0.105, 0.33, 0.148),
			Vector3(-0.012, 0.21, 0.156),
			Vector3(-0.118, 0.08, 0.142),
			Vector3(-0.156, 0.02, 0.03),
		])
		var strap_rads := PackedFloat32Array([0.018, 0.019, 0.019, 0.018, 0.017])
		MB.add_mesh(torso_root, MB.build_lofted_tube(strap_pts, strap_rads, 8, true, true, Vector2(1.45, 0.42)), leather_mat)

		# Swept Open-V Ronin Collar Scarf hugging shoulders & opening down chest (zero neck-brace box!)
		var collar_wrap := PackedVector3Array([
			Vector3(-0.095, 0.30, 0.135),
			Vector3(-0.125, 0.41, 0.075),
			Vector3(-0.105, 0.45, -0.045),
			Vector3(0.0, 0.46, -0.095),
			Vector3(0.105, 0.45, -0.045),
			Vector3(0.125, 0.41, 0.075),
			Vector3(0.095, 0.30, 0.135),
		])
		MB.add_mesh(
			torso_root,
			MB.build_lofted_tube(collar_wrap, PackedFloat32Array([0.014, 0.022, 0.026, 0.028, 0.026, 0.022, 0.014]), 8, true, true, Vector2(1.35, 0.55)),
			ivory_cloth_mat
		)

		# Snug waist sash + twisted ivory Shimenawa rope belt + flared Ronin Hakama hip-tassets!
		MB.add_mesh(torso_root, _build_curved_plate(0.156, 0.128, 355.0, 0.095, 0.016, 16, 2, 0.006), cobalt_mat, Vector3(0.0, 0.015, 0.0))
		MB.add_mesh(torso_root, MB.build_band_ring(0.164, 0.136, 0.028, 0.016, 18), ivory_cloth_mat, Vector3(0.0, 0.032, 0.0))
		MB.add_sphere(torso_root, 0.038, Vector3(-0.145, 0.032, 0.085), brass_mat, Vector3(0.95, 0.95, 0.85))
		for side: float in [-1.0, 1.0]:
			var hakama_flap := MB.build_curved_plate(0.165, 0.135, 118.0, 0.34, 0.018, 8, 4, 0.062)
			MB.add_mesh(torso_root, hakama_flap, dark_navy_mat, Vector3(side * 0.018, -0.18, -0.005), Vector3(4.0, side * 98.0, -side * 8.0))
		MB.add_mesh(torso_root, MB.build_curved_cape(0.22, 0.36, 0.38, 0.08, -0.08, 6, 4, 0.018), cobalt_mat, Vector3(0.0, -0.01, -0.095), Vector3(8.0, 180.0, 0.0))

	# --- BACK: Natural Gravity-Draped Cobalt Ronin Waist Ribbon (compact, NO horizontal white stick!) ---
	if back_root != null:
		var sash_root := Node3D.new()
		sash_root.name = "YasuoWindSash"
		back_root.add_child(sash_root)

		var blue_pts := PackedVector3Array([
			Vector3(-0.05, 0.06, -0.01),
			Vector3(-0.10, -0.08, -0.11),
			Vector3(-0.15, -0.24, -0.22),
			Vector3(-0.13, -0.40, -0.30),
		])
		MB.add_mesh(sash_root, MB.build_lofted_tube(blue_pts, PackedFloat32Array([0.028, 0.034, 0.030, 0.010]), 8, true, true, Vector2(2.0, 0.30)), cobalt_mat)

		var slate_pts := PackedVector3Array([
			Vector3(0.05, 0.06, -0.01),
			Vector3(0.10, -0.06, -0.10),
			Vector3(0.14, -0.22, -0.20),
			Vector3(0.12, -0.36, -0.28),
		])
		MB.add_mesh(sash_root, MB.build_lofted_tube(slate_pts, PackedFloat32Array([0.024, 0.028, 0.024, 0.008]), 8, true, true, Vector2(1.9, 0.28)), dark_navy_mat)


# ==============================================================================
# 2. LEE SIN — The Blind Monk (Seamless Blindfold + Martial Hair + Fitted Beads + Obi)
# ==============================================================================
static func _build_leesin(color: Color, sockets: Dictionary) -> void:
	var left_hand: Node3D = sockets.get("left_hand", null) as Node3D
	var right_hand: Node3D = sockets.get("right_hand", null) as Node3D
	var head_root: Node3D = sockets.get("head", null) as Node3D
	var torso_root: Node3D = sockets.get("torso", null) as Node3D

	var chi_col: Color = color.lerp(Color(1.0, 0.50, 0.10), 0.5)
	var crimson_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.72, 0.10, 0.13), Color(1.0, 0.42, 0.32), 0.36, 0.015
	)
	var dark_red_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.44, 0.06, 0.09), Color(0.82, 0.24, 0.20), 0.30, 0.014
	)
	var linen_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.92, 0.87, 0.76), Color(1.0, 0.96, 0.86), 0.28, 0.013
	)
	var hair_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.07, 0.07, 0.10), Color(0.28, 0.28, 0.38), 0.32, 0.014
	)
	var bead_mat: StandardMaterial3D = MB.make_metal_mat(
		Color(0.88, 0.52, 0.14), 0.32, 0.24, Color(1.0, 0.44, 0.08), 0.24, 0.011
	)
	var gold_trim_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.92, 0.72, 0.20), Color(1.0, 0.94, 0.56), 0.38, 0.013
	)
	var chi_aura_mat: ShaderMaterial = MB.make_aura_mat(
		chi_col, Color(1.0, 0.95, 0.48), 0.72, 1.9, 2.8, 5.0
	)
	var chi_glow_mat: StandardMaterial3D = MB.make_glow_mat(
		Color(1.0, 0.78, 0.22), 2.3, 0.90, 0.0
	)

	# --- HEAD: Sleek Martial Hair Crown + Wraparound Blindfold + Braided Ponytail ---
	if head_root != null:
		var blindfold_root := Node3D.new()
		blindfold_root.name = "LeeSinHead"
		head_root.add_child(blindfold_root)

		# Full martial hair crown + sharp bangs covering forehead cleanly down to blindfold edge
		MB.add_sphere(blindfold_root, 0.198, Vector3(0.0, 0.418, -0.020), hair_mat, Vector3(1.02, 0.86, 1.14))
		MB.add_sphere(blindfold_root, 0.174, Vector3(0.0, 0.346, -0.098), hair_mat, Vector3(1.02, 0.98, 0.92))
		var ls_bangs: Array = [
			[Vector3(-0.105, 0.448, 0.132), Vector3(132.0, -24.0, -24.0), 0.165, 0.036, -0.03, 0.015],
			[Vector3(-0.042, 0.464, 0.155), Vector3(128.0, -10.0, -12.0), 0.158, 0.038, -0.015, 0.015],
			[Vector3(0.005, 0.468, 0.162), Vector3(126.0, 4.0, 6.0), 0.154, 0.040, 0.015, 0.015],
			[Vector3(0.048, 0.462, 0.152), Vector3(128.0, 12.0, 14.0), 0.158, 0.038, 0.02, 0.015],
			[Vector3(0.108, 0.446, 0.130), Vector3(132.0, 24.0, 24.0), 0.165, 0.034, 0.03, 0.015],
		]
		for lb: Array in ls_bangs:
			MB.add_mesh(
				blindfold_root,
				MB.build_curved_horn(float(lb[2]), float(lb[3]), 0.004, float(lb[4]), float(lb[5]), 6, 7),
				hair_mat,
				lb[0] as Vector3,
				lb[1] as Vector3,
				Vector3(1.42, 1.0, 0.45)
			)

		# Side-and-rear blindfold strap aligned seamlessly to face_leesin.png painted front blindfold (y = 0.312)
		var strap_pts := PackedVector3Array([
			Vector3(-0.148, 0.312, 0.126),
			Vector3(-0.178, 0.314, 0.020),
			Vector3(-0.164, 0.315, -0.142),
			Vector3(0.0, 0.312, -0.232),
			Vector3(0.164, 0.315, -0.142),
			Vector3(0.178, 0.314, 0.020),
			Vector3(0.148, 0.312, 0.126),
		])
		var strap_rads := PackedFloat32Array([0.016, 0.024, 0.028, 0.032, 0.028, 0.024, 0.016])
		MB.add_mesh(
			blindfold_root,
			MB.build_lofted_tube(strap_pts, strap_rads, 8, true, true, Vector2(0.75, 1.48)),
			crimson_mat
		)

		# Tied cloth knot at back of head + twin flowing flat-ribbon crimson cloth tails
		MB.add_sphere(blindfold_root, 0.050, Vector3(0.0, 0.312, -0.258), crimson_mat, Vector3(1.15, 0.88, 0.82))
		var tail_rads := PackedFloat32Array([0.024, 0.032, 0.038, 0.032, 0.010])
		var tail_l_pts := PackedVector3Array([
			Vector3(-0.02, 0.312, -0.26),
			Vector3(-0.10, 0.285, -0.45),
			Vector3(-0.20, 0.215, -0.68),
			Vector3(-0.14, 0.135, -0.90),
			Vector3(-0.24, 0.075, -1.08),
		])
		MB.add_mesh(blindfold_root, MB.build_lofted_tube(tail_l_pts, tail_rads, 8, true, true, Vector2(2.2, 0.28)), crimson_mat)

		var tail_r_pts := PackedVector3Array([
			Vector3(0.02, 0.312, -0.26),
			Vector3(0.11, 0.335, -0.44),
			Vector3(0.22, 0.295, -0.66),
			Vector3(0.17, 0.215, -0.88),
			Vector3(0.27, 0.165, -1.05),
		])
		MB.add_mesh(blindfold_root, MB.build_lofted_tube(tail_r_pts, tail_rads, 8, true, true, Vector2(2.2, 0.28)), crimson_mat)

		# Martial-arts braided ponytail rising cleanly from back crown
		MB.add_mesh(blindfold_root, MB.build_band_ring(0.050, 0.050, 0.044, 0.014, 16), crimson_mat, Vector3(0.0, 0.495, -0.138), Vector3(-42.0, 0.0, 0.0))
		var braid_pts := PackedVector3Array([
			Vector3(0.0, 0.495, -0.138),
			Vector3(0.0, 0.515, -0.255),
			Vector3(0.0, 0.425, -0.365),
			Vector3(0.0, 0.265, -0.415),
			Vector3(0.0, 0.085, -0.435),
			Vector3(0.0, -0.075, -0.405),
		])
		MB.add_mesh(blindfold_root, MB.build_lofted_tube(braid_pts, PackedFloat32Array([0.048, 0.044, 0.040, 0.034, 0.024, 0.008]), 10, true, true), hair_mat)
		for bi: int in 4:
			var bp: Vector3 = braid_pts[bi + 1].lerp(braid_pts[bi + 2], 0.5)
			var br: float = lerpf(0.045, 0.028, float(bi) / 3.0)
			MB.add_sphere(blindfold_root, br, bp, hair_mat, Vector3(1.12, 0.92, 0.96))
		MB.add_torus(blindfold_root, 0.014, 0.026, Vector3(0.0, 0.065, -0.430), crimson_mat, Vector3(8.0, 0.0, 0.0))

	# --- HANDS: Slim Athletic Forearm/Knuckle Linen Taping + Dragon Chi Wrist Ring ---
	var hands: Array = [left_hand, right_hand]
	for hi: int in hands.size():
		var hand_node: Node3D = hands[hi] as Node3D
		if hand_node == null:
			continue
		var side: float = -1.0 if hi == 0 else 1.0
		var wrap_root := Node3D.new()
		wrap_root.name = "LeeSinHandWrap"
		hand_node.add_child(wrap_root)

		var wrap_heights: Array[float] = [-0.155, -0.105, -0.055]
		var wrap_tilts: Array[float] = [6.0, -7.0, 5.0]
		for wi: int in 3:
			var r_wrap: float = 0.048 - float(wi) * 0.0015
			MB.add_mesh(
				wrap_root,
				MB.build_band_ring(r_wrap, r_wrap * 0.97, 0.024, 0.006, 14),
				linen_mat,
				Vector3(0.0, wrap_heights[wi], -0.018),
				Vector3(wrap_tilts[wi], 0.0, side * wrap_tilts[wi])
			)
		MB.add_mesh(wrap_root, MB.build_band_ring(0.048, 0.046, 0.022, 0.005, 14), linen_mat, Vector3(0.0, -0.012, 0.006), Vector3(82.0, 0.0, side * 6.0))
		MB.add_torus(wrap_root, 0.048, 0.055, Vector3(0.0, -0.085, -0.018), chi_glow_mat, Vector3(12.0, 0.0, side * 14.0))

	# --- TORSO: Snug Prayer Beads (chest-calibrated!) + Snug Martial Obi + Split Cloth Tabards ---
	if torso_root != null:
		var sash_root := Node3D.new()
		sash_root.name = "LeeSinWaistSash"
		torso_root.add_child(sash_root)
		# Snug waist obi hugging actual waist (rx=0.154, rz=0.128) — zero hula-hoop gap!
		MB.add_mesh(sash_root, _build_curved_plate(0.154, 0.128, 355.0, 0.095, 0.016, 18, 2, 0.006), crimson_mat, Vector3(0.0, 0.022, 0.0))
		MB.add_mesh(sash_root, _build_curved_plate(0.158, 0.132, 355.0, 0.028, 0.018, 18, 2, 0.004), gold_trim_mat, Vector3(0.0, 0.048, 0.0))

		# Front & Side Martial Cloth Tabards breaking up leg silhouette
		var front_tabard := MB.build_curved_plate(0.148, 0.125, 58.0, 0.34, 0.016, 6, 4, 0.045)
		MB.add_mesh(sash_root, front_tabard, crimson_mat, Vector3(0.0, -0.17, 0.012), Vector3(-6.0, 0.0, 0.0))
		var front_trim := MB.build_curved_plate(0.151, 0.128, 42.0, 0.042, 0.018, 6, 2, 0.046)
		MB.add_mesh(sash_root, front_trim, gold_trim_mat, Vector3(0.0, -0.32, 0.048), Vector3(-6.0, 0.0, 0.0))
		for side: float in [-1.0, 1.0]:
			var hip_skirt := MB.build_curved_plate(0.160, 0.132, 95.0, 0.30, 0.016, 6, 4, 0.055)
			MB.add_mesh(sash_root, hip_skirt, dark_red_mat, Vector3(side * 0.016, -0.16, -0.006), Vector3(4.0, side * 95.0, -side * 8.0))

		# Snug Prayer Bead Necklace sitting cleanly proud of collarbones & pecs (zero chest clipping!)
		var beads_root := Node3D.new()
		beads_root.name = "LeeSinPrayerBeads"
		torso_root.add_child(beads_root)

		var bead_count: int = 16
		var cord_pts := PackedVector3Array()
		var cord_rads := PackedFloat32Array()
		for bi: int in bead_count:
			var ang: float = (float(bi) / float(bead_count)) * TAU
			var sx: float = sin(ang)
			var cz: float = cos(ang)
			var bx: float = sx * 0.176
			var bz: float = cz * (0.194 if cz >= 0.0 else 0.126) + 0.004
			var by: float = 0.458 - maxf(0.0, cz) * 0.132 + maxf(0.0, -cz) * 0.022
			var bead_pos := Vector3(bx, by, bz)
			cord_pts.append(bead_pos)
			cord_rads.append(0.006)
			var b_rad: float = 0.025 if bi == 0 else (0.022 if cz > 0.15 else 0.018)
			MB.add_sphere(beads_root, b_rad, bead_pos, bead_mat)

		cord_pts.append(cord_pts[0])
		cord_rads.append(0.006)
		MB.add_mesh(beads_root, MB.build_lofted_tube(cord_pts, cord_rads, 6, false, false), dark_red_mat)

		# Bold Dragon Chi Chest Tattoo emblem proudly visible on sternum
		MB.add_mesh(
			torso_root,
			MB.build_ribbon_strip(
				PackedVector3Array([Vector3(-0.082, 0.352, 0.160), Vector3(0.0, 0.248, 0.172), Vector3(0.082, 0.352, 0.160)]),
				PackedFloat32Array([0.009, 0.016, 0.009]), false
			),
			crimson_mat
		)
		MB.add_mesh(torso_root, MB.build_faceted_shard(0.046, 0.016, 4, 0.45), crimson_mat, Vector3(0.0, 0.275, 0.168))

	# --- BACK: Flowing Crimson Martial-Arts Waist Sash Tails ---
	var back_root: Node3D = sockets.get("back", null) as Node3D
	if back_root != null:
		var sash_root := Node3D.new()
		sash_root.name = "LeeSinBackSash"
		back_root.add_child(sash_root)
		MB.add_sphere(sash_root, 0.056, Vector3(0.0, -0.22, -0.01), crimson_mat, Vector3(1.15, 0.9, 0.85))
		for side_val in [-1.0, 1.0]:
			var sd: float = float(side_val)
			var s_pts := PackedVector3Array([
				Vector3(sd * 0.04, -0.22, -0.01),
				Vector3(sd * 0.13, -0.38, -0.12),
				Vector3(sd * 0.20, -0.58, -0.22),
				Vector3(sd * 0.16, -0.76, -0.32),
			])
			MB.add_mesh(sash_root, MB.build_lofted_tube(s_pts, PackedFloat32Array([0.032, 0.038, 0.032, 0.010]), 8, true, true, Vector2(2.0, 0.30)), crimson_mat)


# ==============================================================================
# 3. ZED — Master of Shadows (Faceted Shinobi Kabuto + Chest/Pauldron/Tasset Armor + Claws)
# ==============================================================================
static func _build_zed(color: Color, sockets: Dictionary) -> void:
	var left_hand: Node3D = sockets.get("left_hand", null) as Node3D
	var right_hand: Node3D = sockets.get("right_hand", null) as Node3D
	var head_root: Node3D = sockets.get("head", null) as Node3D
	var back_root: Node3D = sockets.get("back", null) as Node3D
	var torso_root: Node3D = sockets.get("torso", null) as Node3D

	var shadow_crimson := Color(0.92, 0.08, 0.16)
	var gunmetal_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.24, 0.26, 0.34), Color(0.56, 0.60, 0.72), 0.42, 0.014
	)
	var dark_steel_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.10, 0.11, 0.16), Color(0.28, 0.30, 0.40), 0.34, 0.014
	)
	var crimson_trim_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.68, 0.08, 0.18), Color(1.0, 0.28, 0.38), 0.40, 0.014
	)
	var scarf_dark_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.10, 0.10, 0.15), Color(0.64, 0.14, 0.24), 0.36, 0.014
	)
	var eye_glow_mat: StandardMaterial3D = MB.make_glow_mat(
		Color(1.0, 0.08, 0.14), 3.2, 1.0, 0.0
	)
	var edge_aura_mat: ShaderMaterial = MB.make_aura_mat(
		shadow_crimson, Color(1.0, 0.32, 0.38), 0.65, 2.0, 2.6, 4.8
	)

	# --- HEAD: Procedural Faceted Stealth Helmet + Flowing Crimson-Trimmed Hood Tails ---
	if head_root != null:
		var helm_root := Node3D.new()
		helm_root.name = "ZedHelmet"
		helm_root.position = Vector3(0.0, 0.345, -0.012)
		head_root.add_child(helm_root)

		MB.add_sphere(helm_root, 0.208, Vector3(0.0, 0.025, 0.0), dark_steel_mat, Vector3(1.02, 0.96, 1.12))
		MB.add_mesh(helm_root, _build_curved_plate(0.195, 0.190, 140.0, 0.095, 0.018, 10, 2, 0.014), gunmetal_mat, Vector3(0.0, 0.045, 0.028))
		MB.add_mesh(helm_root, _build_curved_plate(0.175, 0.160, 130.0, 0.115, 0.016, 10, 2, 0.012), gunmetal_mat, Vector3(0.0, -0.075, 0.036))
		MB.add_mesh(helm_root, MB.build_faceted_shard(0.12, 0.022, 4, 0.4), crimson_trim_mat, Vector3(0.0, 0.135, 0.085), Vector3(-28.0, 0.0, 0.0))
		for side_eye: float in [-1.0, 1.0]:
			MB.add_sphere(helm_root, 0.024, Vector3(side_eye * 0.068, -0.005, 0.195), eye_glow_mat, Vector3(1.5, 0.45, 0.5))

		# Dynamic flowing shadow-crimson shinobi headband tails behind helmet
		for side: float in [-1.0, 1.0]:
			var h_pts := PackedVector3Array([
				Vector3(side * 0.03, 0.295, -0.22),
				Vector3(side * 0.11, 0.265, -0.40),
				Vector3(side * 0.19, 0.190, -0.60),
				Vector3(side * 0.16, 0.105, -0.78),
			])
			MB.add_mesh(
				head_root,
				MB.build_lofted_tube(h_pts, PackedFloat32Array([0.022, 0.028, 0.026, 0.008]), 8, true, true, Vector2(2.0, 0.30)),
				crimson_trim_mat if side > 0.0 else scarf_dark_mat
			)

	# --- HANDS: Dual Procedural Wrist Gauntlet Claws ---
	var hands: Array = [left_hand, right_hand]
	for hi: int in hands.size():
		var hand_node: Node3D = hands[hi] as Node3D
		if hand_node == null:
			continue
		var gaunt_root := Node3D.new()
		gaunt_root.name = "ZedGauntlet"
		hand_node.add_child(gaunt_root)

		MB.add_cyl(gaunt_root, 0.056, 0.050, 0.14, Vector3(0.0, -0.04, -0.01), dark_steel_mat, Vector3(90.0, 0.0, 0.0), 12)
		MB.add_mesh(gaunt_root, MB.build_faceted_shard(0.08, 0.034, 4, 0.4), crimson_trim_mat, Vector3(0.0, -0.035, 0.055), Vector3(90.0, 0.0, 0.0))
		var claw_blade_mesh: ArrayMesh = MB.build_blade_mesh(0.48, 0.038, 0.012, -0.02, 7, false)
		for cx: float in [-0.026, 0.026]:
			MB.add_mesh(gaunt_root, claw_blade_mesh, gunmetal_mat, Vector3(cx, -0.048, 0.06))

		# Subtle thin crimson shadow-blade edge trail aligned cleanly over main central claw
		var blade_aura: ArrayMesh = MB.build_blade_mesh(0.46, 0.024, 0.006, -0.015, 6, false)
		MB.add_mesh(gaunt_root, blade_aura, edge_aura_mat, Vector3(0.0, -0.052, 0.08))

	# --- TORSO: Sculpted Ninja Chest Armor + Dual Spiked Shoulder Pauldrons + Split Tassets ---
	if torso_root != null:
		var armor_root := Node3D.new()
		armor_root.name = "ZedShadowArmor"
		torso_root.add_child(armor_root)

		# Sleek V-tapered Gunmetal Chestplate + Shadow Order Glowing Emblem (agile ninja fit, never boxy!)
		var chest_plate := _build_curved_plate(0.186, 0.132, 128.0, 0.23, 0.012, 10, 3, 0.010)
		MB.add_mesh(armor_root, chest_plate, dark_steel_mat, Vector3(0.0, 0.312, 0.006))
		var chest_trim := _build_curved_plate(0.188, 0.136, 92.0, 0.056, 0.014, 8, 2, 0.008)
		MB.add_mesh(armor_root, chest_trim, gunmetal_mat, Vector3(0.0, 0.388, 0.010), Vector3(-10.0, 0.0, 0.0))
		MB.add_mesh(armor_root, MB.build_faceted_shard(0.082, 0.022, 4, 0.45), crimson_trim_mat, Vector3(0.0, 0.305, 0.148))
		MB.add_mesh(armor_root, MB.build_faceted_shard(0.044, 0.014, 4, 0.50), eye_glow_mat, Vector3(0.0, 0.318, 0.158))

		# High Armored Ninja Collar Guard
		MB.add_mesh(armor_root, _build_curved_plate(0.130, 0.125, 235.0, 0.082, 0.016, 12, 2, 0.010), dark_steel_mat, Vector3(0.0, 0.448, -0.012), Vector3(0.0, 180.0, 0.0))

		# Dual Menacing Angled Shadow-Ninja Shoulder Pauldrons
		var sh_plate := MB.build_curved_plate(0.130, 0.118, 120.0, 0.125, 0.016, 8, 3, 0.022)
		var sh_fin := MB.build_blade_mesh(0.19, 0.048, 0.012, 0.04, 6, false)
		for side: float in [-1.0, 1.0]:
			var spiv := Node3D.new()
			spiv.position = Vector3(side * 0.205, 0.422, -0.015)
			spiv.rotation_degrees = Vector3(-6.0, side * 92.0, 0.0)
			armor_root.add_child(spiv)
			MB.add_mesh(spiv, sh_plate, gunmetal_mat, Vector3.ZERO, Vector3(-22.0, 0.0, 0.0))
			MB.add_mesh(spiv, sh_fin, crimson_trim_mat, Vector3(0.0, 0.028, 0.024), Vector3(-36.0, 0.0, 0.0))

		# Snug Armored Ninja Waist Belt + Split Front/Side Crimson-Trimmed Ninja Tassets!
		MB.add_mesh(armor_root, _build_curved_plate(0.156, 0.128, 355.0, 0.085, 0.018, 16, 2, 0.006), dark_steel_mat, Vector3(0.0, 0.020, 0.0))
		MB.add_mesh(armor_root, MB.build_faceted_shard(0.068, 0.028, 4, 0.45), gunmetal_mat, Vector3(0.0, -0.002, 0.148))
		var loin_tabard := MB.build_curved_plate(0.152, 0.126, 54.0, 0.34, 0.015, 6, 4, 0.045)
		MB.add_mesh(armor_root, loin_tabard, scarf_dark_mat, Vector3(0.0, -0.17, 0.012), Vector3(-5.0, 0.0, 0.0))
		MB.add_mesh(armor_root, MB.build_curved_plate(0.155, 0.129, 44.0, 0.040, 0.017, 6, 2, 0.046), crimson_trim_mat, Vector3(0.0, -0.32, 0.045), Vector3(-5.0, 0.0, 0.0))
		for side: float in [-1.0, 1.0]:
			var hip_tasset := MB.build_curved_plate(0.165, 0.135, 92.0, 0.32, 0.018, 6, 4, 0.052)
			MB.add_mesh(armor_root, hip_tasset, gunmetal_mat, Vector3(side * 0.018, -0.17, -0.006), Vector3(4.0, side * 94.0, -side * 8.0))

	# --- BACK: Iconic 4-Bladed Curved Shadow Shuriken ---
	if back_root != null:
		var shuriken_root := Node3D.new()
		shuriken_root.name = "ZedBackShuriken"
		shuriken_root.position = Vector3(0.0, 0.06, -0.16)
		shuriken_root.rotation_degrees = Vector3(-6.0, 0.0, 26.0)
		back_root.add_child(shuriken_root)

		MB.add_cyl(shuriken_root, 0.135, 0.135, 0.044, Vector3.ZERO, gunmetal_mat, Vector3(90.0, 0.0, 0.0), 18)
		MB.add_torus(shuriken_root, 0.072, 0.106, Vector3(0.0, 0.0, -0.016), eye_glow_mat, Vector3(90.0, 0.0, 0.0))
		MB.add_cyl(shuriken_root, 0.056, 0.056, 0.052, Vector3.ZERO, dark_steel_mat, Vector3(90.0, 0.0, 0.0), 12)

		var sickle_mesh: ArrayMesh = MB.build_blade_mesh(0.56, 0.125, 0.024, 0.17, 9, false)
		var sickle_aura: ArrayMesh = MB.build_blade_mesh(0.54, 0.136, 0.012, 0.17, 7, false)
		for si: int in 4:
			var arm := Node3D.new()
			arm.rotation_degrees = Vector3(0.0, 0.0, float(si) * 90.0)
			shuriken_root.add_child(arm)
			MB.add_cyl(arm, 0.032, 0.040, 0.08, Vector3(0.125, 0.0, 0.0), crimson_trim_mat, Vector3(0.0, 0.0, 90.0), 10)
			MB.add_mesh(arm, sickle_mesh, gunmetal_mat, Vector3(0.100, 0.014, 0.0), Vector3(0.0, 90.0, 0.0))
			MB.add_mesh(arm, sickle_aura, edge_aura_mat, Vector3(0.110, 0.004, -0.004), Vector3(0.0, 90.0, 0.0))


# ==============================================================================
# 4. LUX — Lady of Luminosity (Fitted Tiara + Anime Hair + Battle-Mage Corset & Skirt)
# ==============================================================================
static func _build_lux(color: Color, sockets: Dictionary) -> void:
	var right_hand: Node3D = sockets.get("right_hand", null) as Node3D
	var head_root: Node3D = sockets.get("head", null) as Node3D
	var back_root: Node3D = sockets.get("back", null) as Node3D
	var torso_root: Node3D = sockets.get("torso", null) as Node3D

	var ivory_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.81, 0.85, 0.92), Color(1.0, 0.98, 0.88), 0.34, 0.015
	)
	var gold_mat: StandardMaterial3D = MB.make_metal_mat(
		Color(0.98, 0.80, 0.26), 0.72, 0.24, Color(1.0, 0.86, 0.34), 0.14, 0.012
	)
	var royal_blue_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.13, 0.28, 0.72), Color(0.54, 0.78, 1.0), 0.38, 0.015
	)
	var blonde_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.98, 0.83, 0.34), Color(1.0, 0.96, 0.72), 0.38, 0.014
	)
	var crystal_glow_mat: StandardMaterial3D = MB.make_glow_mat(
		Color(1.0, 0.97, 0.68), 2.8, 0.96, 0.0
	)
	var sapphire_glow_mat: StandardMaterial3D = MB.make_glow_mat(
		Color(0.32, 0.84, 1.0), 2.2, 1.0, 0.0
	)

	# --- RIGHT HAND: Procedural Ivory-Gold Radiant Light Staff ---
	if right_hand != null:
		var staff_root := Node3D.new()
		staff_root.name = "LuxLightStaff"
		right_hand.add_child(staff_root)

		MB.add_cyl(staff_root, 0.022, 0.020, 1.56, Vector3(0.0, 0.0, 0.42), ivory_mat, Vector3(90.0, 0.0, 0.0), 12)
		MB.add_cyl(staff_root, 0.032, 0.030, 0.06, Vector3(0.0, 0.0, -0.34), gold_mat, Vector3(90.0, 0.0, 0.0), 12)
		MB.add_cyl(staff_root, 0.034, 0.030, 0.07, Vector3(0.0, 0.0, 1.16), gold_mat, Vector3(90.0, 0.0, 0.0), 12)
		MB.add_torus(staff_root, 0.088, 0.112, Vector3(0.0, 0.0, 1.30), gold_mat, Vector3(0.0, 90.0, 0.0))
		MB.add_mesh(staff_root, MB.build_faceted_shard(0.16, 0.046, 6, 0.5), crystal_glow_mat, Vector3(0.0, 0.0, 1.30), Vector3(90.0, 0.0, 0.0))
		MB.add_sphere(staff_root, 0.032, Vector3(0.0, 0.0, 1.44), sapphire_glow_mat)

	# --- HEAD: Full Blonde Skull Crown + Cheek-Framing Anime Bangs + Fitted Demacian Tiara ---
	if head_root != null:
		var lux_head := Node3D.new()
		lux_head.name = "LuxTiaraAndHair"
		head_root.add_child(lux_head)

		# Full skull-covering blonde hair base with soft temple volume
		MB.add_sphere(lux_head, 0.198, Vector3(0.0, 0.422, -0.020), blonde_mat, Vector3(1.01, 0.85, 1.13))
		MB.add_sphere(lux_head, 0.176, Vector3(0.0, 0.342, -0.095), blonde_mat, Vector3(1.04, 1.04, 0.94))

		# Lush swept golden anime bangs parting gently right above eyebrows (both sapphire eyes 100% clear!)
		var bang_specs: Array = [
			[Vector3(-0.114, 0.440, 0.144), Vector3(134.0, -24.0, -24.0), 0.160, 0.035, -0.03, 0.02],
			[Vector3(-0.056, 0.454, 0.172), Vector3(132.0, -14.0, -16.0), 0.128, 0.032, -0.02, 0.02],
			[Vector3(-0.012, 0.460, 0.180), Vector3(130.0, -5.0, -8.0), 0.104, 0.030, -0.01, 0.02],
			[Vector3(0.012, 0.460, 0.180), Vector3(130.0, 5.0, 8.0), 0.104, 0.030, 0.01, 0.02],
			[Vector3(0.056, 0.454, 0.172), Vector3(132.0, 14.0, 16.0), 0.128, 0.032, 0.02, 0.02],
			[Vector3(0.114, 0.440, 0.144), Vector3(134.0, 24.0, 24.0), 0.160, 0.035, 0.03, 0.02],
		]
		for bs: Array in bang_specs:
			MB.add_mesh(
				lux_head,
				MB.build_curved_horn(float(bs[2]), float(bs[3]), 0.004, float(bs[4]), float(bs[5]), 6, 7),
				blonde_mat,
				bs[0] as Vector3,
				bs[1] as Vector3,
				Vector3(1.44, 1.0, 0.42)
			)

		# Graceful inward-curved anime cheek-framing locks (never straight outer tubes!) + royal blue temple clips
		for side: float in [-1.0, 1.0]:
			var hair_pts := PackedVector3Array([
				Vector3(side * 0.165, 0.376, 0.056),
				Vector3(side * 0.156, 0.250, 0.088),
				Vector3(side * 0.144, 0.125, 0.072),
				Vector3(side * 0.156, -0.005, 0.020),
				Vector3(side * 0.178, -0.115, -0.042),
			])
			MB.add_mesh(lux_head, MB.build_lofted_tube(hair_pts, PackedFloat32Array([0.028, 0.031, 0.028, 0.020, 0.006]), 10, true, true, Vector2(1.45, 0.46)), blonde_mat)
			MB.add_sphere(lux_head, 0.020, Vector3(side * 0.170, 0.358, 0.078), royal_blue_mat, Vector3(0.85, 1.15, 0.85))

		# Lush layered golden back locks cascading smoothly over shoulders/cape
		for b_i: int in 5:
			var bx: float = lerpf(-0.132, 0.132, float(b_i) / 4.0)
			var mid_x: float = bx * 1.15
			var b_len_y: float = -0.22 if (b_i >= 1 and b_i <= 3) else -0.15
			var back_pts := PackedVector3Array([
				Vector3(bx * 0.85, 0.415, -0.152),
				Vector3(mid_x, 0.245, -0.192),
				Vector3(mid_x * 1.04, 0.045, -0.212),
				Vector3(bx * 0.92, b_len_y, -0.230),
			])
			MB.add_mesh(lux_head, MB.build_lofted_tube(back_pts, PackedFloat32Array([0.044, 0.048, 0.042, 0.014]), 8, true, true, Vector2(1.55, 0.42)), blonde_mat)

		# Snug Forehead-Fitted Demacian Tiara (calibrated 1:1 to skull radius — ZERO floating halo!)
		MB.add_mesh(
			lux_head,
			_build_curved_plate(0.176, 0.200, 220.0, 0.030, 0.012, 16, 2, 0.006),
			gold_mat,
			Vector3(0.0, 0.405, -0.008)
		)
		MB.add_mesh(lux_head, MB.build_faceted_shard(0.114, 0.028, 4, 0.36), gold_mat, Vector3(0.0, 0.376, 0.204), Vector3(10.0, 0.0, 0.0))
		MB.add_mesh(lux_head, MB.build_faceted_shard(0.056, 0.015, 6, 0.50), sapphire_glow_mat, Vector3(0.0, 0.392, 0.216), Vector3(8.0, 0.0, 0.0))
		for side: float in [-1.0, 1.0]:
			var t_wing: ArrayMesh = MB.build_curved_horn(0.092, 0.013, 0.003, side * 0.04, -0.04, 6, 7)
			MB.add_mesh(lux_head, t_wing, gold_mat, Vector3(side * 0.040, 0.405, 0.196), Vector3(-6.0, -side * 24.0, -side * 42.0), Vector3(1.2, 1.0, 0.55))

	# --- TORSO: Demacian Battle-Mage Breastplate Corset + Visible Royal Lapels + Sleek Epaulettes ---
	if torso_root != null:
		var mantle_root := Node3D.new()
		mantle_root.name = "LuxShoulderMantle"
		torso_root.add_child(mantle_root)

		# Fitted Demacian Ivory & Royal-Blue Breastplate Corset (max front z = 0.168) + Proud Lapels & Star Clasp
		MB.add_mesh(mantle_root, _build_curved_plate(0.190, 0.140, 128.0, 0.24, 0.016, 10, 3, 0.014), ivory_mat, Vector3(0.0, 0.310, 0.012))
		MB.add_mesh(mantle_root, _build_curved_plate(0.160, 0.130, 140.0, 0.14, 0.016, 10, 2, 0.010), royal_blue_mat, Vector3(0.0, 0.135, 0.006))
		MB.add_mesh(mantle_root, _build_curved_plate(0.116, 0.112, 230.0, 0.068, 0.016, 12, 2, 0.010), ivory_mat, Vector3(0.0, 0.436, -0.010), Vector3(0.0, 180.0, 0.0))
		MB.add_mesh(mantle_root, MB.build_faceted_shard(0.092, 0.032, 6, 0.50), gold_mat, Vector3(0.0, 0.325, 0.172))
		MB.add_mesh(mantle_root, MB.build_faceted_shard(0.052, 0.018, 6, 0.50), crystal_glow_mat, Vector3(0.0, 0.345, 0.184))

		# Crisp royal-blue & gold corset V-lapel framing cleanly ON TOP of chest (z = 0.166..0.174!)
		for side: float in [-1.0, 1.0]:
			var lapel_pts := PackedVector3Array([
				Vector3(side * 0.102, 0.420, 0.128),
				Vector3(side * 0.072, 0.315, 0.168),
				Vector3(side * 0.038, 0.210, 0.172),
			])
			MB.add_mesh(mantle_root, MB.build_lofted_tube(lapel_pts, PackedFloat32Array([0.022, 0.020, 0.015]), 6), royal_blue_mat)
			var trim_pts := PackedVector3Array([
				Vector3(side * 0.120, 0.420, 0.118),
				Vector3(side * 0.088, 0.315, 0.162),
				Vector3(side * 0.052, 0.210, 0.166),
			])
			MB.add_mesh(mantle_root, MB.build_lofted_tube(trim_pts, PackedFloat32Array([0.011, 0.010, 0.008]), 5), gold_mat)

		# Sleek Snug Shoulder Caps + Golden Crest Wings (hugging deltoids cleanly, zero flat slabs!)
		var main_epaulette: ArrayMesh = MB.build_curved_plate(0.102, 0.096, 108.0, 0.095, 0.014, 8, 3, 0.020)
		var gold_wing: ArrayMesh = MB.build_wing_feather(0.135, 0.048, 0.012, 0.035)
		for side: float in [-1.0, 1.0]:
			var sh_pivot := Node3D.new()
			sh_pivot.position = Vector3(side * 0.184, 0.408, -0.010)
			sh_pivot.rotation_degrees = Vector3(-4.0, side * 94.0, 0.0)
			mantle_root.add_child(sh_pivot)
			MB.add_mesh(sh_pivot, main_epaulette, ivory_mat, Vector3.ZERO, Vector3(-26.0, 0.0, 0.0))
			MB.add_mesh(sh_pivot, gold_wing, gold_mat, Vector3(0.0, 0.018, 0.016), Vector3(-32.0, side * 10.0, 0.0))

		# Gold Belt + Layered Flared Royal-Blue & Ivory Pleated Battle Skirt!
		MB.add_mesh(mantle_root, _build_curved_plate(0.156, 0.130, 355.0, 0.056, 0.018, 16, 2, 0.005), gold_mat, Vector3(0.0, 0.038, 0.0))
		MB.add_mesh(mantle_root, MB.build_faceted_shard(0.052, 0.024, 4, 0.45), sapphire_glow_mat, Vector3(0.0, 0.018, 0.148))
		var front_peplum := MB.build_curved_plate(0.156, 0.132, 92.0, 0.33, 0.016, 8, 4, 0.072)
		MB.add_mesh(mantle_root, front_peplum, ivory_mat, Vector3(0.0, -0.16, 0.010), Vector3(-6.0, 0.0, 0.0))
		MB.add_mesh(mantle_root, MB.build_curved_plate(0.222, 0.198, 92.0, 0.036, 0.018, 8, 2, 0.008), gold_mat, Vector3(0.0, -0.31, 0.036), Vector3(-6.0, 0.0, 0.0))
		for side: float in [-1.0, 1.0]:
			var side_skirt := MB.build_curved_plate(0.168, 0.140, 112.0, 0.34, 0.016, 8, 4, 0.078)
			MB.add_mesh(mantle_root, side_skirt, royal_blue_mat, Vector3(side * 0.018, -0.165, -0.006), Vector3(4.0, side * 94.0, -side * 8.0))
			var hem_gold := MB.build_curved_plate(0.240, 0.210, 112.0, 0.034, 0.018, 8, 2, 0.008)
			MB.add_mesh(mantle_root, hem_gold, gold_mat, Vector3(side * 0.044, -0.320, -0.008), Vector3(4.0, side * 94.0, -side * 8.0))

	# --- BACK: Delicate Royal Blue-Gold Half-Cape ---
	if back_root != null:
		var cape_root := Node3D.new()
		cape_root.name = "LuxHalfCape"
		back_root.add_child(cape_root)

		MB.add_mesh(cape_root, MB.build_curved_cape(0.44, 0.74, 0.68, 0.15, -0.20), royal_blue_mat, Vector3(0.0, -0.06, -0.02))
		var hem_pts := PackedVector3Array()
		var hem_rads := PackedFloat32Array()
		for hi: int in 11:
			var tx: float = float(hi) / 10.0
			var sx: float = (tx - 0.5) * 2.0
			var hx: float = sx * 0.37
			var hy: float = 0.28 - 0.68 - 0.06
			var hz: float = -0.20 + (sx * sx) * 0.15 * 0.65 + sin(sx * PI * 3.0) * 0.032 - 0.02
			hem_pts.append(Vector3(hx, hy, hz))
			hem_rads.append(0.014)
		MB.add_mesh(cape_root, MB.build_lofted_tube(hem_pts, hem_rads, 7, true, true), gold_mat)

		var yoke_pts := PackedVector3Array([
			Vector3(-0.22, 0.18, 0.06),
			Vector3(-0.11, 0.20, -0.02),
			Vector3(0.0, 0.21, -0.04),
			Vector3(0.11, 0.20, -0.02),
			Vector3(0.22, 0.18, 0.06),
		])
		MB.add_mesh(cape_root, MB.build_lofted_tube(yoke_pts, PackedFloat32Array([0.024, 0.028, 0.030, 0.028, 0.024]), 8, true, true, Vector2(1.1, 0.65)), gold_mat)


# ==============================================================================
# 5. CYBER BLADE — Original Cyber Phantom Blade (Plasma Saber + Holo Visor + Wings)
# ==============================================================================
static func _build_cyber_blade(color: Color, sockets: Dictionary) -> void:
	var right_hand: Node3D = sockets.get("right_hand", null) as Node3D
	var head_root: Node3D = sockets.get("head", null) as Node3D
	var back_root: Node3D = sockets.get("back", null) as Node3D
	var torso_root: Node3D = sockets.get("torso", null) as Node3D

	var cyan_col: Color = color.lerp(Color(0.16, 0.90, 1.0), 0.5)
	var titanium_mat: StandardMaterial3D = MB.make_metal_mat(
		Color(0.20, 0.24, 0.32), 0.88, 0.20, Color(-1.0, 0.0, 0.0), 0.0, 0.014
	)
	var dark_ti_mat: StandardMaterial3D = MB.make_metal_mat(
		Color(0.11, 0.13, 0.19), 0.85, 0.26, Color(-1.0, 0.0, 0.0), 0.0, 0.014
	)
	var cyber_aura_mat: ShaderMaterial = MB.make_aura_mat(
		cyan_col, Color(0.86, 0.99, 1.0), 0.82, 2.2, 3.2, 5.0
	)
	var scarf_navy_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.08, 0.12, 0.22), Color(0.26, 0.42, 0.68), 0.34, 0.014
	)
	var cyan_glow_mat: StandardMaterial3D = MB.make_glow_mat(
		Color(0.62, 0.98, 1.0), 3.0, 0.96, 0.0
	)

	# --- RIGHT HAND: Neon Plasma Saber (.glb, preserving native cyan emission!) ---
	if right_hand != null:
		var saber_root := Node3D.new()
		saber_root.name = "CyberPlasmaSaber"
		right_hand.add_child(saber_root)

		var saber_glb := MB.instantiate_weapon_glb("res://assets/models/weapons/blade_cyber_plasma.glb", false)
		if saber_glb != null:
			saber_glb.rotation_degrees = Vector3(90.0, 0.0, 0.0)
			saber_root.add_child(saber_glb)

	# --- HEAD: Sleek Cyber Forehead Band + Ear-Comm Antennae (Face cleanly visible!) ---
	if head_root != null:
		var visor_root := Node3D.new()
		visor_root.name = "CyberHoloVisor"
		head_root.add_child(visor_root)

		var hair_mat: ShaderMaterial = MB.make_toon_mat(
			Color(0.09, 0.13, 0.24), Color(0.32, 0.56, 0.88), 0.40, 0.014
		)
		MB.add_mesh(
			visor_root,
			MB.build_band_ring(0.184, 0.168, 0.088, 0.022, 18),
			hair_mat,
			Vector3(0.0, 0.456, -0.012),
			Vector3(0.0, 0.0, 0.0),
			Vector3(0.95, 1.0, 1.12)
		)
		MB.add_sphere(visor_root, 0.155, Vector3(0.0, 0.468, -0.016), hair_mat, Vector3(1.06, 0.52, 1.16))

		# Sleek dark-titanium wrap-around tactical forehead band above brows (y = 0.415)
		var frame_ring: ArrayMesh = MB.build_band_ring(0.194, 0.192, 0.036, 0.012, 24)
		MB.add_mesh(
			visor_root, frame_ring, titanium_mat,
			Vector3(0.0, 0.415, -0.008), Vector3(-6.0, 0.0, 0.0),
			Vector3(0.94, 1.0, 1.12)
		)

		# Sleek cyan brow accent bar above eyes (zero eye occlusion)
		var brow_rim: ArrayMesh = _build_curved_plate(0.198, 0.214, 128.0, 0.016, 0.012, 14, 2, 0.005)
		MB.add_mesh(visor_root, brow_rim, cyan_glow_mat, Vector3(0.0, 0.415, 0.004))

		# Side ear-comm pods + crisp tactical micro-antennae framing ears
		for side: float in [-1.0, 1.0]:
			MB.add_cyl(
				visor_root, 0.038, 0.038, 0.030,
				Vector3(side * 0.195, 0.275, -0.005), dark_ti_mat, Vector3(0.0, 0.0, 90.0), 12
			)
			MB.add_torus(
				visor_root, 0.020, 0.030,
				Vector3(side * 0.210, 0.275, -0.005), cyan_glow_mat, Vector3(0.0, 0.0, 90.0)
			)
			var antenna: ArrayMesh = MB.build_curved_horn(0.16, 0.011, 0.003, side * 0.02, -0.05, 5, 6)
			MB.add_mesh(
				visor_root, antenna, titanium_mat,
				Vector3(side * 0.200, 0.305, -0.015), Vector3(-24.0, 0.0, -side * 10.0)
			)

	# --- TORSO: High-Tech Cyber Scarf Collar + Angular Neon-Trimmed Shoulder Fin Pins ---
	if torso_root != null:
		var torso_cyber := Node3D.new()
		torso_cyber.name = "CyberScarfAndFins"
		torso_root.add_child(torso_cyber)

		MB.add_mesh(
			torso_cyber,
			MB.build_band_ring(0.140, 0.132, 0.072, 0.018, 20),
			scarf_navy_mat,
			Vector3(0.0, 0.456, -0.012)
		)
		MB.add_mesh(
			torso_cyber,
			MB.build_band_ring(0.144, 0.142, 0.014, 0.007, 20),
			cyan_glow_mat,
			Vector3(0.0, 0.486, -0.012)
		)

		var fin_body: ArrayMesh = MB.build_wing_feather(0.175, 0.068, 0.018, 0.02)
		var fin_edge: ArrayMesh = MB.build_wing_feather(0.185, 0.022, 0.009, 0.02)
		for side: float in [-1.0, 1.0]:
			var fin_piv := Node3D.new()
			fin_piv.position = Vector3(side * 0.215, 0.448, -0.015)
			fin_piv.rotation_degrees = Vector3(0.0, side * 96.0, 0.0)
			torso_cyber.add_child(fin_piv)

			MB.add_mesh(fin_piv, fin_body, titanium_mat, Vector3.ZERO, Vector3(-24.0, 0.0, 0.0))
			MB.add_mesh(fin_piv, fin_edge, cyan_glow_mat, Vector3(0.0, 0.016, 0.008), Vector3(-24.0, 0.0, 0.0))

	# --- BACK: Twin Flowing Neon Cyber Scarf Tails + Swept-Back Thruster Wings ---
	if back_root != null:
		var wings_root := Node3D.new()
		wings_root.name = "CyberThrusterWings"
		back_root.add_child(wings_root)

		for side: float in [-1.0, 1.0]:
			var tail_pts := PackedVector3Array([
				Vector3(side * 0.08, 0.14, 0.02),
				Vector3(side * 0.16, 0.08, -0.14),
				Vector3(side * 0.22, -0.02, -0.32),
				Vector3(side * 0.26, -0.12, -0.48),
			])
			var tail_rads := PackedFloat32Array([0.024, 0.028, 0.022, 0.008])
			MB.add_mesh(
				wings_root,
				MB.build_lofted_tube(tail_pts, tail_rads, 7, true, true, Vector2(1.5, 0.36)),
				scarf_navy_mat
			)
			MB.add_sphere(wings_root, 0.014, Vector3(side * 0.255, -0.115, -0.475), cyan_glow_mat)

		# Dark-titanium hexagonal dorsal thruster pack
		MB.add_cyl(
			wings_root, 0.135, 0.105, 0.36,
			Vector3(0.0, 0.04, -0.06), dark_ti_mat, Vector3(8.0, 0.0, 0.0), 6
		).scale = Vector3(1.18, 1.0, 0.68)

		# Glowing cyan reactor ring on dorsal core
		MB.add_torus(
			wings_root, 0.056, 0.078,
			Vector3(0.0, 0.06, -0.148), cyan_glow_mat, Vector3(98.0, 0.0, 0.0)
		)
		MB.add_sphere(
			wings_root, 0.044, Vector3(0.0, 0.06, -0.136),
			cyber_aura_mat, Vector3(1.0, 1.0, 0.65)
		)

		# Twin lower thruster nozzles + cyan jet exhaust cones
		var jet_cone: ArrayMesh = MB.build_faceted_shard(0.24, 0.036, 6, 0.18)
		for side: float in [-1.0, 1.0]:
			MB.add_cyl(
				wings_root, 0.034, 0.044, 0.11,
				Vector3(side * 0.095, -0.14, -0.09), titanium_mat,
				Vector3(-22.0, 0.0, side * 14.0), 10
			)
			MB.add_mesh(
				wings_root, jet_cone, cyber_aura_mat,
				Vector3(side * 0.11, -0.18, -0.11), Vector3(158.0, 0.0, -side * 14.0)
			)

		# 4 Angled Sharp Glowing Cyan Energy Wing-Blades (2 primary upper + 2 secondary lower)
		var spar_mesh: ArrayMesh = MB.build_wing_feather(0.42, 0.105, 0.032, 0.04)
		var upper_wing_mesh: ArrayMesh = MB.build_wing_feather(1.08, 0.21, 0.024, 0.14)
		var lower_wing_mesh: ArrayMesh = MB.build_wing_feather(0.76, 0.155, 0.020, 0.09)

		for side: float in [-1.0, 1.0]:
			# Upper primary swept-back energy wing
			var up_pivot := Node3D.new()
			up_pivot.position = Vector3(side * 0.11, 0.12, -0.08)
			up_pivot.rotation_degrees = Vector3(0.0, side * 122.0, 0.0)
			wings_root.add_child(up_pivot)

			MB.add_mesh(up_pivot, spar_mesh, titanium_mat, Vector3.ZERO, Vector3(-28.0, 0.0, 0.0))
			MB.add_mesh(up_pivot, upper_wing_mesh, cyber_aura_mat, Vector3(0.0, 0.02, 0.10), Vector3(-28.0, 0.0, 0.0))

			# Lower secondary sleek energy wing-blade
			var lo_pivot := Node3D.new()
			lo_pivot.position = Vector3(side * 0.10, -0.01, -0.08)
			lo_pivot.rotation_degrees = Vector3(0.0, side * 126.0, 0.0)
			wings_root.add_child(lo_pivot)

			MB.add_mesh(lo_pivot, spar_mesh, dark_ti_mat, Vector3.ZERO, Vector3(10.0, 0.0, 0.0), Vector3(0.75, 0.72, 0.65))
			MB.add_mesh(lo_pivot, lower_wing_mesh, cyber_aura_mat, Vector3(0.0, 0.0, 0.08), Vector3(12.0, 0.0, 0.0))


# ==============================================================================
# HELPER: Closed Sculpted Curved Armor Plate / Visor Arc (Outward CW Normals)
# ==============================================================================
static func _build_curved_plate(
	radius_x: float,
	radius_z: float,
	arc_deg: float,
	height: float,
	thickness: float,
	segs_u: int = 12,
	segs_v: int = 4,
	dome: float = 0.022
) -> ArrayMesh:
	var ckey := "lol_plate:%.4f:%.4f:%.2f:%.4f:%.4f:%d:%d:%.4f" % [radius_x, radius_z, arc_deg, height, thickness, segs_u, segs_v, dome]
	if MB._proc_mesh_cache.has(ckey):
		return MB._proc_mesh_cache[ckey]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var half_arc: float = deg_to_rad(arc_deg * 0.5)
	var hh: float = height * 0.5
	var ht: float = thickness * 0.5
	var outer_grid: Array = []
	var inner_grid: Array = []

	for iv: int in segs_v + 1:
		var tv: float = float(iv) / float(segs_v) # 0 = top, 1 = bottom
		var y: float = lerpf(hh, -hh, tv)
		# Gentle vertical dome curvature so plates wrap organically instead of looking flat
		var bulge: float = sin(tv * PI) * dome
		var o_row := PackedVector3Array()
		var i_row := PackedVector3Array()
		for iu: int in segs_u + 1:
			var tu: float = float(iu) / float(segs_u)
			var ang: float = lerpf(-half_arc, half_arc, tu)
			var s_a: float = sin(ang)
			var c_a: float = cos(ang)
			var rx_o: float = radius_x + ht + bulge
			var rz_o: float = radius_z + ht + bulge
			var rx_i: float = maxf(0.005, radius_x - ht + bulge)
			var rz_i: float = maxf(0.005, radius_z - ht + bulge)
			o_row.append(Vector3(s_a * rx_o, y, c_a * rz_o))
			i_row.append(Vector3(s_a * rx_i, y, c_a * rz_i))
		outer_grid.append(o_row)
		inner_grid.append(i_row)

	# Outer & inner curved surfaces (CW outward normals)
	for iv: int in segs_v:
		var v0: float = float(iv) / float(segs_v)
		var v1: float = float(iv + 1) / float(segs_v)
		var o0: PackedVector3Array = outer_grid[iv]
		var o1: PackedVector3Array = outer_grid[iv + 1]
		var i0: PackedVector3Array = inner_grid[iv]
		var i1: PackedVector3Array = inner_grid[iv + 1]
		for iu: int in segs_u:
			var u0: float = float(iu) / float(segs_u)
			var u1: float = float(iu + 1) / float(segs_u)
			# Outer surface (normal outward +Z)
			st.set_uv(Vector2(u0, v0)); st.add_vertex(o0[iu])
			st.set_uv(Vector2(u1, v0)); st.add_vertex(o0[iu + 1])
			st.set_uv(Vector2(u1, v1)); st.add_vertex(o1[iu + 1])
			st.set_uv(Vector2(u0, v0)); st.add_vertex(o0[iu])
			st.set_uv(Vector2(u1, v1)); st.add_vertex(o1[iu + 1])
			st.set_uv(Vector2(u0, v1)); st.add_vertex(o1[iu])
			# Inner surface (normal inward -Z)
			st.set_uv(Vector2(u0, v0)); st.add_vertex(i0[iu])
			st.set_uv(Vector2(u1, v1)); st.add_vertex(i1[iu + 1])
			st.set_uv(Vector2(u1, v0)); st.add_vertex(i0[iu + 1])
			st.set_uv(Vector2(u0, v0)); st.add_vertex(i0[iu])
			st.set_uv(Vector2(u0, v1)); st.add_vertex(i1[iu])
			st.set_uv(Vector2(u1, v1)); st.add_vertex(i1[iu + 1])

	# Top & bottom stitched thickness rim caps
	var o_top: PackedVector3Array = outer_grid[0]
	var i_top: PackedVector3Array = inner_grid[0]
	var o_bot: PackedVector3Array = outer_grid[segs_v]
	var i_bot: PackedVector3Array = inner_grid[segs_v]
	for iu: int in segs_u:
		var u0: float = float(iu) / float(segs_u)
		var u1: float = float(iu + 1) / float(segs_u)
		# Top cap (+Y)
		st.set_uv(Vector2(u0, 0.0)); st.add_vertex(i_top[iu])
		st.set_uv(Vector2(u1, 0.0)); st.add_vertex(i_top[iu + 1])
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(o_top[iu + 1])
		st.set_uv(Vector2(u0, 0.0)); st.add_vertex(i_top[iu])
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(o_top[iu + 1])
		st.set_uv(Vector2(u0, 1.0)); st.add_vertex(o_top[iu])
		# Bottom cap (-Y)
		st.set_uv(Vector2(u0, 0.0)); st.add_vertex(o_bot[iu])
		st.set_uv(Vector2(u1, 0.0)); st.add_vertex(o_bot[iu + 1])
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(i_bot[iu + 1])
		st.set_uv(Vector2(u0, 0.0)); st.add_vertex(o_bot[iu])
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(i_bot[iu + 1])
		st.set_uv(Vector2(u0, 1.0)); st.add_vertex(i_bot[iu])

	# Left & right stitched thickness rim caps
	for iv: int in segs_v:
		var v0: float = float(iv) / float(segs_v)
		var v1: float = float(iv + 1) / float(segs_v)
		var o0: PackedVector3Array = outer_grid[iv]
		var o1: PackedVector3Array = outer_grid[iv + 1]
		var i0: PackedVector3Array = inner_grid[iv]
		var i1: PackedVector3Array = inner_grid[iv + 1]
		# Left rim (-X)
		st.set_uv(Vector2(0.0, v0)); st.add_vertex(i0[0])
		st.set_uv(Vector2(1.0, v0)); st.add_vertex(o0[0])
		st.set_uv(Vector2(1.0, v1)); st.add_vertex(o1[0])
		st.set_uv(Vector2(0.0, v0)); st.add_vertex(i0[0])
		st.set_uv(Vector2(1.0, v1)); st.add_vertex(o1[0])
		st.set_uv(Vector2(0.0, v1)); st.add_vertex(i1[0])
		# Right rim (+X)
		st.set_uv(Vector2(0.0, v0)); st.add_vertex(o0[segs_u])
		st.set_uv(Vector2(1.0, v0)); st.add_vertex(i0[segs_u])
		st.set_uv(Vector2(1.0, v1)); st.add_vertex(i1[segs_u])
		st.set_uv(Vector2(0.0, v0)); st.add_vertex(o0[segs_u])
		st.set_uv(Vector2(1.0, v1)); st.add_vertex(i1[segs_u])
		st.set_uv(Vector2(0.0, v1)); st.add_vertex(o1[segs_u])

	st.generate_normals()
	var m_res := st.commit()
	MB._proc_mesh_cache[ckey] = m_res
	return m_res
