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
# 1. YASUO — The Unforgiven (Ionian Wind Katana + High Spiky Topknot + Pauldron)
# ==============================================================================
static func _build_yasuo(color: Color, sockets: Dictionary) -> void:
	var right_hand: Node3D = sockets.get("right_hand", null) as Node3D
	var head_root: Node3D = sockets.get("head", null) as Node3D
	var back_root: Node3D = sockets.get("back", null) as Node3D
	var torso_root: Node3D = sockets.get("torso", null) as Node3D

	var wind_col: Color = color.lerp(Color(0.24, 0.88, 1.0), 0.5)
	var steel_mat: StandardMaterial3D = MB.make_metal_mat(
		Color(0.86, 0.92, 0.97), 0.92, 0.14, wind_col, 0.16, 0.013
	)
	var brass_mat: StandardMaterial3D = MB.make_metal_mat(
		Color(0.82, 0.64, 0.24), 0.86, 0.22, Color(-1.0, 0.0, 0.0), 0.0, 0.012
	)
	var cobalt_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.14, 0.30, 0.62), Color(0.48, 0.78, 1.0), 0.42, 0.016
	)
	var dark_navy_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.09, 0.14, 0.26), Color(0.32, 0.52, 0.78), 0.34, 0.015
	)
	var ivory_cloth_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.90, 0.93, 0.96), Color(0.74, 0.92, 1.0), 0.32, 0.014
	)
	var hair_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.11, 0.13, 0.19), Color(0.38, 0.54, 0.76), 0.36, 0.016
	)
	var wind_aura_mat: ShaderMaterial = MB.make_aura_mat(
		wind_col, Color(0.88, 0.99, 1.0), 0.48, 1.55, 2.6, 4.4
	)

	# --- RIGHT HAND: Ionian Wind-Forged Katana (.glb) + Swirling Wind Ribbon ---
	if right_hand != null:
		var katana_root := Node3D.new()
		katana_root.name = "YasuoKatana"
		right_hand.add_child(katana_root)

		var yasuo_glb := MB.instantiate_weapon_glb("res://assets/models/weapons/katana_yasuo_wind.glb", true, Color(1.0, 1.0, 1.0))
		if yasuo_glb != null:
			yasuo_glb.rotation_degrees = Vector3(90.0, 0.0, 0.0)
			katana_root.add_child(yasuo_glb)

		# Delicate curling wind ribbon spiraling lightly around the 1.28m katana blade
		var wind_pts := PackedVector3Array()
		var wind_rads := PackedFloat32Array()
		for si: int in 14:
			var t: float = float(si) / 13.0
			var ang: float = t * TAU * 1.45
			var rad: float = lerpf(0.038, 0.062, sin(t * PI))
			var z_pos: float = 0.22 + t * 0.96
			wind_pts.append(Vector3(cos(ang) * rad, sin(ang) * rad * 0.85, z_pos))
			wind_rads.append(lerpf(0.003, 0.011, sin(t * PI)))
		var wind_coil: ArrayMesh = MB.build_lofted_tube(wind_pts, wind_rads, 8, true, true)
		MB.add_mesh(katana_root, wind_coil, wind_aura_mat)

	# --- HEAD: Fitted Dark Hair Crown + Lush High Ponytail Topknot + Windswept Bangs ---
	if head_root != null:
		MB.add_mesh(
			head_root,
			MB.build_band_ring(0.184, 0.168, 0.088, 0.024, 18),
			hair_mat,
			Vector3(0.0, 0.452, -0.014),
			Vector3(0.0, 0.0, 0.0),
			Vector3(0.95, 1.0, 1.12)
		)
		MB.add_sphere(head_root, 0.156, Vector3(0.0, 0.464, -0.018), hair_mat, Vector3(1.06, 0.54, 1.16))
		for side: float in [-1.0, 1.0]:
			MB.add_mesh(
				head_root,
				MB.build_curved_horn(0.22, 0.032, 0.005, side * 0.05, 0.03, 7, 8),
				hair_mat,
				Vector3(side * 0.162, 0.395, 0.085),
				Vector3(156.0, side * 14.0, side * 16.0)
			)

		var topknot_root := Node3D.new()
		topknot_root.name = "YasuoTopknot"
		topknot_root.position = Vector3(0.0, 0.485, -0.085)
		head_root.add_child(topknot_root)

		# Metallic brass hair cuff + dark inner band
		var cuff_mesh: ArrayMesh = MB.build_band_ring(0.058, 0.058, 0.072, 0.014, 18)
		MB.add_mesh(topknot_root, cuff_mesh, brass_mat, Vector3(0.0, 0.015, 0.0), Vector3(-42.0, 0.0, 0.0))
		MB.add_torus(
			topknot_root, 0.056, 0.074,
			Vector3(0.0, 0.042, -0.022), brass_mat, Vector3(-42.0, 0.0, 0.0)
		)
		# Voluminous dark hair root mound inside cuff
		MB.add_sphere(topknot_root, 0.076, Vector3(0.0, 0.030, -0.015), hair_mat, Vector3(1.02, 1.08, 1.05))

		# Lush Sweeping Curved Jagged Ponytail Locks arching smoothly back & down
		var main_plume: ArrayMesh = MB.build_curved_horn(0.56, 0.076, 0.010, 0.02, -0.26, 9, 10)
		MB.add_mesh(topknot_root, main_plume, hair_mat, Vector3(0.0, 0.038, -0.02), Vector3(-48.0, 0.0, 0.0))

		var upper_l: ArrayMesh = MB.build_curved_horn(0.48, 0.062, 0.009, -0.12, -0.22, 8, 9)
		MB.add_mesh(topknot_root, upper_l, hair_mat, Vector3(-0.022, 0.032, -0.026), Vector3(-52.0, 12.0, 10.0))

		var upper_r: ArrayMesh = MB.build_curved_horn(0.48, 0.062, 0.009, 0.12, -0.22, 8, 9)
		MB.add_mesh(topknot_root, upper_r, hair_mat, Vector3(0.022, 0.032, -0.026), Vector3(-52.0, -12.0, -10.0))

		var lower_l: ArrayMesh = MB.build_curved_horn(0.42, 0.052, 0.008, -0.14, -0.20, 7, 8)
		MB.add_mesh(topknot_root, lower_l, hair_mat, Vector3(-0.028, 0.018, -0.042), Vector3(-72.0, 16.0, 14.0))

		var lower_r: ArrayMesh = MB.build_curved_horn(0.42, 0.052, 0.008, 0.14, -0.20, 7, 8)
		MB.add_mesh(topknot_root, lower_r, hair_mat, Vector3(0.028, 0.018, -0.042), Vector3(-72.0, -16.0, -14.0))

		# Two swept-back side wisps for extra ponytail silhouette fullness
		var wisp_l: ArrayMesh = MB.build_curved_horn(0.32, 0.040, 0.006, -0.08, -0.16, 6, 8)
		MB.add_mesh(topknot_root, wisp_l, hair_mat, Vector3(-0.016, 0.042, -0.012), Vector3(-36.0, 8.0, 14.0))
		var wisp_r: ArrayMesh = MB.build_curved_horn(0.30, 0.038, 0.006, 0.08, -0.16, 6, 8)
		MB.add_mesh(topknot_root, wisp_r, hair_mat, Vector3(0.016, 0.042, -0.012), Vector3(-36.0, -8.0, -14.0))

	# --- TORSO: Sculpted Left Shoulder GLB Pauldron (+X) + Chest Harness + Wind Collar ---
	if torso_root != null:
		var pauldron_root := Node3D.new()
		pauldron_root.name = "YasuoPauldron"
		pauldron_root.position = Vector3(0.186, 0.430, -0.015)
		pauldron_root.scale = Vector3.ONE * 1.05
		torso_root.add_child(pauldron_root)

		var pauldron_glb := MB.instantiate_weapon_glb("res://assets/models/weapons/pauldron_yasuo.glb", false)
		if pauldron_glb != null:
			pauldron_root.add_child(pauldron_glb)

		# Diagonal Ionian harness leather strap from LEFT shoulder (+X) across chest to RIGHT hip (-X)
		var strap_pts := PackedVector3Array([
			Vector3(0.195, 0.44, 0.04),
			Vector3(0.110, 0.34, 0.168),
			Vector3(-0.015, 0.21, 0.178),
			Vector3(-0.132, 0.08, 0.160),
			Vector3(-0.175, 0.02, 0.04),
		])
		var strap_rads := PackedFloat32Array([0.019, 0.020, 0.020, 0.019, 0.018])
		var strap_mesh: ArrayMesh = MB.build_lofted_tube(
			strap_pts, strap_rads, 8, true, true, Vector2(1.4, 0.42)
		)
		MB.add_mesh(torso_root, strap_mesh, dark_navy_mat)

		# Sleek Ionian wind-collar scarf wrap seated cleanly at base of neck
		var collar_mesh: ArrayMesh = MB.build_band_ring(0.106, 0.102, 0.044, 0.010, 22)
		MB.add_mesh(torso_root, collar_mesh, ivory_cloth_mat, Vector3(0.0, 0.432, -0.012))

	# --- BACK: Flowing Blue-White Wind Sash Trailing Behind ---
	if back_root != null:
		var sash_root := Node3D.new()
		sash_root.name = "YasuoWindSash"
		back_root.add_child(sash_root)

		# Primary billowing Ionian blue sash ribbon
		var blue_pts := PackedVector3Array([
			Vector3(-0.06, 0.14, 0.02),
			Vector3(-0.14, 0.08, -0.18),
			Vector3(-0.22, -0.05, -0.44),
			Vector3(-0.14, -0.18, -0.72),
			Vector3(-0.24, -0.26, -0.98),
		])
		var blue_rads := PackedFloat32Array([0.042, 0.056, 0.062, 0.052, 0.016])
		var blue_sash: ArrayMesh = MB.build_lofted_tube(
			blue_pts, blue_rads, 10, true, true, Vector2(2.4, 0.28)
		)
		MB.add_mesh(sash_root, blue_sash, cobalt_mat)

		# Secondary ivory-white wind cloth tail weaving opposite
		var white_pts := PackedVector3Array([
			Vector3(0.05, 0.15, 0.02),
			Vector3(0.16, 0.11, -0.20),
			Vector3(0.24, 0.02, -0.48),
			Vector3(0.16, -0.08, -0.78),
			Vector3(0.28, -0.14, -1.06),
		])
		var white_rads := PackedFloat32Array([0.036, 0.048, 0.054, 0.044, 0.012])
		var white_sash: ArrayMesh = MB.build_lofted_tube(
			white_pts, white_rads, 10, true, true, Vector2(2.2, 0.26)
		)
		MB.add_mesh(sash_root, white_sash, ivory_cloth_mat)

		# Trailing translucent cyan wind-stream curls off the sash
		var gust_l: ArrayMesh = MB.build_curved_horn(0.62, 0.030, 0.005, -0.14, -0.18, 8, 8)
		MB.add_mesh(sash_root, gust_l, wind_aura_mat, Vector3(-0.14, 0.04, -0.24), Vector3(-78.0, 12.0, 0.0))
		var gust_r: ArrayMesh = MB.build_curved_horn(0.56, 0.026, 0.004, 0.15, -0.16, 8, 8)
		MB.add_mesh(sash_root, gust_r, wind_aura_mat, Vector3(0.14, 0.08, -0.26), Vector3(-84.0, -14.0, 0.0))


# ==============================================================================
# 2. LEE SIN — The Blind Monk (Crimson Blindfold + Linen Wraps + Dragon Chi + Beads)
# ==============================================================================
static func _build_leesin(color: Color, sockets: Dictionary) -> void:
	var left_hand: Node3D = sockets.get("left_hand", null) as Node3D
	var right_hand: Node3D = sockets.get("right_hand", null) as Node3D
	var head_root: Node3D = sockets.get("head", null) as Node3D
	var torso_root: Node3D = sockets.get("torso", null) as Node3D

	var chi_col: Color = color.lerp(Color(1.0, 0.50, 0.10), 0.5)
	var crimson_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.76, 0.11, 0.14), Color(1.0, 0.44, 0.34), 0.36, 0.016
	)
	var dark_red_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.46, 0.06, 0.08), Color(0.84, 0.26, 0.22), 0.30, 0.014
	)
	var linen_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.92, 0.87, 0.76), Color(1.0, 0.96, 0.86), 0.28, 0.013
	)
	var braid_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.11, 0.09, 0.10), Color(0.36, 0.28, 0.26), 0.30, 0.015
	)
	var bead_mat: StandardMaterial3D = MB.make_metal_mat(
		Color(0.96, 0.62, 0.14), 0.38, 0.16, Color(1.0, 0.48, 0.08), 0.32, 0.013
	)
	var chi_aura_mat: ShaderMaterial = MB.make_aura_mat(
		chi_col, Color(1.0, 0.95, 0.48), 0.78, 2.0, 2.8, 5.2
	)
	var chi_glow_mat: StandardMaterial3D = MB.make_glow_mat(
		Color(1.0, 0.78, 0.22), 2.4, 0.90, 0.0
	)

	# --- HEAD: Wraparound Side/Back Crimson Blindfold Strap (no front occlusion over face_leesin.png!) + Flowing Tails + Braided Ponytail ---
	if head_root != null:
		var blindfold_root := Node3D.new()
		blindfold_root.name = "LeeSinHead"
		head_root.add_child(blindfold_root)

		# Side-and-rear blindfold strap hugging temples -> back knot cleanly without occluding painted front blindfold
		var strap_pts := PackedVector3Array([
			Vector3(-0.148, 0.305, 0.125),
			Vector3(-0.184, 0.308, 0.020),
			Vector3(-0.168, 0.310, -0.145),
			Vector3(0.0, 0.305, -0.245),
			Vector3(0.168, 0.310, -0.145),
			Vector3(0.184, 0.308, 0.020),
			Vector3(0.148, 0.305, 0.125),
		])
		var strap_rads := PackedFloat32Array([0.016, 0.026, 0.030, 0.034, 0.030, 0.026, 0.016])
		MB.add_mesh(
			blindfold_root,
			MB.build_lofted_tube(strap_pts, strap_rads, 8, true, true, Vector2(0.85, 1.45)),
			crimson_mat
		)

		# Tied cloth knot at back of head
		MB.add_sphere(
			blindfold_root, 0.056, Vector3(0.0, 0.305, -0.278),
			crimson_mat, Vector3(1.15, 0.88, 0.82)
		)

		# Two long dynamic flowing crimson cloth tails streaming backward
		var tail_l_pts := PackedVector3Array([
			Vector3(-0.02, 0.305, -0.28),
			Vector3(-0.10, 0.28, -0.46),
			Vector3(-0.20, 0.21, -0.68),
			Vector3(-0.14, 0.13, -0.90),
			Vector3(-0.24, 0.07, -1.08),
		])
		var tail_rads := PackedFloat32Array([0.028, 0.036, 0.042, 0.036, 0.012])
		var tail_l: ArrayMesh = MB.build_lofted_tube(
			tail_l_pts, tail_rads, 10, true, true, Vector2(2.2, 0.34)
		)
		MB.add_mesh(blindfold_root, tail_l, crimson_mat)

		var tail_r_pts := PackedVector3Array([
			Vector3(0.02, 0.305, -0.28),
			Vector3(0.11, 0.33, -0.45),
			Vector3(0.22, 0.29, -0.66),
			Vector3(0.17, 0.21, -0.88),
			Vector3(0.27, 0.16, -1.05),
		])
		var tail_r: ArrayMesh = MB.build_lofted_tube(
			tail_r_pts, tail_rads, 10, true, true, Vector2(2.2, 0.34)
		)
		MB.add_mesh(blindfold_root, tail_r, crimson_mat)

		# Dark martial-arts topknot braid rising from upper back crown
		var tie_mesh: ArrayMesh = MB.build_band_ring(0.054, 0.054, 0.048, 0.015, 16)
		MB.add_mesh(
			blindfold_root, tie_mesh, crimson_mat,
			Vector3(0.0, 0.51, -0.14), Vector3(-38.0, 0.0, 0.0)
		)
		var braid_pts := PackedVector3Array([
			Vector3(0.0, 0.51, -0.14),
			Vector3(0.0, 0.53, -0.26),
			Vector3(0.0, 0.44, -0.37),
			Vector3(0.0, 0.28, -0.42),
			Vector3(0.0, 0.10, -0.44),
			Vector3(0.0, -0.06, -0.41),
		])
		var braid_rads := PackedFloat32Array([0.052, 0.046, 0.042, 0.036, 0.026, 0.010])
		var braid_mesh: ArrayMesh = MB.build_lofted_tube(braid_pts, braid_rads, 10, true, true)
		MB.add_mesh(blindfold_root, braid_mesh, braid_mat)

		# Woven braid segmentation spheres along the braid for authentic braided silhouette
		for bi: int in 4:
			var bp: Vector3 = braid_pts[bi + 1].lerp(braid_pts[bi + 2], 0.5)
			var br: float = lerpf(0.048, 0.030, float(bi) / 3.0)
			MB.add_sphere(blindfold_root, br, bp, braid_mat, Vector3(1.12, 0.92, 0.96))
		# Small crimson tip tie + hair tuft
		MB.add_torus(
			blindfold_root, 0.016, 0.028,
			Vector3(0.0, 0.08, -0.435), crimson_mat, Vector3(8.0, 0.0, 0.0)
		)

	# --- HANDS: Slim Athletic Forearm/Knuckle Linen Taping + Subtle Golden Dragon Chi Ring ---
	var hands: Array = [left_hand, right_hand]
	for hi: int in hands.size():
		var hand_node: Node3D = hands[hi] as Node3D
		if hand_node == null:
			continue
		var side: float = -1.0 if hi == 0 else 1.0
		var wrap_root := Node3D.new()
		wrap_root.name = "LeeSinHandWrap"
		hand_node.add_child(wrap_root)

		# 3 sleek slimmed forearm linen tape wraps hugging wrist (y = -0.15..-0.05)
		var wrap_heights: Array[float] = [-0.155, -0.105, -0.055]
		var wrap_tilts: Array[float] = [6.0, -7.0, 5.0]
		for wi: int in 3:
			var r_wrap: float = 0.048 - float(wi) * 0.0015
			var ring_mesh: ArrayMesh = MB.build_band_ring(r_wrap, r_wrap * 0.97, 0.024, 0.006, 14)
			MB.add_mesh(
				wrap_root, ring_mesh, linen_mat,
				Vector3(0.0, wrap_heights[wi], -0.018),
				Vector3(wrap_tilts[wi], 0.0, side * wrap_tilts[wi])
			)
		# Sleek slim palm/knuckle bandage taping strap leaving bare tanned fingers visible
		var palm_tape: ArrayMesh = MB.build_band_ring(0.049, 0.047, 0.024, 0.005, 14)
		MB.add_mesh(
			wrap_root, palm_tape, linen_mat,
			Vector3(0.0, -0.012, 0.008), Vector3(82.0, 0.0, side * 6.0)
		)
		# Slim trailing bandage ribbon end fluttering off outer wrist
		var end_pts := PackedVector3Array([
			Vector3(side * 0.048, -0.10, -0.020),
			Vector3(side * 0.088, -0.14, -0.075),
			Vector3(side * 0.112, -0.19, -0.135),
			Vector3(side * 0.095, -0.24, -0.180),
		])
		var end_rads := PackedFloat32Array([0.009, 0.010, 0.008, 0.003])
		var loose_end: ArrayMesh = MB.build_lofted_tube(
			end_pts, end_rads, 6, true, true, Vector2(1.8, 0.32)
		)
		MB.add_mesh(wrap_root, loose_end, linen_mat)

		# Sleek Golden Dragon Chi Ring orbiting wrist + subtle tapered flame arcs
		MB.add_torus(
			wrap_root, 0.052, 0.060,
			Vector3(0.0, -0.085, -0.018), chi_glow_mat, Vector3(12.0, 0.0, side * 14.0)
		)
		for fi: int in 2:
			var fang: float = float(fi) * PI + side * 0.45
			var wisp_mesh: ArrayMesh = MB.build_curved_horn(
				0.18 + float(fi) * 0.025, 0.018, 0.003,
				side * 0.06 * cos(fang), -0.06, 7, 7
			)
			MB.add_mesh(
				wrap_root, wisp_mesh, chi_aura_mat,
				Vector3(cos(fang) * 0.052, -0.085, -0.018 + sin(fang) * 0.052),
				Vector3(-135.0 + 14.0 * sin(fang), rad_to_deg(fang), -side * 18.0)
			)

	# --- TORSO: Iconic Golden Prayer Bead Necklace + Crimson & Gold Martial Waist Sash ---
	if torso_root != null:
		var gold_sash_mat: ShaderMaterial = MB.make_toon_mat(
			Color(0.92, 0.72, 0.18), Color(1.0, 0.92, 0.50), 0.38, 0.013
		)
		var sash_root := Node3D.new()
		sash_root.name = "LeeSinWaistSash"
		torso_root.add_child(sash_root)
		MB.add_mesh(sash_root, MB.build_band_ring(0.204, 0.188, 0.115, 0.018, 22), crimson_mat, Vector3(0.0, 0.04, 0.0))
		MB.add_mesh(sash_root, MB.build_band_ring(0.208, 0.194, 0.034, 0.020, 22), gold_sash_mat, Vector3(0.0, 0.065, 0.0))

		var beads_root := Node3D.new()
		beads_root.name = "LeeSinPrayerBeads"
		torso_root.add_child(beads_root)

		var bead_count: int = 12
		var cord_pts := PackedVector3Array()
		var cord_rads := PackedFloat32Array()
		for bi: int in bead_count:
			var ang: float = (float(bi) / float(bead_count)) * TAU
			var sx: float = sin(ang)
			var cz: float = cos(ang) # +1 at front chest, -1 at back neck
			var bx: float = sx * 0.195
			var bz: float = cz * 0.195 + 0.028
			# Draped oval: dips lower on front chest (y=0.32), higher at back collar (y=0.47)
			var by: float = 0.43 - maxf(0.0, cz) * 0.11 + maxf(0.0, -cz) * 0.045
			var bead_pos := Vector3(bx, by, bz)
			cord_pts.append(bead_pos)
			cord_rads.append(0.012)
			# Slightly larger central guru bead on chest
			var b_rad: float = 0.048 if bi == 0 else 0.040
			MB.add_sphere(beads_root, b_rad, bead_pos, bead_mat)

		# Close the crimson silk cord passing cleanly through all 12 beads
		cord_pts.append(cord_pts[0])
		cord_rads.append(0.012)
		var cord_mesh: ArrayMesh = MB.build_lofted_tube(cord_pts, cord_rads, 7, false, false)
		MB.add_mesh(beads_root, cord_mesh, dark_red_mat)

	# --- BACK: Flowing Crimson Martial-Arts Waist Sash Tails & Dragon Chi Knot ---
	var back_root: Node3D = sockets.get("back", null) as Node3D
	if back_root != null:
		var sash_root := Node3D.new()
		sash_root.name = "LeeSinBackSash"
		back_root.add_child(sash_root)
		MB.add_sphere(sash_root, 0.068, Vector3(0.0, -0.22, -0.02), crimson_mat, Vector3(1.15, 0.9, 0.85))
		for side_val in [-1.0, 1.0]:
			var sd: float = float(side_val)
			var s_pts := PackedVector3Array([
				Vector3(sd * 0.04, -0.22, -0.02),
				Vector3(sd * 0.14, -0.38, -0.14),
				Vector3(sd * 0.22, -0.58, -0.24),
				Vector3(sd * 0.18, -0.78, -0.34),
			])
			var s_rads := PackedFloat32Array([0.038, 0.044, 0.036, 0.012])
			var s_mesh: ArrayMesh = MB.build_lofted_tube(s_pts, s_rads, 8, true, true, Vector2(2.0, 0.36))
			MB.add_mesh(sash_root, s_mesh, crimson_mat)


# ==============================================================================
# 3. ZED — Master of Shadows (Sculpted Ninja Helmet + Wrist-Blades + Back Shuriken)
# ==============================================================================
static func _build_zed(color: Color, sockets: Dictionary) -> void:
	var left_hand: Node3D = sockets.get("left_hand", null) as Node3D
	var right_hand: Node3D = sockets.get("right_hand", null) as Node3D
	var head_root: Node3D = sockets.get("head", null) as Node3D
	var back_root: Node3D = sockets.get("back", null) as Node3D
	var torso_root: Node3D = sockets.get("torso", null) as Node3D

	var shadow_crimson: Color = color.lerp(Color(0.95, 0.12, 0.40), 0.5)
	var gunmetal_mat: StandardMaterial3D = MB.make_metal_mat(
		Color(0.22, 0.24, 0.31), 0.88, 0.22, Color(-1.0, 0.0, 0.0), 0.0, 0.015
	)
	var dark_steel_mat: StandardMaterial3D = MB.make_metal_mat(
		Color(0.12, 0.13, 0.18), 0.84, 0.26, Color(-1.0, 0.0, 0.0), 0.0, 0.015
	)
	var crimson_trim_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.56, 0.08, 0.18), Color(1.0, 0.28, 0.48), 0.42, 0.014
	)
	var eye_glow_mat: StandardMaterial3D = MB.make_glow_mat(
		Color(1.0, 0.10, 0.24), 3.4, 1.0, 0.0
	)
	var edge_aura_mat: ShaderMaterial = MB.make_aura_mat(
		shadow_crimson, Color(1.0, 0.48, 0.74), 0.74, 2.1, 2.6, 4.8
	)

	# --- HEAD: Armored Shadow Ninja Helmet (.glb) cleanly enveloping skull ---
	if head_root != null:
		var helm_root := Node3D.new()
		helm_root.name = "ZedHelmet"
		helm_root.position = Vector3(0.0, 0.250, 0.004)
		helm_root.scale = Vector3.ONE * 1.95
		head_root.add_child(helm_root)

		var mask_glb := MB.instantiate_weapon_glb("res://assets/models/weapons/mask_zed_shadow.glb", false)
		if mask_glb != null:
			helm_root.add_child(mask_glb)

	# --- HANDS: Dual Shadow Ninja Claws (.glb) + Crimson Wrist Collars ---
	var hands: Array = [left_hand, right_hand]
	for hi: int in hands.size():
		var hand_node: Node3D = hands[hi] as Node3D
		if hand_node == null:
			continue
		var gaunt_root := Node3D.new()
		gaunt_root.name = "ZedGauntlet"
		hand_node.add_child(gaunt_root)

		var claw_glb := MB.instantiate_weapon_glb("res://assets/models/weapons/claw_zed_shadow.glb", false)
		if claw_glb != null:
			claw_glb.rotation_degrees = Vector3(90.0, 0.0, 0.0)
			claw_glb.scale = Vector3(1.0, 0.80, 1.0)
			gaunt_root.add_child(claw_glb)

		var trim_ring: ArrayMesh = MB.build_band_ring(0.052, 0.054, 0.036, 0.011, 14)
		MB.add_mesh(gaunt_root, trim_ring, crimson_trim_mat, Vector3(0.0, -0.098, -0.018))
		var blade_aura: ArrayMesh = MB.build_blade_mesh(0.42, 0.044, 0.009, -0.02, 6, false)
		for b_side: float in [-1.0, 1.0]:
			MB.add_mesh(gaunt_root, blade_aura, edge_aura_mat, Vector3(b_side * 0.036, 0.0, 0.06))

	# --- BACK: Iconic Giant 4-Bladed Curved Shadow Shuriken Strapped Diagonally ---
	if back_root != null:
		var shuriken_root := Node3D.new()
		shuriken_root.name = "ZedBackShuriken"
		shuriken_root.position = Vector3(0.0, 0.06, -0.17)
		shuriken_root.rotation_degrees = Vector3(-6.0, 0.0, 26.0)
		back_root.add_child(shuriken_root)

		# Central metallic hub + glowing crimson ring core
		MB.add_cyl(
			shuriken_root, 0.155, 0.155, 0.048,
			Vector3.ZERO, gunmetal_mat, Vector3(90.0, 0.0, 0.0), 20
		)
		MB.add_torus(
			shuriken_root, 0.082, 0.122,
			Vector3(0.0, 0.0, -0.018), eye_glow_mat, Vector3(90.0, 0.0, 0.0)
		)
		MB.add_cyl(
			shuriken_root, 0.064, 0.064, 0.058,
			Vector3.ZERO, dark_steel_mat, Vector3(90.0, 0.0, 0.0), 12
		)

		# 4 sharp curved sickle-blades radiating around hub in pinwheel symmetry
		var sickle_mesh: ArrayMesh = MB.build_blade_mesh(0.66, 0.140, 0.028, 0.19, 10, false)
		var sickle_aura: ArrayMesh = MB.build_blade_mesh(0.64, 0.152, 0.015, 0.19, 8, false)
		for si: int in 4:
			var arm := Node3D.new()
			arm.rotation_degrees = Vector3(0.0, 0.0, float(si) * 90.0)
			shuriken_root.add_child(arm)

			# Reinforced blade collar socket
			MB.add_cyl(
				arm, 0.036, 0.044, 0.09,
				Vector3(0.145, 0.0, 0.0), crimson_trim_mat, Vector3(0.0, 0.0, 90.0), 10
			)
			# Curved sickle blade lying flat in XY plane pointing outward (+X) & sweeping CCW (+Y)
			MB.add_mesh(
				arm, sickle_mesh, gunmetal_mat,
				Vector3(0.115, 0.015, 0.0), Vector3(0.0, 90.0, 0.0)
			)
			MB.add_mesh(
				arm, sickle_aura, edge_aura_mat,
				Vector3(0.125, 0.005, -0.004), Vector3(0.0, 90.0, 0.0)
			)

	# Diagonal shadow-ninja back-strap on torso so the giant shuriken reads as strapped on
	if torso_root != null:
		var harness_pts := PackedVector3Array([
			Vector3(0.190, 0.44, 0.03),
			Vector3(0.105, 0.34, 0.168),
			Vector3(-0.020, 0.21, 0.178),
			Vector3(-0.135, 0.08, 0.160),
			Vector3(-0.175, 0.02, 0.03),
		])
		var harness_rads := PackedFloat32Array([0.018, 0.019, 0.019, 0.018, 0.017])
		var harness_mesh: ArrayMesh = MB.build_lofted_tube(
			harness_pts, harness_rads, 8, true, true, Vector2(1.4, 0.42)
		)
		MB.add_mesh(torso_root, harness_mesh, dark_steel_mat)


# ==============================================================================
# 4. LUX — Lady of Luminosity (Demacian Light Staff + Tiara + Wings + Half-Cape)
# ==============================================================================
static func _build_lux(color: Color, sockets: Dictionary) -> void:
	var right_hand: Node3D = sockets.get("right_hand", null) as Node3D
	var head_root: Node3D = sockets.get("head", null) as Node3D
	var back_root: Node3D = sockets.get("back", null) as Node3D
	var torso_root: Node3D = sockets.get("torso", null) as Node3D

	var light_col: Color = color.lerp(Color(1.0, 0.94, 0.44), 0.5)
	var ivory_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.95, 0.94, 0.90), Color(1.0, 0.98, 0.84), 0.34, 0.015
	)
	var gold_mat: StandardMaterial3D = MB.make_metal_mat(
		Color(0.96, 0.78, 0.26), 0.88, 0.18, Color(1.0, 0.85, 0.32), 0.18, 0.013
	)
	var royal_blue_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.14, 0.30, 0.76), Color(0.58, 0.80, 1.0), 0.40, 0.016
	)
	var blonde_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.98, 0.83, 0.34), Color(1.0, 0.96, 0.72), 0.40, 0.015
	)
	var crystal_glow_mat: StandardMaterial3D = MB.make_glow_mat(
		Color(1.0, 0.97, 0.68), 2.8, 0.96, 0.0
	)
	var prism_aura_mat: ShaderMaterial = MB.make_aura_mat(
		light_col, Color(0.84, 0.96, 1.0), 0.58, 2.0, 1.8, 3.8
	)
	var sapphire_glow_mat: StandardMaterial3D = MB.make_glow_mat(
		Color(0.35, 0.84, 1.0), 2.2, 1.0, 0.0
	)

	# --- RIGHT HAND: Sculpted Ivory-Gold Demacian Light Staff ---
	if right_hand != null:
		var staff_root := Node3D.new()
		staff_root.name = "LuxLightStaff"
		right_hand.add_child(staff_root)

		var staff_glb := MB.instantiate_weapon_glb("res://assets/models/weapons/staff_lux_demacia.glb", false)
		if staff_glb != null:
			staff_glb.rotation_degrees = Vector3(90.0, 0.0, 0.0)
			staff_root.add_child(staff_glb)

	# --- HEAD: Fitted Demacian Tiara + Lush Golden-Blonde Long Anime Hair & Bangs ---
	if head_root != null:
		var lux_head := Node3D.new()
		lux_head.name = "LuxTiaraAndHair"
		head_root.add_child(lux_head)

		# Lush golden-blonde crown dome & layered anime long hair locks
		MB.add_mesh(
			lux_head,
			MB.build_band_ring(0.186, 0.172, 0.095, 0.024, 18),
			blonde_mat,
			Vector3(0.0, 0.456, -0.016),
			Vector3(0.0, 0.0, 0.0),
			Vector3(0.95, 1.0, 1.12)
		)
		MB.add_sphere(lux_head, 0.160, Vector3(0.0, 0.468, -0.018), blonde_mat, Vector3(1.06, 0.56, 1.16))

		# Soft swept anime front bangs framing forehead & temples clear of face_lux.png eyes
		for side: float in [-1.0, 1.0]:
			MB.add_mesh(
				lux_head,
				MB.build_curved_horn(0.135, 0.028, 0.005, side * 0.055, 0.022, 6, 7),
				blonde_mat,
				Vector3(side * 0.052, 0.452, 0.165),
				Vector3(128.0, side * 14.0, side * 20.0)
			)
			# Long sweeping anime side hair ribbons framing cheeks down to shoulders
			var hair_pts := PackedVector3Array([
				Vector3(side * 0.168, 0.365, 0.055),
				Vector3(side * 0.185, 0.245, 0.072),
				Vector3(side * 0.198, 0.115, 0.058),
				Vector3(side * 0.215, -0.015, 0.015),
				Vector3(side * 0.235, -0.135, -0.045),
			])
			var hair_rads := PackedFloat32Array([0.034, 0.036, 0.034, 0.026, 0.009])
			var ribbon_mesh: ArrayMesh = MB.build_lofted_tube(
				hair_pts, hair_rads, 10, true, true, Vector2(1.45, 0.65)
			)
			MB.add_mesh(lux_head, ribbon_mesh, blonde_mat)

			# Small royal-blue & gold hair clip near temples
			MB.add_sphere(
				lux_head, 0.022, Vector3(side * 0.178, 0.355, 0.078),
				royal_blue_mat, Vector3(0.85, 1.15, 0.85)
			)

		# Lush flowing long golden back hair locks cascading down back over half-cape
		for b_i: int in 5:
			var bx: float = lerpf(-0.135, 0.135, float(b_i) / 4.0)
			var mid_x: float = bx * 1.18
			var b_len_y: float = -0.22 if (b_i == 1 or b_i == 2 or b_i == 3) else -0.16
			var back_pts := PackedVector3Array([
				Vector3(bx * 0.85, 0.415, -0.155),
				Vector3(mid_x, 0.245, -0.195),
				Vector3(mid_x * 1.05, 0.045, -0.215),
				Vector3(bx * 0.95, b_len_y, -0.235),
			])
			var back_rads := PackedFloat32Array([0.046, 0.052, 0.046, 0.016])
			MB.add_mesh(
				lux_head,
				MB.build_lofted_tube(back_pts, back_rads, 8, true, true, Vector2(1.45, 0.48)),
				blonde_mat
			)

		# Fitted golden Demacian tiara circlet
		var tiara_ring: ArrayMesh = MB.build_band_ring(0.200, 0.196, 0.044, 0.012, 24)
		MB.add_mesh(
			lux_head, tiara_ring, gold_mat,
			Vector3(0.0, 0.422, -0.010), Vector3(-7.0, 0.0, 0.0),
			Vector3(0.94, 1.0, 1.12)
		)
		# Pointed diamond brow crest + inlaid sapphire gem
		var brow_diamond: ArrayMesh = MB.build_faceted_shard(0.135, 0.036, 4, 0.34)
		MB.add_mesh(
			lux_head, brow_diamond, gold_mat,
			Vector3(0.0, 0.402, 0.214), Vector3(12.0, 0.0, 0.0)
		)
		var gem_mesh: ArrayMesh = MB.build_faceted_shard(0.068, 0.020, 6, 0.50)
		MB.add_mesh(
			lux_head, gem_mesh, sapphire_glow_mat,
			Vector3(0.0, 0.420, 0.226), Vector3(10.0, 0.0, 0.0)
		)
		# Delicate side golden tiara wings framing forehead
		for side: float in [-1.0, 1.0]:
			var t_wing: ArrayMesh = MB.build_curved_horn(0.115, 0.017, 0.004, side * 0.06, -0.05, 6, 8)
			MB.add_mesh(
				lux_head, t_wing, gold_mat,
				Vector3(side * 0.055, 0.422, 0.200), Vector3(-8.0, -side * 22.0, -side * 38.0)
			)

	# --- TORSO: White-and-Gold Demacian Armored Shoulder Mantle Wings + Chest Emblem ---
	if torso_root != null:
		var mantle_root := Node3D.new()
		mantle_root.name = "LuxShoulderMantle"
		torso_root.add_child(mantle_root)

		var main_epaulette: ArrayMesh = MB.build_wing_feather(0.24, 0.135, 0.026, 0.04)
		var gold_feather_hi: ArrayMesh = MB.build_wing_feather(0.20, 0.076, 0.019, 0.06)
		var gold_feather_lo: ArrayMesh = MB.build_wing_feather(0.17, 0.064, 0.016, 0.05)

		for side: float in [-1.0, 1.0]:
			var sh_pivot := Node3D.new()
			sh_pivot.position = Vector3(side * 0.212, 0.440, -0.015)
			sh_pivot.rotation_degrees = Vector3(0.0, side * 98.0, 0.0)
			mantle_root.add_child(sh_pivot)

			# Crisp white armored shoulder cap wing
			MB.add_mesh(sh_pivot, main_epaulette, ivory_mat, Vector3.ZERO, Vector3(-16.0, 0.0, 0.0))
			# Two gilded wing-feather epaulette trims flaring up & back
			MB.add_mesh(sh_pivot, gold_feather_hi, gold_mat, Vector3(0.0, 0.030, 0.035), Vector3(-34.0, side * 12.0, 0.0))
			MB.add_mesh(sh_pivot, gold_feather_lo, gold_mat, Vector3(0.0, -0.008, 0.045), Vector3(-4.0, side * 16.0, 0.0))

		# White-gold collar gorget + radiant Demacian chest star clasp
		var gorget: ArrayMesh = MB.build_band_ring(0.116, 0.112, 0.038, 0.012, 22)
		MB.add_mesh(mantle_root, gorget, ivory_mat, Vector3(0.0, 0.428, -0.010))
		var clasp_gem: ArrayMesh = MB.build_faceted_shard(0.095, 0.038, 6, 0.50)
		MB.add_mesh(mantle_root, clasp_gem, gold_mat, Vector3(0.0, 0.345, 0.138))
		var inner_star: ArrayMesh = MB.build_faceted_shard(0.056, 0.020, 6, 0.50)
		MB.add_mesh(mantle_root, inner_star, crystal_glow_mat, Vector3(0.0, 0.365, 0.150))

	# --- BACK: Delicate Royal Blue-Gold Half-Cape ---
	if back_root != null:
		var cape_root := Node3D.new()
		cape_root.name = "LuxHalfCape"
		back_root.add_child(cape_root)

		var cape_mesh: ArrayMesh = MB.build_curved_cape(0.46, 0.78, 0.72, 0.16, -0.22)
		MB.add_mesh(cape_root, cape_mesh, royal_blue_mat, Vector3(0.0, -0.06, -0.02))

		# Sculpted golden hem trim following the flared bottom arch of the half-cape
		var hem_pts := PackedVector3Array()
		var hem_rads := PackedFloat32Array()
		for hi: int in 11:
			var tx: float = float(hi) / 10.0
			var sx: float = (tx - 0.5) * 2.0
			var hx: float = sx * 0.39
			var hy: float = 0.28 - 0.72 - 0.06
			var hz: float = -0.22 + (sx * sx) * 0.16 * 0.65 + sin(sx * PI * 3.0) * 0.035 - 0.02
			hem_pts.append(Vector3(hx, hy, hz))
			hem_rads.append(0.016)
		var hem_mesh: ArrayMesh = MB.build_lofted_tube(hem_pts, hem_rads, 7, true, true)
		MB.add_mesh(cape_root, hem_mesh, gold_mat)

		# Ivory-gold upper mantle yoke clasp across shoulder blades
		var yoke_pts := PackedVector3Array([
			Vector3(-0.24, 0.19, 0.07),
			Vector3(-0.12, 0.21, -0.02),
			Vector3(0.0, 0.22, -0.04),
			Vector3(0.12, 0.21, -0.02),
			Vector3(0.24, 0.19, 0.07),
		])
		var yoke_rads := PackedFloat32Array([0.026, 0.032, 0.034, 0.032, 0.026])
		var yoke_mesh: ArrayMesh = MB.build_lofted_tube(
			yoke_pts, yoke_rads, 8, true, true, Vector2(1.1, 0.65)
		)
		MB.add_mesh(cape_root, yoke_mesh, gold_mat)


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
