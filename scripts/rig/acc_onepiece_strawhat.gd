extends RefCounted

# Sculpted, cel-shaded + ink-outlined 3D visuals for 5 One Piece Straw Hat / New World accessories:
# 1. FLAME_GAUNTLET (Portgas D. Ace)
# 2. RUBBER_FIST    (Monkey D. Luffy)
# 3. WIND_KATANA    (Roronoa Zoro — Santoryu 3-Sword Style)
# 4. OP_SHANKS      (Red-Haired Shanks)
# 5. OP_LAW         (Trafalgar Law)

const MB := preload("res://scripts/rig/rig_mesh_builder.gd")
const CSD := preload("res://scripts/character_style_data.gd")


static func build(acc_id: int, color: Color, sockets: Dictionary) -> bool:
	var left_hand: Node3D = sockets.get("left_hand") as Node3D
	var right_hand: Node3D = sockets.get("right_hand") as Node3D
	var head: Node3D = sockets.get("head") as Node3D
	var back: Node3D = sockets.get("back") as Node3D
	var torso: Node3D = sockets.get("torso") as Node3D

	match acc_id:
		CSD.AccessoryId.FLAME_GAUNTLET:
			_build_ace(color, left_hand, right_hand, head, torso)
			return true
		CSD.AccessoryId.RUBBER_FIST:
			_build_luffy(color, left_hand, right_hand, head, back)
			return true
		CSD.AccessoryId.WIND_KATANA:
			_build_zoro(color, left_hand, right_hand, head, torso)
			return true
		CSD.AccessoryId.OP_SHANKS:
			_build_shanks(color, right_hand, head, back)
			return true
		CSD.AccessoryId.OP_LAW:
			_build_law(color, left_hand, right_hand, head, back)
			return true
	return false


# =============================================================================
# 1. PORTGAS D. ACE — FLAME_GAUNTLET
# =============================================================================
static func _build_ace(color: Color, left_hand: Node3D, right_hand: Node3D, head: Node3D, torso: Node3D) -> void:
	var flame_core_col: Color = color.lerp(Color(1.0, 0.44, 0.08), 0.55)
	var hat_orange_mat: ShaderMaterial = MB.make_toon_mat(Color(0.95, 0.46, 0.10), Color(1.0, 0.78, 0.44), 0.38, 0.016)
	var hat_dark_mat: ShaderMaterial = MB.make_toon_mat(Color(0.72, 0.28, 0.06), Color(0.98, 0.58, 0.28), 0.30, 0.013)
	var bead_red_mat: ShaderMaterial = MB.make_toon_mat(Color(0.92, 0.16, 0.14), Color(1.0, 0.56, 0.46), 0.46, 0.013)
	var leather_mat: ShaderMaterial = MB.make_toon_mat(Color(0.24, 0.14, 0.10), Color(0.55, 0.36, 0.24), 0.30, 0.014)
	var brass_mat: StandardMaterial3D = MB.make_metal_mat(Color(0.84, 0.64, 0.24), 0.85, 0.24, Color(-1.0, 0.0, 0.0), 0.0, 0.012)
	var ink_mat: ShaderMaterial = MB.make_toon_mat(Color(0.06, 0.06, 0.09), Color(0.20, 0.22, 0.30), 0.15, 0.008)
	var pin_blue_mat: ShaderMaterial = MB.make_toon_mat(Color(0.68, 0.84, 0.98), Color(0.92, 0.98, 1.0), 0.36, 0.011)
	var pin_cream_mat: ShaderMaterial = MB.make_toon_mat(Color(0.98, 0.90, 0.72), Color(1.0, 0.98, 0.90), 0.36, 0.011)

	# --- HEAD: Sculpted orange cowboy hat + red beaded hatband + smile & frown pins ---
	if head != null:
		var hat_root := Node3D.new()
		hat_root.name = "AceCowboyHat"
		hat_root.position = Vector3(0.0, 0.53, -0.02)
		hat_root.rotation_degrees = Vector3(-5.0, 0.0, 0.0)
		head.add_child(hat_root)

		var brim_mesh: ArrayMesh = _build_sculpted_brim_mesh(0.275, 0.59, 0.030, 0.105, -0.026, 28)
		MB.add_mesh(hat_root, brim_mesh, hat_orange_mat)

		var crown_mesh: ArrayMesh = _build_cowboy_crown_mesh(0.325, 0.250, 0.255, 0.044, 24, 8)
		MB.add_mesh(hat_root, crown_mesh, hat_orange_mat, Vector3(0.0, 0.005, 0.0))

		# Fitted crimson cloth base band + 16 glossy red beads encircling the crown
		var band_mesh: ArrayMesh = MB.build_band_ring(0.304, 0.312, 0.052, 0.018, 24)
		MB.add_mesh(hat_root, band_mesh, hat_dark_mat, Vector3(0.0, 0.048, 0.0))
		var bead_count: int = 16
		for i in bead_count:
			var ang: float = (float(i) / float(bead_count)) * TAU
			var bx: float = cos(ang) * 0.332
			var bz: float = sin(ang) * 0.340
			MB.add_sphere(hat_root, 0.036, Vector3(bx, 0.052, bz), bead_red_mat, Vector3(1.0, 0.92, 1.0))

		# Two iconic cute round frown (left) and smile (right) pins on the front of the crown
		for side_idx in 2:
			var is_smile: bool = (side_idx == 1)
			var sx: float = 0.095 if is_smile else -0.095
			var pin_root := Node3D.new()
			pin_root.position = Vector3(sx, 0.095, 0.336)
			pin_root.rotation_degrees = Vector3(6.0, 15.0 if is_smile else -15.0, 0.0)
			hat_root.add_child(pin_root)

			var disc_mat: ShaderMaterial = pin_cream_mat if is_smile else pin_blue_mat
			MB.add_cyl(pin_root, 0.068, 0.068, 0.022, Vector3.ZERO, disc_mat, Vector3(90.0, 0.0, 0.0), 18)
			# Cute dot eyes
			for ex in [-0.022, 0.022]:
				MB.add_sphere(pin_root, 0.0095, Vector3(ex, 0.016, 0.012), ink_mat)
			# Curved smile or frown mouth via lofted tube
			var mouth_pts := PackedVector3Array()
			var mouth_rads := PackedFloat32Array()
			for m in 7:
				var mt: float = float(m) / 6.0
				var mx: float = lerpf(-0.028, 0.028, mt)
				var arch: float = sin(mt * PI) * 0.018
				var my: float = (-0.008 - arch) if is_smile else (-0.024 + arch)
				mouth_pts.append(Vector3(mx, my, 0.013))
				mouth_rads.append(0.0065)
			MB.add_mesh(pin_root, MB.build_lofted_tube(mouth_pts, mouth_rads, 6, true, true), ink_mat)

		# Small hat cord knot + twin tassels at back rim
		MB.add_sphere(hat_root, 0.032, Vector3(0.0, 0.03, -0.35), hat_dark_mat)
		for side in [-1.0, 1.0]:
			var cord_pts := PackedVector3Array([
				Vector3(side * 0.02, 0.02, -0.35),
				Vector3(side * 0.055, -0.05, -0.40),
				Vector3(side * 0.085, -0.14, -0.42),
			])
			var cord_rads := PackedFloat32Array([0.014, 0.011, 0.008])
			MB.add_mesh(hat_root, MB.build_lofted_tube(cord_pts, cord_rads, 6, true, true), hat_dark_mat)

	# --- TORSO: Red-orange coral bead necklace resting naturally around neck (y = 0.46) ---
	if torso != null:
		var neck_root := Node3D.new()
		neck_root.name = "AceBeadNecklace"
		torso.add_child(neck_root)

		var coral_mat: ShaderMaterial = MB.make_toon_mat(Color(0.95, 0.24, 0.14), Color(1.0, 0.64, 0.44), 0.45, 0.013)
		var neck_beads: int = 16
		var cord_pts := PackedVector3Array()
		var cord_rads := PackedFloat32Array()
		for i in neck_beads:
			var ang: float = (float(i) / float(neck_beads)) * TAU
			var front_factor: float = maxf(0.0, sin(ang))
			var rx: float = 0.215
			var rz: float = 0.218 if sin(ang) >= 0.0 else 0.195
			var ny: float = 0.478 - front_factor * 0.056
			var pos := Vector3(cos(ang) * rx, ny, sin(ang) * rz)
			cord_pts.append(pos)
			cord_rads.append(0.010)
			var bead_r: float = 0.030 + front_factor * 0.012
			MB.add_sphere(neck_root, bead_r, pos, coral_mat)
		cord_pts.append(cord_pts[0])
		cord_rads.append(0.010)
		MB.add_mesh(neck_root, MB.build_lofted_tube(cord_pts, cord_rads, 6, false, false), ink_mat)

	# --- HANDS: Armored leather forearm cuffs + sculpted curling flame-tongue gauntlets ---
	var flame_aura_mat: ShaderMaterial = MB.make_aura_mat(flame_core_col, Color(1.0, 0.94, 0.46), 0.76, 1.85, 2.5, 4.4)
	var flame_inner_mat: StandardMaterial3D = MB.make_glow_mat(Color(1.0, 0.86, 0.28), 2.35, 0.88)
	var log_glass_mat: StandardMaterial3D = MB.make_glow_mat(Color(0.52, 0.92, 1.0), 1.4, 0.82)

	var hands: Array[Node3D] = [left_hand, right_hand]
	for idx in 2:
		var hand: Node3D = hands[idx]
		if hand == null:
			continue
		var is_left: bool = (idx == 0)
		var side_sign: float = -1.0 if is_left else 1.0

		# Armored leather forearm bracer along +Y wrist/forearm
		MB.add_cyl(hand, 0.106, 0.094, 0.155, Vector3(0.0, 0.125, -0.032), leather_mat, Vector3.ZERO, 16)
		MB.add_mesh(hand, MB.build_band_ring(0.095, 0.095, 0.026, 0.014, 18), brass_mat, Vector3(0.0, 0.062, -0.032))
		MB.add_mesh(hand, MB.build_band_ring(0.104, 0.104, 0.026, 0.014, 18), brass_mat, Vector3(0.0, 0.188, -0.032))
		# Sculpted brass knuckle ridge strap over the hand
		MB.add_capsule(hand, 0.028, 0.145, Vector3(0.0, 0.01, 0.098), brass_mat, Vector3(0.0, 0.0, 90.0))

		# Authentic Ace Log Pose on left wrist
		if is_left:
			MB.add_cyl(hand, 0.038, 0.044, 0.024, Vector3(-0.104, 0.115, -0.015), brass_mat, Vector3(0.0, 0.0, 90.0), 14)
			MB.add_sphere(hand, 0.030, Vector3(-0.122, 0.115, -0.015), log_glass_mat)

		# Sculpted tapered fiery aura shell wrapping fist & lower forearm (NOT a plain sphere!)
		var env_pts := PackedVector3Array([
			Vector3(0.0, -0.07, 0.09),
			Vector3(0.0, -0.02, 0.03),
			Vector3(0.0, 0.05, -0.01),
			Vector3(0.0, 0.14, -0.04),
			Vector3(0.0, 0.24, -0.07),
		])
		var env_rads := PackedFloat32Array([0.075, 0.145, 0.142, 0.118, 0.042])
		MB.add_mesh(hand, MB.build_lofted_tube(env_pts, env_rads, 14, true, true), flame_aura_mat)

		# 6 sculpted curling flame tongues (outer crimson-orange + inner bright gold licks)
		for f_idx in 6:
			var ang: float = (float(f_idx) / 6.0) * TAU + (0.25 if is_left else -0.25)
			var is_inner: bool = (f_idx % 2 == 1)
			var len_f: float = 0.26 if is_inner else 0.36
			var base_r: float = 0.042 if is_inner else 0.056
			var curl_x: float = cos(ang) * 0.11 + side_sign * 0.04
			var curl_z: float = -0.08 + sin(ang) * 0.06
			var tongue: ArrayMesh = MB.build_curved_horn(len_f, base_r, 0.006, curl_x, curl_z, 8, 9)
			var base_pos := Vector3(cos(ang) * 0.095, -0.01 + (0.02 if is_inner else -0.01), 0.01 + sin(ang) * 0.085)
			var rot := Vector3(-16.0 + sin(ang) * 18.0, rad_to_deg(ang) * 0.25, -cos(ang) * 22.0)
			MB.add_mesh(hand, tongue, flame_inner_mat if is_inner else flame_aura_mat, base_pos, rot)


# =============================================================================
# 2. MONKEY D. LUFFY — RUBBER_FIST
# =============================================================================
static func _build_luffy(color: Color, left_hand: Node3D, right_hand: Node3D, head: Node3D, back: Node3D) -> void:
	var crimson_col: Color = color.lerp(Color(0.86, 0.12, 0.15), 0.65)
	var straw_mat: ShaderMaterial = MB.make_toon_mat(Color(0.95, 0.78, 0.28), Color(1.0, 0.94, 0.64), 0.36, 0.017)
	var straw_trim_mat: ShaderMaterial = MB.make_toon_mat(Color(0.76, 0.56, 0.16), Color(0.95, 0.80, 0.42), 0.28, 0.012)
	var red_cloth_mat: ShaderMaterial = MB.make_toon_mat(crimson_col, Color(1.0, 0.48, 0.42), 0.36, 0.015)
	var coat_red_mat: ShaderMaterial = MB.make_toon_mat(Color(0.80, 0.10, 0.13), Color(1.0, 0.42, 0.36), 0.36, 0.016)
	var gold_mat: StandardMaterial3D = MB.make_metal_mat(Color(0.96, 0.78, 0.22), 0.88, 0.20, Color(-1.0, 0.0, 0.0), 0.0, 0.012)

	# --- HEAD: Sculpted GLB Straw Hat + Jagged Black Anime Hair Spikes (child_count >= 3 preserved) ---
	if head != null:
		var hat_root := Node3D.new()
		hat_root.name = "LuffyStrawHat"
		hat_root.position = Vector3(0.0, 0.480, -0.025)
		hat_root.rotation_degrees = Vector3(-9.0, 0.0, 0.0)
		head.add_child(hat_root)

		var hat_glb := MB.instantiate_weapon_glb("res://assets/models/weapons/straw_hat_hero.glb", false)
		if hat_glb != null:
			hat_glb.name = "StrawHatGLB"
			hat_glb.scale = Vector3.ONE * 1.92
			hat_root.add_child(hat_glb)
		else:
			var brim_mesh: ArrayMesh = _build_sculpted_brim_mesh(0.285, 0.63, 0.028, -0.072, -0.072, 30)
			MB.add_mesh(hat_root, brim_mesh, straw_mat)
			var dome_mesh: ArrayMesh = _build_hat_dome_mesh(0.328, 0.335, 0.255, 24, 9, 0.03)
			MB.add_mesh(hat_root, dome_mesh, straw_mat, Vector3(0.0, 0.005, 0.0))
			var ribbon_mesh: ArrayMesh = MB.build_band_ring(0.314, 0.320, 0.088, 0.020, 26)
			MB.add_mesh(hat_root, ribbon_mesh, red_cloth_mat, Vector3(0.0, 0.048, 0.0))

		# Jagged raven-black spiky hair peeking neatly under the straw hat brim (above brow line, zero eye occlusion)
		var luffy_hair_mat: ShaderMaterial = MB.make_toon_mat(Color(0.06, 0.06, 0.09), Color(0.24, 0.28, 0.42), 0.32, 0.013)
		var luffy_hair_specs: Array = [
			{"pos": Vector3(-0.115, -0.058, 0.165), "rot": Vector3(114.0, -18.0, -24.0), "len": 0.105, "r": 0.032, "cx": -0.02, "cz": 0.01},
			{"pos": Vector3(-0.042, -0.054, 0.190), "rot": Vector3(112.0, -8.0, -12.0), "len": 0.098, "r": 0.030, "cx": -0.01, "cz": 0.01},
			{"pos": Vector3(0.042, -0.054, 0.190), "rot": Vector3(112.0, 8.0, 12.0), "len": 0.098, "r": 0.030, "cx": 0.01, "cz": 0.01},
			{"pos": Vector3(0.115, -0.058, 0.165), "rot": Vector3(114.0, 18.0, 24.0), "len": 0.105, "r": 0.032, "cx": 0.02, "cz": 0.01},
			{"pos": Vector3(-0.155, -0.075, 0.055), "rot": Vector3(132.0, -42.0, -22.0), "len": 0.125, "r": 0.034, "cx": -0.02, "cz": 0.01},
			{"pos": Vector3(0.155, -0.075, 0.055), "rot": Vector3(132.0, 42.0, 22.0), "len": 0.125, "r": 0.034, "cx": 0.02, "cz": 0.01},
			{"pos": Vector3(0.0, -0.135, -0.185), "rot": Vector3(-136.0, 0.0, 0.0), "len": 0.180, "r": 0.046, "cx": 0.0, "cz": -0.04},
		]
		for sp: Dictionary in luffy_hair_specs:
			var sm: ArrayMesh = MB.build_curved_horn(float(sp["len"]), float(sp["r"]), 0.006, float(sp["cx"]), float(sp["cz"]), 6, 8)
			MB.add_mesh(hat_root, sm, luffy_hair_mat, sp["pos"] as Vector3, sp["rot"] as Vector3)

	# --- HANDS: Glossy Busoshoku Haki obsidian-crimson armored fists + flared red wrist bands ---
	var haki_obsidian_mat: StandardMaterial3D = MB.make_metal_mat(
		Color(0.07, 0.04, 0.09), 0.92, 0.13, Color(0.76, 0.08, 0.18), 0.44, 0.015
	)
	var haki_rim_aura: ShaderMaterial = MB.make_aura_mat(
		Color(0.90, 0.10, 0.20), Color(1.0, 0.44, 0.46), 0.68, 1.85, 2.2, 4.2
	)

	var hands: Array[Node3D] = [left_hand, right_hand]
	for idx in 2:
		var hand: Node3D = hands[idx]
		if hand == null:
			continue
		var side_sign: float = -1.0 if idx == 0 else 1.0

		# Sculpted angular Busoshoku Haki obsidian-crimson fist gauntlet (NO bulky ball!)
		var h_palm := BoxMesh.new()
		h_palm.size = Vector3(0.118, 0.104, 0.088)
		MB.add_mesh(hand, h_palm, haki_obsidian_mat, Vector3(0.0, 0.0, 0.006))
		for k in 4:
			var kx: float = lerpf(-0.042, 0.042, float(k) / 3.0)
			MB.add_capsule(hand, 0.016, 0.064, Vector3(kx, -0.052, 0.022), haki_obsidian_mat, Vector3(72.0, 0.0, 0.0))
			MB.add_sphere(hand, 0.019, Vector3(kx, -0.028, 0.048), haki_obsidian_mat)
		MB.add_capsule(hand, 0.019, 0.068, Vector3(-side_sign * 0.052, -0.036, 0.044), haki_obsidian_mat, Vector3(16.0, 0.0, -side_sign * 72.0))

		# Glossy obsidian forearm armor + flared crimson wrist cuff + gold accent band
		MB.add_cyl(hand, 0.102, 0.114, 0.145, Vector3(0.0, 0.115, -0.030), haki_obsidian_mat, Vector3.ZERO, 16)
		MB.add_cyl(hand, 0.134, 0.108, 0.072, Vector3(0.0, 0.175, -0.030), red_cloth_mat, Vector3.ZERO, 18)
		MB.add_mesh(hand, MB.build_band_ring(0.112, 0.112, 0.024, 0.015, 18), gold_mat, Vector3(0.0, 0.142, -0.030))

		# 4 swept crimson Haki flame wisps curling along the fist/forearm
		for w_idx in 4:
			var ang: float = (float(w_idx) / 4.0) * TAU + 0.45
			var wisp: ArrayMesh = MB.build_curved_horn(0.24, 0.036, 0.005, cos(ang) * 0.09, -0.07, 7, 8)
			MB.add_mesh(
				hand,
				wisp,
				haki_rim_aura,
				Vector3(cos(ang) * 0.115, 0.015, sin(ang) * 0.095),
				Vector3(-12.0, rad_to_deg(ang) * 0.2, -cos(ang) * 18.0)
			)

	# --- BACK: Sculpted billowing red Pirate Captain coat draped off shoulders ---
	if back != null:
		var coat_root := Node3D.new()
		coat_root.name = "LuffyCaptainCoat"
		back.add_child(coat_root)

		# Top of build_curved_cape is at local y=+0.28; placing at y=-0.13 aligns top right at shoulders (torso y=0.43)
		var cape_mesh: ArrayMesh = MB.build_curved_cape(0.68, 1.18, 1.06, 0.22, -0.34, 10, 8, 0.032)
		MB.add_mesh(coat_root, cape_mesh, coat_red_mat, Vector3(0.0, -0.13, -0.012))

		# Standing open-front captain collar framing the neck
		var collar_mesh: ArrayMesh = _build_open_collar_mesh(0.195, 0.245, 0.135, 0.024, 225.0, 16)
		MB.add_mesh(coat_root, collar_mesh, coat_red_mat, Vector3(0.0, 0.145, 0.155), Vector3(-8.0, 0.0, 0.0))

		# Gold shoulder epaulettes + draped empty captain sleeves with golden cuffs
		for side in [-1.0, 1.0]:
			MB.add_capsule(
				coat_root, 0.056, 0.165,
				Vector3(side * 0.335, 0.165, 0.095), gold_mat,
				Vector3(0.0, 0.0, side * 78.0)
			)
			var sleeve_pts := PackedVector3Array([
				Vector3(side * 0.34, 0.13, 0.05),
				Vector3(side * 0.42, -0.05, -0.04),
				Vector3(side * 0.47, -0.24, -0.12),
				Vector3(side * 0.50, -0.40, -0.19),
			])
			var sleeve_rads := PackedFloat32Array([0.088, 0.082, 0.086, 0.098])
			MB.add_mesh(coat_root, MB.build_lofted_tube(sleeve_pts, sleeve_rads, 10, true, true), coat_red_mat)
			# Golden cuff turn-back band at the end of each empty sleeve
			MB.add_mesh(
				coat_root,
				MB.build_band_ring(0.096, 0.096, 0.068, 0.018, 16),
				gold_mat,
				Vector3(side * 0.50, -0.39, -0.185),
				Vector3(-18.0, 0.0, side * 12.0)
			)


# =============================================================================
# 3. RORONOA ZORO — WIND_KATANA (Santoryu / 3-Sword Style)
# =============================================================================
static func _build_zoro(color: Color, left_hand: Node3D, right_hand: Node3D, head: Node3D, torso: Node3D) -> void:
	var gold_mat: StandardMaterial3D = MB.make_metal_mat(Color(0.95, 0.76, 0.22), 0.88, 0.20, Color(-1.0, 0.0, 0.0), 0.0, 0.011)
	var dark_steel_mat: StandardMaterial3D = MB.make_metal_mat(Color(0.20, 0.22, 0.27), 0.88, 0.26, Color(-1.0, 0.0, 0.0), 0.0, 0.011)
	var lilac_mat: ShaderMaterial = MB.make_toon_mat(Color(0.58, 0.36, 0.80), Color(0.85, 0.72, 1.0), 0.38, 0.013)
	var kitetsu_red_mat: ShaderMaterial = MB.make_toon_mat(Color(0.76, 0.13, 0.16), Color(1.0, 0.48, 0.46), 0.36, 0.013)
	var white_wrap_mat: ShaderMaterial = MB.make_toon_mat(Color(0.96, 0.97, 0.99), Color(0.88, 0.94, 1.0), 0.32, 0.013)
	var ink_wrap_mat: ShaderMaterial = MB.make_toon_mat(Color(0.09, 0.10, 0.14), Color(0.26, 0.30, 0.40), 0.22, 0.010)
	var bandana_mat: ShaderMaterial = MB.make_toon_mat(Color(0.09, 0.27, 0.16), Color(0.32, 0.68, 0.44), 0.34, 0.015)

	var enma_gleam: Color = color.lerp(Color(0.46, 0.18, 0.84), 0.55)
	var enma_blade_mat: StandardMaterial3D = MB.make_metal_mat(
		Color(0.88, 0.94, 0.96), 0.93, 0.14, enma_gleam, 0.42, 0.011
	)
	var enma_aura_mat: ShaderMaterial = MB.make_aura_mat(
		Color(0.56, 0.18, 0.92), Color(0.24, 0.96, 0.64), 0.36, 1.55, 2.0, 3.8
	)
	var kitetsu_blade_mat: StandardMaterial3D = MB.make_metal_mat(
		Color(0.86, 0.89, 0.94), 0.92, 0.16, Color(0.68, 0.10, 0.18), 0.24, 0.011
	)
	var wado_blade_mat: StandardMaterial3D = MB.make_metal_mat(
		Color(0.94, 0.96, 0.99), 0.94, 0.12, Color(0.72, 0.88, 1.0), 0.16, 0.011
	)

	# --- RIGHT HAND: Sculpted GLB Enma (katana_hamon_albedo on Surface 0 + subtle violet Haki edge) ---
	if right_hand != null:
		var enma := Node3D.new()
		enma.name = "ZoroEnma"
		right_hand.add_child(enma)

		var enma_glb := MB.instantiate_weapon_glb("res://assets/models/weapons/katana_enma.glb", true, Color(0.95, 0.90, 1.0))
		if enma_glb != null:
			enma_glb.rotation_degrees = Vector3(90.0, -8.0, 0.0)
			enma.add_child(enma_glb)
		else:
			MB.add_mesh(enma, MB.build_blade_mesh(1.62, 0.085, 0.024, 0.09, 12, false), enma_blade_mat, Vector3(0.0, 0.0, 0.065))
		MB.add_mesh(enma, MB.build_blade_mesh(1.06, 0.048, 0.008, 0.05, 8, false), enma_aura_mat, Vector3(0.0, 0.0, 0.145))

	# --- LEFT HAND: Sculpted GLB Sandai Kitetsu (katana_hamon_albedo on Surface 0) ---
	if left_hand != null:
		var kitetsu := Node3D.new()
		kitetsu.name = "ZoroSandaiKitetsu"
		left_hand.add_child(kitetsu)

		var kitetsu_glb := MB.instantiate_weapon_glb("res://assets/models/weapons/katana_kitetsu.glb", true, Color(1.0, 0.92, 0.90))
		if kitetsu_glb != null:
			kitetsu_glb.rotation_degrees = Vector3(90.0, 14.0, 0.0)
			kitetsu.add_child(kitetsu_glb)
		else:
			MB.add_mesh(kitetsu, MB.build_blade_mesh(1.62, 0.085, 0.024, 0.09, 12, false), kitetsu_blade_mat, Vector3(0.0, 0.0, 0.065))

	# --- HEAD: Multi-layered Spiky Emerald Anime Hair + Snug Bandana Ribbon + GLB Wado Ichimonji in Mouth ---
	if head != null:
		var hair_root := Node3D.new()
		hair_root.name = "ZoroBandana"
		head.add_child(hair_root)

		var zoro_hair_mat: ShaderMaterial = MB.make_toon_mat(
			Color(0.14, 0.56, 0.24), Color(0.40, 0.92, 0.50), 0.44, 0.015
		)
		# Multi-layered radial emerald spiky hair tufts hugging skull cleanly above bandana
		var zoro_spikes: Array = [
			{"pos": Vector3(0.0, 0.520, 0.010), "rot": Vector3(8.0, 0.0, 0.0), "len": 0.28, "r": 0.068, "cx": 0.0, "cz": -0.05},
			{"pos": Vector3(-0.085, 0.505, 0.050), "rot": Vector3(20.0, -14.0, 24.0), "len": 0.26, "r": 0.060, "cx": -0.04, "cz": -0.03},
			{"pos": Vector3(0.085, 0.505, 0.050), "rot": Vector3(20.0, 14.0, -24.0), "len": 0.26, "r": 0.060, "cx": 0.04, "cz": -0.03},
			{"pos": Vector3(-0.142, 0.468, 0.005), "rot": Vector3(6.0, -26.0, 44.0), "len": 0.25, "r": 0.054, "cx": -0.05, "cz": -0.03},
			{"pos": Vector3(0.142, 0.468, 0.005), "rot": Vector3(6.0, 26.0, -44.0), "len": 0.25, "r": 0.054, "cx": 0.05, "cz": -0.03},
			{"pos": Vector3(-0.075, 0.468, 0.148), "rot": Vector3(92.0, -12.0, 12.0), "len": 0.15, "r": 0.040, "cx": -0.02, "cz": 0.02},
			{"pos": Vector3(0.005, 0.476, 0.158), "rot": Vector3(95.0, 2.0, -3.0), "len": 0.16, "r": 0.042, "cx": 0.01, "cz": 0.02},
			{"pos": Vector3(0.080, 0.468, 0.146), "rot": Vector3(92.0, 14.0, -14.0), "len": 0.15, "r": 0.040, "cx": 0.02, "cz": 0.02},
			{"pos": Vector3(0.0, 0.490, -0.125), "rot": Vector3(-40.0, 0.0, 0.0), "len": 0.28, "r": 0.062, "cx": 0.0, "cz": -0.08},
			{"pos": Vector3(-0.105, 0.455, -0.135), "rot": Vector3(-46.0, -22.0, 28.0), "len": 0.25, "r": 0.054, "cx": -0.04, "cz": -0.07},
			{"pos": Vector3(0.105, 0.455, -0.135), "rot": Vector3(-46.0, 22.0, -28.0), "len": 0.25, "r": 0.054, "cx": 0.04, "cz": -0.07},
			{"pos": Vector3(-0.065, 0.340, -0.200), "rot": Vector3(-94.0, -16.0, 14.0), "len": 0.21, "r": 0.044, "cx": -0.02, "cz": -0.04},
			{"pos": Vector3(0.065, 0.340, -0.200), "rot": Vector3(-94.0, 16.0, -14.0), "len": 0.21, "r": 0.044, "cx": 0.02, "cz": -0.04},
			{"pos": Vector3(0.0, 0.320, -0.215), "rot": Vector3(-104.0, 0.0, 0.0), "len": 0.23, "r": 0.048, "cx": 0.0, "cz": -0.05},
		]
		for zsp: Dictionary in zoro_spikes:
			var zm: ArrayMesh = MB.build_curved_horn(float(zsp["len"]), float(zsp["r"]), 0.007, float(zsp["cx"]), float(zsp["cz"]), 7, 9)
			MB.add_mesh(hair_root, zm, zoro_hair_mat, zsp["pos"] as Vector3, zsp["rot"] as Vector3)

		# Sleek dark-green rolled bandana hugging forehead snugly (elliptical match to skull rx=0.188, rz=0.228!)
		MB.add_mesh(
			hair_root,
			MB.build_band_ring(0.204, 0.198, 0.054, 0.014, 24),
			bandana_mat,
			Vector3(0.0, 0.418, -0.008),
			Vector3(-8.0, 0.0, 0.0),
			Vector3(0.92, 1.0, 1.12)
		)
		MB.add_sphere(hair_root, 0.036, Vector3(0.0, 0.422, -0.236), bandana_mat)
		for side in [-1.0, 1.0]:
			var tail_pts := PackedVector3Array([
				Vector3(side * 0.014, 0.416, -0.240),
				Vector3(side * 0.078, 0.380, -0.355),
				Vector3(side * 0.145, 0.315, -0.475),
				Vector3(side * 0.195, 0.245, -0.585),
			])
			var tail_rads := PackedFloat32Array([0.026, 0.038, 0.030, 0.009])
			MB.add_mesh(
				hair_root,
				MB.build_lofted_tube(tail_pts, tail_rads, 8, true, true, Vector2(1.45, 0.42)),
				bandana_mat
			)

		# 3rd Katana: Sculpted GLB Wado Ichimonji gripped cleanly horizontally across mouth
		var wado := Node3D.new()
		wado.name = "ZoroWadoIchimonji"
		wado.position = Vector3(0.0, 0.195, 0.260)
		wado.rotation_degrees = Vector3(0.0, 0.0, -90.0)
		wado.scale = Vector3.ONE * 1.923
		head.add_child(wado)

		var wado_glb := MB.instantiate_weapon_glb("res://assets/models/weapons/katana_wado.glb", true, Color(1.0, 1.0, 1.0))
		if wado_glb != null:
			wado.add_child(wado_glb)
		else:
			MB.add_mesh(wado, MB.build_blade_mesh(1.75, 0.085, 0.024, 0.095, 12, false), wado_blade_mat, Vector3(0.0, 0.0, 0.148))

	# --- TORSO: Green haramaki waist sash + 3 angled scabbards (white, red, lilac) at left hip ---
	if torso != null:
		var hip_root := Node3D.new()
		hip_root.name = "ZoroScabbards"
		torso.add_child(hip_root)

		var haramaki_mat: ShaderMaterial = MB.make_toon_mat(Color(0.24, 0.48, 0.26), Color(0.52, 0.78, 0.50), 0.30, 0.014)
		MB.add_mesh(hip_root, MB.build_band_ring(0.205, 0.186, 0.135, 0.018, 24), haramaki_mat, Vector3(0.0, 0.045, 0.0))

		var saya_mats: Array[Material] = [white_wrap_mat, kitetsu_red_mat, lilac_mat]
		for s_idx in 3:
			var scabbard := Node3D.new()
			scabbard.position = Vector3(-0.24 - float(s_idx) * 0.016, 0.075 - float(s_idx) * 0.048, -0.02)
			scabbard.rotation_degrees = Vector3(-16.0 - float(s_idx) * 5.0, -14.0 - float(s_idx) * 3.0, 0.0)
			hip_root.add_child(scabbard)

			var saya_pts := PackedVector3Array([
				Vector3(0.0, 0.0, 0.18),
				Vector3(0.0, -0.008, -0.14),
				Vector3(0.0, -0.028, -0.50),
				Vector3(0.0, -0.064, -0.88),
			])
			var saya_rads := PackedFloat32Array([0.032, 0.030, 0.028, 0.024])
			MB.add_mesh(
				scabbard,
				MB.build_lofted_tube(saya_pts, saya_rads, 10, true, true, Vector2(0.58, 1.0)),
				saya_mats[s_idx]
			)
			# Gold mouth collar & end cap (kojiri)
			MB.add_cyl(scabbard, 0.030, 0.030, 0.035, Vector3(0.0, 0.0, 0.175), gold_mat, Vector3(90.0, 0.0, 0.0), 10)
			MB.add_cyl(scabbard, 0.024, 0.022, 0.042, Vector3(0.0, -0.064, -0.88), gold_mat, Vector3(90.0, 0.0, 0.0), 10)


# =============================================================================
# 4. RED-HAIRED SHANKS — OP_SHANKS
# =============================================================================
static func _build_shanks(color: Color, right_hand: Node3D, head: Node3D, back: Node3D) -> void:
	var haki_crimson: Color = color.lerp(Color(0.88, 0.08, 0.16), 0.65)
	var gold_mat: StandardMaterial3D = MB.make_metal_mat(Color(0.96, 0.78, 0.24), 0.90, 0.18, Color(-1.0, 0.0, 0.0), 0.0, 0.012)
	var emerald_mat: ShaderMaterial = MB.make_toon_mat(Color(0.10, 0.52, 0.30), Color(0.36, 0.86, 0.58), 0.36, 0.013)
	var hair_red_mat: ShaderMaterial = MB.make_toon_mat(Color(0.78, 0.11, 0.14), Color(1.0, 0.46, 0.40), 0.38, 0.015)
	var cloak_black_mat: ShaderMaterial = MB.make_toon_mat(Color(0.09, 0.09, 0.12), Color(0.36, 0.32, 0.44), 0.32, 0.017)
	var lining_red_mat: ShaderMaterial = MB.make_toon_mat(Color(0.72, 0.09, 0.14), Color(0.98, 0.38, 0.36), 0.34, 0.012)

	# --- RIGHT HAND: Sculpted curved pirate sabre Gryphon ---
	if right_hand != null:
		var gryphon := Node3D.new()
		gryphon.name = "ShanksGryphon"
		right_hand.add_child(gryphon)

		var sabre_blade_mat: StandardMaterial3D = MB.make_metal_mat(
			Color(0.90, 0.93, 0.97), 0.94, 0.13, haki_crimson, 0.32, 0.012
		)
		var haki_edge_mat: ShaderMaterial = MB.make_aura_mat(
			haki_crimson, Color(1.0, 0.46, 0.40), 0.36, 1.60, 2.2, 4.0
		)

		MB.add_mesh(gryphon, MB.build_blade_mesh(1.74, 0.095, 0.026, 0.11, 12, false), sabre_blade_mat, Vector3(0.0, 0.0, 0.07))
		MB.add_mesh(gryphon, MB.build_blade_mesh(1.68, 0.108, 0.014, 0.11, 10, false), haki_edge_mat, Vector3(0.0, 0.0, 0.08))

		# Subtle crimson Conqueror's Haki tendril coiling near the blade root
		var coil_pts := PackedVector3Array()
		var coil_rads := PackedFloat32Array()
		for k in 11:
			var t: float = float(k) / 10.0
			var ang: float = t * TAU * 1.4
			var rad: float = lerpf(0.075, 0.032, t)
			coil_pts.append(Vector3(cos(ang) * rad, sin(ang) * rad + 0.04 * t * t, 0.16 + t * 0.95))
			coil_rads.append(lerpf(0.015, 0.004, t))
		MB.add_mesh(gryphon, MB.build_lofted_tube(coil_pts, coil_rads, 6, true, true), haki_edge_mat)

		# Golden sabre cup plate + sweeping curved golden knuckle-bow basket guard
		MB.add_cyl(gryphon, 0.068, 0.082, 0.030, Vector3(0.0, 0.0, 0.068), gold_mat, Vector3(90.0, 0.0, 0.0), 16)
		var bow_pts := PackedVector3Array([
			Vector3(0.0, 0.068, 0.068),
			Vector3(0.0, -0.078, 0.068),
			Vector3(0.0, -0.132, 0.015),
			Vector3(0.0, -0.138, -0.095),
			Vector3(0.0, -0.098, -0.195),
			Vector3(0.0, -0.026, -0.228),
		])
		var bow_rads := PackedFloat32Array([0.016, 0.018, 0.018, 0.016, 0.015, 0.016])
		MB.add_mesh(gryphon, MB.build_lofted_tube(bow_pts, bow_rads, 8, true, true), gold_mat)
		# Twin flanking side basket bars
		for side in [-1.0, 1.0]:
			var bar_pts := PackedVector3Array([
				Vector3(side * 0.056, -0.028, 0.065),
				Vector3(side * 0.076, -0.088, -0.02),
				Vector3(side * 0.052, -0.105, -0.13),
				Vector3(side * 0.018, -0.042, -0.215),
			])
			var bar_rads := PackedFloat32Array([0.012, 0.012, 0.011, 0.011])
			MB.add_mesh(gryphon, MB.build_lofted_tube(bar_pts, bar_rads, 7, true, true), gold_mat)

		# Emerald-green wrapped hilt + gold wire wrap + ornate spherical pommel
		MB.add_cyl(gryphon, 0.032, 0.029, 0.27, Vector3(0.0, 0.0, -0.080), emerald_mat, Vector3(90.0, 0.0, 0.0), 14)
		for w in 4:
			var wz: float = lerpf(-0.18, 0.01, float(w) / 3.0)
			MB.add_mesh(gryphon, MB.build_band_ring(0.031, 0.031, 0.014, 0.007, 12), gold_mat, Vector3(0.0, 0.0, wz), Vector3(90.0, 0.0, 0.0))
		MB.add_sphere(gryphon, 0.044, Vector3(0.0, 0.0, -0.232), gold_mat)

	# --- HEAD: Swept crimson-red spiky hair locks framing the head naturally ---
	if head != null:
		var hair_root := Node3D.new()
		hair_root.name = "ShanksCrimsonHair"
		head.add_child(hair_root)

		# Smooth crimson hair cap covering base hair cleanly
		MB.add_mesh(hair_root, _build_hat_dome_mesh(0.312, 0.326, 0.245, 22, 9, 0.04), hair_red_mat, Vector3(0.0, 0.375, -0.042))

		# Center-parted signature swept front bangs framing forehead & cheekbones
		for side in [-1.0, 1.0]:
			var inner_bang: ArrayMesh = MB.build_curved_horn(0.24, 0.062, 0.008, side * 0.11, 0.06, 8, 9)
			MB.add_mesh(hair_root, inner_bang, hair_red_mat, Vector3(side * 0.045, 0.515, 0.215), Vector3(136.0, side * 14.0, side * 18.0))

			var outer_bang: ArrayMesh = MB.build_curved_horn(0.29, 0.068, 0.009, side * 0.13, 0.04, 8, 9)
			MB.add_mesh(hair_root, outer_bang, hair_red_mat, Vector3(side * 0.155, 0.495, 0.175), Vector3(142.0, side * 26.0, side * 28.0))

			var cheek_lock: ArrayMesh = MB.build_curved_horn(0.31, 0.064, 0.009, side * 0.09, -0.05, 8, 9)
			MB.add_mesh(hair_root, cheek_lock, hair_red_mat, Vector3(side * 0.255, 0.445, 0.045), Vector3(156.0, side * 18.0, side * 22.0))

			# Upper crown windswept spikes
			var crown_tuft: ArrayMesh = MB.build_curved_horn(0.26, 0.068, 0.009, side * 0.12, -0.14, 8, 9)
			MB.add_mesh(hair_root, crown_tuft, hair_red_mat, Vector3(side * 0.16, 0.535, -0.04), Vector3(-28.0, side * 16.0, -side * 34.0))

			var back_lock: ArrayMesh = MB.build_curved_horn(0.34, 0.074, 0.010, side * 0.08, -0.13, 8, 9)
			MB.add_mesh(hair_root, back_lock, hair_red_mat, Vector3(side * 0.14, 0.43, -0.255), Vector3(-134.0, side * 14.0, side * 12.0))

		# Center top & nape windswept spikes
		MB.add_mesh(hair_root, MB.build_curved_horn(0.27, 0.072, 0.010, 0.04, -0.16, 8, 9), hair_red_mat, Vector3(0.0, 0.565, -0.02), Vector3(-34.0, 0.0, -8.0))
		MB.add_mesh(hair_root, MB.build_curved_horn(0.36, 0.082, 0.010, -0.03, -0.14, 8, 9), hair_red_mat, Vector3(0.0, 0.445, -0.285), Vector3(-136.0, 0.0, 0.0))

	# --- BACK: Billowing black Pirate Emperor cloak + high standing collar + crimson inner lining trim ---
	if back != null:
		var cloak_root := Node3D.new()
		cloak_root.name = "ShanksEmperorCloak"
		back.add_child(cloak_root)

		# Outer obsidian-black cloak
		var outer_cloak: ArrayMesh = MB.build_curved_cape(0.70, 1.24, 1.12, 0.24, -0.36, 10, 8, 0.032)
		MB.add_mesh(cloak_root, outer_cloak, cloak_black_mat, Vector3(0.0, -0.13, -0.016))
		# Inset crimson inner lining peeking cleanly along front edges & hem
		var inner_lining: ArrayMesh = MB.build_curved_cape(0.66, 1.20, 1.10, 0.22, -0.33, 8, 7, 0.016)
		MB.add_mesh(cloak_root, inner_lining, lining_red_mat, Vector3(0.0, -0.13, 0.014))

		# High flared standing Emperor collar (black outer + crimson inner collar lining)
		var high_collar: ArrayMesh = _build_open_collar_mesh(0.205, 0.295, 0.215, 0.026, 235.0, 18)
		MB.add_mesh(cloak_root, high_collar, cloak_black_mat, Vector3(0.0, 0.145, 0.150), Vector3(-10.0, 0.0, 0.0))
		var collar_inner: ArrayMesh = _build_open_collar_mesh(0.194, 0.278, 0.198, 0.014, 228.0, 16)
		MB.add_mesh(cloak_root, collar_inner, lining_red_mat, Vector3(0.0, 0.150, 0.162), Vector3(-10.0, 0.0, 0.0))

		# Antique gold cloak shoulder clasps
		for side in [-1.0, 1.0]:
			MB.add_sphere(cloak_root, 0.044, Vector3(side * 0.285, 0.165, 0.145), gold_mat, Vector3(1.15, 0.85, 0.72))


# =============================================================================
# 5. TRAFALGAR LAW — OP_LAW
# =============================================================================
static func _build_law(color: Color, left_hand: Node3D, right_hand: Node3D, head: Node3D, back: Node3D) -> void:
	var room_cyan: Color = color.lerp(Color(0.16, 0.84, 1.0), 0.65)
	var fur_white_mat: ShaderMaterial = MB.make_toon_mat(Color(0.96, 0.97, 0.99), Color(0.86, 0.94, 1.0), 0.30, 0.015)
	var spot_ink_mat: ShaderMaterial = MB.make_toon_mat(Color(0.09, 0.10, 0.14), Color(0.24, 0.26, 0.34), 0.18, 0.008)
	var purple_wrap_mat: ShaderMaterial = MB.make_toon_mat(Color(0.46, 0.20, 0.68), Color(0.76, 0.56, 0.96), 0.36, 0.012)
	var hilt_black_mat: ShaderMaterial = MB.make_toon_mat(Color(0.11, 0.10, 0.15), Color(0.32, 0.30, 0.42), 0.28, 0.012)
	var tassel_red_mat: ShaderMaterial = MB.make_toon_mat(Color(0.86, 0.12, 0.18), Color(1.0, 0.48, 0.48), 0.36, 0.011)
	var navy_coat_mat: ShaderMaterial = MB.make_toon_mat(Color(0.08, 0.11, 0.20), Color(0.32, 0.45, 0.72), 0.34, 0.016)
	var gold_heart_mat: ShaderMaterial = MB.make_toon_mat(Color(0.96, 0.78, 0.18), Color(1.0, 0.94, 0.58), 0.42, 0.013)
	var gold_metal_mat: StandardMaterial3D = MB.make_metal_mat(Color(0.94, 0.76, 0.24), 0.88, 0.22, Color(-1.0, 0.0, 0.0), 0.0, 0.011)

	# --- RIGHT HAND: Extra-long curved nodachi Kikoku ---
	if right_hand != null:
		var kikoku := Node3D.new()
		kikoku.name = "LawKikoku"
		right_hand.add_child(kikoku)

		var nodachi_blade_mat: StandardMaterial3D = MB.make_metal_mat(
			Color(0.90, 0.94, 0.98), 0.94, 0.12, room_cyan, 0.22, 0.011
		)
		MB.add_mesh(kikoku, MB.build_blade_mesh(2.05, 0.090, 0.026, 0.12, 14, false), nodachi_blade_mat, Vector3(0.0, 0.0, 0.085))
		MB.add_cyl(kikoku, 0.032, 0.036, 0.048, Vector3(0.0, 0.0, 0.105), gold_metal_mat, Vector3(90.0, 0.0, 0.0), 10)

		# Iconic fluffy white fur tsuba (ring of compact cloud puffs around guard core)
		MB.add_cyl(kikoku, 0.068, 0.068, 0.034, Vector3(0.0, 0.0, 0.072), fur_white_mat, Vector3(90.0, 0.0, 0.0), 16)
		for f_idx in 6:
			var ang: float = (float(f_idx) / 6.0) * TAU
			var puff_pos := Vector3(cos(ang) * 0.066, sin(ang) * 0.066, 0.072)
			var puff: Node3D = MB.build_cloud_puff(kikoku, fur_white_mat, puff_pos, 0.034, 4, float(f_idx) * 0.9)
			puff.scale = Vector3(1.0, 1.0, 0.72)

		# Purple-black cross-wrapped long nodachi hilt (z = -0.38..+0.06)
		MB.add_cyl(kikoku, 0.031, 0.028, 0.44, Vector3(0.0, 0.0, -0.16), hilt_black_mat, Vector3(90.0, 0.0, 0.0), 14)
		for w in 7:
			var wz: float = lerpf(-0.34, 0.02, float(w) / 6.0)
			var tilt: float = 16.0 if (w % 2 == 0) else -16.0
			MB.add_mesh(
				kikoku,
				MB.build_band_ring(0.030, 0.030, 0.022, 0.008, 12),
				purple_wrap_mat,
				Vector3(0.0, 0.0, wz),
				Vector3(90.0 + tilt, 0.0, 0.0)
			)
		MB.add_cyl(kikoku, 0.033, 0.030, 0.038, Vector3(0.0, 0.0, -0.392), gold_metal_mat, Vector3(90.0, 0.0, 0.0), 12)

		# Flowing crimson tassels hanging from pommel & below fur guard
		for side in [-1.0, 1.0]:
			var pom_tassel := PackedVector3Array([
				Vector3(0.0, -0.015, -0.395),
				Vector3(side * 0.032, -0.085, -0.435),
				Vector3(side * 0.052, -0.175, -0.455),
			])
			var pom_rads := PackedFloat32Array([0.012, 0.016, 0.022])
			MB.add_mesh(kikoku, MB.build_lofted_tube(pom_tassel, pom_rads, 7, true, true), tassel_red_mat)

			var guard_tassel := PackedVector3Array([
				Vector3(side * 0.035, -0.055, 0.045),
				Vector3(side * 0.055, -0.125, 0.015),
				Vector3(side * 0.068, -0.205, -0.015),
			])
			var guard_rads := PackedFloat32Array([0.010, 0.014, 0.019])
			MB.add_mesh(kikoku, MB.build_lofted_tube(guard_tassel, guard_rads, 7, true, true), tassel_red_mat)

	# --- LEFT HAND: Crisp swirling translucent cyan ROOM miniature surgical sphere ---
	if left_hand != null:
		var room_root := Node3D.new()
		room_root.name = "LawMiniRoom"
		room_root.position = Vector3(0.0, 0.02, 0.125)
		left_hand.add_child(room_root)

		var room_aura_mat: ShaderMaterial = MB.make_aura_mat(
			room_cyan, Color(0.80, 0.99, 1.0), 0.44, 1.85, 2.2, 3.6
		)
		var room_core_mat: StandardMaterial3D = MB.make_glow_mat(Color(0.72, 0.98, 1.0), 2.4, 0.72)
		var room_ring_mat: StandardMaterial3D = MB.make_glow_mat(Color(0.38, 0.94, 1.0), 2.6, 0.85)

		MB.add_sphere(room_root, 0.178, Vector3.ZERO, room_aura_mat)
		MB.add_sphere(room_root, 0.058, Vector3.ZERO, room_core_mat)
		MB.add_torus(room_root, 0.194, 0.206, Vector3.ZERO, room_ring_mat, Vector3(62.0, 24.0, 14.0))
		MB.add_torus(room_root, 0.184, 0.193, Vector3.ZERO, room_ring_mat, Vector3(-48.0, -32.0, 26.0))

	# --- HEAD: Iconic white spotted fuzzy northern hat (puffy dome + brim roll + fitted dark-ink spots) ---
	if head != null:
		var hat_root := Node3D.new()
		hat_root.name = "LawNorthernHat"
		hat_root.position = Vector3(0.0, 0.455, -0.020)
		hat_root.rotation_degrees = Vector3(-4.0, 0.0, 0.0)
		head.add_child(hat_root)

		var dome_rx: float = 0.340
		var dome_rz: float = 0.352
		var dome_h: float = 0.315
		var dome_bulge: float = 0.12
		MB.add_mesh(hat_root, _build_hat_dome_mesh(dome_rx, dome_rz, dome_h, 24, 10, dome_bulge), fur_white_mat)

		# Plump fuzzy brim roll around the lower edge
		var brim_roll: MeshInstance3D = MB.add_torus(hat_root, 0.265, 0.422, Vector3(0.0, 0.032, 0.0), fur_white_mat)
		brim_roll.scale = Vector3(1.0, 1.24, 1.04)

		# Fitted dark-ink curved spots hugging the puffy dome & brim roll flush
		var dome_spots: Array = [
			[0.35, 0.34, 0.058, 0.044],
			[1.10, 0.42, 0.064, 0.048],
			[1.82, 0.30, 0.056, 0.046],
			[2.52, 0.46, 0.062, 0.050],
			[3.35, 0.36, 0.060, 0.045],
			[4.20, 0.48, 0.058, 0.048],
			[5.05, 0.34, 0.064, 0.046],
			[5.75, 0.56, 0.054, 0.044],
			[0.65, 0.72, 0.056, 0.050],
			[2.85, 0.74, 0.058, 0.048],
			[4.65, 0.70, 0.052, 0.046],
		]
		for sp_def in dome_spots:
			var ang: float = float(sp_def[0])
			var v: float = float(sp_def[1])
			var sx: float = float(sp_def[2])
			var sy: float = float(sp_def[3])
			var phi: float = v * PI * 0.5
			var r_scale: float = cos(phi) + dome_bulge * sin(v * PI)
			var pos := Vector3(cos(ang) * dome_rx * r_scale, sin(phi) * dome_h, sin(ang) * dome_rz * r_scale)
			var nrm := Vector3(cos(ang) * cos(phi), sin(phi) * 0.85, sin(ang) * cos(phi)).normalized()
			var spot := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 1.0
			sm.height = 2.0
			sm.radial_segments = 12
			sm.rings = 7
			spot.mesh = sm
			spot.material_override = spot_ink_mat
			spot.position = pos + nrm * 0.005
			var up_ref: Vector3 = Vector3.UP if absf(nrm.dot(Vector3.UP)) < 0.92 else Vector3.RIGHT
			var basis_z: Vector3 = nrm
			var basis_x: Vector3 = up_ref.cross(basis_z).normalized()
			var basis_y: Vector3 = basis_z.cross(basis_x).normalized()
			spot.basis = Basis(basis_x * sx, basis_y * sy, basis_z * 0.016)
			hat_root.add_child(spot)

		# 6 dark-ink spots along the outer face of the fuzzy brim roll
		for b_idx in 6:
			var ang: float = (float(b_idx) / 6.0) * TAU + 0.42
			var bpos := Vector3(cos(ang) * 0.415, 0.034, sin(ang) * 0.430)
			var bnrm := Vector3(cos(ang), 0.10, sin(ang)).normalized()
			var bspot := MeshInstance3D.new()
			var bsm := SphereMesh.new()
			bsm.radius = 1.0
			bsm.height = 2.0
			bsm.radial_segments = 10
			bsm.rings = 6
			bspot.mesh = bsm
			bspot.material_override = spot_ink_mat
			bspot.position = bpos + bnrm * 0.004
			var bx: Vector3 = Vector3.UP.cross(bnrm).normalized()
			var by: Vector3 = bnrm.cross(bx).normalized()
			bspot.basis = Basis(bx * 0.052, by * 0.040, bnrm * 0.016)
			hat_root.add_child(bspot)

	# --- BACK: Sleek dark-navy & gold Heart Pirates coat tail + Jolly Roger back emblem ---
	if back != null:
		var coat_root := Node3D.new()
		coat_root.name = "LawHeartCoat"
		back.add_child(coat_root)

		var coat_mesh: ArrayMesh = MB.build_curved_cape(0.58, 0.94, 1.12, 0.19, -0.27, 10, 8, 0.028)
		MB.add_mesh(coat_root, coat_mesh, navy_coat_mat, Vector3(0.0, -0.13, -0.012))

		# Gold hem trim strip hugging the coat's flared lower edge
		var hem_mesh: ArrayMesh = MB.build_curved_cape(0.87, 0.96, 0.13, 0.13, -0.04, 10, 3, 0.036)
		MB.add_mesh(coat_root, hem_mesh, gold_heart_mat, Vector3(0.0, -1.12, -0.258))

		# Sleek dark-navy high collar + contoured gold upper edge trim
		var collar_mesh: ArrayMesh = _build_open_collar_mesh(0.195, 0.248, 0.155, 0.024, 225.0, 16)
		MB.add_mesh(coat_root, collar_mesh, navy_coat_mat, Vector3(0.0, 0.145, 0.155), Vector3(-8.0, 0.0, 0.0))
		var collar_gold: ArrayMesh = _build_open_collar_mesh(0.199, 0.252, 0.168, 0.016, 225.0, 16)
		MB.add_mesh(coat_root, collar_gold, gold_heart_mat, Vector3(0.0, 0.145, 0.155), Vector3(-8.0, 0.0, 0.0))

		# Iconic Golden Heart Pirates Smiley Jolly Roger Emblem flush on the back of the coat
		var emblem := Node3D.new()
		emblem.position = Vector3(0.0, -0.26, -0.174)
		emblem.rotation_degrees = Vector3(-16.0, 180.0, 0.0)
		coat_root.add_child(emblem)

		MB.add_cyl(emblem, 0.145, 0.145, 0.018, Vector3.ZERO, gold_heart_mat, Vector3(90.0, 0.0, 0.0), 20)
		# 8 radiating sun/gear notches around the Heart Pirates emblem
		for g in 8:
			var ang: float = (float(g) / 8.0) * TAU
			MB.add_cyl(
				emblem, 0.024, 0.030, 0.056,
				Vector3(cos(ang) * 0.158, sin(ang) * 0.158, 0.0),
				gold_heart_mat, Vector3(0.0, 0.0, rad_to_deg(ang) - 90.0), 8
			)
		# Dark navy eyes & iconic wide grin on the emblem
		for ex in [-0.048, 0.048]:
			MB.add_sphere(emblem, 0.020, Vector3(ex, 0.034, 0.010), spot_ink_mat, Vector3(1.0, 1.0, 0.45))
		var grin_pts := PackedVector3Array()
		var grin_rads := PackedFloat32Array()
		for m in 9:
			var mt: float = float(m) / 8.0
			var mx: float = lerpf(-0.078, 0.078, mt)
			var my: float = -0.016 - sin(mt * PI) * 0.052
			grin_pts.append(Vector3(mx, my, 0.012))
			grin_rads.append(0.012)
		MB.add_mesh(emblem, MB.build_lofted_tube(grin_pts, grin_rads, 6, true, true), spot_ink_mat)


# =============================================================================
# SHARED SCULPTED HAT & COLLAR SURFACETOOL HELPERS
# (All winding orders verified clockwise-front-face for Godot 4 SurfaceTool)
# =============================================================================

static func _build_hat_dome_mesh(
	rx: float,
	rz: float,
	height: float,
	segs_u: int = 22,
	segs_v: int = 8,
	bulge: float = 0.0
) -> ArrayMesh:
	var ckey := "sh_dome:%.4f:%.4f:%.4f:%d:%d:%.4f" % [rx, rz, height, segs_u, segs_v, bulge]
	if MB._proc_mesh_cache.has(ckey):
		return MB._proc_mesh_cache[ckey]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var rings: Array = []
	for iv in segs_v + 1:
		var v: float = float(iv) / float(segs_v)
		var phi: float = v * PI * 0.5
		var r_scale: float = maxf(0.002, cos(phi) + bulge * sin(v * PI))
		var y: float = sin(phi) * height
		var ring := PackedVector3Array()
		for iu in segs_u + 1:
			var a: float = (float(iu) / float(segs_u)) * TAU
			ring.append(Vector3(cos(a) * rx * r_scale, y, sin(a) * rz * r_scale))
		rings.append(ring)

	for iv in segs_v:
		var v0: float = float(iv) / float(segs_v)
		var v1: float = float(iv + 1) / float(segs_v)
		var r0: PackedVector3Array = rings[iv]
		var r1: PackedVector3Array = rings[iv + 1]
		for iu in segs_u:
			var u0: float = float(iu) / float(segs_u)
			var u1: float = float(iu + 1) / float(segs_u)
			var p00: Vector3 = r0[iu]
			var p10: Vector3 = r0[iu + 1]
			var p11: Vector3 = r1[iu + 1]
			var p01: Vector3 = r1[iu]
			st.set_uv(Vector2(u0, v1)); st.add_vertex(p01)
			st.set_uv(Vector2(u0, v0)); st.add_vertex(p00)
			st.set_uv(Vector2(u1, v0)); st.add_vertex(p10)
			st.set_uv(Vector2(u0, v1)); st.add_vertex(p01)
			st.set_uv(Vector2(u1, v0)); st.add_vertex(p10)
			st.set_uv(Vector2(u1, v1)); st.add_vertex(p11)

	# Watertight bottom cap facing -Y
	var base_ring: PackedVector3Array = rings[0]
	var center_bot := Vector3.ZERO
	for iu in segs_u:
		st.set_uv(Vector2(0.5, 0.5)); st.add_vertex(center_bot)
		st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(base_ring[iu + 1])
		st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(base_ring[iu])

	st.generate_normals()
	var m_res := st.commit()
	MB._proc_mesh_cache[ckey] = m_res
	return m_res


static func _build_cowboy_crown_mesh(
	base_r: float,
	top_r: float,
	height: float,
	crease_depth: float,
	segs_u: int = 24,
	segs_v: int = 8
) -> ArrayMesh:
	var ckey := "sh_cwb:%.4f:%.4f:%.4f:%.4f:%d:%d" % [base_r, top_r, height, crease_depth, segs_u, segs_v]
	if MB._proc_mesh_cache.has(ckey):
		return MB._proc_mesh_cache[ckey]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var rings: Array = []
	for iv in segs_v + 1:
		var v: float = float(iv) / float(segs_v)
		var ring := PackedVector3Array()
		for iu in segs_u + 1:
			var a: float = (float(iu) / float(segs_u)) * TAU
			var ca: float = cos(a)
			var sa: float = sin(a)
			var r_side: float
			var y: float
			if v <= 0.72:
				var sv: float = v / 0.72
				r_side = lerpf(base_r, top_r, sv)
				# Subtle front pinch dents characteristic of a cowboy hat crown
				var front_pinch: float = maxf(0.0, sa) * absf(ca) * 0.045 * sin(sv * PI)
				r_side -= front_pinch
				y = sv * height
			else:
				var tv: float = (v - 0.72) / 0.28
				r_side = lerpf(top_r, 0.004, tv)
				# Central longitudinal cattleman crease along Z (dips near X=0, ridges along ±X)
				var ridge: float = (1.0 - tv) * (ca * ca) * 0.018
				var crease: float = tv * crease_depth
				y = height + ridge - crease
			ring.append(Vector3(ca * r_side, y, sa * r_side * 1.04))
		rings.append(ring)

	for iv in segs_v:
		var v0: float = float(iv) / float(segs_v)
		var v1: float = float(iv + 1) / float(segs_v)
		var r0: PackedVector3Array = rings[iv]
		var r1: PackedVector3Array = rings[iv + 1]
		for iu in segs_u:
			var u0: float = float(iu) / float(segs_u)
			var u1: float = float(iu + 1) / float(segs_u)
			var p00: Vector3 = r0[iu]
			var p10: Vector3 = r0[iu + 1]
			var p11: Vector3 = r1[iu + 1]
			var p01: Vector3 = r1[iu]
			st.set_uv(Vector2(u0, v1)); st.add_vertex(p01)
			st.set_uv(Vector2(u0, v0)); st.add_vertex(p00)
			st.set_uv(Vector2(u1, v0)); st.add_vertex(p10)
			st.set_uv(Vector2(u0, v1)); st.add_vertex(p01)
			st.set_uv(Vector2(u1, v0)); st.add_vertex(p10)
			st.set_uv(Vector2(u1, v1)); st.add_vertex(p11)

	# Watertight bottom cap
	var base_ring: PackedVector3Array = rings[0]
	for iu in segs_u:
		st.set_uv(Vector2(0.5, 0.5)); st.add_vertex(Vector3.ZERO)
		st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(base_ring[iu + 1])
		st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(base_ring[iu])

	st.generate_normals()
	var m_res := st.commit()
	MB._proc_mesh_cache[ckey] = m_res
	return m_res


static func _build_sculpted_brim_mesh(
	inner_r: float,
	outer_r: float,
	thickness: float,
	side_curl_y: float,
	front_dip_y: float,
	segs: int = 28
) -> ArrayMesh:
	var ckey := "sh_brim:%.4f:%.4f:%.4f:%.4f:%.4f:%d" % [inner_r, outer_r, thickness, side_curl_y, front_dip_y, segs]
	if MB._proc_mesh_cache.has(ckey):
		return MB._proc_mesh_cache[ckey]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var radial_steps: int = 3
	var ht: float = thickness * 0.5
	var top_rings: Array = []
	var bot_rings: Array = []

	for ir in radial_steps + 1:
		var f: float = float(ir) / float(radial_steps)
		var r: float = lerpf(inner_r, outer_r, f)
		var t_ring := PackedVector3Array()
		var b_ring := PackedVector3Array()
		for iu in segs + 1:
			var a: float = (float(iu) / float(segs)) * TAU
			var ca: float = cos(a)
			var sa: float = sin(a)
			var y_off: float = (side_curl_y * ca * ca + front_dip_y * sa * sa) * f * f
			var x: float = ca * r
			var z: float = sa * r * 1.03
			t_ring.append(Vector3(x, y_off + ht, z))
			b_ring.append(Vector3(x, y_off - ht, z))
		top_rings.append(t_ring)
		bot_rings.append(b_ring)

	# Top surface (+Y) & bottom surface (-Y)
	for ir in radial_steps:
		var f0: float = float(ir) / float(radial_steps)
		var f1: float = float(ir + 1) / float(radial_steps)
		var tr0: PackedVector3Array = top_rings[ir]
		var tr1: PackedVector3Array = top_rings[ir + 1]
		var br0: PackedVector3Array = bot_rings[ir]
		var br1: PackedVector3Array = bot_rings[ir + 1]
		for iu in segs:
			var u0: float = float(iu) / float(segs)
			var u1: float = float(iu + 1) / float(segs)
			# Top
			st.set_uv(Vector2(u0, f0)); st.add_vertex(tr0[iu])
			st.set_uv(Vector2(u0, f1)); st.add_vertex(tr1[iu])
			st.set_uv(Vector2(u1, f1)); st.add_vertex(tr1[iu + 1])
			st.set_uv(Vector2(u0, f0)); st.add_vertex(tr0[iu])
			st.set_uv(Vector2(u1, f1)); st.add_vertex(tr1[iu + 1])
			st.set_uv(Vector2(u1, f0)); st.add_vertex(tr0[iu + 1])
			# Bottom
			st.set_uv(Vector2(u0, f0)); st.add_vertex(br0[iu])
			st.set_uv(Vector2(u1, f1)); st.add_vertex(br1[iu + 1])
			st.set_uv(Vector2(u0, f1)); st.add_vertex(br1[iu])
			st.set_uv(Vector2(u0, f0)); st.add_vertex(br0[iu])
			st.set_uv(Vector2(u1, f0)); st.add_vertex(br0[iu + 1])
			st.set_uv(Vector2(u1, f1)); st.add_vertex(br1[iu + 1])

	# Outer rim (+radial outward) & inner edge (-radial inward)
	var t_out: PackedVector3Array = top_rings[radial_steps]
	var b_out: PackedVector3Array = bot_rings[radial_steps]
	var t_in: PackedVector3Array = top_rings[0]
	var b_in: PackedVector3Array = bot_rings[0]
	for iu in segs:
		var u0: float = float(iu) / float(segs)
		var u1: float = float(iu + 1) / float(segs)
		# Outer rim
		st.set_uv(Vector2(u0, 0.0)); st.add_vertex(t_out[iu])
		st.set_uv(Vector2(u0, 1.0)); st.add_vertex(b_out[iu])
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(b_out[iu + 1])
		st.set_uv(Vector2(u0, 0.0)); st.add_vertex(t_out[iu])
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(b_out[iu + 1])
		st.set_uv(Vector2(u1, 0.0)); st.add_vertex(t_out[iu + 1])
		# Inner edge
		st.set_uv(Vector2(u0, 0.0)); st.add_vertex(t_in[iu])
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(b_in[iu + 1])
		st.set_uv(Vector2(u0, 1.0)); st.add_vertex(b_in[iu])
		st.set_uv(Vector2(u0, 0.0)); st.add_vertex(t_in[iu])
		st.set_uv(Vector2(u1, 0.0)); st.add_vertex(t_in[iu + 1])
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(b_in[iu + 1])

	st.generate_normals()
	var m_res := st.commit()
	MB._proc_mesh_cache[ckey] = m_res
	return m_res


static func _build_open_collar_mesh(
	bot_r: float,
	top_r: float,
	height: float,
	thickness: float,
	arc_deg: float = 230.0,
	segs: int = 16
) -> ArrayMesh:
	var ckey := "sh_col:%.4f:%.4f:%.4f:%.4f:%.2f:%d" % [bot_r, top_r, height, thickness, arc_deg, segs]
	if MB._proc_mesh_cache.has(ckey):
		return MB._proc_mesh_cache[ckey]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var half_arc: float = deg_to_rad(arc_deg * 0.5)
	var center_ang: float = -PI * 0.5 # Centered around -Z (back of neck), open in front (+Z)

	var ob := PackedVector3Array()
	var ot := PackedVector3Array()
	var ib := PackedVector3Array()
	var it := PackedVector3Array()

	for i in segs + 1:
		var t: float = float(i) / float(segs)
		var a: float = center_ang - half_arc + t * (half_arc * 2.0)
		var ca: float = cos(a)
		var sa: float = sin(a)
		# Taper height slightly down at the open front lapels
		var lapel_h: float = height * (0.72 + 0.28 * sin(t * PI))
		ob.append(Vector3(ca * (bot_r + thickness), 0.0, sa * (bot_r + thickness)))
		ot.append(Vector3(ca * (top_r + thickness), lapel_h, sa * (top_r + thickness)))
		ib.append(Vector3(ca * bot_r, 0.0, sa * bot_r))
		it.append(Vector3(ca * top_r, lapel_h, sa * top_r))

	for i in segs:
		var u0: float = float(i) / float(segs)
		var u1: float = float(i + 1) / float(segs)
		# Outer surface (+radial)
		st.set_uv(Vector2(u0, 1.0)); st.add_vertex(ot[i])
		st.set_uv(Vector2(u0, 0.0)); st.add_vertex(ob[i])
		st.set_uv(Vector2(u1, 0.0)); st.add_vertex(ob[i + 1])
		st.set_uv(Vector2(u0, 1.0)); st.add_vertex(ot[i])
		st.set_uv(Vector2(u1, 0.0)); st.add_vertex(ob[i + 1])
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(ot[i + 1])
		# Inner surface (-radial)
		st.set_uv(Vector2(u0, 1.0)); st.add_vertex(it[i])
		st.set_uv(Vector2(u1, 0.0)); st.add_vertex(ib[i + 1])
		st.set_uv(Vector2(u0, 0.0)); st.add_vertex(ib[i])
		st.set_uv(Vector2(u0, 1.0)); st.add_vertex(it[i])
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(it[i + 1])
		st.set_uv(Vector2(u1, 0.0)); st.add_vertex(ib[i + 1])
		# Top rim (+Y)
		st.set_uv(Vector2(u0, 0.0)); st.add_vertex(it[i])
		st.set_uv(Vector2(u0, 1.0)); st.add_vertex(ot[i])
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(ot[i + 1])
		st.set_uv(Vector2(u0, 0.0)); st.add_vertex(it[i])
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(ot[i + 1])
		st.set_uv(Vector2(u1, 0.0)); st.add_vertex(it[i + 1])
		# Bottom rim (-Y)
		st.set_uv(Vector2(u0, 0.0)); st.add_vertex(ib[i])
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(ob[i + 1])
		st.set_uv(Vector2(u0, 1.0)); st.add_vertex(ob[i])
		st.set_uv(Vector2(u0, 0.0)); st.add_vertex(ib[i])
		st.set_uv(Vector2(u1, 0.0)); st.add_vertex(ib[i + 1])
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(ob[i + 1])

	# Front lapel end caps
	# Start cap (i = 0)
	st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(it[0])
	st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(ib[0])
	st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(ob[0])
	st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(it[0])
	st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(ob[0])
	st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(ot[0])
	# End cap (i = segs)
	st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(ot[segs])
	st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(ob[segs])
	st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(ib[segs])
	st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(ot[segs])
	st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(ib[segs])
	st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(it[segs])

	st.generate_normals()
	var m_res := st.commit()
	MB._proc_mesh_cache[ckey] = m_res
	return m_res
