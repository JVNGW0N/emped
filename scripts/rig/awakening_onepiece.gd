extends RefCounted

# Sculpted Anime 3D Awakening Transformations for One Piece Characters
# (Gear 5 Nika, Admiral Logia x3, Haki Emperor x5 — excludes Kaido which has dedicated modules)
# WebGL2 (gl_compatibility) 100% safe: uses RigMeshBuilder SurfaceTool ArrayMesh + toon/aura shaders.

const MB := preload("res://scripts/rig/rig_mesh_builder.gd")
const CSD := preload("res://scripts/character_style_data.gd")


static func build(
	root: Node3D,
	_rig: Node,
	form_id: String,
	accent_col: Color,
	accessory_id: int
) -> Dictionary:
	var result: Dictionary = {
		"hide_human_body": false,
		"rig_scale": 1.05,
		"hover_y": 0.04,
		"chains": [],
		"orbiters": [],
		"anim_parts": {},
		"palette": {},
		"custom_animate": animate,
	}

	if form_id == "gear5_nika":
		_build_gear5_nika(root, result)
	elif form_id == "admiral_logia":
		match accessory_id:
			CSD.AccessoryId.ADMIRAL_ICE:
				_build_admiral_ice(root, result)
			CSD.AccessoryId.ADMIRAL_LIGHT:
				_build_admiral_light(root, result)
			_:
				_build_admiral_magma(root, result)
	else:
		match accessory_id:
			CSD.AccessoryId.WIND_KATANA:
				_build_zoro_ashura(root, result)
			CSD.AccessoryId.FLAME_GAUNTLET:
				_build_ace_dai_enkai(root, result)
			CSD.AccessoryId.OP_SHANKS:
				_build_shanks_haki(root, result)
			CSD.AccessoryId.OP_LAW:
				_build_law_kroom(root, result)
			_:
				_build_gravity_emperor(root, result, accent_col)

	_disable_shadows_recursive(root)
	return result


# =============================================================================
# 1. LUFFY — GEAR 5 SUN GOD NIKA
# =============================================================================
static func _build_gear5_nika(root: Node3D, res: Dictionary) -> void:
	res["rig_scale"] = 1.06
	res["hover_y"] = 0.06
	res["palette"] = {
		"primary": Color(0.98, 0.99, 1.0),
		"rim": Color(1.0, 0.84, 0.34),
		"secondary": Color(0.84, 0.88, 0.96),
		"hair": Color(0.99, 0.99, 1.0),
		"pants": Color(0.97, 0.98, 1.0),
		"inner": Color(1.0, 0.99, 0.96),
		"iris": Color(1.0, 0.16, 0.24),
		"iris_emit": Color(1.0, 0.28, 0.32),
	}

	var white_cloud_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.99, 0.995, 1.0),
		Color(1.0, 0.88, 0.48),
		0.56,
		0.016,
		Color(0.10, 0.12, 0.20, 1.0)
	)
	var white_hair_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.99, 0.995, 1.0),
		Color(1.0, 0.90, 0.52),
		0.62,
		0.014,
		Color(0.08, 0.10, 0.18, 1.0)
	)
	var steam_veil_mat: ShaderMaterial = MB.make_aura_mat(
		Color(1.0, 0.99, 0.95),
		Color(1.0, 0.88, 0.46),
		0.40,
		1.45,
		1.8,
		3.6
	)
	var haki_red_mat: StandardMaterial3D = MB.make_glow_mat(Color(1.0, 0.14, 0.22), 2.9, 0.96, 0.0)
	var haki_gold_mat: StandardMaterial3D = MB.make_glow_mat(Color(1.0, 0.86, 0.20), 3.1, 0.94, 0.0)
	var haki_aura_mat: ShaderMaterial = MB.make_aura_mat(
		Color(0.95, 0.12, 0.20),
		Color(1.0, 0.86, 0.26),
		0.70,
		2.1,
		3.2,
		5.8
	)
	var eye_glow_mat: StandardMaterial3D = MB.make_glow_mat(Color(1.0, 0.18, 0.24), 3.2, 0.95, 0.0)

	# 1) Continuous sculpted floating white cloud Hagoromo scarf looping over shoulders & behind back
	var hagoromo_root := Node3D.new()
	hagoromo_root.name = "Gear5Hagoromo"
	root.add_child(hagoromo_root)

	var scarf_pts := PackedVector3Array()
	var scarf_rads := PackedFloat32Array()
	var veil_rads := PackedFloat32Array()
	var sample_count: int = 24
	for i in sample_count + 1:
		var u: float = float(i) / float(sample_count) # 0..1
		var s: float = (u - 0.5) * 2.0 # -1..+1 (left tip -> apex behind neck -> right tip)
		var arch: float = cos(s * PI * 0.5) # 0 at tips, 1 at center
		var shoulder_bump: float = sin(absf(s) * PI) # peaks over shoulders
		var x: float = s * 0.44 + signf(s) * shoulder_bump * 0.14
		var y: float = -0.02 + arch * 0.72 + shoulder_bump * 0.12
		var z: float = 0.22 * (1.0 - arch) - arch * 0.34 - shoulder_bump * 0.06
		scarf_pts.append(Vector3(x, y, z))

		var tip_taper: float = sin(u * PI)
		var billow: float = 1.0 + 0.22 * sin(u * PI * 9.0)
		var rad: float = (0.026 + 0.074 * pow(tip_taper, 0.55)) * billow
		scarf_rads.append(rad)
		veil_rads.append(rad * 1.32)

	var scarf_mesh: ArrayMesh = MB.build_lofted_tube(scarf_pts, scarf_rads, 12, true, true, Vector2(1.18, 0.92))
	MB.add_mesh(hagoromo_root, scarf_mesh, white_cloud_mat)
	var veil_mesh: ArrayMesh = MB.build_lofted_tube(scarf_pts, veil_rads, 10, false, false, Vector2(1.22, 0.98))
	MB.add_mesh(hagoromo_root, veil_mesh, steam_veil_mat)

	# Sculpted organic cloud puffs tucked along the Hagoromo arch and curling tails
	var puffs: Array = []
	var puff_indices: Array[int] = [2, 6, 9, 12, 15, 18, 22]
	for pi in puff_indices.size():
		var idx: int = puff_indices[pi]
		var p_pos: Vector3 = scarf_pts[idx]
		var base_r: float = 0.125 if idx == 12 else (0.105 if (idx == 6 or idx == 18) else 0.088)
		var puff: Node3D = MB.build_cloud_puff(hagoromo_root, white_cloud_mat, p_pos, base_r, 5, float(pi) * 1.15)
		puff.set_meta("base_pos", p_pos)
		puffs.append(puff)

	# Sun-god liberation light ribbon behind upper back
	var drum_ring_mesh: ArrayMesh = MB.build_band_ring(0.46, 0.46, 0.024, 0.010, 28)
	var drum_ring: MeshInstance3D = MB.add_mesh(
		hagoromo_root,
		drum_ring_mesh,
		steam_veil_mat,
		Vector3(0.0, 0.44, -0.32),
		Vector3(82.0, 0.0, 0.0)
	)

	# 2) Fiery white cloud-hair spikes crowning head (head center in awakening_rig_root is ~y=0.61)
	var hair_crown := Node3D.new()
	hair_crown.name = "NikaFlameHair"
	hair_crown.position = Vector3(0.0, 0.61, 0.0)
	root.add_child(hair_crown)

	var hair_specs: Array = [
		# [pos, rot_deg, length, base_r, curve_x, curve_z]
		[Vector3(0.0, 0.18, -0.02), Vector3(-16.0, 0.0, 0.0), 0.34, 0.072, 0.04, -0.14],
		[Vector3(-0.11, 0.16, 0.01), Vector3(-10.0, 0.0, 26.0), 0.30, 0.064, -0.10, -0.10],
		[Vector3(0.11, 0.16, 0.01), Vector3(-10.0, 0.0, -26.0), 0.30, 0.064, 0.10, -0.10],
		[Vector3(-0.19, 0.09, -0.02), Vector3(-14.0, 0.0, 52.0), 0.27, 0.056, -0.12, -0.08],
		[Vector3(0.19, 0.09, -0.02), Vector3(-14.0, 0.0, -52.0), 0.27, 0.056, 0.12, -0.08],
		[Vector3(-0.08, 0.14, -0.14), Vector3(-48.0, 0.0, 16.0), 0.29, 0.060, -0.06, -0.12],
		[Vector3(0.08, 0.14, -0.14), Vector3(-48.0, 0.0, -16.0), 0.29, 0.060, 0.06, -0.12],
		[Vector3(-0.06, 0.16, 0.11), Vector3(24.0, 0.0, 22.0), 0.22, 0.048, -0.07, 0.06],
		[Vector3(0.06, 0.16, 0.11), Vector3(24.0, 0.0, -22.0), 0.22, 0.048, 0.07, 0.06],
	]
	for hs_v in hair_specs:
		var hs: Array = hs_v as Array
		var sp_mesh: ArrayMesh = MB.build_curved_horn(
			float(hs[2]), float(hs[3]), 0.008, float(hs[4]), float(hs[5]), 7, 9
		)
		MB.add_mesh(hair_crown, sp_mesh, white_hair_mat, hs[0] as Vector3, hs[1] as Vector3)
	# Fluffy cartoon eyebrow curls & radiant crimson eye flares
	var eye_flares: Array = []
	for side_f in [-1.0, 1.0]:
		var side: float = float(side_f)
		var brow_curl: ArrayMesh = MB.build_curved_horn(0.09, 0.016, 0.006, side * 0.04, 0.01, 5, 7)
		MB.add_mesh(
			hair_crown,
			brow_curl,
			white_hair_mat,
			Vector3(side * 0.065, 0.032, 0.195),
			Vector3(0.0, 0.0, -side * 72.0)
		)
		var flare_mesh: ArrayMesh = MB.build_faceted_shard(0.11, 0.014, 4, 0.25)
		var flare: MeshInstance3D = MB.add_mesh(
			hair_crown,
			flare_mesh,
			eye_glow_mat,
			Vector3(side * 0.072, -0.008, 0.206),
			Vector3(0.0, side * 12.0, -side * 84.0)
		)
		eye_flares.append(flare)

	# 3) Crackling crimson-gold cartoon Haki lightning bolts
	var bolts: Array = []
	for bi in 6:
		var ang: float = (float(bi) / 6.0) * TAU + 0.35
		var bolt_pivot := Node3D.new()
		bolt_pivot.position = Vector3(cos(ang) * 0.42, 0.24 + sin(float(bi) * 1.9) * 0.16, sin(ang) * 0.30 - 0.08)
		bolt_pivot.rotation = Vector3(sin(ang) * 0.4, ang, cos(ang) * 0.35)
		root.add_child(bolt_pivot)
		var is_gold: bool = (bi % 2 == 1)
		var bolt_mesh: ArrayMesh = _build_zigzag_bolt(0.58, 0.016, 0.085, float(bi) * 2.1)
		MB.add_mesh(bolt_pivot, bolt_mesh, haki_gold_mat if is_gold else haki_red_mat)
		var aura_mesh: ArrayMesh = _build_zigzag_bolt(0.60, 0.030, 0.088, float(bi) * 2.1)
		MB.add_mesh(bolt_pivot, aura_mesh, haki_aura_mat)
		bolt_pivot.set_meta("base_rot", bolt_pivot.rotation)
		bolts.append(bolt_pivot)

	res["anim_parts"] = {
		"mode": "gear5_nika",
		"hagoromo": hagoromo_root,
		"puffs": puffs,
		"drum_ring": drum_ring,
		"hair_crown": hair_crown,
		"eye_flares": eye_flares,
		"bolts": bolts,
	}


# =============================================================================
# 2A. ADMIRAL MAGMA (AKAINU) — VOLCANIC OBSIDIAN-MAGMA WINGS & BOULDERS
# =============================================================================
static func _build_admiral_magma(root: Node3D, res: Dictionary) -> void:
	res["rig_scale"] = 1.08
	res["hover_y"] = 0.04
	res["palette"] = {
		"primary": Color(0.22, 0.06, 0.05),
		"rim": Color(1.0, 0.36, 0.04),
		"secondary": Color(0.11, 0.05, 0.05),
		"glove": Color(0.98, 0.26, 0.04),
		"iris": Color(1.0, 0.45, 0.06),
		"iris_emit": Color(1.0, 0.30, 0.02),
	}

	var obsidian_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.12, 0.07, 0.08),
		Color(1.0, 0.34, 0.04),
		0.74,
		0.018,
		Color(0.03, 0.01, 0.01, 1.0)
	)
	var lava_aura_mat: ShaderMaterial = MB.make_aura_mat(
		Color(1.0, 0.20, 0.02),
		Color(1.0, 0.84, 0.16),
		0.86,
		2.3,
		2.5,
		4.6
	)
	var magma_core_mat: StandardMaterial3D = MB.make_glow_mat(Color(1.0, 0.38, 0.04), 2.8, 0.96, 0.0)

	# 1) Towering volcanic obsidian-magma jagged wings
	var wing_left := Node3D.new()
	wing_left.name = "MagmaWingLeft"
	wing_left.position = Vector3(-0.20, 0.26, -0.22)
	root.add_child(wing_left)

	var wing_right := Node3D.new()
	wing_right.name = "MagmaWingRight"
	wing_right.position = Vector3(0.20, 0.26, -0.22)
	root.add_child(wing_right)

	var wings: Array = [wing_left, wing_right]
	for wi in 2:
		var side: float = -1.0 if wi == 0 else 1.0
		var wp: Node3D = wings[wi] as Node3D

		# Sculpted volcanic spine spar
		var spar_pts := PackedVector3Array([
			Vector3(0.0, 0.0, 0.0),
			Vector3(side * 0.28, 0.22, -0.14),
			Vector3(side * 0.62, 0.46, -0.26),
			Vector3(side * 0.96, 0.56, -0.34),
		])
		var spar_rads := PackedFloat32Array([0.078, 0.068, 0.052, 0.020])
		MB.add_mesh(wp, MB.build_lofted_tube(spar_pts, spar_rads, 8, true, true), obsidian_mat)

		# 5 towering obsidian jagged spires + nested lava vein shards per wing
		for si in 5:
			var t: float = float(si) / 4.0
			var len_rock: float = lerpf(0.68, 1.08, sin(t * PI * 0.78 + 0.25))
			var rad_rock: float = lerpf(0.088, 0.062, t)
			var base_p := Vector3(
				side * (0.16 + t * 0.72),
				0.08 + t * 0.40 - float(si % 2) * 0.05,
				-0.08 - t * 0.24
			)
			var spread_z: float = -side * (24.0 + t * 52.0)
			var tilt_x: float = -18.0 - t * 14.0
			var spire_mesh: ArrayMesh = MB.build_faceted_shard(len_rock, rad_rock, 5, 0.26)
			MB.add_mesh(wp, spire_mesh, obsidian_mat, base_p, Vector3(tilt_x, side * 12.0, spread_z))

			# Glowing lava vein shard emerging alongside the obsidian spire
			var vein_mesh: ArrayMesh = MB.build_faceted_shard(len_rock * 0.92, rad_rock * 0.82, 5, 0.22)
			MB.add_mesh(
				wp,
				vein_mesh,
				lava_aura_mat,
				base_p + Vector3(side * 0.02, -0.02, 0.03),
				Vector3(tilt_x + 4.0, side * 14.0, spread_z - side * 5.0)
			)

		# Lower jagged basalt pinion blade
		var low_shard: ArrayMesh = MB.build_faceted_shard(0.56, 0.068, 5, 0.28)
		MB.add_mesh(
			wp,
			low_shard,
			obsidian_mat,
			Vector3(side * 0.22, -0.04, -0.10),
			Vector3(-22.0, 0.0, -side * 108.0)
		)
		MB.add_mesh(
			wp,
			MB.build_faceted_shard(0.52, 0.056, 5, 0.25),
			lava_aura_mat,
			Vector3(side * 0.24, -0.05, -0.08),
			Vector3(-18.0, 0.0, -side * 112.0)
		)

	# 2) Glowing volcanic shoulder armor plates
	var pauldrons: Array = []
	for side_f in [-1.0, 1.0]:
		var side: float = float(side_f)
		var pauldron := Node3D.new()
		pauldron.position = Vector3(side * 0.35, 0.33, 0.0)
		root.add_child(pauldron)
		var plate_shell: ArrayMesh = MB.build_curved_horn(0.28, 0.115, 0.035, side * 0.10, -0.04, 6, 8)
		MB.add_mesh(pauldron, plate_shell, obsidian_mat, Vector3(0.0, -0.04, 0.0), Vector3(0.0, 0.0, -side * 58.0), Vector3(1.15, 1.0, 1.32))
		var ridge_spike: ArrayMesh = MB.build_faceted_shard(0.24, 0.052, 5, 0.30)
		MB.add_mesh(pauldron, ridge_spike, obsidian_mat, Vector3(side * 0.05, 0.04, -0.02), Vector3(-12.0, 0.0, -side * 38.0))
		var lava_trim: ArrayMesh = MB.build_faceted_shard(0.21, 0.046, 5, 0.28)
		MB.add_mesh(pauldron, lava_trim, lava_aura_mat, Vector3(side * 0.03, 0.02, 0.03), Vector3(8.0, 0.0, -side * 46.0))
		pauldron.set_meta("base_pos", pauldron.position)
		pauldron.set_meta("side", side)
		pauldrons.append(pauldron)

	# 3) Floating molten magma boulders orbiting shoulders
	var boulder_ring := Node3D.new()
	boulder_ring.name = "MagmaBoulderOrbit"
	boulder_ring.position = Vector3(0.0, 0.34, 0.0)
	root.add_child(boulder_ring)

	var boulders: Array = []
	for bi in 6:
		var ang: float = (float(bi) / 6.0) * TAU
		var b_node := Node3D.new()
		var rad_orb: float = 0.72 + float(bi % 2) * 0.10
		b_node.position = Vector3(cos(ang) * rad_orb, sin(ang * 2.0) * 0.12, sin(ang) * rad_orb)
		boulder_ring.add_child(b_node)
		var r_sz: float = 0.082 + float(bi % 3) * 0.018
		var chunk_a: ArrayMesh = MB.build_faceted_shard(r_sz * 2.1, r_sz, 5, 0.46)
		var chunk_b: ArrayMesh = MB.build_faceted_shard(r_sz * 1.8, r_sz * 0.9, 5, 0.50)
		MB.add_mesh(b_node, chunk_a, obsidian_mat, Vector3(0.0, -r_sz, 0.0), Vector3(20.0 * float(bi), 35.0 * float(bi), 18.0))
		MB.add_mesh(b_node, chunk_b, lava_aura_mat, Vector3(0.0, -r_sz * 0.85, 0.0), Vector3(-32.0, 48.0 * float(bi), 62.0))
		MB.add_sphere(b_node, r_sz * 0.52, Vector3.ZERO, magma_core_mat)
		b_node.set_meta("base_y", b_node.position.y)
		boulders.append(b_node)

	res["anim_parts"] = {
		"mode": "admiral_magma",
		"wing_left": wing_left,
		"wing_right": wing_right,
		"pauldrons": pauldrons,
		"orbit_ring": boulder_ring,
		"boulders": boulders,
	}


# =============================================================================
# 2B. ADMIRAL ICE (AOKIJI) — FROST-PHOENIX ICE WINGS, CROWN HALO & ICICLE LANCES
# =============================================================================
static func _build_admiral_ice(root: Node3D, res: Dictionary) -> void:
	res["rig_scale"] = 1.05
	res["hover_y"] = 0.05
	res["palette"] = {
		"primary": Color(0.22, 0.60, 0.88),
		"rim": Color(0.80, 0.99, 1.0),
		"secondary": Color(0.11, 0.28, 0.50),
		"glove": Color(0.60, 0.94, 1.0),
		"iris": Color(0.58, 0.96, 1.0),
		"iris_emit": Color(0.45, 0.92, 1.0),
	}

	var ice_toon_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.58, 0.92, 1.0),
		Color(0.96, 1.0, 1.0),
		0.80,
		0.015,
		Color(0.06, 0.22, 0.40, 1.0)
	)
	var ice_deep_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.24, 0.68, 0.94),
		Color(0.88, 0.99, 1.0),
		0.72,
		0.015,
		Color(0.04, 0.16, 0.34, 1.0)
	)
	var frost_aura_mat: ShaderMaterial = MB.make_aura_mat(
		Color(0.28, 0.86, 1.0),
		Color(0.95, 1.0, 1.0),
		0.68,
		2.0,
		1.5,
		3.4
	)

	# 1) Crystalline frost-phoenix ice wings (layered hexagonal faceted crystal blades + icy Fresnel aura)
	var wing_left := Node3D.new()
	wing_left.name = "FrostWingLeft"
	wing_left.position = Vector3(-0.18, 0.26, -0.22)
	root.add_child(wing_left)

	var wing_right := Node3D.new()
	wing_right.name = "FrostWingRight"
	wing_right.position = Vector3(0.18, 0.26, -0.22)
	root.add_child(wing_right)

	var wings: Array = [wing_left, wing_right]
	for wi in 2:
		var side: float = -1.0 if wi == 0 else 1.0
		var wp: Node3D = wings[wi] as Node3D

		# Curved glacial wing rachis
		var arch_pts := PackedVector3Array([
			Vector3(0.0, 0.0, 0.0),
			Vector3(side * 0.26, 0.26, -0.10),
			Vector3(side * 0.58, 0.44, -0.20),
			Vector3(side * 0.90, 0.46, -0.28),
		])
		var arch_rads := PackedFloat32Array([0.056, 0.048, 0.036, 0.012])
		MB.add_mesh(wp, MB.build_lofted_tube(arch_pts, arch_rads, 6, true, true), ice_deep_mat)

		# Primary row: 5 long hexagonal crystal pinions
		for fi in 5:
			var t: float = float(fi) / 4.0
			var len_c: float = lerpf(0.74, 1.12, sin(t * PI * 0.80 + 0.18))
			var pos_c := Vector3(side * (0.14 + t * 0.68), 0.10 + t * 0.34, -0.06 - t * 0.20)
			var rot_c := Vector3(-16.0 - t * 10.0, side * 10.0, -side * (34.0 + t * 48.0))
			var shard_m: ArrayMesh = MB.build_faceted_shard(len_c, 0.064 - t * 0.010, 6, 0.24)
			MB.add_mesh(wp, shard_m, ice_toon_mat, pos_c, rot_c, Vector3(1.0, 1.0, 0.52))
			var aura_m: ArrayMesh = MB.build_faceted_shard(len_c * 1.08, 0.078 - t * 0.010, 6, 0.24)
			MB.add_mesh(wp, aura_m, frost_aura_mat, pos_c + Vector3(0.0, 0.0, -0.015), rot_c, Vector3(1.08, 1.0, 0.58))

		# Secondary lower crystal plume tier (3 blades)
		for si in 3:
			var ts: float = float(si) / 2.0
			var pos_s := Vector3(side * (0.14 + ts * 0.36), -0.02 + ts * 0.10, -0.08 - ts * 0.08)
			var rot_s := Vector3(-20.0, side * 12.0, -side * (96.0 + ts * 22.0))
			MB.add_mesh(wp, MB.build_faceted_shard(0.56 - ts * 0.08, 0.048, 6, 0.25), ice_deep_mat, pos_s, rot_s, Vector3(1.0, 1.0, 0.5))
			MB.add_mesh(wp, MB.build_faceted_shard(0.60 - ts * 0.08, 0.058, 6, 0.25), frost_aura_mat, pos_s, rot_s, Vector3(1.05, 1.0, 0.55))

	# 2) Floating frost-crown halo above head
	var frost_crown := Node3D.new()
	frost_crown.name = "FrostCrownHalo"
	frost_crown.position = Vector3(0.0, 0.89, -0.05)
	root.add_child(frost_crown)
	var crown_band: ArrayMesh = MB.build_band_ring(0.28, 0.28, 0.028, 0.014, 12)
	MB.add_mesh(frost_crown, crown_band, frost_aura_mat)
	for ci in 8:
		var ca: float = (float(ci) / 8.0) * TAU
		var spire_len: float = 0.20 if (ci % 2 == 0) else 0.13
		var sp_m: ArrayMesh = MB.build_faceted_shard(spire_len, 0.026, 6, 0.26)
		MB.add_mesh(
			frost_crown,
			sp_m,
			ice_toon_mat if (ci % 2 == 0) else frost_aura_mat,
			Vector3(cos(ca) * 0.285, 0.0, sin(ca) * 0.285),
			Vector3(sin(ca) * 26.0, 0.0, -cos(ca) * 26.0)
		)

	# 3) Orbiting icicle lances (Partisan spears)
	var lance_ring := Node3D.new()
	lance_ring.name = "IcicleLanceOrbit"
	lance_ring.position = Vector3(0.0, 0.30, 0.0)
	root.add_child(lance_ring)

	var lances: Array = []
	for li in 6:
		var ang: float = (float(li) / 6.0) * TAU
		var lance := Node3D.new()
		lance.position = Vector3(cos(ang) * 0.74, sin(ang * 2.0) * 0.10, sin(ang) * 0.68)
		lance.rotation = Vector3(deg_to_rad(72.0), -ang, 0.0)
		lance_ring.add_child(lance)
		MB.add_mesh(lance, MB.build_faceted_shard(0.54, 0.036, 6, 0.20), ice_toon_mat, Vector3(0.0, -0.14, 0.0))
		MB.add_mesh(lance, MB.build_faceted_shard(0.58, 0.046, 6, 0.20), frost_aura_mat, Vector3(0.0, -0.15, 0.0))
		MB.add_mesh(lance, MB.build_faceted_shard(0.18, 0.030, 6, 0.30), ice_deep_mat, Vector3(0.0, -0.12, 0.0), Vector3(180.0, 0.0, 0.0))
		lance.set_meta("base_rot", lance.rotation)
		lance.set_meta("base_y", lance.position.y)
		lances.append(lance)

	res["anim_parts"] = {
		"mode": "admiral_ice",
		"wing_left": wing_left,
		"wing_right": wing_right,
		"frost_crown": frost_crown,
		"orbit_ring": lance_ring,
		"lances": lances,
	}


# =============================================================================
# 2C. ADMIRAL LIGHT (KIZARU) — GOLDEN SERAPH WINGS, YATA-NO-KAGAMI MANDALA & PHOTONS
# =============================================================================
static func _build_admiral_light(root: Node3D, res: Dictionary) -> void:
	res["rig_scale"] = 1.05
	res["hover_y"] = 0.08
	res["palette"] = {
		"primary": Color(0.96, 0.84, 0.20),
		"rim": Color(1.0, 0.99, 0.76),
		"secondary": Color(0.24, 0.20, 0.10),
		"glove": Color(1.0, 0.94, 0.40),
		"iris": Color(1.0, 0.96, 0.42),
		"iris_emit": Color(1.0, 0.90, 0.20),
	}

	var gold_metal_mat: StandardMaterial3D = MB.make_metal_mat(
		Color(1.0, 0.86, 0.24),
		0.88,
		0.16,
		Color(1.0, 0.84, 0.18),
		1.1,
		0.012
	)
	var laser_aura_mat: ShaderMaterial = MB.make_aura_mat(
		Color(1.0, 0.86, 0.14),
		Color(1.0, 1.0, 0.84),
		0.84,
		2.4,
		2.8,
		5.2
	)
	var photon_core_mat: StandardMaterial3D = MB.make_glow_mat(Color(1.0, 0.98, 0.62), 3.2, 1.0, 0.0)

	# 1) Radiant golden light-prism seraph wings (6 sharp geometric golden laser feathers via MB.build_wing_feather)
	var wing_left := Node3D.new()
	wing_left.name = "LightWingLeft"
	wing_left.position = Vector3(-0.20, 0.28, -0.22)
	root.add_child(wing_left)

	var wing_right := Node3D.new()
	wing_right.name = "LightWingRight"
	wing_right.position = Vector3(0.20, 0.28, -0.22)
	root.add_child(wing_right)

	var wings: Array = [wing_left, wing_right]
	for wi in 2:
		var side: float = -1.0 if wi == 0 else 1.0
		var wp: Node3D = wings[wi] as Node3D

		# Geometric golden prism mount bracket at wing root
		MB.add_mesh(wp, MB.build_faceted_shard(0.24, 0.068, 4, 0.45), gold_metal_mat, Vector3(side * 0.06, -0.06, -0.04), Vector3(0.0, 0.0, -side * 42.0))

		# 3 grand geometric golden laser feathers per wing (= 6 primary seraph feathers total!)
		# plus crisp inner metallic core ribs so they read razor-sharp from all angles
		var feather_specs: Array = [
			# [pos, pitch_x, yaw_offset, roll_z, length, width]
			[Vector3(side * 0.08, 0.18, -0.06), -34.0, 110.0, -side * 12.0, 1.18, 0.18],
			[Vector3(side * 0.12, 0.06, -0.08), -12.0, 118.0, -side * 6.0, 1.04, 0.16],
			[Vector3(side * 0.10, -0.08, -0.10), 14.0, 124.0, side * 4.0, 0.86, 0.14],
		]
		for fsv in feather_specs:
			var fs: Array = fsv as Array
			var f_pos: Vector3 = fs[0] as Vector3
			var f_rot := Vector3(float(fs[1]), side * float(fs[2]), float(fs[3]))
			var f_len: float = float(fs[4])
			var f_wid: float = float(fs[5])
			var core_m: ArrayMesh = MB.build_wing_feather(f_len * 0.86, f_wid * 0.56, 0.022, 0.04)
			var aura_m: ArrayMesh = MB.build_wing_feather(f_len, f_wid, 0.030, 0.05)
			MB.add_mesh(wp, core_m, gold_metal_mat, f_pos, f_rot)
			MB.add_mesh(wp, aura_m, laser_aura_mat, f_pos, f_rot)

	# 2) Glowing Yata-no-Kagami golden mirror mandala behind back
	var mandala_root := Node3D.new()
	mandala_root.name = "YataNoKagamiMandala"
	mandala_root.position = Vector3(0.0, 0.34, -0.36)
	root.add_child(mandala_root)

	var outer_ring := Node3D.new()
	mandala_root.add_child(outer_ring)
	MB.add_mesh(outer_ring, MB.build_band_ring(0.54, 0.54, 0.032, 0.020, 8), gold_metal_mat, Vector3.ZERO, Vector3(90.0, 0.0, 0.0))
	MB.add_mesh(outer_ring, MB.build_band_ring(0.58, 0.58, 0.018, 0.014, 8), laser_aura_mat, Vector3.ZERO, Vector3(90.0, 0.0, 22.5))
	for ri in 8:
		var a: float = (float(ri) / 8.0) * TAU
		var spoke: ArrayMesh = MB.build_faceted_shard(0.18, 0.026, 4, 0.30)
		MB.add_mesh(
			outer_ring,
			spoke,
			laser_aura_mat if (ri % 2 == 1) else gold_metal_mat,
			Vector3(cos(a) * 0.54, sin(a) * 0.54, 0.0),
			Vector3(0.0, 0.0, rad_to_deg(a) - 90.0)
		)

	var inner_ring := Node3D.new()
	mandala_root.add_child(inner_ring)
	MB.add_mesh(inner_ring, MB.build_band_ring(0.34, 0.34, 0.022, 0.014, 8), laser_aura_mat, Vector3.ZERO, Vector3(90.0, 0.0, 0.0))
	MB.add_sphere(inner_ring, 0.095, Vector3.ZERO, photon_core_mat, Vector3(1.0, 1.0, 0.35))

	# 3) Orbiting photon spheres (Yasakani no Magatama)
	var photon_ring := Node3D.new()
	photon_ring.name = "PhotonOrbit"
	photon_ring.position = Vector3(0.0, 0.28, 0.0)
	root.add_child(photon_ring)

	var photons: Array = []
	for pi in 8:
		var ang: float = (float(pi) / 8.0) * TAU
		var p_node := Node3D.new()
		p_node.position = Vector3(cos(ang) * 0.72, sin(ang * 2.0) * 0.14, sin(ang) * 0.72)
		photon_ring.add_child(p_node)
		MB.add_sphere(p_node, 0.052, Vector3.ZERO, photon_core_mat)
		MB.add_sphere(p_node, 0.088, Vector3.ZERO, laser_aura_mat)
		p_node.set_meta("base_y", p_node.position.y)
		photons.append(p_node)

	res["anim_parts"] = {
		"mode": "admiral_light",
		"wing_left": wing_left,
		"wing_right": wing_right,
		"mandala_outer": outer_ring,
		"mandala_inner": inner_ring,
		"orbit_ring": photon_ring,
		"photons": photons,
	}


# =============================================================================
# 3A. ZORO — ASHURA 9-SWORD DEMON FORM
# =============================================================================
static func _build_zoro_ashura(root: Node3D, res: Dictionary) -> void:
	res["rig_scale"] = 1.06
	res["hover_y"] = 0.02
	res["palette"] = {
		"primary": Color(0.08, 0.24, 0.18),
		"rim": Color(0.24, 1.0, 0.60),
		"secondary": Color(0.20, 0.08, 0.28),
		"iris": Color(1.0, 0.18, 0.24),
		"iris_emit": Color(1.0, 0.22, 0.28),
	}

	var demon_aura_mat: ShaderMaterial = MB.make_aura_mat(
		Color(0.26, 0.08, 0.48),
		Color(0.22, 1.0, 0.60),
		0.64,
		2.05,
		2.2,
		4.4
	)
	var mist_aura_mat: ShaderMaterial = MB.make_aura_mat(
		Color(0.12, 0.88, 0.48),
		Color(0.68, 0.34, 1.0),
		0.56,
		1.95,
		2.8,
		4.8
	)
	var katana_steel_mat: StandardMaterial3D = MB.make_metal_mat(
		Color(0.10, 0.16, 0.18),
		0.90,
		0.18,
		Color(0.18, 0.96, 0.56),
		0.85,
		0.012
	)
	var katana_edge_mat: ShaderMaterial = MB.make_aura_mat(
		Color(0.18, 0.98, 0.56),
		Color(0.76, 0.32, 1.0),
		0.76,
		2.25,
		3.0,
		5.2
	)
	var gold_tsuba_mat: StandardMaterial3D = MB.make_metal_mat(Color(0.95, 0.78, 0.22), 0.88, 0.22, Color(0.95, 0.75, 0.18), 0.5, 0.010)
	var demon_eye_mat: StandardMaterial3D = MB.make_glow_mat(Color(1.0, 0.18, 0.26), 3.2, 1.0, 0.0)

	# 1) Ethereal emerald-violet Ashura demon silhouette towering behind back
	var demon_root := Node3D.new()
	demon_root.name = "AshuraDemonSilhouette"
	demon_root.position = Vector3(0.0, 0.24, -0.32)
	root.add_child(demon_root)

	# Spectral demon mantle / shoulders
	var mantle_mesh: ArrayMesh = MB.build_curved_cape(0.78, 1.18, 0.98, 0.26, -0.28, 8, 6, 0.032)
	MB.add_mesh(demon_root, mantle_mesh, demon_aura_mat, Vector3(0.0, 0.34, -0.06))
	# Spectral demon torso & looming crowned head
	var torso_pts := PackedVector3Array([
		Vector3(0.0, -0.20, 0.0),
		Vector3(0.0, 0.18, -0.04),
		Vector3(0.0, 0.54, -0.02),
		Vector3(0.0, 0.80, 0.04),
	])
	var torso_rads := PackedFloat32Array([0.14, 0.28, 0.22, 0.17])
	MB.add_mesh(demon_root, MB.build_lofted_tube(torso_pts, torso_rads, 10, true, true, Vector2(1.25, 0.85)), demon_aura_mat)

	# Twin demonic curved horns & flanking Ashura phantom faces (glowing crimson eyes!)
	for side_f in [-1.0, 1.0]:
		var side: float = float(side_f)
		var horn_m: ArrayMesh = MB.build_curved_horn(0.46, 0.062, 0.008, side * 0.16, -0.10, 7, 8)
		MB.add_mesh(demon_root, horn_m, mist_aura_mat, Vector3(side * 0.14, 0.84, 0.0), Vector3(-16.0, 0.0, -side * 22.0))
		# Phantom side-face glowing eyes (Ashura has 3 faces, 6 eyes!)
		MB.add_mesh(
			demon_root,
			MB.build_faceted_shard(0.09, 0.016, 4, 0.30),
			demon_eye_mat,
			Vector3(side * 0.22, 0.72, 0.12),
			Vector3(0.0, side * 28.0, -side * 78.0)
		)
		MB.add_mesh(
			demon_root,
			MB.build_faceted_shard(0.08, 0.015, 4, 0.30),
			demon_eye_mat,
			Vector3(side * 0.08, 0.76, 0.18),
			Vector3(0.0, side * 8.0, -side * 82.0)
		)

	# 2) 4 Spectral extra arms, each gripping a glowing curved MB.build_blade_mesh katana!
	var ashura_arms: Array = []
	var arm_configs: Array = [
		# [pos, base_rot_deg, side, tier (0=upper, 1=lower)]
		[Vector3(-0.36, 0.42, -0.18), Vector3(-12.0, -24.0, 32.0), -1.0, 0],
		[Vector3(-0.42, 0.16, -0.16), Vector3(8.0, -32.0, 12.0), -1.0, 1],
		[Vector3(0.36, 0.42, -0.18), Vector3(-12.0, 24.0, -32.0), 1.0, 0],
		[Vector3(0.42, 0.16, -0.16), Vector3(8.0, 32.0, -12.0), 1.0, 1],
	]
	var blade_mesh: ArrayMesh = MB.build_blade_mesh(1.26, 0.070, 0.022, 0.095, 10, false)
	var blade_aura_mesh: ArrayMesh = MB.build_blade_mesh(1.32, 0.096, 0.032, 0.098, 10, false)
	var tsuba_mesh: ArrayMesh = MB.build_band_ring(0.052, 0.052, 0.016, 0.018, 12)

	for acv in arm_configs:
		var ac: Array = acv as Array
		var side: float = float(ac[2])
		var tier: int = int(ac[3])
		var arm_pivot := Node3D.new()
		arm_pivot.position = ac[0] as Vector3
		var br_deg: Vector3 = ac[1] as Vector3
		arm_pivot.rotation = Vector3(deg_to_rad(br_deg.x), deg_to_rad(br_deg.y), deg_to_rad(br_deg.z))
		root.add_child(arm_pivot)

		# Sculpted spectral arm extending outward and forward to grip the katana
		var arm_pts := PackedVector3Array([
			Vector3(0.0, 0.0, 0.0),
			Vector3(side * 0.24, 0.04 if tier == 0 else -0.04, 0.08),
			Vector3(side * 0.46, 0.02 if tier == 0 else -0.06, 0.26),
		])
		var arm_rads := PackedFloat32Array([0.072, 0.058, 0.052])
		MB.add_mesh(arm_pivot, MB.build_lofted_tube(arm_pts, arm_rads, 8, true, true), demon_aura_mat)
		MB.add_sphere(arm_pivot, 0.068, Vector3(side * 0.46, 0.02 if tier == 0 else -0.06, 0.26), mist_aura_mat)

		# Katana assembly in spectral hand
		var sword_node := Node3D.new()
		sword_node.position = Vector3(side * 0.46, 0.02 if tier == 0 else -0.06, 0.26)
		sword_node.rotation_degrees = Vector3(-16.0 if tier == 0 else 12.0, side * 18.0, side * 24.0)
		arm_pivot.add_child(sword_node)

		# Hilt extending slightly backward (-Z)
		var hilt_pts := PackedVector3Array([Vector3(0.0, 0.0, -0.26), Vector3(0.0, 0.0, 0.02)])
		var hilt_rads := PackedFloat32Array([0.022, 0.025])
		MB.add_mesh(sword_node, MB.build_lofted_tube(hilt_pts, hilt_rads, 8, true, true), demon_aura_mat)
		MB.add_mesh(sword_node, tsuba_mesh, gold_tsuba_mat, Vector3(0.0, 0.0, 0.02), Vector3(90.0, 0.0, 0.0))
		MB.add_mesh(sword_node, blade_mesh, katana_steel_mat, Vector3(0.0, 0.0, 0.03))
		MB.add_mesh(sword_node, blade_aura_mesh, katana_edge_mat, Vector3(0.0, 0.0, 0.03))

		arm_pivot.set_meta("base_rot", arm_pivot.rotation)
		arm_pivot.set_meta("side", side)
		arm_pivot.set_meta("tier", tier)
		ashura_arms.append(arm_pivot)

	# 3) Swirling green Conqueror's Haki mist tendrils & puffs
	var mist_vortex := Node3D.new()
	mist_vortex.name = "AshuraHakiMist"
	mist_vortex.position = Vector3(0.0, 0.06, 0.0)
	root.add_child(mist_vortex)

	for mi in 4:
		var base_ang: float = (float(mi) / 4.0) * TAU
		var m_pts := PackedVector3Array()
		var m_rads := PackedFloat32Array()
		for si in 14:
			var u: float = float(si) / 13.0
			var a: float = base_ang + u * PI * 1.65
			var r_swirl: float = lerpf(0.68, 0.42, u)
			m_pts.append(Vector3(cos(a) * r_swirl, -0.18 + u * 0.92, sin(a) * r_swirl))
			m_rads.append(0.012 + sin(u * PI) * 0.042)
		MB.add_mesh(mist_vortex, MB.build_lofted_tube(m_pts, m_rads, 7, false, false), mist_aura_mat)

	res["anim_parts"] = {
		"mode": "zoro_ashura",
		"demon_root": demon_root,
		"ashura_arms": ashura_arms,
		"mist_vortex": mist_vortex,
	}


# =============================================================================
# 3B. ACE — DAI ENKAI / FLAME EMPEROR
# =============================================================================
static func _build_ace_dai_enkai(root: Node3D, res: Dictionary) -> void:
	res["rig_scale"] = 1.06
	res["hover_y"] = 0.05
	res["palette"] = {
		"primary": Color(0.96, 0.34, 0.06),
		"rim": Color(1.0, 0.90, 0.30),
		"secondary": Color(0.32, 0.08, 0.04),
		"glove": Color(1.0, 0.54, 0.08),
		"iris": Color(1.0, 0.72, 0.16),
		"iris_emit": Color(1.0, 0.56, 0.06),
	}

	var flame_outer_mat: ShaderMaterial = MB.make_aura_mat(
		Color(1.0, 0.24, 0.02),
		Color(1.0, 0.88, 0.26),
		0.84,
		2.35,
		3.4,
		5.4
	)
	var flame_inner_mat: ShaderMaterial = MB.make_aura_mat(
		Color(1.0, 0.66, 0.08),
		Color(1.0, 0.98, 0.66),
		0.86,
		2.5,
		4.0,
		6.2
	)
	var ember_toon_mat: ShaderMaterial = MB.make_toon_mat(
		Color(1.0, 0.42, 0.06),
		Color(1.0, 0.94, 0.42),
		0.85,
		0.012,
		Color(0.36, 0.06, 0.01, 1.0)
	)
	var sun_core_mat: StandardMaterial3D = MB.make_glow_mat(Color(1.0, 0.96, 0.72), 3.4, 1.0, 0.0)

	# 1) Blazing phoenix-like twin fire wings (layered MB.build_wing_feather flame plumes)
	var wing_left := Node3D.new()
	wing_left.name = "PhoenixFireWingLeft"
	wing_left.position = Vector3(-0.18, 0.26, -0.20)
	root.add_child(wing_left)

	var wing_right := Node3D.new()
	wing_right.name = "PhoenixFireWingRight"
	wing_right.position = Vector3(0.18, 0.26, -0.20)
	root.add_child(wing_right)

	var wings: Array = [wing_left, wing_right]
	for wi in 2:
		var side: float = -1.0 if wi == 0 else 1.0
		var wp: Node3D = wings[wi] as Node3D

		# 5 grand outer blazing phoenix plumes
		for fi in 5:
			var t: float = float(fi) / 4.0
			var f_len: float = lerpf(1.18, 0.72, t)
			var f_wid: float = lerpf(0.22, 0.14, t)
			var f_pos := Vector3(side * (0.06 + t * 0.16), 0.22 - t * 0.30, -0.05 - t * 0.06)
			var f_rot := Vector3(-36.0 + t * 56.0, side * (108.0 + t * 18.0), -side * (16.0 - t * 14.0))
			MB.add_mesh(wp, MB.build_wing_feather(f_len, f_wid, 0.032, 0.18), flame_outer_mat, f_pos, f_rot)
			if fi < 3:
				MB.add_mesh(wp, MB.build_wing_feather(f_len * 0.76, f_wid * 0.62, 0.022, 0.14), flame_inner_mat, f_pos + Vector3(0.0, 0.0, 0.02), f_rot)

		# Curling ember crest licking upward off wing shoulder
		var crest: ArrayMesh = MB.build_curved_horn(0.46, 0.062, 0.008, side * 0.18, -0.10, 7, 8)
		MB.add_mesh(wp, crest, ember_toon_mat, Vector3(side * 0.12, 0.22, -0.06), Vector3(-18.0, 0.0, -side * 34.0))

	# 2) Miniature blazing sun-core (Dai Enkai Entei) hovering high behind shoulders
	var sun_root := Node3D.new()
	sun_root.name = "DaiEnkaiSunCore"
	sun_root.position = Vector3(0.0, 0.96, -0.34)
	root.add_child(sun_root)

	MB.add_sphere(sun_root, 0.22, Vector3.ZERO, sun_core_mat)
	MB.add_sphere(sun_root, 0.30, Vector3.ZERO, flame_inner_mat)
	MB.add_sphere(sun_root, 0.37, Vector3.ZERO, flame_outer_mat)

	var sun_flares := Node3D.new()
	sun_root.add_child(sun_flares)
	for si in 8:
		var ang: float = (float(si) / 8.0) * TAU
		var prom: ArrayMesh = MB.build_curved_horn(0.28, 0.056, 0.006, 0.12, 0.04, 6, 7)
		MB.add_mesh(
			sun_flares,
			prom,
			flame_outer_mat if (si % 2 == 0) else flame_inner_mat,
			Vector3(cos(ang) * 0.24, sin(ang) * 0.24, 0.0),
			Vector3(0.0, 0.0, rad_to_deg(ang) - 90.0)
		)

	# 3) Rising flame-emperor vortex wisps
	var fire_swirl := Node3D.new()
	fire_swirl.position = Vector3(0.0, 0.02, 0.0)
	root.add_child(fire_swirl)
	for wi in 3:
		var ba: float = (float(wi) / 3.0) * TAU
		var f_pts := PackedVector3Array()
		var f_rads := PackedFloat32Array()
		for k in 12:
			var u: float = float(k) / 11.0
			var a: float = ba + u * PI * 1.4
			var r: float = lerpf(0.58, 0.36, u)
			f_pts.append(Vector3(cos(a) * r, -0.14 + u * 0.86, sin(a) * r))
			f_rads.append(0.010 + sin(u * PI) * 0.036)
		MB.add_mesh(fire_swirl, MB.build_lofted_tube(f_pts, f_rads, 7, false, false), flame_outer_mat)

	res["anim_parts"] = {
		"mode": "ace_dai_enkai",
		"wing_left": wing_left,
		"wing_right": wing_right,
		"sun_root": sun_root,
		"sun_flares": sun_flares,
		"fire_swirl": fire_swirl,
	}


# =============================================================================
# 3C. SHANKS — CONQUEROR'S HAKI EMPEROR
# =============================================================================
static func _build_shanks_haki(root: Node3D, res: Dictionary) -> void:
	res["rig_scale"] = 1.06
	res["hover_y"] = 0.02
	res["palette"] = {
		"primary": Color(0.12, 0.04, 0.07),
		"rim": Color(1.0, 0.08, 0.20),
		"secondary": Color(0.24, 0.04, 0.08),
		"hair": Color(0.76, 0.10, 0.14),
		"iris": Color(1.0, 0.12, 0.20),
		"iris_emit": Color(1.0, 0.16, 0.24),
	}

	var black_core_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.02, 0.01, 0.03),
		Color(1.0, 0.08, 0.20),
		0.90,
		0.015,
		Color(0.98, 0.06, 0.18, 1.0)
	)
	var crimson_haki_mat: ShaderMaterial = MB.make_aura_mat(
		Color(0.88, 0.03, 0.14),
		Color(1.0, 0.30, 0.36),
		0.80,
		2.4,
		3.6,
		6.4
	)
	var cloak_aura_mat: ShaderMaterial = MB.make_aura_mat(
		Color(0.06, 0.01, 0.04),
		Color(1.0, 0.08, 0.20),
		0.76,
		2.15,
		2.8,
		4.8
	)
	var fierce_eye_mat: StandardMaterial3D = MB.make_glow_mat(Color(1.0, 0.10, 0.20), 3.4, 1.0, 0.0)

	# 1) Intense jagged black-core & crimson-rim Conqueror's Haki lightning arcs
	var bolts: Array = []
	for bi in 8:
		var ang: float = (float(bi) / 8.0) * TAU
		var bp := Node3D.new()
		var r_off: float = 0.36 + float(bi % 2) * 0.14
		bp.position = Vector3(cos(ang) * r_off, 0.14 + float(bi % 3) * 0.16, sin(ang) * r_off - 0.08)
		bp.rotation = Vector3(sin(ang) * 0.45, ang, cos(ang) * 0.55)
		root.add_child(bp)

		var len_b: float = 0.72 + float(bi % 3) * 0.14
		var core_m: ArrayMesh = _build_zigzag_bolt(len_b, 0.020, 0.115, float(bi) * 1.73)
		var rim_m: ArrayMesh = _build_zigzag_bolt(len_b * 1.04, 0.036, 0.118, float(bi) * 1.73)
		MB.add_mesh(bp, core_m, black_core_mat)
		MB.add_mesh(bp, rim_m, crimson_haki_mat)
		bp.set_meta("base_rot", bp.rotation)
		bolts.append(bp)

	# 2) Tattered crimson-black aura cloak waves billowing behind shoulders
	var cloak_root := Node3D.new()
	cloak_root.name = "ShanksHakiCloak"
	cloak_root.position = Vector3(0.0, 0.28, -0.18)
	root.add_child(cloak_root)

	var main_cape: ArrayMesh = MB.build_curved_cape(0.64, 1.28, 1.16, 0.24, -0.44, 10, 8, 0.026)
	MB.add_mesh(cloak_root, main_cape, cloak_aura_mat)

	var chains: Array = res["chains"] as Array
	for ti in 4:
		var side_t: float = (float(ti) - 1.5) / 1.5 # -1.0 .. +1.0
		var c0 := Node3D.new()
		c0.position = Vector3(side_t * 0.26, 0.12 - absf(side_t) * 0.08, -0.10)
		var r0 := Vector3(deg_to_rad(-16.0), deg_to_rad(-side_t * 24.0), 0.0)
		c0.rotation = r0
		cloak_root.add_child(c0)
		MB.add_mesh(c0, MB.build_wing_feather(0.44, 0.13, 0.020, 0.06), crimson_haki_mat, Vector3.ZERO, Vector3(0.0, 180.0, 0.0))

		var c1 := Node3D.new()
		c1.position = Vector3(0.0, 0.0, -0.40)
		var r1 := Vector3(deg_to_rad(10.0), 0.0, 0.0)
		c1.rotation = r1
		c0.add_child(c1)
		MB.add_mesh(c1, MB.build_wing_feather(0.46, 0.10, 0.016, 0.08), black_core_mat, Vector3.ZERO, Vector3(0.0, 180.0, 0.0))

		chains.append({
			"nodes": [c0, c1],
			"base_rots": [r0, r1],
			"phase": float(ti) * 1.15,
			"amp": 0.24,
			"speed": 6.4,
		})

	# 3) Fierce glowing Conqueror's eyes + crimson intimidation gleam
	var eye_glints: Array = []
	for side_f in [-1.0, 1.0]:
		var side: float = float(side_f)
		var glint: MeshInstance3D = MB.add_mesh(
			root,
			MB.build_faceted_shard(0.18, 0.015, 4, 0.22),
			fierce_eye_mat,
			Vector3(side * 0.072, 0.598, 0.212),
			Vector3(0.0, side * 14.0, -side * 82.0)
		)
		eye_glints.append(glint)

	res["anim_parts"] = {
		"mode": "shanks_haki",
		"bolts": bolts,
		"cloak_root": cloak_root,
		"eye_glints": eye_glints,
	}


# =============================================================================
# 3D. LAW — K-ROOM / OPE OPE AWAKENING
# =============================================================================
static func _build_law_kroom(root: Node3D, res: Dictionary) -> void:
	res["rig_scale"] = 1.04
	res["hover_y"] = 0.07
	res["palette"] = {
		"primary": Color(0.10, 0.14, 0.22),
		"rim": Color(0.16, 0.96, 1.0),
		"secondary": Color(0.07, 0.24, 0.34),
		"iris": Color(0.28, 0.98, 1.0),
		"iris_emit": Color(0.20, 0.94, 1.0),
	}

	var kroom_band_mat: ShaderMaterial = MB.make_aura_mat(
		Color(0.08, 0.84, 1.0),
		Color(0.82, 1.0, 1.0),
		0.76,
		2.3,
		2.2,
		4.4
	)
	var kroom_shell_mat: ShaderMaterial = MB.make_aura_mat(
		Color(0.06, 0.72, 1.0),
		Color(0.68, 0.98, 1.0),
		0.18,
		1.55,
		1.2,
		2.8
	)
	var blade_coat_mat: ShaderMaterial = MB.make_aura_mat(
		Color(0.12, 0.94, 1.0),
		Color(0.92, 1.0, 1.0),
		0.82,
		2.5,
		3.2,
		5.4
	)
	var node_glow_mat: StandardMaterial3D = MB.make_glow_mat(Color(0.62, 0.98, 1.0), 3.0, 0.96, 0.0)

	# 1) Translucent electric-cyan spherical geodesic energy rings (3 tilted intersecting slim aura bands)
	var kroom_center := Node3D.new()
	kroom_center.name = "KRoomGeodesicSphere"
	kroom_center.position = Vector3(0.0, 0.26, 0.0)
	root.add_child(kroom_center)

	# Subtle translucent spherical ROOM dome veil
	var dome_mesh := SphereMesh.new()
	dome_mesh.radius = 0.76
	dome_mesh.height = 1.52
	dome_mesh.radial_segments = 24
	dome_mesh.rings = 14
	var dome_mi: MeshInstance3D = MB.add_mesh(kroom_center, dome_mesh, kroom_shell_mat)

	var gyro_rings: Array = []
	var ring_configs: Array = [
		# [radius, height, thickness, init_rot_deg]
		[0.74, 0.032, 0.012, Vector3(32.0, 0.0, 22.0)],
		[0.79, 0.028, 0.011, Vector3(-46.0, 58.0, -24.0)],
		[0.84, 0.026, 0.011, Vector3(74.0, -34.0, 48.0)],
	]
	for ri in ring_configs.size():
		var rc: Array = ring_configs[ri] as Array
		var r_rad: float = float(rc[0])
		var ring_node := Node3D.new()
		ring_node.rotation_degrees = rc[3] as Vector3
		kroom_center.add_child(ring_node)

		var band_m: ArrayMesh = MB.build_band_ring(r_rad, r_rad, float(rc[1]), float(rc[2]), 32)
		MB.add_mesh(ring_node, band_m, kroom_band_mat)

		# 4 geodesic node prisms on each ring
		for ni in 4:
			var na: float = (float(ni) / 4.0) * TAU
			var node_p: ArrayMesh = MB.build_faceted_shard(0.085, 0.022, 4, 0.5)
			MB.add_mesh(
				ring_node,
				node_p,
				node_glow_mat,
				Vector3(cos(na) * r_rad, -0.042, sin(na) * r_rad)
			)
		gyro_rings.append(ring_node)

	# 2) Glowing cyan surgical blade coat energy around right arm
	var arm_coat := Node3D.new()
	arm_coat.name = "LawSurgicalBladeCoat"
	arm_coat.position = Vector3(0.36, 0.16, 0.12)
	root.add_child(arm_coat)

	# Helical surgical K-ROOM energy coil wrapping right forearm
	var coil_pts := PackedVector3Array()
	var coil_rads := PackedFloat32Array()
	for ci in 18:
		var u: float = float(ci) / 17.0
		var ang: float = u * TAU * 2.2
		coil_pts.append(Vector3(cos(ang) * 0.11, 0.12 - u * 0.24, -0.06 + u * 0.36 + sin(ang) * 0.06))
		coil_rads.append(0.012 + sin(u * PI) * 0.014)
	MB.add_mesh(arm_coat, MB.build_lofted_tube(coil_pts, coil_rads, 7, true, true), blade_coat_mat)

	# Sculpted glowing cyan Anesthesia K-ROOM surgical blade energy extension
	var surg_blade: ArrayMesh = MB.build_blade_mesh(1.36, 0.086, 0.032, 0.055, 10, false)
	var surg_core: ArrayMesh = MB.build_blade_mesh(1.24, 0.042, 0.016, 0.050, 10, false)
	var blade_pivot := Node3D.new()
	blade_pivot.position = Vector3(0.02, -0.06, 0.16)
	blade_pivot.rotation_degrees = Vector3(-10.0, -8.0, 0.0)
	arm_coat.add_child(blade_pivot)
	MB.add_mesh(blade_pivot, surg_blade, blade_coat_mat)
	MB.add_mesh(blade_pivot, surg_core, node_glow_mat)

	res["anim_parts"] = {
		"mode": "law_kroom",
		"kroom_center": kroom_center,
		"kroom_dome": dome_mi,
		"gyro_rings": gyro_rings,
		"arm_coat": arm_coat,
		"blade_pivot": blade_pivot,
	}


# =============================================================================
# 3E. GRAVITY HAMMER / FALLBACK — GRAVITY EMPEROR (FRACTURED METEORS & WARPED WELLS)
# =============================================================================
static func _build_gravity_emperor(root: Node3D, res: Dictionary, accent_col: Color) -> void:
	res["rig_scale"] = 1.07
	res["hover_y"] = 0.06

	var grav_col: Color = Color(0.66, 0.22, 1.0) if accent_col.get_luminance() < 0.05 else accent_col
	var rim_col: Color = grav_col.lightened(0.45)
	res["palette"] = {
		"primary": grav_col.darkened(0.58),
		"rim": rim_col,
		"secondary": grav_col.darkened(0.74),
		"iris": rim_col,
		"iris_emit": grav_col,
	}

	var meteor_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.16, 0.10, 0.24),
		rim_col,
		0.68,
		0.018,
		Color(0.04, 0.02, 0.08, 1.0)
	)
	var grav_aura_mat: ShaderMaterial = MB.make_aura_mat(
		grav_col,
		rim_col,
		0.72,
		2.15,
		2.2,
		4.2
	)
	var void_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.03, 0.01, 0.06),
		rim_col,
		0.95,
		0.016,
		Color(grav_col.r, grav_col.g, grav_col.b, 1.0)
	)

	# 1) Orbiting dark-violet fractured gravity meteor rocks
	var meteor_ring := Node3D.new()
	meteor_ring.name = "GravityMeteorOrbit"
	meteor_ring.position = Vector3(0.0, 0.28, 0.0)
	root.add_child(meteor_ring)

	var meteors: Array = []
	for mi in 7:
		var ang: float = (float(mi) / 7.0) * TAU
		var m_node := Node3D.new()
		var r_orb: float = 0.78 + float(mi % 2) * 0.12
		m_node.position = Vector3(cos(ang) * r_orb, sin(ang * 2.0) * 0.16, sin(ang) * r_orb)
		meteor_ring.add_child(m_node)
		var sz: float = 0.085 + float(mi % 3) * 0.022
		MB.add_mesh(m_node, MB.build_faceted_shard(sz * 2.2, sz, 5, 0.44), meteor_mat, Vector3(0.0, -sz, 0.0), Vector3(float(mi) * 28.0, float(mi) * 42.0, 18.0))
		MB.add_mesh(m_node, MB.build_faceted_shard(sz * 1.9, sz * 0.85, 5, 0.52), grav_aura_mat, Vector3(0.0, -sz * 0.9, 0.0), Vector3(-40.0, float(mi) * 55.0, 74.0))
		m_node.set_meta("base_pos", m_node.position)
		meteors.append(m_node)

	# 2) Warped purple gravity well bands (undulating non-flat gravitational wave loops)
	var well_bands: Array = []
	for bi in 3:
		var band_pivot := Node3D.new()
		band_pivot.position = Vector3(0.0, 0.10 + float(bi) * 0.22, 0.0)
		band_pivot.rotation_degrees = Vector3(18.0 * float(bi - 1), float(bi) * 45.0, -14.0 * float(bi - 1))
		root.add_child(band_pivot)
		var w_pts := PackedVector3Array()
		var w_rads := PackedFloat32Array()
		var segs: int = 28
		var r_band: float = 0.62 + float(bi) * 0.13
		for si in segs + 1:
			var a: float = (float(si) / float(segs)) * TAU
			var warp_y: float = sin(a * 3.0 + float(bi) * 1.4) * 0.085
			var warp_r: float = r_band + cos(a * 2.0) * 0.055
			w_pts.append(Vector3(cos(a) * warp_r, warp_y, sin(a) * warp_r))
			w_rads.append(0.018 + 0.008 * absf(sin(a * 3.0)))
		MB.add_mesh(band_pivot, MB.build_lofted_tube(w_pts, w_rads, 7, false, false), grav_aura_mat)
		well_bands.append(band_pivot)

	# 3) Floating dark singularity core behind upper back
	var sing_core: MeshInstance3D = MB.add_sphere(root, 0.14, Vector3(0.0, 0.56, -0.34), void_mat)
	MB.add_sphere(sing_core, 0.21, Vector3.ZERO, grav_aura_mat)

	res["anim_parts"] = {
		"mode": "gravity_emperor",
		"orbit_ring": meteor_ring,
		"meteors": meteors,
		"well_bands": well_bands,
		"sing_core": sing_core,
	}


# =============================================================================
# SHARED CUSTOM ANIMATOR
# =============================================================================
static func animate(
	t: float,
	dt: float,
	state: int,
	attack_phase: String,
	attack_id: String,
	anim_parts: Dictionary
) -> void:
	if anim_parts.is_empty():
		return

	var mode: String = str(anim_parts.get("mode", ""))
	var is_attack: bool = (state == 4)
	var is_active: bool = is_attack and (attack_phase == "active")
	var is_windup: bool = is_attack and (attack_phase == "windup")
	var is_dash: bool = (state == 2 or state == 5)
	var is_charge: bool = (state == 11)
	var blend: float = clampf(dt * 14.0, 0.0, 1.0)

	match mode:
		"gear5_nika":
			_animate_gear5(t, dt, is_attack, is_active, is_dash, is_charge, blend, anim_parts)
		"admiral_magma":
			_animate_magma(t, dt, is_attack, is_active, is_windup, is_dash, is_charge, blend, anim_parts)
		"admiral_ice":
			_animate_ice(t, dt, is_attack, is_active, is_windup, is_dash, is_charge, blend, anim_parts)
		"admiral_light":
			_animate_light(t, dt, is_attack, is_active, is_windup, is_dash, is_charge, blend, anim_parts)
		"zoro_ashura":
			_animate_ashura(t, dt, is_attack, is_active, is_windup, is_dash, attack_id, blend, anim_parts)
		"ace_dai_enkai":
			_animate_ace(t, dt, is_attack, is_active, is_windup, is_dash, is_charge, blend, anim_parts)
		"shanks_haki":
			_animate_shanks(t, dt, is_attack, is_active, is_dash, is_charge, blend, anim_parts)
		"law_kroom":
			_animate_law(t, dt, is_attack, is_active, is_dash, is_charge, blend, anim_parts)
		"gravity_emperor":
			_animate_gravity(t, dt, is_attack, is_active, is_windup, is_dash, blend, anim_parts)


static func _animate_gear5(
	t: float,
	dt: float,
	is_attack: bool,
	is_active: bool,
	is_dash: bool,
	is_charge: bool,
	blend: float,
	parts: Dictionary
) -> void:
	# Rubbery joyful Gear 5 Hagoromo bobbing bounce + squash & stretch!
	var hagoromo: Node3D = parts.get("hagoromo", null) as Node3D
	if is_instance_valid(hagoromo):
		var bounce_freq: float = 10.5 if (is_dash or is_attack) else 6.4
		var bounce_amp: float = 0.075 if (is_dash or is_active) else 0.045
		var s: float = sin(t * bounce_freq)
		var target_pos := Vector3(0.0, s * bounce_amp, -0.05 if is_dash else 0.0)
		var sq: float = 0.08 if is_active else 0.045
		var target_scl := Vector3(1.0 + s * sq, 1.0 - s * sq * 0.85, 1.0 + s * sq * 0.6)
		var target_rot := Vector3(0.16 if is_dash else s * 0.06, sin(t * 3.2) * 0.07, cos(t * 3.6) * 0.05)
		hagoromo.position = hagoromo.position.lerp(target_pos, blend)
		hagoromo.scale = hagoromo.scale.lerp(target_scl, blend)
		hagoromo.rotation = hagoromo.rotation.lerp(target_rot, blend)

	var puffs: Array = parts.get("puffs", []) as Array
	for i in puffs.size():
		var puff: Node3D = puffs[i] as Node3D
		if is_instance_valid(puff):
			var bp: Vector3 = puff.get_meta("base_pos") as Vector3
			var p_wave: float = sin(t * 7.2 + float(i) * 0.95)
			puff.position.y = bp.y + p_wave * 0.028
			var ps: float = 1.0 + p_wave * 0.09
			puff.scale = Vector3(ps, 1.0 / sqrt(ps), ps)

	var drum_ring: Node3D = parts.get("drum_ring", null) as Node3D
	if is_instance_valid(drum_ring):
		drum_ring.rotation.y += dt * (4.2 if (is_attack or is_dash) else 1.8)

	var hair: Node3D = parts.get("hair_crown", null) as Node3D
	if is_instance_valid(hair):
		var hs: float = 1.0 + sin(t * 11.0) * (0.07 if (is_active or is_charge) else 0.03)
		hair.scale = Vector3(hs, 1.0 + cos(t * 11.0) * 0.05, hs)

	var flares: Array = parts.get("eye_flares", []) as Array
	for fi in flares.size():
		var fl: Node3D = flares[fi] as Node3D
		if is_instance_valid(fl):
			var fs: float = (1.65 if is_active else (1.25 if is_dash else 0.95)) + sin(t * 18.0 + float(fi)) * 0.18
			fl.scale = Vector3(1.0, fs, 1.0)

	# Stepped cartoon Haki lightning crackle
	var step_t: float = floor(t * 14.0)
	var bolts: Array = parts.get("bolts", []) as Array
	for bi in bolts.size():
		var b: Node3D = bolts[bi] as Node3D
		if is_instance_valid(b):
			var br: Vector3 = b.get_meta("base_rot") as Vector3
			var jitter: float = sin(step_t * 3.7 + float(bi) * 2.3)
			b.rotation = br + Vector3(jitter * 0.35, sin(step_t * 2.9 + float(bi)) * 0.45, cos(step_t * 4.1 + float(bi)) * 0.35)
			var bs: float = (1.28 if (is_active or is_charge) else 0.95) + absf(jitter) * 0.24
			b.scale = Vector3.ONE * bs


static func _animate_wings_generic(
	t: float,
	is_attack: bool,
	is_active: bool,
	is_windup: bool,
	is_dash: bool,
	is_charge: bool,
	blend: float,
	parts: Dictionary,
	idle_amp: float,
	idle_spd: float
) -> void:
	var wl: Node3D = parts.get("wing_left", null) as Node3D
	var wr: Node3D = parts.get("wing_right", null) as Node3D
	var beat: float = sin(t * idle_spd) * idle_amp
	var yaw_flare: float = 0.0
	var pitch_flare: float = 0.0
	var roll_flare: float = 0.0
	var scl_boost: float = 1.0

	if is_active:
		yaw_flare = 0.48
		pitch_flare = -0.18
		roll_flare = 0.16
		scl_boost = 1.18
	elif is_windup or is_charge:
		yaw_flare = -0.26
		pitch_flare = 0.10
		roll_flare = -0.10
		scl_boost = 0.96
	elif is_dash:
		yaw_flare = -0.34
		pitch_flare = 0.24
		roll_flare = 0.22
		scl_boost = 1.12
	elif is_attack:
		yaw_flare = 0.22
		scl_boost = 1.08

	if is_instance_valid(wl):
		var tl_rot := Vector3(pitch_flare + beat * 0.25, -yaw_flare - beat, roll_flare + beat * 0.4)
		wl.rotation = wl.rotation.lerp(tl_rot, blend)
		wl.scale = wl.scale.lerp(Vector3.ONE * scl_boost, blend)
	if is_instance_valid(wr):
		var tr_rot := Vector3(pitch_flare + beat * 0.25, yaw_flare + beat, -roll_flare - beat * 0.4)
		wr.rotation = wr.rotation.lerp(tr_rot, blend)
		wr.scale = wr.scale.lerp(Vector3.ONE * scl_boost, blend)


static func _animate_magma(
	t: float,
	dt: float,
	is_attack: bool,
	is_active: bool,
	is_windup: bool,
	is_dash: bool,
	is_charge: bool,
	blend: float,
	parts: Dictionary
) -> void:
	_animate_wings_generic(t, is_attack, is_active, is_windup, is_dash, is_charge, blend, parts, 0.14, 3.6)

	var ring: Node3D = parts.get("orbit_ring", null) as Node3D
	if is_instance_valid(ring):
		ring.rotation.y += dt * (4.4 if (is_active or is_dash) else 1.7)
		ring.position.y = 0.34 + sin(t * 3.4) * 0.04

	var boulders: Array = parts.get("boulders", []) as Array
	for bi in boulders.size():
		var b: Node3D = boulders[bi] as Node3D
		if is_instance_valid(b):
			b.rotation.x += dt * (1.8 + float(bi % 3) * 0.5)
			b.rotation.z += dt * (1.4 + float(bi % 2) * 0.6)
			var by: float = float(b.get_meta("base_y"))
			b.position.y = by + sin(t * 4.5 + float(bi) * 1.1) * 0.045

	var pauldrons: Array = parts.get("pauldrons", []) as Array
	for pi in pauldrons.size():
		var p: Node3D = pauldrons[pi] as Node3D
		if is_instance_valid(p):
			var bp: Vector3 = p.get_meta("base_pos") as Vector3
			var side: float = float(p.get_meta("side"))
			var flare_x: float = side * (0.06 if is_active else (0.03 if is_charge else 0.0))
			p.position = p.position.lerp(bp + Vector3(flare_x, 0.02 if is_active else 0.0, 0.0), blend)


static func _animate_ice(
	t: float,
	dt: float,
	is_attack: bool,
	is_active: bool,
	is_windup: bool,
	is_dash: bool,
	is_charge: bool,
	blend: float,
	parts: Dictionary
) -> void:
	_animate_wings_generic(t, is_attack, is_active, is_windup, is_dash, is_charge, blend, parts, 0.16, 4.2)

	var crown: Node3D = parts.get("frost_crown", null) as Node3D
	if is_instance_valid(crown):
		crown.rotation.y += dt * (2.8 if (is_active or is_dash) else 1.1)
		crown.position.y = 0.89 + sin(t * 3.8) * 0.032

	var ring: Node3D = parts.get("orbit_ring", null) as Node3D
	if is_instance_valid(ring):
		ring.rotation.y += dt * (4.6 if (is_active or is_dash) else 1.6)

	var lances: Array = parts.get("lances", []) as Array
	for li in lances.size():
		var lc: Node3D = lances[li] as Node3D
		if is_instance_valid(lc):
			var br: Vector3 = lc.get_meta("base_rot") as Vector3
			var by: float = float(lc.get_meta("base_y"))
			var pitch_add: float = 0.34 if is_active else (-0.18 if is_windup else sin(t * 4.0 + float(li)) * 0.08)
			lc.rotation = lc.rotation.lerp(br + Vector3(pitch_add, 0.0, 0.0), blend)
			lc.position.y = by + sin(t * 4.4 + float(li) * 1.05) * 0.04


static func _animate_light(
	t: float,
	dt: float,
	is_attack: bool,
	is_active: bool,
	is_windup: bool,
	is_dash: bool,
	is_charge: bool,
	blend: float,
	parts: Dictionary
) -> void:
	_animate_wings_generic(t, is_attack, is_active, is_windup, is_dash, is_charge, blend, parts, 0.12, 5.2)

	var m_out: Node3D = parts.get("mandala_outer", null) as Node3D
	if is_instance_valid(m_out):
		m_out.rotation.z += dt * (5.2 if (is_active or is_dash) else 1.5)
		var ms: float = 1.18 if is_active else (1.08 if is_dash else 1.0 + sin(t * 4.6) * 0.04)
		m_out.scale = m_out.scale.lerp(Vector3.ONE * ms, blend)

	var m_in: Node3D = parts.get("mandala_inner", null) as Node3D
	if is_instance_valid(m_in):
		m_in.rotation.z -= dt * (6.8 if (is_active or is_dash) else 2.4)

	var ring: Node3D = parts.get("orbit_ring", null) as Node3D
	if is_instance_valid(ring):
		ring.rotation.y += dt * (6.2 if (is_active or is_dash) else 2.6)

	var photons: Array = parts.get("photons", []) as Array
	for pi in photons.size():
		var ph: Node3D = photons[pi] as Node3D
		if is_instance_valid(ph):
			var by: float = float(ph.get_meta("base_y"))
			ph.position.y = by + sin(t * 7.2 + float(pi) * 0.85) * 0.055
			var ps: float = (1.35 if is_active else 1.0) + sin(t * 14.0 + float(pi)) * 0.14
			ph.scale = Vector3.ONE * ps


static func _animate_ashura(
	t: float,
	dt: float,
	is_attack: bool,
	is_active: bool,
	is_windup: bool,
	is_dash: bool,
	attack_id: String,
	blend: float,
	parts: Dictionary
) -> void:
	var demon: Node3D = parts.get("demon_root", null) as Node3D
	if is_instance_valid(demon):
		var target_pos := Vector3(0.0, 0.24 + sin(t * 4.2) * 0.035, -0.24 if is_active else -0.32)
		var target_scl := Vector3.ONE * (1.12 if is_active else (1.05 if is_dash else 1.0))
		demon.position = demon.position.lerp(target_pos, blend)
		demon.scale = demon.scale.lerp(target_scl, blend)

	# 4 Ashura extra arms slash violently forward in synchronized cross-cuts on attack!
	var slash_dir: float = -1.0 if (attack_id == "c2" or attack_id.ends_with("2")) else 1.0
	var arms: Array = parts.get("ashura_arms", []) as Array
	for ai in arms.size():
		var arm: Node3D = arms[ai] as Node3D
		if is_instance_valid(arm):
			var br: Vector3 = arm.get_meta("base_rot") as Vector3
			var side: float = float(arm.get_meta("side"))
			var tier: int = int(arm.get_meta("tier"))
			var target_rot: Vector3 = br
			if is_active:
				# Sweeping horizontal/diagonal 9-sword slash arc across front (+Z)
				var tier_pitch: float = 0.58 if tier == 0 else -0.44
				var sweep_yaw: float = -side * (1.05 + 0.22 * slash_dir)
				var roll_cut: float = side * 0.42 * slash_dir
				target_rot = br + Vector3(tier_pitch, sweep_yaw, roll_cut)
			elif is_windup:
				# Coil all 4 demon blades wide and back for Ashura strike anticipation
				target_rot = br + Vector3(-0.34 if tier == 0 else 0.24, side * 0.52, -side * 0.25)
			elif is_dash:
				# Swept-back predatory blades while dashing
				target_rot = br + Vector3(0.22, side * 0.42, 0.0)
			elif is_attack:
				# Recovery sweep
				target_rot = br + Vector3(0.12, -side * 0.30, 0.0)
			else:
				var sway: float = sin(t * 4.6 + float(ai) * 1.25)
				target_rot = br + Vector3(sway * 0.12, sway * 0.16 * side, cos(t * 3.8 + float(ai)) * 0.08)
			var arm_blend: float = clampf(dt * (28.0 if is_active else 14.0), 0.0, 1.0)
			arm.rotation = arm.rotation.lerp(target_rot, arm_blend)

	var mist: Node3D = parts.get("mist_vortex", null) as Node3D
	if is_instance_valid(mist):
		mist.rotation.y += dt * (6.2 if is_active else (4.2 if is_dash else 2.4))


static func _animate_ace(
	t: float,
	dt: float,
	is_attack: bool,
	is_active: bool,
	is_windup: bool,
	is_dash: bool,
	is_charge: bool,
	blend: float,
	parts: Dictionary
) -> void:
	_animate_wings_generic(t, is_attack, is_active, is_windup, is_dash, is_charge, blend, parts, 0.20, 5.8)

	var sun: Node3D = parts.get("sun_root", null) as Node3D
	if is_instance_valid(sun):
		sun.position.y = 0.96 + sin(t * 4.6) * 0.055
		var s_pulse: float = (1.32 if is_active else (1.16 if (is_charge or is_dash) else 1.0)) + sin(t * 9.5) * 0.06
		sun.scale = sun.scale.lerp(Vector3.ONE * s_pulse, blend)

	var flares: Node3D = parts.get("sun_flares", null) as Node3D
	if is_instance_valid(flares):
		flares.rotation.z += dt * (4.8 if (is_active or is_charge) else 1.9)

	var swirl: Node3D = parts.get("fire_swirl", null) as Node3D
	if is_instance_valid(swirl):
		swirl.rotation.y += dt * (5.4 if (is_active or is_dash) else 2.6)


static func _animate_shanks(
	t: float,
	_dt: float,
	is_attack: bool,
	is_active: bool,
	is_dash: bool,
	is_charge: bool,
	blend: float,
	parts: Dictionary
) -> void:
	var step_t: float = floor(t * 16.0)
	var bolts: Array = parts.get("bolts", []) as Array
	for bi in bolts.size():
		var b: Node3D = bolts[bi] as Node3D
		if is_instance_valid(b):
			var br: Vector3 = b.get_meta("base_rot") as Vector3
			var jx: float = sin(step_t * 4.3 + float(bi) * 1.9)
			var jy: float = cos(step_t * 3.1 + float(bi) * 2.7)
			b.rotation = br + Vector3(jx * 0.42, jy * 0.52, (jx - jy) * 0.28)
			var bs: float = (1.42 if is_active else (1.24 if (is_dash or is_charge) else 0.96)) + absf(jx) * 0.28
			b.scale = Vector3.ONE * bs

	var cloak: Node3D = parts.get("cloak_root", null) as Node3D
	if is_instance_valid(cloak):
		var c_pitch: float = 0.44 if is_dash else (0.30 if is_active else sin(t * 5.2) * 0.09)
		var c_scl := Vector3(1.18 if is_active else 1.0, 1.0, 1.25 if is_dash else 1.0)
		cloak.rotation = cloak.rotation.lerp(Vector3(c_pitch, sin(t * 4.0) * 0.08, 0.0), blend)
		cloak.scale = cloak.scale.lerp(c_scl, blend)

	var eyes: Array = parts.get("eye_glints", []) as Array
	for ei in eyes.size():
		var gl: Node3D = eyes[ei] as Node3D
		if is_instance_valid(gl):
			var gs: float = (1.75 if is_active else (1.35 if (is_attack or is_dash or is_charge) else 1.0)) + sin(t * 20.0 + float(ei)) * 0.16
			gl.scale = Vector3(1.0, gs, 1.0)


static func _animate_law(
	t: float,
	dt: float,
	is_attack: bool,
	is_active: bool,
	is_dash: bool,
	is_charge: bool,
	blend: float,
	parts: Dictionary
) -> void:
	# Smooth 3-axis K-ROOM gyroscopic geodesic ring rotation!
	var spd_mult: float = 2.6 if (is_active or is_dash) else (1.8 if (is_attack or is_charge) else 1.0)
	var rings: Array = parts.get("gyro_rings", []) as Array
	var spin_vecs: Array = [
		Vector3(0.95, 1.45, 0.55),
		Vector3(-1.35, 0.72, 1.25),
		Vector3(0.68, -1.55, -1.05),
	]
	for ri in rings.size():
		var r_node: Node3D = rings[ri] as Node3D
		if is_instance_valid(r_node):
			var sv: Vector3 = spin_vecs[ri % spin_vecs.size()] as Vector3
			r_node.rotation += sv * dt * spd_mult

	var k_center: Node3D = parts.get("kroom_center", null) as Node3D
	if is_instance_valid(k_center):
		var target_scl: float = 1.14 if is_active else (1.06 if is_dash else 1.0 + sin(t * 3.6) * 0.03)
		k_center.scale = k_center.scale.lerp(Vector3.ONE * target_scl, blend)

	var arm_coat: Node3D = parts.get("arm_coat", null) as Node3D
	if is_instance_valid(arm_coat):
		var target_pos := Vector3(0.36, 0.16 + sin(t * 6.0) * 0.025, 0.34 if is_active else 0.12)
		arm_coat.position = arm_coat.position.lerp(target_pos, clampf(dt * 22.0, 0.0, 1.0))

	var blade_p: Node3D = parts.get("blade_pivot", null) as Node3D
	if is_instance_valid(blade_p):
		var target_bscl := Vector3(1.15, 1.15, 1.38) if is_active else Vector3.ONE
		var target_brot := Vector3(0.0, -0.35, 0.0) if is_active else Vector3(deg_to_rad(-10.0), deg_to_rad(-8.0), sin(t * 5.0) * 0.08)
		blade_p.scale = blade_p.scale.lerp(target_bscl, clampf(dt * 22.0, 0.0, 1.0))
		blade_p.rotation = blade_p.rotation.lerp(target_brot, clampf(dt * 22.0, 0.0, 1.0))


static func _animate_gravity(
	t: float,
	dt: float,
	_is_attack: bool,
	is_active: bool,
	is_windup: bool,
	is_dash: bool,
	blend: float,
	parts: Dictionary
) -> void:
	var ring: Node3D = parts.get("orbit_ring", null) as Node3D
	if is_instance_valid(ring):
		ring.rotation.y += dt * (4.8 if (is_active or is_dash) else 1.6)
		var r_scl: float = 1.24 if is_active else (0.86 if is_windup else 1.0)
		ring.scale = ring.scale.lerp(Vector3.ONE * r_scl, blend)

	var meteors: Array = parts.get("meteors", []) as Array
	for mi in meteors.size():
		var m: Node3D = meteors[mi] as Node3D
		if is_instance_valid(m):
			m.rotation.x += dt * (1.6 + float(mi % 3) * 0.5)
			m.rotation.y += dt * (2.1 + float(mi % 2) * 0.4)
			var bp: Vector3 = m.get_meta("base_pos") as Vector3
			m.position.y = bp.y + sin(t * 4.2 + float(mi) * 1.15) * 0.055

	var bands: Array = parts.get("well_bands", []) as Array
	for bi in bands.size():
		var wb: Node3D = bands[bi] as Node3D
		if is_instance_valid(wb):
			var dir: float = 1.0 if (bi % 2 == 0) else -1.0
			wb.rotation.y += dt * dir * (3.8 if is_active else 1.5)
			wb.rotation.x = sin(t * 2.4 + float(bi)) * 0.28

	var sing: Node3D = parts.get("sing_core", null) as Node3D
	if is_instance_valid(sing):
		var s_scl: float = (1.32 if is_active else 1.0) + sin(t * 7.0) * 0.08
		sing.scale = Vector3.ONE * s_scl


# =============================================================================
# HELPERS
# =============================================================================
static func _build_zigzag_bolt(
	length: float,
	base_radius: float,
	jagged_amp: float,
	seed_phase: float
) -> ArrayMesh:
	var pts := PackedVector3Array()
	var rads := PackedFloat32Array()
	var segs: int = 7
	for i in segs + 1:
		var u: float = float(i) / float(segs)
		var env: float = sin(u * PI)
		var zig_x: float = (1.0 if (i % 2 == 0) else -1.0) * jagged_amp * env * (0.7 + 0.3 * sin(seed_phase + float(i)))
		var zig_z: float = cos(seed_phase + float(i) * 2.1) * jagged_amp * 0.65 * env
		pts.append(Vector3(zig_x, u * length, zig_z))
		rads.append(maxf(0.004, base_radius * (1.0 - u * 0.72)))
	return MB.build_lofted_tube(pts, rads, 6, true, true)


static func _disable_shadows_recursive(node: Node) -> void:
	if node == null:
		return
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for ch in node.get_children():
		_disable_shadows_recursive(ch)
