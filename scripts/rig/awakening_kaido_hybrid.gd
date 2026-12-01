extends RefCounted

# Kaido Stage 2 Awakening: Azure Dragon Hybrid Form (kaido_hybrid / 청룡 인수형 — 최종 각성)
# Hulking Beast-Man Hybrid inspired by Onigashima Rooftop Kaido:
#   1) Armored Azure Dragon-Scale Chest, Golden Ventral Plates, Oden Cross Scar, Spiked Pauldrons & Shimenawa Belt
#   2) Draconic Hybrid Head Crest: Colossal Ivory-to-Obsidian Horns, Wild Obsidian Mane, Jaw Fangs & Golden Brow Aura
#   3) Articulated 8-Segment Azure Dragon Tail with Golden Scutes, Turquoise Spines & Obsidian/Crimson Tufted Tip
#   4) Coiling Homuragumo (Flame Cloud Scarf / Hagoromo) arching over shoulders & around forearms
#   5) Orbiting Conqueror's Haki Black-Crimson Lightning Arcs + Dynamic Attack Whip/Lift Animation

const MB := preload("res://scripts/rig/rig_mesh_builder.gd")


static func build(root: Node3D, _rig: Node, _form_id: String, _accent_col: Color, _accessory_id: int) -> Dictionary:
	var chains: Array = []
	var orbiters: Array = []
	var anim_parts: Dictionary = {}

	var palette: Dictionary = {
		"primary": Color(0.08, 0.56, 0.78),
		"rim": Color(0.45, 0.96, 1.0),
		"secondary": Color(0.14, 0.09, 0.24),
		"skin": Color(0.10, 0.54, 0.74),
		"hair": Color(0.06, 0.06, 0.10),
		"pants": Color(0.14, 0.10, 0.22),
		"iris": Color(1.0, 0.84, 0.12),
	}

	# --- Cel-Shaded & Ink-Outlined Materials ---
	var scale_mat: ShaderMaterial = MB.make_scale_mat(
		Color(0.08, 0.56, 0.78),
		Color(0.03, 0.22, 0.38),
		Color(0.45, 0.96, 1.0),
		14.0,
		0.018
	)
	var scale_deep_mat: ShaderMaterial = MB.make_scale_mat(
		Color(0.05, 0.40, 0.62),
		Color(0.02, 0.16, 0.30),
		Color(0.36, 0.90, 1.0),
		16.0,
		0.018
	)
	var belly_gold_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.92, 0.74, 0.26),
		Color(1.0, 0.94, 0.62),
		0.44,
		0.015
	)
	var spine_cyan_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.18, 0.88, 0.98),
		Color(0.72, 1.0, 1.0),
		0.58,
		0.014
	)
	var horn_ivory_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.90, 0.86, 0.75),
		Color(1.0, 0.98, 0.90),
		0.36,
		0.018
	)
	var horn_obsidian_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.08, 0.08, 0.13),
		Color(0.44, 0.36, 0.66),
		0.42,
		0.018
	)
	var mane_obsidian_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.06, 0.06, 0.10),
		Color(0.28, 0.34, 0.52),
		0.38,
		0.016
	)
	var scar_crimson_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.70, 0.14, 0.18),
		Color(1.0, 0.44, 0.38),
		0.30,
		0.010
	)
	var sash_violet_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.14, 0.09, 0.24),
		Color(0.56, 0.32, 0.88),
		0.42,
		0.016
	)
	var tassel_violet_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.32, 0.14, 0.54),
		Color(0.76, 0.44, 1.0),
		0.46,
		0.014
	)
	var rope_gold_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.86, 0.76, 0.50),
		Color(1.0, 0.94, 0.74),
		0.34,
		0.016
	)
	var metal_gold_mat: StandardMaterial3D = MB.make_metal_mat(
		Color(0.96, 0.76, 0.24),
		0.86,
		0.22,
		Color(1.0, 0.72, 0.14),
		0.32,
		0.014
	)
	var fang_ivory_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.96, 0.95, 0.90),
		Color(1.0, 1.0, 1.0),
		0.32,
		0.010
	)
	var tail_crimson_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.62, 0.08, 0.16),
		Color(1.0, 0.34, 0.28),
		0.46,
		0.014
	)
	var brow_gold_glow: StandardMaterial3D = MB.make_glow_mat(
		Color(1.0, 0.84, 0.14),
		2.8,
		0.92,
		0.0
	)
	var homura_mat: ShaderMaterial = MB.make_aura_mat(
		Color(1.0, 0.34, 0.08),
		Color(1.0, 0.82, 0.28),
		0.80,
		1.9,
		2.4,
		4.5
	)
	var homura_core_mat: StandardMaterial3D = MB.make_glow_mat(
		Color(1.0, 0.76, 0.22),
		2.2,
		0.68,
		0.0
	)
	var haki_bolt_mat: ShaderMaterial = MB.make_aura_mat(
		Color(0.14, 0.02, 0.10),
		Color(0.98, 0.12, 0.24),
		0.92,
		2.6,
		4.0,
		7.2
	)
	var haki_core_mat: StandardMaterial3D = MB.make_glow_mat(
		Color(0.96, 0.14, 0.32),
		3.1,
		0.86,
		0.0
	)

	# =========================================================================
	# 1. ARMORED DRAGON SCALE CHEST, BROAD SHOULDERS, SCAR & SHIMENAWA BELT
	# =========================================================================
	var chest_root := Node3D.new()
	chest_root.name = "KaidoHybridChest"
	root.add_child(chest_root)

	# Muscular sculpted azure-scaled pectoral armor plates sweeping from sternum to shoulders
	for side_idx in 2:
		var side: float = -1.0 if side_idx == 0 else 1.0
		var pec_pts := PackedVector3Array([
			Vector3(side * 0.032, 0.23, 0.215),
			Vector3(side * 0.125, 0.25, 0.212),
			Vector3(side * 0.225, 0.28, 0.165),
			Vector3(side * 0.295, 0.31, 0.085),
		])
		var pec_rads := PackedFloat32Array([0.078, 0.108, 0.102, 0.072])
		var pec_mesh: ArrayMesh = MB.build_lofted_tube(pec_pts, pec_rads, 12, true, true, Vector2(0.74, 1.12))
		MB.add_mesh(chest_root, pec_mesh, scale_mat)

		# Thick sculpted lat/ribcage scale bolster wrapping sides & upper back
		var lat_pts := PackedVector3Array([
			Vector3(side * 0.18, 0.04, 0.12),
			Vector3(side * 0.26, 0.16, 0.02),
			Vector3(side * 0.28, 0.29, -0.10),
			Vector3(side * 0.16, 0.36, -0.20),
		])
		var lat_rads := PackedFloat32Array([0.062, 0.088, 0.096, 0.076])
		var lat_mesh: ArrayMesh = MB.build_lofted_tube(lat_pts, lat_rads, 10, true, true, Vector2(0.85, 1.05))
		MB.add_mesh(chest_root, lat_mesh, scale_deep_mat)

	# Upper scaled trapezius / collar armor ring framing the neck
	var collar_mesh: ArrayMesh = MB.build_band_ring(0.205, 0.185, 0.088, 0.036, 20)
	MB.add_mesh(chest_root, collar_mesh, scale_deep_mat, Vector3(0.0, 0.37, -0.01))
	var collar_trim: ArrayMesh = MB.build_band_ring(0.225, 0.202, 0.024, 0.014, 20)
	MB.add_mesh(chest_root, collar_trim, metal_gold_mat, Vector3(0.0, 0.33, -0.01))

	# Upper back dorsal ridge spines descending between the shoulder blades
	for d_i in 4:
		var d_t: float = float(d_i) / 3.0
		var spine_m: ArrayMesh = MB.build_faceted_shard(0.19 - d_t * 0.04, 0.036 - d_t * 0.006, 6, 0.28)
		MB.add_mesh(
			chest_root,
			spine_m,
			spine_cyan_mat,
			Vector3(0.0, 0.34 - d_t * 0.32, -0.205 - d_t * 0.02),
			Vector3(-108.0 - d_t * 8.0, 0.0, 0.0)
		)

	# Segmented golden dragon abdominal plates on front (z = +0.17..+0.22)
	for ab_i in 4:
		var ab_t: float = float(ab_i) / 3.0
		var y_ab: float = 0.155 - ab_t * 0.205
		var half_w: float = lerpf(0.155, 0.120, ab_t)
		var z_mid: float = lerpf(0.216, 0.196, ab_t)
		var z_edge: float = lerpf(0.174, 0.168, ab_t)
		var ab_pts := PackedVector3Array([
			Vector3(-half_w, y_ab + 0.010, z_edge),
			Vector3(-half_w * 0.52, y_ab + 0.002, z_mid - 0.004),
			Vector3(0.0, y_ab - 0.008, z_mid),
			Vector3(half_w * 0.52, y_ab + 0.002, z_mid - 0.004),
			Vector3(half_w, y_ab + 0.010, z_edge),
		])
		var ab_rads := PackedFloat32Array([0.022, 0.032, 0.036, 0.032, 0.022])
		var ab_mesh: ArrayMesh = MB.build_lofted_tube(ab_pts, ab_rads, 10, true, true, Vector2(0.55, 0.92))
		MB.add_mesh(chest_root, ab_mesh, belly_gold_mat)

	# Iconic X-shaped Oden battle scar across right pectoral & upper ribs
	var scar_a_pts := PackedVector3Array([
		Vector3(0.045, 0.245, 0.232),
		Vector3(0.105, 0.185, 0.236),
		Vector3(0.168, 0.122, 0.212),
	])
	var scar_b_pts := PackedVector3Array([
		Vector3(0.172, 0.238, 0.214),
		Vector3(0.106, 0.184, 0.238),
		Vector3(0.042, 0.126, 0.228),
	])
	var scar_rads := PackedFloat32Array([0.006, 0.015, 0.006])
	MB.add_mesh(chest_root, MB.build_lofted_tube(scar_a_pts, scar_rads, 8, true, true, Vector2(1.0, 0.45)), scar_crimson_mat)
	MB.add_mesh(chest_root, MB.build_lofted_tube(scar_b_pts, scar_rads, 8, true, true, Vector2(1.0, 0.45)), scar_crimson_mat)

	# Massive Spiked Dragon-Scale Shoulder Pauldrons (x = +/-0.36, y = 0.34)
	for side_idx in 2:
		var side: float = -1.0 if side_idx == 0 else 1.0
		var pauldron := Node3D.new()
		pauldron.name = "DragonPauldron_%s" % ("L" if side < 0.0 else "R")
		pauldron.position = Vector3(side * 0.36, 0.34, 0.0)
		chest_root.add_child(pauldron)

		# Layered arched dragon-scale dome shells
		for tier in 2:
			var t_f: float = float(tier)
			var arch_pts := PackedVector3Array([
				Vector3(-side * 0.06, 0.06 - t_f * 0.055, -0.145),
				Vector3(side * 0.02, 0.10 - t_f * 0.060, -0.065),
				Vector3(side * 0.06, 0.09 - t_f * 0.065, 0.010),
				Vector3(side * 0.02, 0.08 - t_f * 0.060, 0.085),
				Vector3(-side * 0.06, 0.04 - t_f * 0.055, 0.145),
			])
			var arch_rads := PackedFloat32Array([
				0.048 + t_f * 0.008,
				0.078 + t_f * 0.012,
				0.090 + t_f * 0.014,
				0.076 + t_f * 0.012,
				0.046 + t_f * 0.008,
			])
			var arch_mesh: ArrayMesh = MB.build_lofted_tube(arch_pts, arch_rads, 10, true, true, Vector2(1.22, 0.68))
			MB.add_mesh(pauldron, arch_mesh, scale_deep_mat if tier == 0 else scale_mat)

		# Golden armored trim arc along lower pauldron rim
		var rim_pts := PackedVector3Array([
			Vector3(side * 0.04, -0.055, -0.13),
			Vector3(side * 0.115, -0.065, 0.0),
			Vector3(side * 0.04, -0.055, 0.13),
		])
		var rim_rads := PackedFloat32Array([0.016, 0.024, 0.016])
		MB.add_mesh(pauldron, MB.build_lofted_tube(rim_pts, rim_rads, 8, true, true), metal_gold_mat)

		# Three jagged dragon spikes bursting upward/outward from each pauldron
		var main_spike: ArrayMesh = MB.build_curved_horn(0.30, 0.046, 0.007, side * 0.11, -0.04, 7, 10)
		MB.add_mesh(pauldron, main_spike, horn_obsidian_mat, Vector3(side * 0.04, 0.08, 0.0), Vector3(-6.0, 0.0, -side * 34.0))
		var front_spike: ArrayMesh = MB.build_faceted_shard(0.21, 0.032, 6, 0.28)
		MB.add_mesh(pauldron, front_spike, spine_cyan_mat, Vector3(side * 0.07, 0.05, 0.085), Vector3(24.0, 0.0, -side * 46.0))
		var back_spike: ArrayMesh = MB.build_faceted_shard(0.23, 0.034, 6, 0.28)
		MB.add_mesh(pauldron, back_spike, spine_cyan_mat, Vector3(side * 0.06, 0.06, -0.095), Vector3(-28.0, 0.0, -side * 42.0))

	# Dark Warlord Shimenawa Rope Belt + Violet Sash Tassets + Purple Tassels
	var belt_root := Node3D.new()
	belt_root.name = "ShimenawaBelt"
	belt_root.position = Vector3(0.0, -0.095, 0.0)
	chest_root.add_child(belt_root)

	# Dark violet inner sash ring
	var sash_band: ArrayMesh = MB.build_band_ring(0.218, 0.198, 0.135, 0.028, 22)
	MB.add_mesh(belt_root, sash_band, sash_violet_mat, Vector3(0.0, -0.01, 0.0))

	# Double-braided thick shimenawa rope encircling the waist
	var rope_segs: int = 22
	for strand in 2:
		var phase_off: float = float(strand) * PI
		var rope_pts := PackedVector3Array()
		var rope_rads := PackedFloat32Array()
		for ri in rope_segs + 1:
			var ang: float = (float(ri) / float(rope_segs)) * TAU
			var wave: float = sin(ang * 5.0 + phase_off)
			var rx: float = 0.258 + wave * 0.014
			var rz: float = 0.236 + wave * 0.014
			var ry: float = cos(ang * 5.0 + phase_off) * 0.016
			rope_pts.append(Vector3(cos(ang) * rx, ry, sin(ang) * rz))
			rope_rads.append(0.036 + 0.008 * sin(ang * 2.0))
		MB.add_mesh(belt_root, MB.build_lofted_tube(rope_pts, rope_rads, 9, false, false), rope_gold_mat)

	# Front ceremonial shimenawa knot & gold clasp ring
	MB.add_torus(belt_root, 0.042, 0.072, Vector3(0.0, 0.0, 0.245), rope_gold_mat, Vector3(90.0, 0.0, 0.0))
	MB.add_sphere(belt_root, 0.045, Vector3(0.0, 0.0, 0.262), metal_gold_mat, Vector3(1.15, 0.92, 0.72))

	# Flowing dark violet warlord hip/back sash panels (curved sculpted cape plates)
	var back_sash: ArrayMesh = MB.build_curved_cape(0.42, 0.56, 0.44, 0.12, -0.10, 7, 5, 0.024)
	MB.add_mesh(belt_root, back_sash, sash_violet_mat, Vector3(0.0, -0.26, -0.16))

	# 4 heavy sculpted purple shimenawa rope tassels hanging at hips & front flanks
	var tassel_defs: Array = [
		[Vector3(-0.155, -0.02, 0.205), -0.06, 0.05],
		[Vector3(0.155, -0.02, 0.205), 0.06, 0.05],
		[Vector3(-0.265, -0.01, 0.03), -0.10, -0.03],
		[Vector3(0.265, -0.01, 0.03), 0.10, -0.03],
	]
	for t_idx in tassel_defs.size():
		var td: Array = tassel_defs[t_idx]
		var t_pos: Vector3 = td[0]
		var flare_x: float = float(td[1])
		var flare_z: float = float(td[2])
		var tas_pts := PackedVector3Array([
			t_pos,
			t_pos + Vector3(flare_x * 0.4, -0.11, flare_z * 0.4),
			t_pos + Vector3(flare_x * 0.85, -0.24, flare_z * 0.8),
			t_pos + Vector3(flare_x * 1.15, -0.36, flare_z * 1.05),
		])
		var tas_rads := PackedFloat32Array([0.022, 0.034, 0.048, 0.024])
		MB.add_mesh(belt_root, MB.build_lofted_tube(tas_pts, tas_rads, 9, true, true), tassel_violet_mat)
		MB.add_torus(belt_root, 0.020, 0.034, t_pos + Vector3(flare_x * 0.15, -0.04, flare_z * 0.15), metal_gold_mat)

	# =========================================================================
	# 2. DRACONIC HYBRID HEAD CREST, COLOSSAL HORNS, WILD MANE & JAW FANGS
	#    (Framed cleanly at y = 0.42..0.72 around head without clipping face)
	# =========================================================================
	var head_crest := Node3D.new()
	head_crest.name = "KaidoHeadCrest"
	root.add_child(head_crest)

	# Massive Double-Layered Ivory-to-Obsidian Bull/Dragon Horns
	for side_idx in 2:
		var side: float = -1.0 if side_idx == 0 else 1.0
		var horn_anchor := Node3D.new()
		horn_anchor.position = Vector3(side * 0.165, 0.695, 0.025)
		head_crest.add_child(horn_anchor)

		# Golden base ring around horn socket
		MB.add_torus(horn_anchor, 0.046, 0.068, Vector3(0.0, 0.01, 0.0), metal_gold_mat, Vector3(-14.0, 0.0, -side * 48.0))

		# Layer 1: Thick curved ivory bull-horn shaft sweeping wide & outward
		var ivory_pts := PackedVector3Array([
			Vector3(0.0, 0.0, 0.0),
			Vector3(side * 0.12, 0.055, 0.015),
			Vector3(side * 0.24, 0.135, 0.010),
			Vector3(side * 0.34, 0.245, -0.020),
		])
		var ivory_rads := PackedFloat32Array([0.064, 0.058, 0.050, 0.042])
		MB.add_mesh(horn_anchor, MB.build_lofted_tube(ivory_pts, ivory_rads, 12, true, true), horn_ivory_mat)

		# Layer 2: Dramatic obsidian dragon-bull upper sweep curving sharply skyward & inward
		var obs_pts := PackedVector3Array([
			Vector3(side * 0.32, 0.225, -0.015),
			Vector3(side * 0.41, 0.345, -0.040),
			Vector3(side * 0.44, 0.475, -0.025),
			Vector3(side * 0.39, 0.595, 0.020),
			Vector3(side * 0.31, 0.685, 0.065),
		])
		var obs_rads := PackedFloat32Array([0.045, 0.039, 0.030, 0.018, 0.006])
		MB.add_mesh(horn_anchor, MB.build_lofted_tube(obs_pts, obs_rads, 12, true, true), horn_obsidian_mat)

		# Secondary jagged obsidian dragon-antler tine branching backward/upward
		var sub_horn: ArrayMesh = MB.build_curved_horn(0.26, 0.026, 0.005, side * 0.08, -0.10, 7, 9)
		MB.add_mesh(horn_anchor, sub_horn, horn_obsidian_mat, Vector3(side * 0.24, 0.145, -0.01), Vector3(-34.0, 0.0, -side * 38.0))

	# Wild Cascading Spiky Black-Obsidian Lion-Mane (back & upper sides, y = 0.42..0.74, z <= -0.10)
	# Upper crown wild spikes fanning back & upward
	for c_i in 5:
		var frac: float = (float(c_i) / 4.0) * 2.0 - 1.0 # -1..+1
		var c_len: float = 0.36 - absf(frac) * 0.06
		var c_mesh: ArrayMesh = MB.build_curved_horn(c_len, 0.066, 0.008, frac * 0.12, -0.16, 7, 9)
		MB.add_mesh(
			head_crest,
			c_mesh,
			mane_obsidian_mat,
			Vector3(frac * 0.14, 0.72 - absf(frac) * 0.04, -0.115 - (1.0 - absf(frac)) * 0.04),
			Vector3(-56.0, 0.0, -frac * 34.0)
		)

	# Mid-mane wild collar locks sweeping behind cheeks/ears & over shoulders
	for m_i in 6:
		var frac: float = (float(m_i) / 5.0) * 2.0 - 1.0
		var m_len: float = 0.46 + (1.0 - absf(frac)) * 0.10
		var m_mesh: ArrayMesh = MB.build_curved_horn(m_len, 0.072, 0.010, frac * 0.15, -0.12, 8, 9)
		MB.add_mesh(
			head_crest,
			m_mesh,
			mane_obsidian_mat,
			Vector3(frac * 0.21, 0.62 - absf(frac) * 0.05, -0.15 - (1.0 - absf(frac)) * 0.06),
			Vector3(-126.0, 0.0, -frac * 26.0)
		)

	# Deep cascading back mane spikes flowing down the dorsal spine
	for b_i in 4:
		var frac: float = (float(b_i) / 3.0) * 2.0 - 1.0
		var b_mesh: ArrayMesh = MB.build_curved_horn(0.54, 0.078, 0.012, frac * 0.10, -0.14, 8, 9)
		MB.add_mesh(
			head_crest,
			b_mesh,
			mane_obsidian_mat,
			Vector3(frac * 0.15, 0.48, -0.21),
			Vector3(-150.0, 0.0, -frac * 16.0)
		)

	# Fierce Dragon Snout Half-Mask / Lower Jaw Plate & Curved Fangs (sits cleanly at y = 0.44..0.52)
	var jaw_pts := PackedVector3Array([
		Vector3(-0.155, 0.515, 0.085),
		Vector3(-0.115, 0.478, 0.188),
		Vector3(0.0, 0.455, 0.242),
		Vector3(0.115, 0.478, 0.188),
		Vector3(0.155, 0.515, 0.085),
	])
	var jaw_rads := PackedFloat32Array([0.026, 0.036, 0.040, 0.036, 0.026])
	MB.add_mesh(head_crest, MB.build_lofted_tube(jaw_pts, jaw_rads, 10, true, true, Vector2(0.88, 1.15)), scale_mat)

	# Chin golden scale guard under snout mask
	var chin_pts := PackedVector3Array([
		Vector3(-0.075, 0.442, 0.175),
		Vector3(0.0, 0.428, 0.232),
		Vector3(0.075, 0.442, 0.175),
	])
	var chin_rads := PackedFloat32Array([0.018, 0.026, 0.018])
	MB.add_mesh(head_crest, MB.build_lofted_tube(chin_pts, chin_rads, 8, true, true), belly_gold_mat)

	# 4 sharp upward-curving ivory dragon fangs + Kaido's iconic long obsidian mustache tendrils
	for side_idx in 2:
		var side: float = -1.0 if side_idx == 0 else 1.0
		var main_fang: ArrayMesh = MB.build_curved_horn(0.078, 0.015, 0.003, side * 0.014, 0.022, 6, 8)
		MB.add_mesh(head_crest, main_fang, fang_ivory_mat, Vector3(side * 0.068, 0.482, 0.224), Vector3(12.0, 0.0, -side * 10.0))
		var side_fang: ArrayMesh = MB.build_curved_horn(0.056, 0.012, 0.003, side * 0.012, 0.014, 5, 8)
		MB.add_mesh(head_crest, side_fang, fang_ivory_mat, Vector3(side * 0.106, 0.488, 0.192), Vector3(8.0, 0.0, -side * 16.0))

		# Long sweeping obsidian dragon-warlord mustache framing the jaw
		var stache_pts := PackedVector3Array([
			Vector3(side * 0.065, 0.505, 0.232),
			Vector3(side * 0.165, 0.485, 0.228),
			Vector3(side * 0.265, 0.420, 0.195),
			Vector3(side * 0.340, 0.315, 0.160),
			Vector3(side * 0.375, 0.215, 0.175),
		])
		var stache_rads := PackedFloat32Array([0.018, 0.020, 0.016, 0.011, 0.004])
		MB.add_mesh(head_crest, MB.build_lofted_tube(stache_pts, stache_rads, 8, true, true), mane_obsidian_mat)

	# Glowing Golden Brow Aura & Piercing Slit-Eye Flare (above eyes, never obscuring face)
	var brow_aura_root := Node3D.new()
	brow_aura_root.name = "GoldenBrowAura"
	head_crest.add_child(brow_aura_root)
	for side_idx in 2:
		var side: float = -1.0 if side_idx == 0 else 1.0
		var brow_pts := PackedVector3Array([
			Vector3(side * 0.022, 0.630, 0.212),
			Vector3(side * 0.088, 0.652, 0.214),
			Vector3(side * 0.165, 0.682, 0.180),
			Vector3(side * 0.228, 0.720, 0.120),
		])
		var brow_rads := PackedFloat32Array([0.007, 0.014, 0.012, 0.004])
		MB.add_mesh(brow_aura_root, MB.build_lofted_tube(brow_pts, brow_rads, 8, true, true), brow_gold_glow)
		# Golden glowing draconic eye-glint trail at outer corner of eyes
		var glint_pts := PackedVector3Array([
			Vector3(side * 0.098, 0.596, 0.214),
			Vector3(side * 0.155, 0.608, 0.194),
			Vector3(side * 0.205, 0.628, 0.155),
		])
		var glint_rads := PackedFloat32Array([0.006, 0.009, 0.002])
		MB.add_mesh(brow_aura_root, MB.build_lofted_tube(glint_pts, glint_rads, 6, true, true), brow_gold_glow)
	anim_parts["brow_aura"] = brow_aura_root

	# =========================================================================
	# 3. POWERFUL 8-SEGMENT ARTICULATED AZURE DRAGON TAIL
	#    (r = 0.20 tapering to 0.045, azure scales, golden scutes, turquoise spines, crimson/obsidian tuft)
	# =========================================================================
	var tail_whip_root := Node3D.new()
	tail_whip_root.name = "DragonTailWhipRoot"
	tail_whip_root.position = Vector3(0.0, -0.12, -0.17)
	root.add_child(tail_whip_root)
	anim_parts["tail_whip_root"] = tail_whip_root

	var tail_nodes: Array = []
	var tail_base_rots: Array = []
	var tail_parent: Node3D = tail_whip_root
	var seg_count: int = 8
	for si in seg_count:
		var t0: float = float(si) / float(seg_count - 1)
		var t1: float = minf(1.0, float(si + 1) / float(seg_count - 1))
		var r_start: float = lerpf(0.20, 0.045, pow(t0, 0.90))
		var r_end: float = lerpf(0.20, 0.045, pow(t1, 0.90))
		if si == seg_count - 1:
			r_end = 0.045
		var seg_len: float = lerpf(0.27, 0.21, t0)

		var jp := Node3D.new()
		jp.name = "TailSeg_%d" % si
		if si == 0:
			jp.position = Vector3.ZERO
		else:
			var prev_t: float = float(si - 1) / float(seg_count - 1)
			var prev_len: float = lerpf(0.27, 0.21, prev_t)
			jp.position = Vector3(0.0, 0.0, -prev_len * 0.88)

		# Dramatic sweeping serpentine base pose curving down, back, then coiling upward
		var pitch_deg: float = -18.0 + float(si) * 6.5 if si < 4 else 12.0 + float(si - 4) * 5.0
		var yaw_deg: float = sin(float(si) * 0.72) * 14.0
		var base_rot := Vector3(deg_to_rad(pitch_deg), deg_to_rad(yaw_deg), 0.0)
		jp.rotation = base_rot
		tail_parent.add_child(jp)

		# Sculpted muscular tapered tail body segment (lofted tube along -Z)
		var seg_pts := PackedVector3Array([
			Vector3(0.0, 0.0, 0.03),
			Vector3(0.0, 0.0, -seg_len * 0.33),
			Vector3(0.0, 0.0, -seg_len * 0.68),
			Vector3(0.0, 0.0, -seg_len),
		])
		var seg_rads := PackedFloat32Array([
			r_start * 0.96,
			lerpf(r_start, r_end, 0.30),
			lerpf(r_start, r_end, 0.70),
			r_end * 0.96,
		])
		var body_mesh: ArrayMesh = MB.build_lofted_tube(seg_pts, seg_rads, 12, true, true, Vector2(1.06, 0.94))
		MB.add_mesh(jp, body_mesh, scale_mat)

		# Golden underside ventral scute plates
		var r_mid: float = (r_start + r_end) * 0.5
		var scute_pts := PackedVector3Array([
			Vector3(0.0, -r_start * 0.72, -0.02),
			Vector3(0.0, -r_mid * 0.78, -seg_len * 0.50),
			Vector3(0.0, -r_end * 0.72, -seg_len * 0.94),
		])
		var scute_rads := PackedFloat32Array([r_start * 0.52, r_mid * 0.58, r_end * 0.48])
		var scute_mesh: ArrayMesh = MB.build_lofted_tube(scute_pts, scute_rads, 8, true, true, Vector2(1.25, 0.38))
		MB.add_mesh(jp, scute_mesh, belly_gold_mat)

		# Twin sharp turquoise dorsal spines along the top of each tail segment
		for sp_k in 2:
			var z_sp: float = -seg_len * (0.26 + float(sp_k) * 0.46)
			var r_sp: float = lerpf(r_start, r_end, 0.26 + float(sp_k) * 0.46)
			var sp_len: float = lerpf(0.24, 0.11, t0)
			var sp_rad: float = lerpf(0.042, 0.018, t0)
			var shard: ArrayMesh = MB.build_faceted_shard(sp_len, sp_rad, 6, 0.28)
			MB.add_mesh(jp, shard, spine_cyan_mat, Vector3(0.0, r_sp * 0.80, z_sp), Vector3(-34.0, 0.0, 0.0))

		# Bold Black/Crimson Tufted Tip on final segment (si == 7)
		if si == seg_count - 1:
			var tuft_root := Node3D.new()
			tuft_root.name = "TailTuft"
			tuft_root.position = Vector3(0.0, 0.0, -seg_len * 0.92)
			jp.add_child(tuft_root)

			# Gold tie-collar at base of tail tuft
			MB.add_torus(tuft_root, 0.036, 0.056, Vector3.ZERO, metal_gold_mat, Vector3(90.0, 0.0, 0.0))

			# Outer crown of 5 sweeping obsidian flame-fur spikes
			for ot_i in 5:
				var o_ang: float = (float(ot_i) / 5.0) * TAU
				var o_spike: ArrayMesh = MB.build_curved_horn(0.38, 0.048, 0.006, cos(o_ang) * 0.08, sin(o_ang) * 0.08, 7, 9)
				var rot_z: float = rad_to_deg(o_ang)
				MB.add_mesh(
					tuft_root,
					o_spike,
					mane_obsidian_mat,
					Vector3(cos(o_ang) * 0.032, sin(o_ang) * 0.032, -0.02),
					Vector3(-90.0 + sin(o_ang) * 22.0, -cos(o_ang) * 22.0, rot_z * 0.15)
				)

			# Inner blazing crimson tuft core + central spear crest
			for it_i in 3:
				var i_ang: float = (float(it_i) / 3.0) * TAU + 0.52
				var i_spike: ArrayMesh = MB.build_curved_horn(0.46, 0.042, 0.006, cos(i_ang) * 0.05, sin(i_ang) * 0.05, 7, 9)
				MB.add_mesh(
					tuft_root,
					i_spike,
					tail_crimson_mat,
					Vector3(cos(i_ang) * 0.018, sin(i_ang) * 0.018, -0.03),
					Vector3(-90.0 + sin(i_ang) * 12.0, -cos(i_ang) * 12.0, 0.0)
				)
			var center_spear: ArrayMesh = MB.build_faceted_shard(0.48, 0.036, 6, 0.25)
			MB.add_mesh(tuft_root, center_spear, tail_crimson_mat, Vector3(0.0, 0.0, -0.04), Vector3(-90.0, 0.0, 0.0))

		tail_nodes.append(jp)
		tail_base_rots.append(base_rot)
		tail_parent = jp

	chains.append({
		"nodes": tail_nodes,
		"base_rots": tail_base_rots,
		"phase": 0.0,
		"amp": 0.28,
		"speed": 4.8,
	})
	anim_parts["tail_nodes"] = tail_nodes
	anim_parts["tail_base_rots"] = tail_base_rots

	# =========================================================================
	# 4. COILING HOMURAGUMO (FLAME CLOUD SCARF / HAGOROMO)
	#    Arching high behind the shoulders and looping forward around both arms
	# =========================================================================
	var scarf_root := Node3D.new()
	scarf_root.name = "HomuragumoScarf"
	scarf_root.position = Vector3(0.0, 0.02, 0.0)
	root.add_child(scarf_root)

	var scarf_pts := PackedVector3Array()
	var scarf_rads := PackedFloat32Array()
	var scarf_core_rads := PackedFloat32Array()
	var scarf_steps: int = 24
	for si in scarf_steps + 1:
		var u: float = float(si) / float(scarf_steps) # 0..1 (right tip -> high back arch -> left tip)
		var s: float = (u - 0.5) * 2.0 # -1 (right) .. 0 (top center) .. +1 (left)
		var abs_s: float = absf(s)
		var sign_s: float = -1.0 if s < 0.0 else 1.0

		var px: float
		var py: float
		var pz: float
		if abs_s < 0.55:
			# High celestial arch sweeping behind the shoulders and rising over the back
			var a: float = abs_s / 0.55 # 0..1
			px = -sign_s * sin(a * PI * 0.5) * 0.62
			py = lerpf(0.92, 0.42, a * a) + sin(u * PI * 6.0) * 0.028
			pz = lerpf(-0.42, -0.26, a * a)
		else:
			# Looping outward & forward around both shoulders/forearms with swirling curl tips
			var b: float = (abs_s - 0.55) / 0.45 # 0..1
			px = -sign_s * (0.62 + sin(b * PI) * 0.14 - b * 0.14)
			py = lerpf(0.42, 0.05, pow(b, 0.90)) + sin(b * PI * 2.0) * 0.045
			pz = lerpf(-0.26, 0.44, pow(b, 0.85))

		scarf_pts.append(Vector3(px, py, pz))
		var taper: float = sin(clampf(u, 0.02, 0.98) * PI)
		var base_r: float = lerpf(0.028, 0.098, pow(taper, 0.65))
		scarf_rads.append(base_r)
		scarf_core_rads.append(base_r * 0.42)

	var scarf_mesh: ArrayMesh = MB.build_lofted_tube(scarf_pts, scarf_rads, 10, true, true, Vector2(1.25, 0.85))
	MB.add_mesh(scarf_root, scarf_mesh, homura_mat)
	var scarf_core_mesh: ArrayMesh = MB.build_lofted_tube(scarf_pts, scarf_core_rads, 8, true, true)
	MB.add_mesh(scarf_root, scarf_core_mesh, homura_core_mat)

	# Sculpted swirling Homuragumo flame-cloud puff clusters along the ribbon
	var puff_indices: PackedInt32Array = PackedInt32Array([2, 6, 9, 12, 15, 18, 22])
	var scarf_puffs: Array = []
	for p_i in puff_indices.size():
		var idx: int = puff_indices[p_i]
		var p_pos: Vector3 = scarf_pts[idx]
		var p_rad: float = 0.115 if idx == 12 else (0.095 if (idx == 9 or idx == 15) else 0.082)
		var puff: Node3D = MB.build_cloud_puff(scarf_root, homura_mat, p_pos, p_rad, 5, float(p_i) * 1.37)
		puff.set_meta("hover_y", p_pos.y)
		scarf_puffs.append(puff)
		orbiters.append(puff)

	anim_parts["scarf_root"] = scarf_root
	anim_parts["scarf_base_y"] = scarf_root.position.y
	anim_parts["scarf_puffs"] = scarf_puffs
	anim_parts["homura_mat"] = homura_mat

	# =========================================================================
	# 5. CONQUEROR'S HAKI BLACK-CRIMSON LIGHTNING ARCS
	#    4 jagged dark-crimson/violet lightning bolts orbiting dynamically
	# =========================================================================
	var haki_orbit_root := Node3D.new()
	haki_orbit_root.name = "ConquerorHakiOrbit"
	root.add_child(haki_orbit_root)

	var haki_bolts: Array = []
	var bolt_count: int = 4
	for bi in bolt_count:
		var ang: float = (float(bi) / float(bolt_count)) * TAU + 0.35
		var orbit_r: float = 0.72 + (0.08 if (bi % 2 == 0) else 0.0)
		var bolt_pivot := Node3D.new()
		bolt_pivot.name = "HakiBolt_%d" % bi
		bolt_pivot.position = Vector3(cos(ang) * orbit_r, 0.24 + (0.08 if bi % 2 == 0 else -0.06), sin(ang) * orbit_r)
		bolt_pivot.rotation_degrees = Vector3(0.0, -rad_to_deg(ang), 12.0 if bi % 2 == 0 else -14.0)
		haki_orbit_root.add_child(bolt_pivot)

		# Jagged zig-zag main lightning arc (10 stations)
		var b_pts := PackedVector3Array()
		var b_rads := PackedFloat32Array()
		var b_core_rads := PackedFloat32Array()
		var z_steps: int = 10
		var seed_f: float = float(bi) * 2.13 + 0.7
		for zi in z_steps:
			var zt: float = float(zi) / float(z_steps - 1)
			var y_z: float = lerpf(-0.46, 0.56, zt)
			var jag_dir: float = 1.0 if (zi % 2 == 0) else -1.0
			var env: float = sin(zt * PI)
			var x_z: float = jag_dir * (0.095 + 0.045 * sin(seed_f + float(zi) * 1.9)) * env
			var z_z: float = cos(seed_f + float(zi) * 2.4) * 0.085 * env
			b_pts.append(Vector3(x_z, y_z, z_z))
			var rad_w: float = lerpf(0.008, 0.030, pow(env, 0.6))
			b_rads.append(rad_w)
			b_core_rads.append(rad_w * 0.38)

		MB.add_mesh(bolt_pivot, MB.build_lofted_tube(b_pts, b_rads, 6, true, true), haki_bolt_mat)
		MB.add_mesh(bolt_pivot, MB.build_lofted_tube(b_pts, b_core_rads, 5, true, true), haki_core_mat)

		# Two jagged crackling side-fork branches off mid-bolt
		for fk in 2:
			var src_idx: int = 3 if fk == 0 else 6
			var src_pt: Vector3 = b_pts[src_idx]
			var f_sign: float = 1.0 if fk == 0 else -1.0
			var fork_pts := PackedVector3Array([
				src_pt,
				src_pt + Vector3(f_sign * 0.10, 0.08, f_sign * 0.05),
				src_pt + Vector3(f_sign * 0.16, 0.18, -f_sign * 0.04),
				src_pt + Vector3(f_sign * 0.24, 0.24, f_sign * 0.06),
			])
			var fork_rads := PackedFloat32Array([0.016, 0.012, 0.008, 0.003])
			MB.add_mesh(bolt_pivot, MB.build_lofted_tube(fork_pts, fork_rads, 5, true, true), haki_core_mat)

		bolt_pivot.set_meta("hover_y", bolt_pivot.position.y)
		orbiters.append(bolt_pivot)
		haki_bolts.append(bolt_pivot)

	# Low Conqueror's Haki dark-crimson aura ring spinning horizontally around Kaido's waist/stance
	var haki_ring: MeshInstance3D = MB.add_torus(
		root,
		0.76,
		0.80,
		Vector3(0.0, -0.10, 0.0),
		haki_bolt_mat,
		Vector3(90.0, 0.0, 0.0)
	)
	haki_ring.set_meta("orbit_spin", 2.6)
	haki_ring.set_meta("hover_y", -0.10)
	orbiters.append(haki_ring)

	anim_parts["haki_orbit_root"] = haki_orbit_root
	anim_parts["haki_bolts"] = haki_bolts
	anim_parts["haki_bolt_mat"] = haki_bolt_mat
	anim_parts["haki_ring"] = haki_ring
	anim_parts["whip_blend"] = 0.0

	return {
		"hide_human_body": false,
		"rig_scale": 1.32,
		"hover_y": 0.08,
		"chains": chains,
		"orbiters": orbiters,
		"anim_parts": anim_parts,
		"palette": palette,
		"custom_animate": Callable(load("res://scripts/rig/awakening_kaido_hybrid.gd"), "animate"),
	}


static func animate(t: float, dt: float, state: int, attack_phase: String, attack_id: String, anim_parts: Dictionary) -> void:
	var is_attacking: bool = (state == 4)
	var is_active_hit: bool = is_attacking and (attack_phase == "active")
	var is_startup: bool = is_attacking and (attack_phase == "startup")

	# Smoothly blend attack whip/lift intensity
	var prev_whip: float = float(anim_parts.get("whip_blend", 0.0))
	var target_whip: float = 0.0
	if is_active_hit:
		target_whip = 1.0
	elif is_startup:
		target_whip = -0.55
	elif is_attacking:
		target_whip = 0.30
	var whip_speed: float = 18.0 if is_active_hit else 8.5
	var whip: float = lerpf(prev_whip, target_whip, clampf(dt * whip_speed, 0.0, 1.0))
	anim_parts["whip_blend"] = whip

	# 1. Flame-Cloud Homuragumo Scarf: billowing hover & dramatic lift/flare during attacks
	var scarf_root: Node3D = anim_parts.get("scarf_root", null) as Node3D
	if is_instance_valid(scarf_root):
		var base_y: float = float(anim_parts.get("scarf_base_y", 0.02))
		var atk_lift: float = maxf(0.0, whip) * 0.16 + (0.06 if is_attacking else 0.0)
		scarf_root.position.y = base_y + sin(t * 3.8) * 0.032 + atk_lift
		scarf_root.rotation.x = deg_to_rad(-8.0 * maxf(0.0, whip) + sin(t * 2.9) * 3.5)
		scarf_root.rotation.z = deg_to_rad(sin(t * 2.3) * 4.0)
		var pulse_s: float = 1.0 + sin(t * 5.2) * 0.035 + maxf(0.0, whip) * 0.14
		scarf_root.scale = Vector3(pulse_s, 1.0 + maxf(0.0, whip) * 0.16, pulse_s)

	var homura_mat: ShaderMaterial = anim_parts.get("homura_mat", null) as ShaderMaterial
	if is_instance_valid(homura_mat):
		var flame_boost: float = 1.9 + sin(t * 6.4) * 0.28 + (0.95 if is_attacking else 0.0)
		homura_mat.set_shader_parameter("emission_boost", flame_boost)

	# 2. Dragon Tail: heavy serpentine coil + ferocious forward whip-arc snap on ATTACK (state == 4)
	var tail_whip_root: Node3D = anim_parts.get("tail_whip_root", null) as Node3D
	if is_instance_valid(tail_whip_root):
		var whip_dir: float = -1.0 if (attack_id == "c2" or attack_id == "x1" or attack_id == "a_s_kaido_bolo") else 1.0
		var idle_sway_y: float = sin(t * 2.6) * 0.14
		var idle_sway_x: float = cos(t * 3.2) * 0.08
		# Startup coils tail back; active snaps tail forward around the flank in a crushing whip arc!
		var snap_yaw: float = whip * whip_dir * 0.92
		var snap_pitch: float = maxf(0.0, whip) * 0.36 - maxf(0.0, -whip) * 0.24
		var snap_roll: float = whip * whip_dir * 0.26
		tail_whip_root.rotation = Vector3(idle_sway_x + snap_pitch, idle_sway_y + snap_yaw, snap_roll)

	var tail_nodes: Array = anim_parts.get("tail_nodes", [])
	var tail_base_rots: Array = anim_parts.get("tail_base_rots", [])
	if is_attacking and tail_nodes.size() == tail_base_rots.size():
		var curl_dir: float = -1.0 if (attack_id == "c2" or attack_id == "x1" or attack_id == "a_s_kaido_bolo") else 1.0
		for si in tail_nodes.size():
			var seg: Node3D = tail_nodes[si] as Node3D
			if is_instance_valid(seg):
				var frac: float = float(si + 1) / float(tail_nodes.size())
				var br: Vector3 = tail_base_rots[si]
				var whip_wave: float = sin(t * 14.0 - float(si) * 0.65) * 0.16 * frac
				seg.rotation.y = br.y + whip * curl_dir * 0.34 * frac + whip_wave
				seg.rotation.x = br.x + maxf(0.0, whip) * 0.18 * frac

	# 3. Conqueror's Haki Black-Crimson Lightning Arcs: dynamic orbit, crackle jitter & attack surge
	var haki_orbit_root: Node3D = anim_parts.get("haki_orbit_root", null) as Node3D
	if is_instance_valid(haki_orbit_root):
		var spin_rate: float = 3.8 if is_attacking else 1.75
		haki_orbit_root.rotation.y += dt * spin_rate
		var ring_scale: float = 1.18 if is_active_hit else (1.08 if is_attacking else 1.0)
		haki_orbit_root.scale = haki_orbit_root.scale.lerp(Vector3.ONE * ring_scale, clampf(dt * 12.0, 0.0, 1.0))

	var haki_bolts: Array = anim_parts.get("haki_bolts", [])
	for bi in haki_bolts.size():
		var bolt: Node3D = haki_bolts[bi] as Node3D
		if is_instance_valid(bolt):
			var phase: float = t * (19.0 if is_attacking else 11.5) + float(bi) * 1.73
			var crackle: float = 0.72 + 0.44 * absf(sin(phase))
			var surge: float = 1.32 if is_active_hit else (1.14 if is_attacking else 1.0)
			bolt.scale = Vector3(crackle * surge, (0.88 + 0.26 * absf(cos(phase * 1.3))) * surge, crackle * surge)

	var haki_bolt_mat: ShaderMaterial = anim_parts.get("haki_bolt_mat", null) as ShaderMaterial
	if is_instance_valid(haki_bolt_mat):
		var haki_boost: float = 2.6 + absf(sin(t * 14.0)) * 0.9 + (1.4 if is_attacking else 0.0)
		haki_bolt_mat.set_shader_parameter("emission_boost", haki_boost)

	# 4. Golden Brow Aura subtle power-throb
	var brow_aura: Node3D = anim_parts.get("brow_aura", null) as Node3D
	if is_instance_valid(brow_aura):
		var bs: float = 1.0 + sin(t * 7.5) * 0.06 + (0.14 if is_attacking else 0.0)
		brow_aura.scale = Vector3(bs, bs, 1.0)
