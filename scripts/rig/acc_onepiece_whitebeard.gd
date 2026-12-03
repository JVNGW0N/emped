extends RefCounted

# Sculpted, cel-shaded + ink-outlined 3D visuals for Challenge Mode Finale Giant Boss:
# Whitebeard (Edward Newgate / "op_whitebeard" — Marineford Stage 6)
# Silhouette landmarks (<1s recognition):
# 1. Massive upward-curving cool off-white crescent mustache (WhitebeardCrescentMustache)
# 2. Matte deep charcoal skull bandana with nape knot & flowing tails (WhitebeardBandana)
# 3. Broad tanned-bronze muscular bare torso with diagonal battle scars + crimson captain sash & gold buckle (WhitebeardMuscularTorso)
# 4. Wide warm off-white (#E8E4DA) Captain's Coat draped over shoulders with empty billowing sleeves, gold epaulettes & stylized back crest (WhitebeardCaptainCoat)
# 5. Murakumogiri giant bisento/naginata GLB (WhitebeardMurakumogiri — assets/models/weapons/naginata_murakumogiri.glb)

const MB := preload("res://scripts/rig/rig_mesh_builder.gd")
const HERO_COLOR_SCRIPT := preload("res://scripts/rig/hero_color_script.gd")
const MURAKUMOGIRI_GLB_PATH := "res://assets/models/weapons/naginata_murakumogiri.glb"

const META_TAG := "challenge_visual"
const META_VALUE := "op_whitebeard"
const META_HIDDEN := "_wb_hidden"


static func clear_from_sockets(sockets: Dictionary, held_item_visual: Node = null) -> void:
	for sname in sockets.keys():
		var sock: Node3D = sockets.get(sname) as Node3D
		if sock == null or not is_instance_valid(sock):
			continue
		for child in sock.get_children():
			if child == held_item_visual:
				continue
			if child.has_meta(META_TAG) and str(child.get_meta(META_TAG)) == META_VALUE:
				sock.remove_child(child)
				child.queue_free()
			elif child is Node3D and child.has_meta(META_HIDDEN):
				child.remove_meta(META_HIDDEN)
				(child as Node3D).visible = true


static func has_whitebeard_parts(sockets: Dictionary) -> bool:
	var head_root: Node3D = sockets.get("head") as Node3D
	var right_hand: Node3D = sockets.get("right_hand") as Node3D
	if head_root == null or right_hand == null:
		return false
	return (
		head_root.get_node_or_null("WhitebeardCrescentMustache") != null
		and head_root.get_node_or_null("WhitebeardBandana") != null
		and right_hand.get_node_or_null("WhitebeardMurakumogiri") != null
	)


static func build(sockets: Dictionary, is_phase2: bool = false, held_item_visual: Node = null) -> bool:
	clear_from_sockets(sockets, held_item_visual)
	if not VfxQualityFlags.is_enabled("ENABLE_UNAUDITED_PROTOTYPE_BOSS_RIG", VfxQualityFlags.ENABLE_UNAUDITED_PROTOTYPE_BOSS_RIG):
		return false

	# Hide any pre-existing base accessory nodes (e.g., GRAVITY_HAMMER) without freeing pooled rig nodes!
	for sname in sockets.keys():
		var sock: Node3D = sockets.get(sname) as Node3D
		if sock == null or not is_instance_valid(sock):
			continue
		for child in sock.get_children():
			if child == held_item_visual:
				continue
			if child is Node3D:
				child.set_meta(META_HIDDEN, true)
				(child as Node3D).visible = false

	var pal: Dictionary = HERO_COLOR_SCRIPT.get_challenge_character_palette("op_whitebeard")
	var coat_col: Color = pal.get("coat_primary", Color(0.91, 0.89, 0.85)) as Color
	var skin_col: Color = pal.get("skin", Color(0.85, 0.64, 0.52)) as Color
	var charcoal_col: Color = pal.get("bandana_charcoal", Color(0.13, 0.14, 0.19)) as Color
	var gold_col: Color = pal.get("gold_trim", Color(0.83, 0.69, 0.24)) as Color
	var sash_col: Color = pal.get("sash_crimson", Color(0.68, 0.14, 0.16)) as Color
	var mustache_col: Color = pal.get("mustache_white", Color(0.90, 0.915, 0.92)) as Color
	var quake_rim: Color = pal.get("quake_rim", Color(0.76, 0.94, 1.0)) as Color
	var rim_boost: float = 0.50 if is_phase2 else 0.32
	var cloth_rim: Color = quake_rim if is_phase2 else Color(0.94, 0.92, 0.88)

	var head_root: Node3D = sockets.get("head") as Node3D
	var torso_root: Node3D = sockets.get("torso") as Node3D
	var back_root: Node3D = sockets.get("back") as Node3D
	var right_hand: Node3D = sockets.get("right_hand") as Node3D
	var left_hand: Node3D = sockets.get("left_hand") as Node3D

	var coat_mat: ShaderMaterial = MB.make_toon_mat(
		coat_col, cloth_rim, rim_boost, 0.018, Color(0.08, 0.10, 0.20, 1.0)
	)
	var lining_mat: ShaderMaterial = MB.make_toon_mat(
		sash_col, Color(0.92, 0.36, 0.34), 0.34, 0.014, Color(0.20, 0.06, 0.08, 1.0)
	)
	var charcoal_mat: ShaderMaterial = MB.make_toon_mat(
		charcoal_col, quake_rim if is_phase2 else Color(0.32, 0.35, 0.48), 0.36 if is_phase2 else 0.28, 0.016, Color(0.05, 0.06, 0.11, 1.0)
	)
	var skin_mat: ShaderMaterial = MB.make_toon_mat(
		skin_col, Color(0.96, 0.78, 0.64), 0.24, 0.015, Color(0.24, 0.12, 0.10, 1.0)
	)
	var scar_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.64, 0.28, 0.26), Color(0.84, 0.48, 0.42), 0.18, 0.006, Color(0.24, 0.09, 0.10, 1.0)
	)
	var mustache_mat: ShaderMaterial = MB.make_toon_mat(
		mustache_col, quake_rim if is_phase2 else Color(0.92, 0.96, 1.0), 0.48 if is_phase2 else 0.36, 0.022, Color(0.08, 0.11, 0.22, 1.0)
	)
	var gold_mat: StandardMaterial3D = MB.make_metal_mat(
		gold_col, 0.86, 0.22, Color(0.76, 0.58, 0.14), 0.16, 0.012
	)
	var crest_ink_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.11, 0.13, 0.22), Color(0.28, 0.34, 0.52), 0.22, 0.008, Color(0.05, 0.06, 0.12, 1.0)
	)

	# ==========================================================================
	# 1. HEAD: Deep Charcoal Pirate Bandana + MASSIVE Crescent White Mustache
	# ==========================================================================
	if head_root != null:
		var bandana_root := _make_tagged_root("WhitebeardBandana")
		head_root.add_child(bandana_root)

		# Full matte charcoal bandana wrapping crown, temples & occiput cleanly (no scalp gaps)
		MB.add_sphere(bandana_root, 0.200, Vector3(0.0, 0.432, -0.014), charcoal_mat, Vector3(1.06, 0.82, 1.15))
		MB.add_sphere(bandana_root, 0.184, Vector3(0.0, 0.338, -0.084), charcoal_mat, Vector3(1.03, 0.88, 0.98))
		# Folded brow band rim sitting crisp above the eyes
		MB.add_mesh(
			bandana_root,
			MB.build_band_ring(0.214, 0.208, 0.092, 0.020, 24),
			charcoal_mat,
			Vector3(0.0, 0.432, -0.008),
			Vector3(-8.0, 0.0, 0.0),
			Vector3(0.96, 1.0, 1.16)
		)
		# Subtle cloth fold ridge across forehead band
		var fold_pts := PackedVector3Array([
			Vector3(-0.185, 0.420, 0.125),
			Vector3(-0.095, 0.430, 0.215),
			Vector3(0.0, 0.434, 0.244),
			Vector3(0.095, 0.430, 0.215),
			Vector3(0.185, 0.420, 0.125),
		])
		MB.add_mesh(bandana_root, MB.build_lofted_tube(fold_pts, PackedFloat32Array([0.010, 0.014, 0.016, 0.014, 0.010]), 8, true, true), charcoal_mat)

		# Back bandana knot + twin flowing dark cloth tails trailing down nape
		MB.add_sphere(bandana_root, 0.044, Vector3(0.0, 0.342, -0.244), charcoal_mat, Vector3(1.22, 0.92, 0.85))
		for side: float in [-1.0, 1.0]:
			var btail_pts := PackedVector3Array([
				Vector3(side * 0.024, 0.336, -0.246),
				Vector3(side * 0.088, 0.265, -0.320),
				Vector3(side * 0.150, 0.145, -0.390),
				Vector3(side * 0.195, 0.010, -0.435),
			])
			var btail_rads := PackedFloat32Array([0.024, 0.030, 0.028, 0.010])
			MB.add_mesh(bandana_root, MB.build_lofted_tube(btail_pts, btail_rads, 8, true, true, Vector2(1.85, 0.38)), charcoal_mat)

		# HERO LANDMARK #1: Iconic Upward-Curving White Crescent Mustache!
		# Spans wide across cheeks & curves sharply skyward like a giant crescent moon so it reads in <1s!
		var mustache_root := _make_tagged_root("WhitebeardCrescentMustache")
		head_root.add_child(mustache_root)

		var crescent_pts := PackedVector3Array([
			Vector3(-0.560, 0.495, 0.185),
			Vector3(-0.515, 0.382, 0.210),
			Vector3(-0.430, 0.292, 0.232),
			Vector3(-0.320, 0.238, 0.246),
			Vector3(-0.200, 0.215, 0.252),
			Vector3(-0.090, 0.218, 0.250),
			Vector3(0.000, 0.224, 0.248),
			Vector3(0.090, 0.218, 0.250),
			Vector3(0.200, 0.215, 0.252),
			Vector3(0.320, 0.238, 0.246),
			Vector3(0.430, 0.292, 0.232),
			Vector3(0.515, 0.382, 0.210),
			Vector3(0.560, 0.495, 0.185),
		])
		var crescent_rads := PackedFloat32Array([
			0.008, 0.024, 0.044, 0.060, 0.072, 0.068,
			0.056,
			0.068, 0.072, 0.060, 0.044, 0.024, 0.008,
		])
		var mustache_mesh: ArrayMesh = MB.build_lofted_tube(
			crescent_pts, crescent_rads, 12, true, true, Vector2(0.86, 1.24)
		)
		var m_mi: MeshInstance3D = MB.add_mesh(mustache_root, mustache_mesh, mustache_mat)
		m_mi.name = "CrescentMustacheArc"

		# Subtle sculpted lower chin jaw-block / stern white eyebrows so Emperor face reads fiercely
		for side: float in [-1.0, 1.0]:
			var brow_pts := PackedVector3Array([
				Vector3(side * 0.022, 0.344, 0.244),
				Vector3(side * 0.076, 0.360, 0.236),
				Vector3(side * 0.138, 0.368, 0.212),
			])
			var brow_mi: MeshInstance3D = MB.add_mesh(
				mustache_root,
				MB.build_lofted_tube(brow_pts, PackedFloat32Array([0.014, 0.018, 0.009]), 7, true, true, Vector2(1.0, 0.72)),
				mustache_mat
			)
			brow_mi.name = "EmperorBrow_%s" % ("R" if side > 0.0 else "L")

	# ==========================================================================
	# 2. TORSO: Broad Muscular Bare Chest + Scars + Crimson Sash + Open Collar + Epaulettes
	# ==========================================================================
	if torso_root != null:
		var torso_wb := _make_tagged_root("WhitebeardMuscularTorso")
		torso_root.add_child(torso_wb)

		# Sculpted broad chiseled masculine bare chest slabs, thick traps & carved abs (NO round spheres!)
		var chest_slab_pts := PackedVector3Array([
			Vector3(-0.205, 0.315, 0.118),
			Vector3(-0.095, 0.318, 0.148),
			Vector3(0.000, 0.312, 0.142),
			Vector3(0.095, 0.318, 0.148),
			Vector3(0.205, 0.315, 0.118),
		])
		var chest_slab_rads := PackedFloat32Array([0.072, 0.092, 0.080, 0.092, 0.072])
		var chest_mi: MeshInstance3D = MB.add_mesh(
			torso_wb,
			MB.build_lofted_tube(chest_slab_pts, chest_slab_rads, 10, true, true, Vector2(0.55, 1.05)),
			skin_mat
		)
		chest_mi.name = "BareChestSlab"
		for side: float in [-1.0, 1.0]:
			var trap := MB.add_sphere(
				torso_wb, 0.118, Vector3(side * 0.195, 0.432, -0.004), skin_mat, Vector3(1.24, 0.68, 0.88)
			)
			trap.name = "BareChestTrap_%s" % ("R" if side > 0.0 else "L")
			var ab_up := MB.add_sphere(
				torso_wb, 0.068, Vector3(side * 0.064, 0.180, 0.132), skin_mat, Vector3(1.06, 0.72, 0.42)
			)
			ab_up.name = "BareChestAb_%s" % ("R" if side > 0.0 else "L")

		# Iconic diagonal battle scars crossing Whitebeard's flat muscular bare chest
		var scar_main := PackedVector3Array([
			Vector3(-0.155, 0.360, 0.188),
			Vector3(-0.045, 0.305, 0.206),
			Vector3(0.065, 0.248, 0.202),
			Vector3(0.155, 0.198, 0.178),
		])
		MB.add_mesh(torso_wb, MB.build_lofted_tube(scar_main, PackedFloat32Array([0.006, 0.014, 0.013, 0.006]), 6, true, true, Vector2(1.0, 0.40)), scar_mat)
		var scar_cross := PackedVector3Array([
			Vector3(0.032, 0.368, 0.196),
			Vector3(0.105, 0.318, 0.202),
			Vector3(0.172, 0.274, 0.180),
		])
		MB.add_mesh(torso_wb, MB.build_lofted_tube(scar_cross, PackedFloat32Array([0.005, 0.011, 0.005]), 6, true, true, Vector2(1.0, 0.40)), scar_mat)

		# Wide Crimson Pirate Captain Waist Sash + Antique Gold Buckle
		MB.add_mesh(
			torso_wb,
			MB.build_band_ring(0.218, 0.205, 0.155, 0.026, 22),
			lining_mat,
			Vector3(0.0, 0.035, 0.005),
			Vector3.ZERO,
			Vector3(1.06, 1.0, 0.94)
		)
		MB.add_mesh(
			torso_wb,
			MB.build_band_ring(0.228, 0.220, 0.036, 0.022, 20),
			gold_mat,
			Vector3(0.0, 0.088, 0.005),
			Vector3.ZERO,
			Vector3(1.06, 1.0, 0.95)
		)
		var buckle := MB.add_sphere(torso_wb, 0.056, Vector3(0.0, 0.045, 0.215), gold_mat, Vector3(1.22, 0.96, 0.42))
		buckle.name = "CaptainGoldBuckle"
		# Crimson sash knot tails hanging over front-left hip
		for ti: int in 2:
			var t_off: float = -0.095 - float(ti) * 0.048
			var sash_tail := PackedVector3Array([
				Vector3(t_off, 0.015, 0.195),
				Vector3(t_off - 0.035, -0.115, 0.205),
				Vector3(t_off - 0.055, -0.265, 0.185),
			])
			MB.add_mesh(torso_wb, MB.build_lofted_tube(sash_tail, PackedFloat32Array([0.034, 0.038, 0.016]), 7, true, true, Vector2(1.55, 0.36)), lining_mat)

		# High Standing Open-Front Warm Off-White Captain Collar + Crimson Lining
		var outer_collar: ArrayMesh = _build_open_collar_mesh(0.188, 0.244, 0.175, 0.024, 140.0, 14)
		MB.add_mesh(torso_wb, outer_collar, coat_mat, Vector3(0.0, 0.445, -0.022))
		var inner_collar: ArrayMesh = _build_open_collar_mesh(0.174, 0.228, 0.160, 0.015, 134.0, 14)
		MB.add_mesh(torso_wb, inner_collar, lining_mat, Vector3(0.0, 0.456, -0.018))

		# Grand Antique-Gold Captain Epaulettes + Tassels + Chest Chain Clasp
		var tassel_mesh: ArrayMesh = MB.build_curved_horn(0.140, 0.017, 0.006, 0.015, -0.01, 5, 6)
		for side: float in [-1.0, 1.0]:
			var ep_pts := PackedVector3Array([
				Vector3(side * 0.21, 0.482, -0.018),
				Vector3(side * 0.32, 0.460, -0.018),
				Vector3(side * 0.415, 0.425, -0.018),
			])
			var ep_mi: MeshInstance3D = MB.add_mesh(
				torso_wb,
				MB.build_lofted_tube(ep_pts, PackedFloat32Array([0.048, 0.064, 0.068]), 10, true, true, Vector2(1.38, 0.42)),
				gold_mat
			)
			ep_mi.name = "CaptainEpaulette_%s" % ("R" if side > 0.0 else "L")
			var bar_pts := PackedVector3Array([
				Vector3(side * 0.24, 0.494, -0.018),
				Vector3(side * 0.37, 0.465, -0.018),
			])
			MB.add_mesh(torso_wb, MB.build_lofted_tube(bar_pts, PackedFloat32Array([0.032, 0.038]), 8, true, true, Vector2(1.22, 0.34)), lining_mat)
			MB.add_sphere(torso_wb, 0.024, Vector3(side * 0.225, 0.504, -0.008), gold_mat)
			for ti: int in 4:
				var tz: float = -0.060 + float(ti) * 0.040
				MB.add_mesh(torso_wb, tassel_mesh, gold_mat, Vector3(side * 0.415, 0.415, tz), Vector3(0.0, 0.0, 180.0 - side * 14.0))

		# Open-front white coat lapel folds framing bare scarred chest (never hides bare chest!)
		for side: float in [-1.0, 1.0]:
			var lapel_pts := PackedVector3Array([
				Vector3(side * 0.215, 0.455, 0.115),
				Vector3(side * 0.248, 0.315, 0.145),
				Vector3(side * 0.268, 0.145, 0.125),
				Vector3(side * 0.285, -0.035, 0.095),
			])
			MB.add_mesh(torso_wb, MB.build_lofted_tube(lapel_pts, PackedFloat32Array([0.034, 0.042, 0.044, 0.038]), 8, true, true, Vector2(0.55, 1.45)), coat_mat)
			MB.add_sphere(torso_wb, 0.024, Vector3(side * 0.188, 0.462, 0.135), gold_mat)

		var clasp_pts := PackedVector3Array([
			Vector3(-0.185, 0.462, 0.142),
			Vector3(-0.095, 0.436, 0.174),
			Vector3(0.0, 0.426, 0.184),
			Vector3(0.095, 0.436, 0.174),
			Vector3(0.185, 0.462, 0.142),
		])
		var clasp_mi: MeshInstance3D = MB.add_mesh(torso_wb, MB.build_lofted_tube(clasp_pts, PackedFloat32Array([0.012, 0.014, 0.015, 0.014, 0.012]), 8, true, true), gold_mat)
		clasp_mi.name = "CaptainGoldClasp"

	# ==========================================================================
	# 3. BACK: Billowing Warm Off-White Captain's Coat + Empty Sleeves + Stylized Crest
	# ==========================================================================
	if back_root != null:
		var coat_root := _make_tagged_root("WhitebeardCaptainCoat")
		back_root.add_child(coat_root)

		var w_top: float = 0.72
		var w_bot: float = 1.38
		var c_len: float = 1.24
		var arch_d: float = 0.26
		var billow_z: float = -0.38
		var coat_mesh: ArrayMesh = MB.build_curved_cape(w_top, w_bot, c_len, arch_d, billow_z)
		var outer_mi: MeshInstance3D = MB.add_mesh(coat_root, coat_mesh, coat_mat, Vector3(0.0, -0.075, -0.012))
		outer_mi.name = "CaptainCoatOuter"

		# Deep crimson inner lining peeking cleanly along the coat rim
		var inner_mesh: ArrayMesh = MB.build_curved_cape(w_top * 0.92, w_bot * 0.94, c_len * 0.96, arch_d * 0.92, billow_z * 0.94, 8, 7, 0.016)
		MB.add_mesh(coat_root, inner_mesh, lining_mat, Vector3(0.0, -0.092, 0.016))

		# Antique gold hem trim along lower coat sweep
		var hem_pts := PackedVector3Array()
		var hem_rads := PackedFloat32Array()
		for ix: int in 11:
			var sx: float = (float(ix) / 10.0 - 0.5) * 2.0
			var hx: float = sx * w_bot * 0.5
			var hy: float = -0.075 + 0.28 - c_len + 0.015
			var hz: float = -0.012 + billow_z + (sx * sx) * arch_d * 0.65 + sin(sx * PI * 3.0) * 0.032 - 0.012
			hem_pts.append(Vector3(hx, hy, hz))
			hem_rads.append(0.018)
		MB.add_mesh(coat_root, MB.build_lofted_tube(hem_pts, hem_rads, 7, true, true), gold_mat)

		# Iconic Empty Billowing Captain Coat Sleeves draping free behind shoulders
		for side: float in [-1.0, 1.0]:
			var sl_pts := PackedVector3Array([
				Vector3(side * 0.34, 0.13, 0.01),
				Vector3(side * 0.38, -0.06, -0.12),
				Vector3(side * 0.42, -0.28, -0.24),
				Vector3(side * 0.45, -0.49, -0.35),
				Vector3(side * 0.47, -0.59, -0.40),
			])
			var sl_rads := PackedFloat32Array([0.074, 0.068, 0.068, 0.074, 0.082])
			var sl_mi: MeshInstance3D = MB.add_mesh(
				coat_root,
				MB.build_lofted_tube(sl_pts, sl_rads, 10, true, true, Vector2(1.22, 0.48)),
				coat_mat
			)
			sl_mi.name = "CaptainEmptySleeve_%s" % ("R" if side > 0.0 else "L")

			var cuff_pts := PackedVector3Array([
				Vector3(side * 0.448, -0.485, -0.348),
				Vector3(side * 0.472, -0.595, -0.404),
			])
			MB.add_mesh(coat_root, MB.build_lofted_tube(cuff_pts, PackedFloat32Array([0.076, 0.084]), 10, true, true, Vector2(1.22, 0.48)), lining_mat)
			MB.add_torus(coat_root, 0.062, 0.080, Vector3(side * 0.452, -0.495, -0.354), gold_mat, Vector3(-32.0, 0.0, side * 12.0))

		# Stylized Original Whitebeard Crescent-Cross Back Emblem (clean indigo + gold relief on coat back)
		_add_whitebeard_back_emblem(coat_root, crest_ink_mat, gold_mat)

	# ==========================================================================
	# 4. RIGHT HAND: Murakumogiri Giant Bisento/Naginata (assets/models/weapons/naginata_murakumogiri.glb)
	# ==========================================================================
	if right_hand != null:
		var weap_root := _make_tagged_root("WhitebeardMurakumogiri")
		right_hand.add_child(weap_root)

		var glb_inst := MB.instantiate_weapon_glb(MURAKUMOGIRI_GLB_PATH, false)
		if glb_inst != null:
			glb_inst.name = "MurakumogiriGLB"
			glb_inst.rotation_degrees = Vector3(90.0, 0.0, 0.0)
			glb_inst.scale = Vector3.ONE * 1.14
			_style_murakumogiri_surfaces(glb_inst, is_phase2, quake_rim)
			weap_root.add_child(glb_inst)
		else:
			# Crisp procedural fallback if GLB resource is unavailable
			var pole_pts := PackedVector3Array([
				Vector3(0.0, 0.0, -0.78),
				Vector3(0.0, 0.0, 0.0),
				Vector3(0.0, 0.0, 1.24),
			])
			MB.add_mesh(weap_root, MB.build_lofted_tube(pole_pts, PackedFloat32Array([0.036, 0.036, 0.042]), 10, true, true), charcoal_mat)
			MB.add_cyl(weap_root, 0.056, 0.052, 0.24, Vector3(0.0, 0.0, 1.14), gold_mat, Vector3(90.0, 0.0, 0.0), 10)
			var steel_mat := MB.make_metal_mat(Color(0.84, 0.87, 0.92), 0.90, 0.16, Color(0.54, 0.84, 0.96), 0.24 if is_phase2 else 0.08, 0.014)
			var blade_mesh: ArrayMesh = MB.build_blade_mesh(1.06, 0.18, 0.026, 0.16, 12, false)
			MB.add_mesh(weap_root, blade_mesh, steel_mat, Vector3(0.0, 0.0, 1.24))

	# ==========================================================================
	# 5. LEFT HAND: Rugged Emperor Forearm Bracer (ZERO C-grade hand bubbles!)
	# ==========================================================================
	if left_hand != null:
		var bracer_root := _make_tagged_root("WhitebeardBracer")
		left_hand.add_child(bracer_root)
		MB.add_mesh(bracer_root, MB.build_band_ring(0.056, 0.054, 0.105, 0.012, 14), charcoal_mat, Vector3(0.0, -0.105, -0.014))
		MB.add_mesh(bracer_root, MB.build_band_ring(0.060, 0.060, 0.022, 0.014, 14), gold_mat, Vector3(0.0, -0.058, -0.014))

	return true


static func _make_tagged_root(node_name: String) -> Node3D:
	var n := Node3D.new()
	n.name = node_name
	n.set_meta(META_TAG, META_VALUE)
	return n


static func _style_murakumogiri_surfaces(root: Node, is_phase2: bool, quake_rim: Color) -> void:
	var shaft_mat := MB.make_toon_mat(
		Color(0.14, 0.15, 0.21), Color(0.42, 0.48, 0.62), 0.34, 0.014, Color(0.05, 0.06, 0.12, 1.0)
	)
	var gold_mat := MB.make_metal_mat(
		Color(0.84, 0.69, 0.24), 0.88, 0.20, Color(0.76, 0.58, 0.14), 0.18, 0.012
	)
	var steel_emit := quake_rim if is_phase2 else Color(0.54, 0.72, 0.86)
	var steel_mat := MB.make_metal_mat(
		Color(0.84, 0.88, 0.93), 0.90, 0.14, steel_emit, 0.34 if is_phase2 else 0.10, 0.015
	)
	var tassel_mat := MB.make_toon_mat(
		Color(0.72, 0.14, 0.16), Color(0.95, 0.40, 0.36), 0.36, 0.012, Color(0.18, 0.04, 0.06, 1.0)
	)
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is MeshInstance3D:
			var mi := cur as MeshInstance3D
			var m := mi.mesh
			if m != null:
				for si: int in m.get_surface_count():
					var sname: String = m.surface_get_name(si).to_lower()
					if sname.contains("gold"):
						mi.set_surface_override_material(si, gold_mat)
					elif sname.contains("steel") or sname.contains("blade") or sname.contains("bisento"):
						mi.set_surface_override_material(si, steel_mat)
					elif sname.contains("tassel") or sname.contains("crimson"):
						mi.set_surface_override_material(si, tassel_mat)
					else:
						mi.set_surface_override_material(si, shaft_mat)
		for ch in cur.get_children():
			stack.append(ch)


static func _add_whitebeard_back_emblem(coat_root: Node3D, ink_mat: Material, gold_mat: Material) -> void:
	# Curve-hugging stylized Crescent-Cross Emperor mark on outer back of the white coat
	var eval_z := func(ty: float) -> float:
		return -0.012 - 0.38 * pow(ty, 1.25) - sin(ty * PI) * 0.06 - 0.028

	# Diagonal cross-bones / anchor-cross bars in dark indigo
	for side: float in [-1.0, 1.0]:
		var bar_pts := PackedVector3Array()
		var bar_rads := PackedFloat32Array()
		for i: int in 6:
			var u: float = float(i) / 5.0
			var ty: float = lerpf(0.24, 0.64, u)
			var bx: float = lerpf(-0.22 * side, 0.22 * side, u)
			var by: float = -0.075 + 0.28 - ty * 1.24
			var bz: float = eval_z.call(ty) + absf(bx) * 0.08
			bar_pts.append(Vector3(bx, by, bz))
			bar_rads.append(0.022 if (i == 0 or i == 5) else 0.016)
		MB.add_mesh(coat_root, MB.build_lofted_tube(bar_pts, bar_rads, 6, true, true, Vector2(1.0, 0.45)), ink_mat)

	# Bold stylized upward gold-trimmed crescent mark across the center of the back coat
	var c_pts := PackedVector3Array()
	var c_rads := PackedFloat32Array()
	for i: int in 9:
		var sx: float = (float(i) / 8.0 - 0.5) * 2.0
		var cx: float = sx * 0.28
		var ty: float = 0.48 - sx * sx * 0.14
		var cy: float = -0.075 + 0.28 - ty * 1.24
		var cz: float = eval_z.call(ty) - 0.014 + absf(cx) * 0.07
		c_pts.append(Vector3(cx, cy, cz))
		var taper: float = 1.0 - absf(sx) * 0.72
		c_rads.append(0.032 * taper)
	MB.add_mesh(coat_root, MB.build_lofted_tube(c_pts, c_rads, 8, true, true, Vector2(1.0, 0.55)), gold_mat)

	# Center stylized dark medallion crown above the crescent
	var ty_m: float = 0.36
	var ym: float = -0.075 + 0.28 - ty_m * 1.24
	var zm: float = eval_z.call(ty_m) - 0.012
	MB.add_sphere(coat_root, 0.072, Vector3(0.0, ym, zm), ink_mat, Vector3(1.15, 1.05, 0.36))


static func _build_open_collar_mesh(
	rad_bot: float,
	rad_top: float,
	height: float,
	thickness: float,
	half_arc_deg: float,
	segs: int
) -> ArrayMesh:
	var ckey := "wb_col:%.4f:%.4f:%.4f:%.4f:%.2f:%d" % [rad_bot, rad_top, height, thickness, half_arc_deg, segs]
	if MB._proc_mesh_cache.has(ckey):
		return MB._proc_mesh_cache[ckey]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var half_arc: float = deg_to_rad(half_arc_deg)
	for i: int in segs:
		var t0: float = float(i) / float(segs)
		var t1: float = float(i + 1) / float(segs)
		var a0: float = PI + lerpf(-half_arc, half_arc, t0)
		var a1: float = PI + lerpf(-half_arc, half_arc, t1)
		var s0: float = sin(a0)
		var c0: float = cos(a0)
		var s1: float = sin(a1)
		var c1: float = cos(a1)
		var h0: float = height * (0.56 + 0.44 * sin(t0 * PI))
		var h1: float = height * (0.56 + 0.44 * sin(t1 * PI))

		var ob0 := Vector3(s0 * (rad_bot + thickness), 0.0, c0 * (rad_bot + thickness))
		var ot0 := Vector3(s0 * (rad_top + thickness), h0, c0 * (rad_top + thickness))
		var ob1 := Vector3(s1 * (rad_bot + thickness), 0.0, c1 * (rad_bot + thickness))
		var ot1 := Vector3(s1 * (rad_top + thickness), h1, c1 * (rad_top + thickness))

		var ib0 := Vector3(s0 * rad_bot, 0.0, c0 * rad_bot)
		var it0 := Vector3(s0 * rad_top, h0, c0 * rad_top)
		var ib1 := Vector3(s1 * rad_bot, 0.0, c1 * rad_bot)
		var it1 := Vector3(s1 * rad_top, h1, c1 * rad_top)

		st.set_uv(Vector2(t0, 0.0)); st.add_vertex(ot0)
		st.set_uv(Vector2(t1, 0.0)); st.add_vertex(ot1)
		st.set_uv(Vector2(t1, 1.0)); st.add_vertex(ob1)
		st.set_uv(Vector2(t0, 0.0)); st.add_vertex(ot0)
		st.set_uv(Vector2(t1, 1.0)); st.add_vertex(ob1)
		st.set_uv(Vector2(t0, 1.0)); st.add_vertex(ob0)

		st.set_uv(Vector2(t0, 0.0)); st.add_vertex(it0)
		st.set_uv(Vector2(t0, 1.0)); st.add_vertex(ib0)
		st.set_uv(Vector2(t1, 1.0)); st.add_vertex(ib1)
		st.set_uv(Vector2(t0, 0.0)); st.add_vertex(it0)
		st.set_uv(Vector2(t1, 1.0)); st.add_vertex(ib1)
		st.set_uv(Vector2(t1, 0.0)); st.add_vertex(it1)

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
