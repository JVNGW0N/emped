extends RefCounted

# League of Legends Legendary/Ultimate Skin & Cyber Overdrive Awakening Builder & Animator
# Forms:
#   1. LOL_LEESIN  — Storm Dragon Lee Sin (폭풍용 리 신)
#   2. LOL_YASUO   — Nightbringer Yasuo (어둠의 인도자 야스오)
#   3. LOL_ZED     — Galaxy Slayer Zed (은하계 학살자 제드)
#   4. LOL_LUX     — Cosmic / Elementalist Lux (우주 · 원소술사 럭스)
#   5. CYBER_BLADE / fallback — Cyber Overdrive (오버드라이브)
# WebGL2 (gl_compatibility) 100% safe: cel-shaded toon + outline + scale + aura shaders.

const MB := preload("res://scripts/rig/rig_mesh_builder.gd")
const CSD := preload("res://scripts/character_style_data.gd")


static func build(root: Node3D, _rig: Node, _form_id: String, accent_col: Color, accessory_id: int) -> Dictionary:
	match accessory_id:
		CSD.AccessoryId.LOL_YASUO:
			return _build_yasuo_nightbringer(root, _rig, accent_col)
		CSD.AccessoryId.LOL_LEESIN:
			return _build_leesin_storm_dragon(root, _rig, accent_col)
		CSD.AccessoryId.LOL_ZED:
			return _build_zed_galaxy_slayer(root, _rig, accent_col)
		CSD.AccessoryId.LOL_LUX:
			return _build_lux_cosmic(root, accent_col)
		_:
			return _build_cyber_overdrive(root, accent_col, accessory_id)


static func animate(t: float, dt: float, state: int, attack_phase: String, attack_id: String, anim_parts: Dictionary) -> void:
	if anim_parts.is_empty():
		return
	var variant: String = str(anim_parts.get("variant", ""))
	match variant:
		"yasuo":
			_anim_yasuo(t, dt, state, attack_phase, attack_id, anim_parts)
		"leesin":
			_anim_leesin(t, dt, state, attack_phase, attack_id, anim_parts)
		"zed":
			_anim_zed(t, dt, state, attack_phase, attack_id, anim_parts)
		"lux":
			_anim_lux(t, dt, state, attack_phase, attack_id, anim_parts)
		"cyber":
			_anim_cyber(t, dt, state, attack_phase, attack_id, anim_parts)


# ==============================================================================
# 1. LOL_LEESIN — Storm Dragon Lee Sin (폭풍용 리 신)
# ==============================================================================
static func _build_leesin_storm_dragon(root: Node3D, _rig: Node, _accent_col: Color) -> Dictionary:
	# Iconic Storm Dragon electric cyan-white & golden lightning aura
	var storm_aura := MB.make_aura_mat(Color(0.20, 0.72, 1.0), Color(0.95, 0.98, 1.0), 0.80, 2.4, 3.6, 5.5)
	var gold_bolt_aura := MB.make_aura_mat(Color(1.0, 0.84, 0.28), Color(0.98, 0.99, 1.0), 0.86, 2.6, 4.4, 6.0)
	var scale_mat := MB.make_scale_mat(Color(0.14, 0.52, 0.94), Color(0.04, 0.14, 0.38), Color(0.95, 0.98, 1.0), 14.0, 0.016)
	var storm_gold_metal := MB.make_metal_mat(Color(1.0, 0.86, 0.36), 0.88, 0.18, Color(0.45, 0.88, 1.0), 0.75, 0.012)
	var hair_lightning_mat := MB.make_toon_mat(Color(1.0, 0.93, 0.60), Color(0.55, 0.94, 1.0), 0.88, 0.014)
	var eye_glow := MB.make_glow_mat(Color(0.35, 0.96, 1.0), 3.8, 1.0)
	var bolt_glow := MB.make_glow_mat(Color(0.92, 0.98, 1.0), 3.4, 0.95)

	var chains: Array = []
	var orbiters: Array = []

	# 1) Towering Translucent Electric Storm Dragon Spirit Coiling Upward Behind Back
	var dragon_root := Node3D.new()
	dragon_root.name = "StormDragonSpirit"
	root.add_child(dragon_root)

	var body_pts := PackedVector3Array([
		Vector3(-0.36, -0.46, -0.24),
		Vector3(-0.58, -0.26, -0.14),
		Vector3(-0.60, -0.02, -0.26),
		Vector3(-0.36, 0.16, -0.44),
		Vector3(-0.02, 0.28, -0.50),
		Vector3(0.32, 0.44, -0.46),
		Vector3(0.52, 0.64, -0.34),
		Vector3(0.46, 0.82, -0.24),
		Vector3(0.36, 0.94, -0.14),
	])
	var body_rads := PackedFloat32Array([0.042, 0.074, 0.108, 0.136, 0.154, 0.148, 0.132, 0.116, 0.102])
	MB.add_mesh(dragon_root, MB.build_lofted_tube(body_pts, body_rads, 12, true, true, Vector2(1.08, 0.92)), storm_aura)

	# Inner golden-white lightning spine surging inside the translucent dragon spirit
	var core_rads := PackedFloat32Array([0.018, 0.032, 0.048, 0.062, 0.068, 0.064, 0.056, 0.048, 0.042])
	MB.add_mesh(dragon_root, MB.build_lofted_tube(body_pts, core_rads, 8, true, true), gold_bolt_aura)

	# Crackling dorsal lightning fins along the dragon spine
	var dorsal_fin := MB.build_wing_feather(0.30, 0.088, 0.020, 0.09)
	for di in range(1, body_pts.size() - 1):
		var p_curr: Vector3 = body_pts[di]
		var p_next: Vector3 = body_pts[di + 1]
		var dir: Vector3 = (p_next - p_curr).normalized()
		var fpiv := Node3D.new()
		fpiv.position = p_curr + Vector3(0.0, body_rads[di] * 0.78, -0.05)
		fpiv.rotation_degrees = Vector3(-44.0 - dir.y * 20.0, 180.0 + dir.x * 36.0, 0.0)
		dragon_root.add_child(fpiv)
		MB.add_mesh(fpiv, dorsal_fin, gold_bolt_aura if di % 2 == 0 else storm_aura)

	# Articulated trailing storm-dragon tail chain
	var tail_p0 := Node3D.new()
	tail_p0.position = body_pts[0]
	var t_r0 := Vector3(deg_to_rad(-10.0), deg_to_rad(30.0), 0.0)
	tail_p0.rotation = t_r0
	dragon_root.add_child(tail_p0)
	var t_pts0 := PackedVector3Array([Vector3.ZERO, Vector3(-0.08, -0.06, -0.15), Vector3(-0.15, -0.04, -0.32)])
	MB.add_mesh(tail_p0, MB.build_lofted_tube(t_pts0, PackedFloat32Array([0.046, 0.035, 0.024]), 8, true, false), storm_aura)

	var tail_p1 := Node3D.new()
	tail_p1.position = t_pts0[2]
	var t_r1 := Vector3(deg_to_rad(14.0), deg_to_rad(-20.0), 0.0)
	tail_p1.rotation = t_r1
	tail_p0.add_child(tail_p1)
	var t_pts1 := PackedVector3Array([Vector3.ZERO, Vector3(0.06, 0.05, -0.16), Vector3(0.14, 0.16, -0.32)])
	MB.add_mesh(tail_p1, MB.build_lofted_tube(t_pts1, PackedFloat32Array([0.024, 0.018, 0.005]), 7, false, true), gold_bolt_aura)
	chains.append({
		"nodes": [tail_p0, tail_p1],
		"base_rots": [t_r0, t_r1],
		"phase": 0.4,
		"amp": 0.30,
		"speed": 6.6,
	})

	# Sculpted Roaring Electric Storm Dragon Head with Jagged Lightning Horns
	var dragon_head := Node3D.new()
	dragon_head.name = "StormDragonHead"
	var head_base_pos := Vector3(0.36, 0.94, -0.12)
	var head_base_rot := Vector3(deg_to_rad(10.0), deg_to_rad(-14.0), deg_to_rad(-6.0))
	dragon_head.position = head_base_pos
	dragon_head.rotation = head_base_rot
	dragon_root.add_child(dragon_head)

	var snout_pts := PackedVector3Array([
		Vector3(0.0, 0.02, -0.15),
		Vector3(0.0, 0.06, 0.02),
		Vector3(0.0, 0.04, 0.19),
		Vector3(0.0, 0.02, 0.35),
		Vector3(0.0, 0.05, 0.46),
	])
	var snout_rads := PackedFloat32Array([0.118, 0.148, 0.116, 0.090, 0.052])
	MB.add_mesh(dragon_head, MB.build_lofted_tube(snout_pts, snout_rads, 12, true, true, Vector2(1.20, 0.78)), storm_aura)
	MB.add_mesh(dragon_head, MB.build_curved_horn(0.13, 0.032, 0.006, 0.0, -0.05, 6, 8), gold_bolt_aura, Vector3(0.0, 0.08, 0.40), Vector3(-18.0, 0.0, 0.0))

	# Articulated Lower Jaw Pivot (opens to roar on attack!)
	var dragon_jaw := Node3D.new()
	dragon_jaw.name = "StormDragonJaw"
	dragon_jaw.position = Vector3(0.0, -0.05, 0.04)
	dragon_head.add_child(dragon_jaw)
	var jaw_pts := PackedVector3Array([
		Vector3(0.0, 0.0, 0.0),
		Vector3(0.0, -0.02, 0.14),
		Vector3(0.0, -0.01, 0.29),
		Vector3(0.0, 0.01, 0.37),
	])
	MB.add_mesh(dragon_jaw, MB.build_lofted_tube(jaw_pts, PackedFloat32Array([0.086, 0.078, 0.062, 0.036]), 10, true, true, Vector2(1.14, 0.52)), storm_aura)

	var fang_mesh := MB.build_curved_horn(0.088, 0.018, 0.003, 0.0, 0.015, 5, 6)
	var mane_feather := MB.build_wing_feather(0.34, 0.088, 0.020, 0.10)
	for side_i in 2:
		var side: float = -1.0 if side_i == 0 else 1.0
		MB.add_mesh(dragon_head, fang_mesh, bolt_glow, Vector3(side * 0.070, -0.03, 0.32), Vector3(172.0, 0.0, side * 8.0))
		MB.add_mesh(dragon_jaw, fang_mesh, bolt_glow, Vector3(side * 0.054, 0.02, 0.28), Vector3(8.0, 0.0, -side * 6.0))
		# Electric-cyan & white dragon eyes
		MB.add_sphere(dragon_head, 0.038, Vector3(side * 0.118, 0.070, 0.13), bolt_glow, Vector3(0.65, 0.72, 1.38))
		# Sweeping brow crest
		var brow := MB.build_curved_horn(0.19, 0.028, 0.007, side * 0.05, -0.06, 6, 8)
		MB.add_mesh(dragon_head, brow, gold_bolt_aura, Vector3(side * 0.098, 0.115, 0.14), Vector3(-68.0, side * 16.0, -side * 28.0))
		# Jagged branched lightning antler horns (cyan-white + golden fork)
		var horn_main := MB.build_curved_horn(0.52, 0.044, 0.008, side * 0.16, -0.20, 8, 9)
		MB.add_mesh(dragon_head, horn_main, gold_bolt_aura, Vector3(side * 0.095, 0.11, -0.02), Vector3(-40.0, 0.0, -side * 22.0))
		var horn_fork := MB.build_curved_horn(0.24, 0.024, 0.005, side * 0.10, -0.07, 6, 7)
		MB.add_mesh(dragon_head, horn_fork, bolt_glow, Vector3(side * 0.20, 0.28, -0.18), Vector3(-20.0, 0.0, -side * 48.0))
		# Crackling lightning whiskers
		var w_pts := PackedVector3Array([
			Vector3(side * 0.078, 0.00, 0.37),
			Vector3(side * 0.24, -0.03, 0.29),
			Vector3(side * 0.34, 0.07, 0.05),
			Vector3(side * 0.30, 0.16, -0.20),
		])
		MB.add_mesh(dragon_head, MB.build_lofted_tube(w_pts, PackedFloat32Array([0.018, 0.015, 0.011, 0.004]), 7, true, true), bolt_glow)

	# Surging storm-lightning mane ruff
	for mi in 7:
		var mf: float = (float(mi) / 6.0) * 2.0 - 1.0
		MB.add_mesh(
			dragon_head,
			mane_feather,
			gold_bolt_aura if mi % 2 == 0 else storm_aura,
			Vector3(mf * 0.135, 0.08 - absf(mf) * 0.06, -0.10),
			Vector3(-18.0, 180.0 - mf * 34.0, mf * 75.0)
		)

	# 2) Crackling Lightning Dragon-Scale Shoulder Arcs
	var shoulder_arcs: Array = []
	var arc_plate := MB.build_curved_cape(0.24, 0.34, 0.26, 0.14, -0.06, 6, 5, 0.028)
	var arc_spike := MB.build_curved_horn(0.30, 0.038, 0.006, 0.10, -0.06, 7, 8)
	for side_i in 2:
		var side: float = -1.0 if side_i == 0 else 1.0
		var spiv := Node3D.new()
		spiv.name = "StormShoulderArcL" if side_i == 0 else "StormShoulderArcR"
		var bp := Vector3(side * 0.44, 0.42, -0.08)
		var br := Vector3(deg_to_rad(-6.0), deg_to_rad(-side * 12.0), deg_to_rad(-side * 18.0))
		spiv.position = bp
		spiv.rotation = br
		root.add_child(spiv)

		# Cel-shaded dragon-scale shoulder shell + golden rim trim
		MB.add_mesh(spiv, arc_plate, scale_mat, Vector3.ZERO, Vector3(12.0, side * 90.0, 0.0))
		MB.add_mesh(spiv, arc_spike, storm_gold_metal, Vector3(side * 0.04, 0.11, 0.0), Vector3(-14.0, 0.0, -side * 34.0))

		# Crackling jagged electric-bolt arc leaping over the shoulder
		var z_pts := PackedVector3Array([
			Vector3(-side * 0.04, -0.06, 0.06),
			Vector3(side * 0.08, 0.08, 0.02),
			Vector3(side * 0.03, 0.18, -0.04),
			Vector3(side * 0.18, 0.30, -0.08),
			Vector3(side * 0.28, 0.38, -0.14),
		])
		MB.add_mesh(spiv, MB.build_lofted_tube(z_pts, PackedFloat32Array([0.014, 0.022, 0.018, 0.016, 0.005]), 6, true, true), bolt_glow)
		MB.add_mesh(spiv, MB.build_lofted_tube(z_pts, PackedFloat32Array([0.028, 0.038, 0.034, 0.028, 0.010]), 7, true, true), storm_aura)
		shoulder_arcs.append({"node": spiv, "side": side, "base_pos": bp, "base_rot": br})

	# 3) Electric Storm Ribbons Wrapping Waist + Twin Articulated Storm Sash Chains
	var waist_storm := Node3D.new()
	waist_storm.name = "StormWaistCoil"
	waist_storm.position = Vector3(0.0, -0.06, 0.0)
	root.add_child(waist_storm)

	for strand_i in 2:
		var ph_off: float = float(strand_i) * PI
		var w_pts := PackedVector3Array()
		var w_rads := PackedFloat32Array()
		for s in 17:
			var u: float = float(s) / 16.0
			var ang: float = ph_off + u * TAU * 1.35
			var rr: float = lerpf(0.32, 0.56, pow(u, 0.85))
			var yy: float = lerpf(-0.22, 0.18, u)
			w_pts.append(Vector3(cos(ang) * rr, yy, sin(ang) * rr))
			w_rads.append(maxf(0.006, 0.032 * sin(u * PI) + 0.008))
		MB.add_mesh(waist_storm, MB.build_lofted_tube(w_pts, w_rads, 8, true, true, Vector2(2.1, 0.32)), storm_aura if strand_i == 0 else gold_bolt_aura)

	for side_i in 2:
		var side: float = -1.0 if side_i == 0 else 1.0
		var r0 := Node3D.new()
		r0.position = Vector3(side * 0.24, -0.04, -0.16)
		var br0 := Vector3(deg_to_rad(-14.0), deg_to_rad(-side * 34.0), deg_to_rad(-side * 12.0))
		r0.rotation = br0
		root.add_child(r0)
		var p0 := PackedVector3Array([Vector3.ZERO, Vector3(side * 0.08, 0.02, -0.14), Vector3(side * 0.15, 0.00, -0.30)])
		MB.add_mesh(r0, MB.build_lofted_tube(p0, PackedFloat32Array([0.048, 0.056, 0.046]), 8, true, false, Vector2(2.2, 0.28)), storm_aura)

		var r1 := Node3D.new()
		r1.position = p0[2]
		var br1 := Vector3(deg_to_rad(10.0), deg_to_rad(side * 12.0), 0.0)
		r1.rotation = br1
		r0.add_child(r1)
		var p1 := PackedVector3Array([Vector3.ZERO, Vector3(side * 0.04, -0.03, -0.15), Vector3(0.0, -0.04, -0.32)])
		MB.add_mesh(r1, MB.build_lofted_tube(p1, PackedFloat32Array([0.046, 0.034, 0.022]), 7, false, false, Vector2(2.1, 0.26)), gold_bolt_aura)

		var r2 := Node3D.new()
		r2.position = p1[2]
		var br2 := Vector3(deg_to_rad(16.0), 0.0, 0.0)
		r2.rotation = br2
		r1.add_child(r2)
		var p2 := PackedVector3Array([Vector3.ZERO, Vector3(side * 0.05, 0.04, -0.15), Vector3(side * 0.10, 0.14, -0.30)])
		MB.add_mesh(r2, MB.build_lofted_tube(p2, PackedFloat32Array([0.022, 0.014, 0.004]), 6, false, true, Vector2(2.0, 0.24)), storm_aura)

		chains.append({
			"nodes": [r0, r1, r2],
			"base_rots": [br0, br1, br2],
			"phase": float(side_i) * 2.2,
			"amp": 0.26,
			"speed": 6.4,
		})

	# 4) Spiky Golden-White Lightning Hair + Glowing Electric-Blue Eyes (synced to head_pivot!)
	var head_ref: Node3D = _rig.get("head_pivot") as Node3D if _rig != null else null
	var head_fx := Node3D.new()
	head_fx.name = "StormDragonHeadFX"
	head_fx.position = Vector3(0.0, 0.39, 0.0)
	root.add_child(head_fx)

	# Glowing electric-blue eyes + crackling temple arcs
	for side_i in 2:
		var side: float = -1.0 if side_i == 0 else 1.0
		MB.add_sphere(head_fx, 0.028, Vector3(side * 0.072, 0.205, 0.214), eye_glow, Vector3(1.32, 0.58, 0.35))

	# Spiky golden-white Storm Dragon lightning hair crown sweeping upward & back!
	var hair_specs: Array = [
		[Vector3(0.0, 0.38, 0.04), Vector3(-16.0, 0.0, 0.0), 0.34, 0.058],
		[Vector3(-0.11, 0.36, 0.02), Vector3(-18.0, 0.0, 26.0), 0.30, 0.050],
		[Vector3(0.11, 0.36, 0.02), Vector3(-18.0, 0.0, -26.0), 0.30, 0.050],
		[Vector3(-0.16, 0.31, -0.06), Vector3(-34.0, 0.0, 44.0), 0.28, 0.044],
		[Vector3(0.16, 0.31, -0.06), Vector3(-34.0, 0.0, -44.0), 0.28, 0.044],
		[Vector3(0.0, 0.34, -0.14), Vector3(-52.0, 0.0, 0.0), 0.36, 0.056],
	]
	for hs in hair_specs:
		var h_arr: Array = hs
		var h_pos: Vector3 = h_arr[0]
		var h_rot: Vector3 = h_arr[1]
		var h_len: float = float(h_arr[2])
		var h_rad: float = float(h_arr[3])
		var spike_m := MB.build_curved_horn(h_len, h_rad, 0.007, 0.0, -0.07, 6, 8)
		MB.add_mesh(head_fx, spike_m, hair_lightning_mat, h_pos, h_rot)

	# 5) Electric Dragon-Chi Forearm Wraps synced to elbows
	var wraps: Array = []
	var l_elbow_ref: Node3D = _rig.get("left_elbow_pivot") as Node3D if _rig != null else null
	var r_elbow_ref: Node3D = _rig.get("right_elbow_pivot") as Node3D if _rig != null else null
	var cuff_ring := MB.build_band_ring(0.076, 0.076, 0.028, 0.015, 14)
	for side_i in 2:
		var side: float = -1.0 if side_i == 0 else 1.0
		var wpiv := Node3D.new()
		wpiv.position = Vector3(side * 0.31, 0.03, 0.0)
		root.add_child(wpiv)

		var h_pts := PackedVector3Array()
		var h_rads := PackedFloat32Array()
		for s in 19:
			var u: float = float(s) / 18.0
			var ang: float = u * TAU * 3.0 * side
			var r_a: float = lerpf(0.084, 0.098, u)
			h_pts.append(Vector3(cos(ang) * r_a, lerpf(-0.02, -0.25, u), sin(ang) * r_a))
			h_rads.append(0.014 + 0.007 * sin(u * PI))
		MB.add_mesh(wpiv, MB.build_lofted_tube(h_pts, h_rads, 7, true, true, Vector2(1.4, 0.65)), storm_aura)
		MB.add_mesh(wpiv, cuff_ring, storm_gold_metal, Vector3(0.0, -0.17, 0.0))
		var fist_orb := MB.add_sphere(wpiv, 0.132, Vector3(0.0, -0.27, 0.03), storm_aura, Vector3(1.12, 1.0, 1.18))
		wraps.append({
			"node": wpiv,
			"elbow": l_elbow_ref if side_i == 0 else r_elbow_ref,
			"fist_orb": fist_orb,
		})

	var anim_parts: Dictionary = {
		"variant": "leesin",
		"root": root,
		"head_ref": head_ref,
		"head_fx": head_fx,
		"dragon_root": dragon_root,
		"dragon_head": dragon_head,
		"dragon_jaw": dragon_jaw,
		"head_base_pos": head_base_pos,
		"head_base_rot": head_base_rot,
		"shoulder_arcs": shoulder_arcs,
		"waist_storm": waist_storm,
		"wraps": wraps,
	}
	var palette: Dictionary = {
		"primary": Color(0.10, 0.36, 0.78),
		"primary_rim": Color(0.86, 0.97, 1.0),
		"secondary": Color(0.07, 0.14, 0.32),
		"hair": Color(1.0, 0.94, 0.62),
		"iris": Color(0.32, 0.94, 1.0),
		"rim_color": Color(1.0, 0.90, 0.42),
	}
	return {
		"hide_human_body": false,
		"rig_scale": 1.07,
		"hover_y": 0.04,
		"chains": chains,
		"orbiters": orbiters,
		"anim_parts": anim_parts,
		"palette": palette,
		"custom_animate": animate,
	}


static func _anim_leesin(t: float, dt: float, state: int, attack_phase: String, attack_id: String, anim_parts: Dictionary) -> void:
	var is_dash: bool = (state == 2 or state == 5)
	var is_attack: bool = (state == 4)
	var is_windup: bool = is_attack and attack_phase == "windup"
	var is_active: bool = is_attack and attack_phase == "active"
	var is_dragon_ult: bool = attack_id in ["z_dragon_kick", "a_s_leesin_q", "d_x", "x1"]
	var blend: float = clampf(dt * (20.0 if is_active else 10.0), 0.0, 1.0)

	var root_node: Node3D = anim_parts.get("root") as Node3D
	var head_ref: Node3D = anim_parts.get("head_ref") as Node3D
	var head_fx: Node3D = anim_parts.get("head_fx") as Node3D
	if is_instance_valid(head_fx) and is_instance_valid(head_ref) and is_instance_valid(root_node):
		if root_node.is_inside_tree() and head_ref.is_inside_tree():
			head_fx.global_transform = head_ref.global_transform

	var d_root: Node3D = anim_parts.get("dragon_root") as Node3D
	if is_instance_valid(d_root):
		d_root.position.y = sin(t * 4.0) * 0.04
		d_root.rotation.y = sin(t * 2.8) * 0.08

	var d_head: Node3D = anim_parts.get("dragon_head") as Node3D
	var d_jaw: Node3D = anim_parts.get("dragon_jaw") as Node3D
	var base_p: Vector3 = anim_parts.get("head_base_pos", Vector3(0.36, 0.94, -0.12))
	var base_r: Vector3 = anim_parts.get("head_base_rot", Vector3.ZERO)

	if is_instance_valid(d_head):
		var target_pos: Vector3 = base_p + Vector3(0.0, sin(t * 4.4) * 0.04, cos(t * 3.2) * 0.03)
		var target_rot: Vector3 = base_r + Vector3(sin(t * 3.6) * 0.05, sin(t * 2.4) * 0.08, 0.0)
		var target_scl := Vector3.ONE
		if is_windup:
			target_pos = base_p + Vector3(0.06, 0.08, -0.14)
			target_rot = base_r + Vector3(deg_to_rad(-16.0), deg_to_rad(-10.0), 0.0)
		elif is_active:
			var surge_z: float = 0.46 if is_dragon_ult else 0.34
			target_pos = base_p + Vector3(-0.16, -0.06, surge_z)
			target_rot = Vector3(deg_to_rad(14.0), deg_to_rad(-4.0), 0.0)
			target_scl = Vector3.ONE * (1.25 if is_dragon_ult else 1.16)
		elif is_dash:
			target_pos = base_p + Vector3(-0.06, -0.04, 0.18)
			target_rot = Vector3(deg_to_rad(12.0), deg_to_rad(-8.0), 0.0)
		d_head.position = d_head.position.lerp(target_pos, blend)
		d_head.rotation = d_head.rotation.lerp(target_rot, blend)
		d_head.scale = d_head.scale.lerp(target_scl, blend)

	if is_instance_valid(d_jaw):
		var jaw_deg: float = 8.0 + sin(t * 4.8) * 3.5
		if is_windup:
			jaw_deg = 22.0
		elif is_active:
			jaw_deg = 44.0 if is_dragon_ult else 34.0
		elif is_dash:
			jaw_deg = 16.0
		d_jaw.rotation.x = lerpf(d_jaw.rotation.x, deg_to_rad(jaw_deg), blend)

	var waist_storm: Node3D = anim_parts.get("waist_storm") as Node3D
	if is_instance_valid(waist_storm):
		var w_spd: float = 11.0 if is_active else (8.0 if is_dash else 4.2)
		waist_storm.rotation.y += dt * w_spd
		waist_storm.scale = waist_storm.scale.lerp(Vector3.ONE * (1.18 if is_active else 1.0), blend)

	var arcs: Array = anim_parts.get("shoulder_arcs", [])
	for item in arcs:
		var entry: Dictionary = item
		var spiv: Node3D = entry.get("node") as Node3D
		if not is_instance_valid(spiv):
			continue
		var side: float = float(entry.get("side", 1.0))
		var bp: Vector3 = entry.get("base_pos", Vector3.ZERO)
		var br: Vector3 = entry.get("base_rot", Vector3.ZERO)
		var target_pos: Vector3 = bp + Vector3(0.0, sin(t * 5.2 + side) * 0.03, 0.0)
		var target_rot: Vector3 = br
		if is_active:
			target_pos = bp + Vector3(side * 0.10, 0.06, 0.10)
			target_rot = br + Vector3(deg_to_rad(12.0), deg_to_rad(side * 14.0), 0.0)
		elif is_dash:
			target_rot = br + Vector3(deg_to_rad(-16.0), 0.0, 0.0)
		spiv.position = spiv.position.lerp(target_pos, blend)
		spiv.rotation = spiv.rotation.lerp(target_rot, blend)

	var wraps: Array = anim_parts.get("wraps", [])
	for item in wraps:
		var entry: Dictionary = item
		var wpiv: Node3D = entry.get("node") as Node3D
		var elbow: Node3D = entry.get("elbow") as Node3D
		var fist_orb: Node3D = entry.get("fist_orb") as Node3D
		if is_instance_valid(wpiv) and is_instance_valid(elbow) and is_instance_valid(root_node):
			if root_node.is_inside_tree() and elbow.is_inside_tree():
				wpiv.global_transform = elbow.global_transform
		if is_instance_valid(fist_orb):
			var f_target: float = 1.44 if is_active else (1.18 if is_dash else (1.0 + sin(t * 9.5) * 0.08))
			fist_orb.scale = fist_orb.scale.lerp(Vector3(1.12, 1.0, 1.18) * f_target, blend)


# ==============================================================================
# 2. LOL_YASUO — Nightbringer Yasuo (어둠의 인도자 야스오)
# ==============================================================================
static func _build_yasuo_nightbringer(root: Node3D, _rig: Node, _accent_col: Color) -> Dictionary:
	var obsidian_body := Color(0.09, 0.07, 0.09)
	var magma_crimson := Color(1.0, 0.24, 0.04)
	var lava_gold := Color(1.0, 0.72, 0.14)

	var horn_obsidian := MB.make_toon_mat(obsidian_body, magma_crimson, 1.18, 0.018, Color(0.02, 0.01, 0.02))
	var basalt_armor := MB.make_toon_mat(Color(0.15, 0.06, 0.05), lava_gold, 0.95, 0.016)
	var flame_chaos_mat := MB.make_aura_mat(magma_crimson, lava_gold, 0.84, 2.4, 3.8, 5.2)
	var magma_vortex_mat := MB.make_aura_mat(Color(0.96, 0.18, 0.03), Color(1.0, 0.80, 0.22), 0.76, 2.3, 4.4, 5.6)
	var lava_vein_glow := MB.make_glow_mat(Color(1.0, 0.56, 0.10), 3.4, 0.94)
	var eye_magma := MB.make_glow_mat(Color(1.0, 0.48, 0.06), 3.8, 1.0)

	var chains: Array = []
	var orbiters: Array = []

	# 1) Jagged Demonic Nightbringer Shoulder Horns & Volcanic Armor Pauldrons
	var demonic_shoulders: Array = []
	var pauldron_plate := MB.build_curved_cape(0.28, 0.38, 0.30, 0.15, -0.07, 6, 5, 0.032)
	for side_i in 2:
		var side: float = -1.0 if side_i == 0 else 1.0
		var spiv := Node3D.new()
		spiv.name = "NightbringerHornShoulderL" if side_i == 0 else "NightbringerHornShoulderR"
		var bp := Vector3(side * 0.38, 0.40, -0.06)
		var br := Vector3(deg_to_rad(-6.0), deg_to_rad(-side * 12.0), deg_to_rad(-side * 16.0))
		spiv.position = bp
		spiv.rotation = br
		root.add_child(spiv)

		# Volcanic obsidian shoulder carapace with magma glow core
		MB.add_mesh(spiv, pauldron_plate, horn_obsidian, Vector3.ZERO, Vector3(14.0, side * 90.0, 0.0))
		MB.add_mesh(spiv, MB.build_faceted_shard(0.16, 0.044, 6, 0.45), lava_vein_glow, Vector3(side * 0.05, 0.04, 0.07), Vector3(16.0, 0.0, -side * 22.0))

		# Iconic towering jagged Nightbringer demonic shoulder horns!
		var big_horn_len: float = 0.58 if side > 0.0 else 0.46
		var horn_main := MB.build_curved_horn(big_horn_len, 0.068, 0.010, side * 0.18, -0.14, 9, 10)
		MB.add_mesh(spiv, horn_main, horn_obsidian, Vector3(side * 0.04, 0.08, -0.02), Vector3(-16.0, 0.0, -side * 34.0))
		var horn_lava := MB.build_curved_horn(big_horn_len * 0.72, 0.028, 0.005, side * 0.14, -0.10, 7, 8)
		MB.add_mesh(spiv, horn_lava, lava_vein_glow, Vector3(side * 0.04, 0.09, 0.01), Vector3(-16.0, 0.0, -side * 34.0))
		var horn_sub := MB.build_curved_horn(0.32, 0.044, 0.007, side * 0.12, -0.08, 7, 8)
		MB.add_mesh(spiv, horn_sub, basalt_armor, Vector3(side * 0.09, 0.00, -0.06), Vector3(-28.0, 0.0, -side * 62.0))

		demonic_shoulders.append({"node": spiv, "side": side, "base_pos": bp, "base_rot": br})

	# 2) Surging Volcanic Flame Mane Behind Upper Back / Shoulders
	var mane_root := Node3D.new()
	mane_root.name = "NightbringerFlameMane"
	mane_root.position = Vector3(0.0, 0.34, -0.24)
	root.add_child(mane_root)

	var mane_blades: Array = []
	var mane_specs: Array = [
		[0.74, 0.15, -42.0, 106.0, Vector3(0.14, 0.12, -0.02)],
		[0.64, 0.13, -18.0, 114.0, Vector3(0.18, 0.04, -0.04)],
		[0.52, 0.11, 6.0, 120.0, Vector3(0.16, -0.05, -0.06)],
	]
	for side_i in 2:
		var side: float = -1.0 if side_i == 0 else 1.0
		for fi in mane_specs.size():
			var sp: Array = mane_specs[fi]
			var f_len: float = float(sp[0])
			var f_wid: float = float(sp[1])
			var rx: float = float(sp[2])
			var ry: float = side * float(sp[3])
			var off: Vector3 = sp[4]
			var fpiv := Node3D.new()
			fpiv.position = Vector3(side * off.x, off.y, off.z)
			var base_rot := Vector3(deg_to_rad(rx), deg_to_rad(ry), 0.0)
			fpiv.rotation = base_rot
			mane_root.add_child(fpiv)
			MB.add_mesh(fpiv, MB.build_wing_feather(f_len, f_wid, 0.024, 0.13), flame_chaos_mat)
			MB.add_mesh(fpiv, MB.build_wing_feather(f_len * 0.78, f_wid * 0.36, 0.014, 0.10), lava_vein_glow)
			mane_blades.append({"node": fpiv, "side": side, "tier": fi, "base_rot": base_rot})

	# Central dorsal flame plume rising behind neck
	MB.add_mesh(mane_root, MB.build_curved_horn(0.56, 0.075, 0.010, 0.0, -0.18, 8, 9), flame_chaos_mat, Vector3(0.0, 0.14, -0.02), Vector3(-24.0, 0.0, 0.0))

	# 3) Twin Blazing Crimson-Orange Flame-Chaos Scarf Ribbons (3-segment lofted tube chains)
	for side_i in 2:
		var side: float = -1.0 if side_i == 0 else 1.0
		var r_p0 := Node3D.new()
		r_p0.position = Vector3(side * 0.28, 0.34, -0.16)
		var base_r0 := Vector3(deg_to_rad(-18.0), deg_to_rad(-side * 28.0), deg_to_rad(-side * 12.0))
		r_p0.rotation = base_r0
		root.add_child(r_p0)

		var pts0 := PackedVector3Array([
			Vector3.ZERO,
			Vector3(side * 0.10, 0.10, -0.12),
			Vector3(side * 0.18, 0.14, -0.25),
			Vector3(side * 0.22, 0.10, -0.39),
		])
		MB.add_mesh(r_p0, MB.build_lofted_tube(pts0, PackedFloat32Array([0.056, 0.084, 0.080, 0.068]), 10, true, false, Vector2(2.35, 0.26)), flame_chaos_mat)
		MB.add_mesh(r_p0, MB.build_lofted_tube(pts0, PackedFloat32Array([0.018, 0.024, 0.022, 0.018]), 6, true, false, Vector2(1.6, 0.35)), lava_vein_glow)

		var r_p1 := Node3D.new()
		r_p1.position = pts0[3]
		var base_r1 := Vector3(deg_to_rad(12.0), deg_to_rad(side * 14.0), deg_to_rad(side * 6.0))
		r_p1.rotation = base_r1
		r_p0.add_child(r_p1)

		var pts1 := PackedVector3Array([
			Vector3.ZERO,
			Vector3(side * 0.06, -0.05, -0.15),
			Vector3(side * 0.04, -0.10, -0.30),
			Vector3(-side * 0.02, -0.12, -0.45),
		])
		MB.add_mesh(r_p1, MB.build_lofted_tube(pts1, PackedFloat32Array([0.066, 0.062, 0.052, 0.042]), 9, false, false, Vector2(2.30, 0.25)), flame_chaos_mat)
		MB.add_mesh(r_p1, MB.build_lofted_tube(pts1, PackedFloat32Array([0.018, 0.016, 0.014, 0.010]), 6, false, false, Vector2(1.5, 0.34)), lava_vein_glow)

		var r_p2 := Node3D.new()
		r_p2.position = pts1[3]
		var base_r2 := Vector3(deg_to_rad(16.0), deg_to_rad(-side * 10.0), 0.0)
		r_p2.rotation = base_r2
		r_p1.add_child(r_p2)

		var pts2 := PackedVector3Array([
			Vector3.ZERO,
			Vector3(side * 0.05, 0.03, -0.15),
			Vector3(side * 0.10, 0.09, -0.31),
			Vector3(side * 0.16, 0.18, -0.47),
		])
		MB.add_mesh(r_p2, MB.build_lofted_tube(pts2, PackedFloat32Array([0.042, 0.034, 0.020, 0.005]), 8, false, true, Vector2(2.15, 0.24)), flame_chaos_mat)

		chains.append({
			"nodes": [r_p0, r_p1, r_p2],
			"base_rots": [base_r0, base_r1, base_r2],
			"phase": 0.0 if side_i == 0 else PI * 0.85,
			"amp": 0.25,
			"speed": 6.4,
		})

	# 4) Spiraling Magma-Fire Tornado Coils Around Waist
	var tornado_root := Node3D.new()
	tornado_root.name = "NightbringerMagmaTornado"
	tornado_root.position = Vector3(0.0, -0.06, 0.0)
	root.add_child(tornado_root)

	for strand_i in 3:
		var phase_off: float = float(strand_i) * (TAU / 3.0)
		var pts := PackedVector3Array()
		var rads := PackedFloat32Array()
		for s in 19:
			var u: float = float(s) / 18.0
			var ang: float = phase_off + u * TAU * 1.48
			var rad_h: float = lerpf(0.36, 0.70, pow(u, 0.85))
			var y_h: float = lerpf(-0.34, 0.26, u)
			pts.append(Vector3(cos(ang) * rad_h, y_h, sin(ang) * rad_h))
			rads.append(maxf(0.007, 0.040 * sin(u * PI) + 0.009))
		MB.add_mesh(tornado_root, MB.build_lofted_tube(pts, rads, 8, true, true, Vector2(1.9, 0.36)), magma_vortex_mat)

	var ember_blade := MB.build_blade_mesh(0.44, 0.068, 0.018, 0.10, 7, false)
	for wi in 4:
		var ang: float = float(wi) * (TAU * 0.25)
		var r_w: float = 0.58 + (0.08 if wi % 2 == 0 else -0.04)
		var y_w: float = -0.14 + float(wi) * 0.11
		MB.add_mesh(
			tornado_root,
			ember_blade,
			lava_vein_glow,
			Vector3(cos(ang) * r_w, y_w, sin(ang) * r_w),
			Vector3(-12.0, -rad_to_deg(ang), 18.0)
		)

	# 5) Glowing Magma Eyes & Nightbringer Demonic Brow Flare (synced to head_pivot!)
	var head_ref: Node3D = _rig.get("head_pivot") as Node3D if _rig != null else null
	var head_fx := Node3D.new()
	head_fx.name = "NightbringerEyesFX"
	head_fx.position = Vector3(0.0, 0.39, 0.0)
	root.add_child(head_fx)
	for side_i in 2:
		var side: float = -1.0 if side_i == 0 else 1.0
		MB.add_sphere(head_fx, 0.028, Vector3(side * 0.072, 0.205, 0.214), eye_magma, Vector3(1.36, 0.55, 0.35))
		var brow_horn := MB.build_curved_horn(0.16, 0.022, 0.004, side * 0.06, -0.06, 6, 7)
		MB.add_mesh(head_fx, brow_horn, horn_obsidian, Vector3(side * 0.14, 0.29, 0.10), Vector3(-28.0, 0.0, -side * 34.0))

	var anim_parts: Dictionary = {
		"variant": "yasuo",
		"root": root,
		"head_ref": head_ref,
		"head_fx": head_fx,
		"tornado_root": tornado_root,
		"mane_root": mane_root,
		"mane_blades": mane_blades,
		"demonic_shoulders": demonic_shoulders,
	}
	var palette: Dictionary = {
		"primary": obsidian_body,
		"primary_rim": magma_crimson,
		"secondary": Color(0.16, 0.05, 0.04),
		"hair": Color(1.0, 0.38, 0.08),
		"iris": Color(1.0, 0.52, 0.08),
		"rim_color": lava_gold,
	}
	return {
		"hide_human_body": false,
		"rig_scale": 1.06,
		"hover_y": 0.04,
		"chains": chains,
		"orbiters": orbiters,
		"anim_parts": anim_parts,
		"palette": palette,
		"custom_animate": animate,
	}


static func _anim_yasuo(t: float, dt: float, state: int, attack_phase: String, _attack_id: String, anim_parts: Dictionary) -> void:
	var is_dash: bool = (state == 2 or state == 5)
	var is_attack: bool = (state == 4)
	var is_active: bool = is_attack and attack_phase == "active"
	var is_charge: bool = (state == 11)
	var blend: float = clampf(dt * (18.0 if is_active else 10.0), 0.0, 1.0)

	var root_node: Node3D = anim_parts.get("root") as Node3D
	var head_ref: Node3D = anim_parts.get("head_ref") as Node3D
	var head_fx: Node3D = anim_parts.get("head_fx") as Node3D
	if is_instance_valid(head_fx) and is_instance_valid(head_ref) and is_instance_valid(root_node):
		if root_node.is_inside_tree() and head_ref.is_inside_tree():
			head_fx.global_transform = head_ref.global_transform

	var tornado: Node3D = anim_parts.get("tornado_root") as Node3D
	if is_instance_valid(tornado):
		var spin_spd: float = 4.8
		var target_scl := Vector3.ONE
		if is_active:
			spin_spd = 13.0
			target_scl = Vector3(1.24, 1.10, 1.24)
		elif is_dash:
			spin_spd = 9.5
			target_scl = Vector3(0.88, 1.08, 0.92)
		elif is_charge:
			spin_spd = 8.4
			target_scl = Vector3(1.16, 1.14, 1.16)
		tornado.rotation.y += dt * spin_spd
		tornado.position.y = -0.06 + sin(t * 5.6) * 0.035
		tornado.scale = tornado.scale.lerp(target_scl, blend)

	var mane: Node3D = anim_parts.get("mane_root") as Node3D
	if is_instance_valid(mane):
		var m_scl := Vector3.ONE * (1.0 + sin(t * 5.0) * 0.04)
		var m_rx: float = 0.0
		if is_active:
			m_scl = Vector3(1.24, 1.20, 1.16)
			m_rx = deg_to_rad(14.0)
		elif is_dash:
			m_scl = Vector3(0.92, 1.06, 1.14)
			m_rx = deg_to_rad(-18.0)
		mane.scale = mane.scale.lerp(m_scl, blend)
		mane.rotation.x = lerpf(mane.rotation.x, m_rx, blend)

	var blades: Array = anim_parts.get("mane_blades", [])
	for item in blades:
		var entry: Dictionary = item
		var piv: Node3D = entry.get("node") as Node3D
		if not is_instance_valid(piv):
			continue
		var side: float = float(entry.get("side", 1.0))
		var tier: int = int(entry.get("tier", 0))
		var br: Vector3 = entry.get("base_rot", Vector3.ZERO)
		var flutter: float = sin(t * 6.0 - float(tier) * 0.65) * 0.07
		var spread_y: float = -side * deg_to_rad(22.0) if is_active else (side * deg_to_rad(24.0) if is_dash else 0.0)
		var lift_x: float = deg_to_rad(-12.0) if is_active else (deg_to_rad(8.0) if is_dash else 0.0)
		piv.rotation = piv.rotation.lerp(Vector3(br.x + lift_x + flutter * 0.5, br.y + spread_y + side * flutter, br.z), blend)

	var shoulders: Array = anim_parts.get("demonic_shoulders", [])
	for item in shoulders:
		var entry: Dictionary = item
		var spiv: Node3D = entry.get("node") as Node3D
		if not is_instance_valid(spiv):
			continue
		var side: float = float(entry.get("side", 1.0))
		var bp: Vector3 = entry.get("base_pos", Vector3.ZERO)
		var br: Vector3 = entry.get("base_rot", Vector3.ZERO)
		var t_pos: Vector3 = bp + (Vector3(side * 0.06, 0.05, 0.08) if is_active else Vector3(0.0, sin(t * 4.2) * 0.02, 0.0))
		var t_rot: Vector3 = br + (Vector3(deg_to_rad(10.0), deg_to_rad(side * 12.0), 0.0) if is_active else Vector3.ZERO)
		spiv.position = spiv.position.lerp(t_pos, blend)
		spiv.rotation = spiv.rotation.lerp(t_rot, blend)


# ==============================================================================
# 3. LOL_ZED — Galaxy Slayer Zed (은하계 학살자 제드)
# ==============================================================================
static func _build_zed_galaxy_slayer(root: Node3D, _rig: Node, _accent_col: Color) -> Dictionary:
	var void_indigo := Color(0.08, 0.05, 0.18)
	var obsidian_exo := Color(0.05, 0.04, 0.10)
	var nebula_magenta := Color(0.94, 0.18, 0.88)
	var starlight_cyan := Color(0.24, 0.94, 1.0)
	var cosmic_violet := Color(0.46, 0.12, 0.96)

	var exo_toon := MB.make_toon_mat(void_indigo, nebula_magenta, 1.12, 0.018, Color(0.02, 0.01, 0.06))
	var exo_cyan_toon := MB.make_toon_mat(obsidian_exo, starlight_cyan, 1.08, 0.016, Color(0.02, 0.01, 0.06))
	var cosmic_blade_metal := MB.make_metal_mat(Color(0.10, 0.08, 0.22), 0.92, 0.16, starlight_cyan, 0.72, 0.014)
	var galaxy_aura := MB.make_aura_mat(cosmic_violet, starlight_cyan, 0.82, 2.3, 3.4, 4.8)
	var nebula_aura := MB.make_aura_mat(nebula_magenta, Color(0.65, 0.96, 1.0), 0.80, 2.2, 3.0, 5.2)
	var star_edge_glow := MB.make_glow_mat(starlight_cyan, 3.2, 0.94)
	var magenta_glow := MB.make_glow_mat(nebula_magenta, 3.4, 0.96)
	var event_horizon_mat := MB.make_toon_mat(Color(0.01, 0.01, 0.03), starlight_cyan, 1.45, 0.018, Color(0.0, 0.0, 0.02))

	var chains: Array = []
	var orbiters: Array = []

	# 1) Symbiotic Cosmic Bio-Exoskeleton Shoulder Pauldrons
	var pauldrons: Array = []
	var exo_shell := MB.build_curved_cape(0.26, 0.36, 0.30, 0.14, -0.07, 6, 5, 0.030)
	var bio_spine := MB.build_curved_horn(0.32, 0.044, 0.007, 0.09, -0.09, 7, 8)
	for side_i in 2:
		var side: float = -1.0 if side_i == 0 else 1.0
		var ppiv := Node3D.new()
		ppiv.name = "GalaxyExoPauldronL" if side_i == 0 else "GalaxyExoPauldronR"
		var bp := Vector3(side * 0.50, 0.44, -0.18)
		var br := Vector3(deg_to_rad(-8.0), deg_to_rad(-side * 16.0), deg_to_rad(-side * 22.0))
		ppiv.position = bp
		ppiv.rotation = br
		root.add_child(ppiv)

		MB.add_mesh(ppiv, exo_shell, exo_toon, Vector3.ZERO, Vector3(14.0, side * 90.0, 0.0))
		MB.add_mesh(ppiv, bio_spine, exo_cyan_toon, Vector3(side * 0.05, 0.12, -0.02), Vector3(-18.0, 0.0, -side * 38.0))
		MB.add_mesh(ppiv, MB.build_faceted_shard(0.16, 0.042, 6, 0.45), star_edge_glow, Vector3(side * 0.05, 0.02, 0.08), Vector3(12.0, 0.0, -side * 18.0))
		pauldrons.append({"node": ppiv, "side": side, "base_pos": bp, "base_rot": br})

	# 2) Symbiotic Cosmic Bio-Tentacle / Starlight Blade Wings (4 articulated curving cosmic spine-blades)
	var blade_wings: Array = []
	var spine_blade := MB.build_blade_mesh(1.18, 0.13, 0.028, 0.15, 10, false)
	var energy_blade := MB.build_blade_mesh(1.12, 0.055, 0.030, 0.14, 8, false)
	for side_i in 2:
		var side: float = -1.0 if side_i == 0 else 1.0
		for tier_i in 2:
			var bpiv := Node3D.new()
			bpiv.name = "GalaxyBladeWing_%d_%d" % [side_i, tier_i]
			var y_off: float = 0.44 if tier_i == 0 else 0.18
			var rx_deg: float = -34.0 if tier_i == 0 else 24.0
			var ry_deg: float = side * (110.0 if tier_i == 0 else 118.0)
			var base_pos := Vector3(side * 0.24, y_off, -0.28 - float(tier_i) * 0.04)
			var base_rot := Vector3(deg_to_rad(rx_deg), deg_to_rad(ry_deg), deg_to_rad(-side * (10.0 if tier_i == 0 else -14.0)))
			bpiv.position = base_pos
			bpiv.rotation = base_rot
			root.add_child(bpiv)

			# Curving organic bio-tentacle root stalk leading into starlight blade
			var stalk_pts := PackedVector3Array([
				Vector3(0.0, 0.0, 0.0),
				Vector3(0.0, 0.04, 0.22),
				Vector3(0.0, 0.05, 0.44),
			])
			MB.add_mesh(bpiv, MB.build_lofted_tube(stalk_pts, PackedFloat32Array([0.056, 0.042, 0.026]), 8, true, false), exo_cyan_toon)
			MB.add_mesh(bpiv, spine_blade, cosmic_blade_metal, Vector3(0.0, 0.0, 0.10))
			MB.add_mesh(bpiv, energy_blade, galaxy_aura if tier_i == 0 else nebula_aura, Vector3(0.0, -0.024, 0.12))
			MB.add_mesh(bpiv, MB.build_wing_feather(0.86, 0.14, 0.018, 0.12), nebula_aura if tier_i == 0 else galaxy_aura, Vector3(0.0, -0.05, 0.24), Vector3(12.0, 0.0, 0.0))

			blade_wings.append({
				"node": bpiv,
				"side": side,
				"tier": tier_i,
				"base_pos": base_pos,
				"base_rot": base_rot,
			})

	# 3) 4 Writhing Symbiotic Nebula Bio-Tendrils (3-segment lofted tube chains)
	var tendril_defs: Array = [
		[Vector3(-0.34, 0.26, -0.24), -1.0, 0.0],
		[Vector3(0.34, 0.26, -0.24), 1.0, 1.7],
		[Vector3(-0.18, 0.02, -0.22), -1.0, 3.2],
		[Vector3(0.18, 0.02, -0.22), 1.0, 4.8],
	]
	for ti in tendril_defs.size():
		var td: Array = tendril_defs[ti]
		var start_p: Vector3 = td[0]
		var side: float = float(td[1])
		var ph: float = float(td[2])
		var t_mat: ShaderMaterial = galaxy_aura if ti % 2 == 0 else nebula_aura

		var s0 := Node3D.new()
		s0.position = start_p
		var r0 := Vector3(deg_to_rad(-20.0 if ti < 2 else -10.0), deg_to_rad(-side * (24.0 if ti < 2 else 14.0)), 0.0)
		s0.rotation = r0
		root.add_child(s0)
		var p0 := PackedVector3Array([Vector3.ZERO, Vector3(side * 0.06, -0.03, -0.17), Vector3(side * 0.10, -0.08, -0.34)])
		MB.add_mesh(s0, MB.build_lofted_tube(p0, PackedFloat32Array([0.052, 0.044, 0.034]), 8, true, false, Vector2(1.55, 0.52)), t_mat)

		var s1 := Node3D.new()
		s1.position = p0[2]
		var r1 := Vector3(deg_to_rad(14.0), deg_to_rad(side * 10.0), 0.0)
		s1.rotation = r1
		s0.add_child(s1)
		var p1 := PackedVector3Array([Vector3.ZERO, Vector3(side * 0.04, -0.05, -0.16), Vector3(0.0, -0.08, -0.32)])
		MB.add_mesh(s1, MB.build_lofted_tube(p1, PackedFloat32Array([0.034, 0.026, 0.018]), 7, false, false, Vector2(1.45, 0.50)), t_mat)

		var s2 := Node3D.new()
		s2.position = p1[2]
		var r2 := Vector3(deg_to_rad(18.0), 0.0, 0.0)
		s2.rotation = r2
		s1.add_child(s2)
		var p2 := PackedVector3Array([Vector3.ZERO, Vector3(-side * 0.03, 0.03, -0.16), Vector3(-side * 0.06, 0.10, -0.32)])
		MB.add_mesh(s2, MB.build_lofted_tube(p2, PackedFloat32Array([0.018, 0.012, 0.004]), 6, false, true, Vector2(1.35, 0.45)), star_edge_glow)

		chains.append({
			"nodes": [s0, s1, s2],
			"base_rots": [r0, r1, r2],
			"phase": ph,
			"amp": 0.28,
			"speed": 5.8,
		})

	# 4) Orbiting Miniature Purple-Cyan Black-Hole Singularity Halo Behind Shoulders
	var singularity_root := Node3D.new()
	singularity_root.name = "GalaxyBlackHoleHalo"
	var sing_base_pos := Vector3(0.0, 0.48, -0.36)
	singularity_root.position = sing_base_pos
	root.add_child(singularity_root)

	# Dark event horizon sphere with blazing cyan Fresnel lensing rim
	MB.add_sphere(singularity_root, 0.125, Vector3.ZERO, event_horizon_mat)
	# Spinning dual-plane purple-cyan accretion disks
	var accretion_outer := Node3D.new()
	singularity_root.add_child(accretion_outer)
	MB.add_mesh(accretion_outer, MB.build_band_ring(0.26, 0.26, 0.022, 0.028, 28), galaxy_aura, Vector3.ZERO, Vector3(90.0, 0.0, 0.0))
	MB.add_torus(accretion_outer, 0.17, 0.21, Vector3.ZERO, nebula_aura, Vector3(90.0, 0.0, 0.0))

	var accretion_tilt := Node3D.new()
	accretion_tilt.rotation_degrees = Vector3(64.0, 0.0, 22.0)
	singularity_root.add_child(accretion_tilt)
	MB.add_mesh(accretion_tilt, MB.build_band_ring(0.22, 0.22, 0.016, 0.018, 24), star_edge_glow, Vector3.ZERO, Vector3(90.0, 0.0, 0.0))

	# 6 Orbiting cosmic starlight motes around the singularity
	var mote_mesh := MB.build_faceted_shard(0.11, 0.026, 5, 0.45)
	for mi in 6:
		var ang: float = float(mi) * (TAU / 6.0)
		MB.add_mesh(
			accretion_outer,
			mote_mesh,
			star_edge_glow if mi % 2 == 0 else magenta_glow,
			Vector3(cos(ang) * 0.34, sin(ang) * 0.34, 0.0),
			Vector3(0.0, 0.0, rad_to_deg(ang) - 90.0)
		)

	# 5) Glowing Cosmic Cyan-Magenta Visor Eyes (synced to head_pivot!)
	var head_ref: Node3D = _rig.get("head_pivot") as Node3D if _rig != null else null
	var eyes_pivot := Node3D.new()
	eyes_pivot.name = "GalaxySlayerEyes"
	eyes_pivot.position = Vector3(0.0, 0.39, 0.0)
	root.add_child(eyes_pivot)
	var eye_trails: Array = []
	var trail_mesh := MB.build_wing_feather(0.22, 0.036, 0.008, 0.03)
	for side_i in 2:
		var side: float = -1.0 if side_i == 0 else 1.0
		MB.add_sphere(eyes_pivot, 0.028, Vector3(side * 0.072, 0.205, 0.214), star_edge_glow, Vector3(1.38, 0.56, 0.35))
		var tpiv := Node3D.new()
		tpiv.position = Vector3(side * 0.085, 0.208, 0.210)
		tpiv.rotation_degrees = Vector3(-12.0, side * 116.0, 0.0)
		eyes_pivot.add_child(tpiv)
		MB.add_mesh(tpiv, trail_mesh, magenta_glow)
		eye_trails.append(tpiv)

	var anim_parts: Dictionary = {
		"variant": "zed",
		"root": root,
		"head_ref": head_ref,
		"eyes_pivot": eyes_pivot,
		"eye_trails": eye_trails,
		"pauldrons": pauldrons,
		"blade_wings": blade_wings,
		"singularity_root": singularity_root,
		"sing_base_pos": sing_base_pos,
		"accretion_outer": accretion_outer,
		"accretion_tilt": accretion_tilt,
	}
	var palette: Dictionary = {
		"primary": void_indigo,
		"primary_rim": nebula_magenta,
		"secondary": obsidian_exo,
		"hair": Color(0.14, 0.08, 0.28),
		"iris": starlight_cyan,
		"rim_color": starlight_cyan,
	}
	return {
		"hide_human_body": false,
		"rig_scale": 1.06,
		"hover_y": 0.04,
		"chains": chains,
		"orbiters": orbiters,
		"anim_parts": anim_parts,
		"palette": palette,
		"custom_animate": animate,
	}


static func _anim_zed(t: float, dt: float, state: int, attack_phase: String, _attack_id: String, anim_parts: Dictionary) -> void:
	var is_dash: bool = (state == 2 or state == 5)
	var is_attack: bool = (state == 4)
	var is_windup: bool = is_attack and attack_phase == "windup"
	var is_active: bool = is_attack and attack_phase == "active"
	var is_guard: bool = (state == 8)
	var blend: float = clampf(dt * (22.0 if is_active else 11.0), 0.0, 1.0)

	var root_node: Node3D = anim_parts.get("root") as Node3D
	var head_ref: Node3D = anim_parts.get("head_ref") as Node3D
	var eyes_piv: Node3D = anim_parts.get("eyes_pivot") as Node3D
	if is_instance_valid(eyes_piv) and is_instance_valid(head_ref) and is_instance_valid(root_node):
		if root_node.is_inside_tree() and head_ref.is_inside_tree():
			eyes_piv.global_transform = head_ref.global_transform

	var trails: Array = anim_parts.get("eye_trails", [])
	for tr_item in trails:
		var tr_piv: Node3D = tr_item as Node3D
		if is_instance_valid(tr_piv):
			var tr_len: float = 1.48 if (is_active or is_dash) else (1.0 + sin(t * 7.8) * 0.12)
			tr_piv.scale = tr_piv.scale.lerp(Vector3(1.0, 1.0, tr_len), blend)

	# Black-Hole Singularity Halo spin & gravitational pulse
	var sing: Node3D = anim_parts.get("singularity_root") as Node3D
	var sing_bp: Vector3 = anim_parts.get("sing_base_pos", Vector3(0.0, 0.48, -0.36))
	var acc_out: Node3D = anim_parts.get("accretion_outer") as Node3D
	var acc_tilt: Node3D = anim_parts.get("accretion_tilt") as Node3D
	if is_instance_valid(sing):
		sing.position.y = sing_bp.y + sin(t * 3.6) * 0.04
		var s_scl: float = 1.28 if is_active else (0.92 if is_dash else (1.0 + sin(t * 4.5) * 0.04))
		sing.scale = sing.scale.lerp(Vector3.ONE * s_scl, blend)
	if is_instance_valid(acc_out):
		acc_out.rotation.z += dt * (6.4 if is_active else (3.6 if is_dash else 1.9))
	if is_instance_valid(acc_tilt):
		acc_tilt.rotation.z -= dt * (8.2 if is_active else 2.8)
		acc_tilt.rotation.y += dt * 1.6

	var pauldrons: Array = anim_parts.get("pauldrons", [])
	for item in pauldrons:
		var entry: Dictionary = item
		var ppiv: Node3D = entry.get("node") as Node3D
		if not is_instance_valid(ppiv):
			continue
		var side: float = float(entry.get("side", 1.0))
		var bp: Vector3 = entry.get("base_pos", Vector3.ZERO)
		var br: Vector3 = entry.get("base_rot", Vector3.ZERO)
		var target_pos: Vector3 = bp + Vector3(0.0, sin(t * 4.2 + side) * 0.04, 0.0)
		var target_rot: Vector3 = br
		if is_active:
			target_pos = bp + Vector3(side * 0.12, 0.08, 0.14)
			target_rot = br + Vector3(deg_to_rad(14.0), deg_to_rad(side * 16.0), deg_to_rad(-side * 10.0))
		elif is_dash:
			target_pos = bp + Vector3(side * 0.04, -0.02, -0.10)
			target_rot = br + Vector3(deg_to_rad(-18.0), 0.0, 0.0)
		elif is_guard:
			target_pos = bp + Vector3(-side * 0.10, -0.02, 0.16)
		ppiv.position = ppiv.position.lerp(target_pos, blend)
		ppiv.rotation = ppiv.rotation.lerp(target_rot, blend)

	# Symbiotic Starlight Blade Wings flaring outward on attack!
	var blade_wings: Array = anim_parts.get("blade_wings", [])
	for item in blade_wings:
		var entry: Dictionary = item
		var bpiv: Node3D = entry.get("node") as Node3D
		if not is_instance_valid(bpiv):
			continue
		var side: float = float(entry.get("side", 1.0))
		var tier: int = int(entry.get("tier", 0))
		var bp: Vector3 = entry.get("base_pos", Vector3.ZERO)
		var br: Vector3 = entry.get("base_rot", Vector3.ZERO)
		var sway: float = sin(t * 4.8 + float(tier) * 1.1 + side * 0.7) * 0.055
		var target_pos: Vector3 = bp + Vector3(0.0, sway * 0.5, 0.0)
		var target_rot: Vector3 = br + Vector3(sway * 0.4, side * sway, 0.0)
		var target_scl := Vector3.ONE
		if is_windup:
			target_pos = bp + Vector3(-side * 0.04, 0.04, -0.08)
			target_rot = br + Vector3(0.0, side * deg_to_rad(18.0), 0.0)
		elif is_active:
			target_pos = bp + Vector3(side * 0.26, 0.06 if tier == 0 else -0.04, 0.22)
			target_rot = br + Vector3(deg_to_rad(-10.0 if tier == 0 else 10.0), -side * deg_to_rad(44.0), 0.0)
			target_scl = Vector3(1.12, 1.12, 1.24)
		elif is_dash:
			target_pos = bp + Vector3(side * 0.04, 0.0, -0.10)
			target_rot = br + Vector3(0.0, side * deg_to_rad(26.0), 0.0)
		bpiv.position = bpiv.position.lerp(target_pos, blend)
		bpiv.rotation = bpiv.rotation.lerp(target_rot, blend)
		bpiv.scale = bpiv.scale.lerp(target_scl, blend)


# ==============================================================================
# 4. LOL_LUX — Cosmic / Elementalist Lux (우주 · 원소술사 럭스)
# ==============================================================================
static func _build_lux_cosmic(root: Node3D, _accent_col: Color) -> Dictionary:
	var pearl_white := Color(0.95, 0.97, 1.0)
	var cosmic_royal := Color(0.12, 0.24, 0.68)
	var stardust_gold := Color(1.0, 0.88, 0.38)
	var starry_cyan := Color(0.28, 0.90, 1.0)
	var nebula_rose := Color(1.0, 0.42, 0.84)

	var cyan_nebula_mat := MB.make_aura_mat(starry_cyan, pearl_white, 0.82, 2.3, 2.6, 4.4)
	var gold_stardust_mat := MB.make_aura_mat(stardust_gold, pearl_white, 0.84, 2.3, 2.2, 4.0)
	var rose_nebula_mat := MB.make_aura_mat(nebula_rose, Color(1.0, 0.94, 1.0), 0.80, 2.2, 3.0, 4.8)
	var gold_metal := MB.make_metal_mat(Color(1.0, 0.84, 0.32), 0.92, 0.15, stardust_gold, 0.90, 0.012)
	var royal_toon := MB.make_toon_mat(cosmic_royal, stardust_gold, 0.82, 0.015)
	var star_glow := MB.make_glow_mat(Color(1.0, 0.96, 0.72), 3.2, 0.96)

	var chains: Array = []
	var orbiters: Array = []

	# Cosmic Royal-Blue & Gold Back Wing-Clasp Crest
	var clasp_root := Node3D.new()
	clasp_root.position = Vector3(0.0, 0.26, -0.22)
	root.add_child(clasp_root)
	MB.add_mesh(clasp_root, MB.build_faceted_shard(0.28, 0.078, 6, 0.50), royal_toon, Vector3(0.0, -0.14, 0.0))
	MB.add_mesh(clasp_root, MB.build_band_ring(0.10, 0.10, 0.032, 0.018, 16), gold_metal, Vector3.ZERO, Vector3(90.0, 0.0, 0.0))

	# 1) 6 Grand Celestial Nebula Seraph Wings (starry cyan / gold / rose gradient aura)
	var seraph_wings: Array = []
	var wing_tiers: Array = [
		[1.22, 0.21, 0.38, -32.0, 104.0, cyan_nebula_mat, gold_stardust_mat],
		[0.98, 0.18, 0.26, -8.0, 110.0, gold_stardust_mat, rose_nebula_mat],
		[0.76, 0.15, 0.14, 18.0, 116.0, rose_nebula_mat, cyan_nebula_mat],
	]
	for side_i in 2:
		var side: float = -1.0 if side_i == 0 else 1.0
		for tier_i in wing_tiers.size():
			var spec: Array = wing_tiers[tier_i]
			var w_len: float = float(spec[0])
			var w_wid: float = float(spec[1])
			var y_off: float = float(spec[2])
			var rx_deg: float = float(spec[3])
			var ry_deg: float = side * float(spec[4])
			var mat_a: ShaderMaterial = spec[5]
			var mat_b: ShaderMaterial = spec[6]

			var wpiv := Node3D.new()
			wpiv.name = "CosmicSeraphWing_%d_%d" % [side_i, tier_i]
			wpiv.position = Vector3(side * 0.14, y_off, -0.23 - float(tier_i) * 0.025)
			var base_rot := Vector3(deg_to_rad(rx_deg), deg_to_rad(ry_deg), deg_to_rad(-side * (8.0 - float(tier_i) * 5.0)))
			wpiv.rotation = base_rot
			root.add_child(wpiv)

			MB.add_mesh(wpiv, MB.build_wing_feather(w_len * 0.34, w_wid * 0.42, 0.024, 0.05), gold_metal)
			MB.add_mesh(wpiv, MB.build_wing_feather(w_len, w_wid, 0.022, 0.14), mat_a)
			MB.add_mesh(wpiv, MB.build_wing_feather(w_len * 0.78, w_wid * 0.78, 0.018, 0.10), mat_b, Vector3(0.0, -0.02, 0.05), Vector3(11.0, side * 5.0, 0.0))
			MB.add_mesh(wpiv, MB.build_wing_feather(w_len * 0.92, w_wid * 0.24, 0.012, 0.12), star_glow)

			seraph_wings.append({
				"node": wpiv,
				"side": side,
				"tier": tier_i,
				"base_rot": base_rot,
			})

	# 2) Ornate Golden Astrolabe / Celestial Star-Crown Halo Orbiting Behind Head
	var halo_pivot := Node3D.new()
	halo_pivot.name = "CosmicAstrolabeHalo"
	var halo_base_pos := Vector3(0.0, 0.68, -0.28)
	halo_pivot.position = halo_base_pos
	root.add_child(halo_pivot)

	# Outer golden celestial ring + inner starry cyan ring + counter-rotating astrolabe meridian gimbal!
	MB.add_mesh(halo_pivot, MB.build_band_ring(0.38, 0.38, 0.028, 0.022, 28), gold_metal, Vector3.ZERO, Vector3(90.0, 0.0, 0.0))
	MB.add_mesh(halo_pivot, MB.build_band_ring(0.27, 0.27, 0.020, 0.016, 24), cyan_nebula_mat, Vector3.ZERO, Vector3(90.0, 0.0, 0.0))

	var astrolabe_gimbal := Node3D.new()
	astrolabe_gimbal.rotation_degrees = Vector3(26.0, 24.0, 0.0)
	halo_pivot.add_child(astrolabe_gimbal)
	MB.add_mesh(astrolabe_gimbal, MB.build_band_ring(0.32, 0.32, 0.018, 0.014, 24), gold_metal, Vector3.ZERO, Vector3(90.0, 0.0, 0.0))
	MB.add_sphere(astrolabe_gimbal, 0.040, Vector3(0.33, 0.0, 0.0), star_glow)
	MB.add_sphere(astrolabe_gimbal, 0.032, Vector3(-0.33, 0.0, 0.0), cyan_nebula_mat)

	# 8-Point Celestial Star-Crown Rays
	var long_ray := MB.build_faceted_shard(0.28, 0.038, 4, 0.25)
	var short_ray := MB.build_faceted_shard(0.17, 0.028, 4, 0.30)
	for ri in 8:
		var ang: float = float(ri) * (TAU / 8.0)
		var is_major: bool = (ri % 2 == 0)
		var r_base: float = 0.36 if is_major else 0.27
		var ray_mat: Material = gold_metal if is_major else (cyan_nebula_mat if ri % 4 == 1 else rose_nebula_mat)
		MB.add_mesh(
			halo_pivot,
			long_ray if is_major else short_ray,
			ray_mat,
			Vector3(cos(ang) * r_base, sin(ang) * r_base, 0.0),
			Vector3(0.0, 0.0, rad_to_deg(ang) - 90.0)
		)

	# 3) 6 Floating Cosmic Prism Stars Orbiting Around Lux
	var prism_orbit := Node3D.new()
	prism_orbit.name = "CosmicPrismStars"
	prism_orbit.position = Vector3(0.0, 0.24, -0.04)
	prism_orbit.rotation_degrees = Vector3(12.0, 0.0, -8.0)
	root.add_child(prism_orbit)

	var prism_shards: Array = []
	var star_spike_v := MB.build_faceted_shard(0.28, 0.056, 4, 0.50)
	var star_spike_h := MB.build_faceted_shard(0.20, 0.042, 4, 0.50)
	var shard_ring := MB.build_band_ring(0.095, 0.095, 0.016, 0.010, 14)
	var shard_mats: Array = [cyan_nebula_mat, gold_stardust_mat, rose_nebula_mat]

	for pi in 6:
		var ang: float = float(pi) * (TAU / 6.0)
		var rad: float = 0.74
		var spiv := Node3D.new()
		spiv.position = Vector3(cos(ang) * rad, sin(ang * 2.0) * 0.14, sin(ang) * rad)
		prism_orbit.add_child(spiv)

		var p_mat: ShaderMaterial = shard_mats[pi % 3]
		# 3D 6-pointed cosmic prism star (crossed vertical + horizontal faceted shards)
		MB.add_mesh(spiv, star_spike_v, p_mat, Vector3(0.0, -0.14, 0.0))
		MB.add_mesh(spiv, star_spike_h, star_glow, Vector3(-0.10, 0.0, 0.0), Vector3(0.0, 0.0, -90.0))
		MB.add_mesh(spiv, shard_ring, gold_metal, Vector3.ZERO, Vector3(34.0, 0.0, 22.0))
		prism_shards.append({"node": spiv, "angle": ang, "radius": rad, "index": pi})

	var anim_parts: Dictionary = {
		"variant": "lux",
		"wings": seraph_wings,
		"halo_pivot": halo_pivot,
		"astrolabe_gimbal": astrolabe_gimbal,
		"halo_base_pos": halo_base_pos,
		"prism_orbit": prism_orbit,
		"prism_shards": prism_shards,
		"wing_mats": [cyan_nebula_mat, gold_stardust_mat, rose_nebula_mat],
	}
	var palette: Dictionary = {
		"primary": pearl_white,
		"primary_rim": stardust_gold,
		"secondary": cosmic_royal,
		"hair": Color(0.94, 0.96, 1.0),
		"iris": starry_cyan,
		"rim_color": stardust_gold,
	}
	return {
		"hide_human_body": false,
		"rig_scale": 1.06,
		"hover_y": 0.18,
		"chains": chains,
		"orbiters": orbiters,
		"anim_parts": anim_parts,
		"palette": palette,
		"custom_animate": animate,
	}


static func _anim_lux(t: float, dt: float, state: int, attack_phase: String, attack_id: String, anim_parts: Dictionary) -> void:
	var is_dash: bool = (state == 2 or state == 5)
	var is_attack: bool = (state == 4)
	var is_active: bool = is_attack and attack_phase == "active"
	var is_spark_ult: bool = (attack_id == "z_final_spark")
	var blend: float = clampf(dt * (16.0 if is_active else 9.0), 0.0, 1.0)

	var wings: Array = anim_parts.get("wings", [])
	for item in wings:
		var entry: Dictionary = item
		var wpiv: Node3D = entry.get("node") as Node3D
		if not is_instance_valid(wpiv):
			continue
		var side: float = float(entry.get("side", 1.0))
		var tier: int = int(entry.get("tier", 0))
		var br: Vector3 = entry.get("base_rot", Vector3.ZERO)
		var beat: float = sin(t * 3.4 - float(tier) * 0.55) * 0.11
		var target_rot := Vector3(br.x - beat * 0.45, br.y + side * beat, br.z)
		var target_scl := Vector3.ONE * (1.0 + sin(t * 5.0 + float(tier) * 0.9) * 0.04)

		if is_active:
			var flare: float = 28.0 if is_spark_ult else 18.0
			target_rot = Vector3(br.x - deg_to_rad(10.0), br.y - side * deg_to_rad(flare), br.z)
			target_scl = Vector3.ONE * (1.28 if is_spark_ult else 1.18)
		elif is_dash:
			target_rot = Vector3(br.x + deg_to_rad(8.0), br.y + side * deg_to_rad(26.0), br.z)
			target_scl = Vector3(0.95, 0.95, 1.08)

		wpiv.rotation = wpiv.rotation.lerp(target_rot, blend)
		wpiv.scale = wpiv.scale.lerp(target_scl, blend)

	var wing_mats: Array = anim_parts.get("wing_mats", [])
	var boost_val: float = (3.2 if is_spark_ult else 2.8) if is_active else (2.25 + sin(t * 4.5) * 0.25)
	for m_item in wing_mats:
		var sm: ShaderMaterial = m_item as ShaderMaterial
		if sm != null:
			sm.set_shader_parameter("emission_boost", boost_val)

	var halo: Node3D = anim_parts.get("halo_pivot") as Node3D
	var gimbal: Node3D = anim_parts.get("astrolabe_gimbal") as Node3D
	var halo_bp: Vector3 = anim_parts.get("halo_base_pos", Vector3(0.0, 0.68, -0.28))
	if is_instance_valid(halo):
		var halo_spd: float = 5.4 if is_active else (2.8 if is_dash else 1.25)
		halo.rotation.z += dt * halo_spd
		halo.position.y = halo_bp.y + sin(t * 3.8) * 0.03
		var h_scl: float = (1.24 if is_spark_ult else 1.14) if is_active else 1.0
		halo.scale = halo.scale.lerp(Vector3.ONE * h_scl, blend)
	if is_instance_valid(gimbal):
		gimbal.rotation.y += dt * (4.8 if is_active else 1.9)
		gimbal.rotation.x += dt * 0.8

	var orbit: Node3D = anim_parts.get("prism_orbit") as Node3D
	if is_instance_valid(orbit):
		orbit.rotation.y += dt * (4.2 if is_active else (2.6 if is_dash else 1.45))

	var shards: Array = anim_parts.get("prism_shards", [])
	for item in shards:
		var entry: Dictionary = item
		var spiv: Node3D = entry.get("node") as Node3D
		if not is_instance_valid(spiv):
			continue
		var ang: float = float(entry.get("angle", 0.0))
		var base_r: float = float(entry.get("radius", 0.74))
		var idx: int = int(entry.get("index", 0))
		var rad: float = base_r * (1.26 if is_active else 1.0)
		var target_pos := Vector3(cos(ang) * rad, sin(t * 4.0 + float(idx) * 1.05) * 0.14, sin(ang) * rad)
		spiv.position = spiv.position.lerp(target_pos, blend)
		spiv.rotation.y += dt * 3.2
		spiv.rotation.x = sin(t * 3.0 + float(idx)) * 0.25


# ==============================================================================
# 5. CYBER_BLADE / Fallback — Cyber Overdrive (오버드라이브)
# ==============================================================================
static func _build_cyber_overdrive(root: Node3D, accent_col: Color, accessory_id: int) -> Dictionary:
	var neon_col: Color = Color(0.12, 0.92, 1.0) if accessory_id == CSD.AccessoryId.CYBER_BLADE else accent_col
	var neon_bright: Color = neon_col.lightened(0.65)
	var titanium_col := Color(0.10, 0.13, 0.20)
	var gunmetal_col := Color(0.18, 0.22, 0.30)

	var titanium_metal := MB.make_metal_mat(titanium_col, 0.90, 0.20, neon_col, 0.42, 0.014)
	var armor_toon := MB.make_toon_mat(gunmetal_col, neon_col, 0.68, 0.016)
	var holo_wing_mat := MB.make_aura_mat(neon_col, neon_bright, 0.82, 2.3, 3.8, 5.2)
	var holo_shield_mat := MB.make_aura_mat(neon_col, Color(0.90, 1.0, 1.0), 0.72, 2.0, 2.6, 4.4)
	var core_glow := MB.make_glow_mat(neon_bright, 3.0, 0.95)

	var chains: Array = []
	var orbiters: Array = []

	# 1) Central Dark-Titanium Mechanical Thruster Core Pack
	var core_pack := Node3D.new()
	core_pack.name = "CyberThrusterPack"
	core_pack.position = Vector3(0.0, 0.24, -0.22)
	root.add_child(core_pack)

	MB.add_cyl(core_pack, 0.125, 0.150, 0.32, Vector3(0.0, 0.02, -0.02), titanium_metal, Vector3.ZERO, 6)
	MB.add_mesh(core_pack, MB.build_band_ring(0.10, 0.10, 0.036, 0.018, 6), core_glow, Vector3(0.0, 0.04, -0.09), Vector3(90.0, 0.0, 0.0))

	var plumes: Array = []
	var plume_mesh := MB.build_faceted_shard(0.36, 0.055, 6, 0.20)
	for side_i in 2:
		var side: float = -1.0 if side_i == 0 else 1.0
		MB.add_cyl(core_pack, 0.048, 0.068, 0.12, Vector3(side * 0.10, -0.14, -0.04), armor_toon, Vector3(-18.0, 0.0, -side * 12.0), 8)
		var ppiv := Node3D.new()
		ppiv.position = Vector3(side * 0.11, -0.20, -0.06)
		ppiv.rotation_degrees = Vector3(162.0, 0.0, -side * 12.0)
		core_pack.add_child(ppiv)
		MB.add_mesh(ppiv, plume_mesh, holo_wing_mat)
		plumes.append(ppiv)

	# 2) Sleek Twin Articulated Neon-Cyan Holographic Thruster Wings + Dark Titanium Pylons
	var cyber_wings: Array = []
	var holo_f0 := MB.build_wing_feather(1.18, 0.16, 0.020, 0.06)
	var holo_f1 := MB.build_wing_feather(0.96, 0.14, 0.018, 0.05)
	var holo_f2 := MB.build_wing_feather(0.74, 0.12, 0.016, 0.04)
	var holo_f3 := MB.build_wing_feather(0.54, 0.10, 0.014, 0.03)
	var spine_beam := MB.build_wing_feather(1.06, 0.032, 0.014, 0.05)

	for side_i in 2:
		var side: float = -1.0 if side_i == 0 else 1.0
		var wpiv := Node3D.new()
		wpiv.name = "CyberWingL" if side_i == 0 else "CyberWingR"
		wpiv.position = Vector3(side * 0.14, 0.30, -0.24)
		var base_rot := Vector3(deg_to_rad(-18.0), deg_to_rad(side * 108.0), deg_to_rad(-side * 8.0))
		wpiv.rotation = base_rot
		root.add_child(wpiv)

		MB.add_cyl(wpiv, 0.052, 0.052, 0.09, Vector3.ZERO, armor_toon, Vector3(0.0, 0.0, 90.0), 10)

		var pylon_top := PackedVector3Array([
			Vector3(0.0, 0.03, 0.02),
			Vector3(0.0, 0.10, 0.24),
			Vector3(0.0, 0.14, 0.56),
			Vector3(0.0, 0.12, 0.72),
		])
		MB.add_mesh(wpiv, MB.build_lofted_tube(pylon_top, PackedFloat32Array([0.044, 0.040, 0.028, 0.012]), 6, true, true, Vector2(0.72, 1.25)), titanium_metal)
		var pylon_bot := PackedVector3Array([
			Vector3(0.0, -0.02, 0.04),
			Vector3(0.0, -0.06, 0.26),
			Vector3(0.0, -0.08, 0.44),
		])
		MB.add_mesh(wpiv, MB.build_lofted_tube(pylon_bot, PackedFloat32Array([0.034, 0.028, 0.014]), 6, true, true, Vector2(0.75, 1.15)), armor_toon)

		MB.add_mesh(wpiv, holo_f0, holo_wing_mat, Vector3(0.0, 0.08, 0.12), Vector3(-12.0, 0.0, 0.0))
		MB.add_mesh(wpiv, spine_beam, core_glow, Vector3(0.0, 0.09, 0.12), Vector3(-12.0, 0.0, 0.0))
		MB.add_mesh(wpiv, holo_f1, holo_wing_mat, Vector3(0.0, 0.02, 0.10), Vector3(2.0, 0.0, 0.0))
		MB.add_mesh(wpiv, holo_f2, holo_wing_mat, Vector3(0.0, -0.05, 0.08), Vector3(16.0, 0.0, 0.0))
		MB.add_mesh(wpiv, holo_f3, holo_wing_mat, Vector3(0.0, -0.11, 0.06), Vector3(30.0, 0.0, 0.0))

		cyber_wings.append({"node": wpiv, "side": side, "base_rot": base_rot})

	# 3) 6 Hovering Hexagonal Holo-Shield Drone Bits Orbiting Back
	var drones: Array = []
	var hex_frame := MB.build_band_ring(0.115, 0.115, 0.024, 0.016, 6)
	var hex_core := MB.build_faceted_shard(0.09, 0.032, 6, 0.5)
	var hex_plate_mesh := CylinderMesh.new()
	hex_plate_mesh.top_radius = 0.112
	hex_plate_mesh.bottom_radius = 0.112
	hex_plate_mesh.height = 0.014
	hex_plate_mesh.radial_segments = 6

	for di in 6:
		var u: float = (float(di) / 5.0) * 2.0 - 1.0
		var arc_ang: float = u * 1.18
		var base_pos := Vector3(sin(arc_ang) * 0.72, 0.42 + cos(arc_ang) * 0.24, -0.34 - (1.0 - cos(arc_ang)) * 0.14)
		var base_rot := Vector3(deg_to_rad(-8.0), deg_to_rad(-rad_to_deg(arc_ang) * 0.45), 0.0)

		var dpiv := Node3D.new()
		dpiv.name = "HoloDroneBit_%d" % di
		dpiv.position = base_pos
		dpiv.rotation = base_rot
		root.add_child(dpiv)

		MB.add_mesh(dpiv, hex_frame, titanium_metal, Vector3.ZERO, Vector3(90.0, 0.0, 0.0))
		MB.add_mesh(dpiv, hex_plate_mesh, holo_shield_mat, Vector3.ZERO, Vector3(90.0, 0.0, 0.0))
		MB.add_mesh(dpiv, hex_core, core_glow, Vector3(0.0, 0.0, -0.045), Vector3(90.0, 0.0, 0.0))

		drones.append({
			"node": dpiv,
			"base_pos": base_pos,
			"base_rot": base_rot,
			"side": signf(u) if absf(u) > 0.05 else 1.0,
			"index": di,
		})

	var anim_parts: Dictionary = {
		"variant": "cyber",
		"wings": cyber_wings,
		"plumes": plumes,
		"drones": drones,
		"holo_wing_mat": holo_wing_mat,
	}
	var palette: Dictionary = {
		"primary": titanium_col,
		"primary_rim": neon_bright,
		"secondary": gunmetal_col,
		"hair": Color(0.75, 0.96, 1.0),
		"iris": neon_col,
		"rim_color": neon_col,
	}
	return {
		"hide_human_body": false,
		"rig_scale": 1.05,
		"hover_y": 0.12,
		"chains": chains,
		"orbiters": orbiters,
		"anim_parts": anim_parts,
		"palette": palette,
		"custom_animate": animate,
	}


static func _anim_cyber(t: float, dt: float, state: int, attack_phase: String, _attack_id: String, anim_parts: Dictionary) -> void:
	var is_dash: bool = (state == 2 or state == 5)
	var is_attack: bool = (state == 4)
	var is_active: bool = is_attack and attack_phase == "active"
	var is_guard: bool = (state == 8)
	var blend: float = clampf(dt * (20.0 if is_active else 11.0), 0.0, 1.0)

	var wings: Array = anim_parts.get("wings", [])
	for item in wings:
		var entry: Dictionary = item
		var wpiv: Node3D = entry.get("node") as Node3D
		if not is_instance_valid(wpiv):
			continue
		var side: float = float(entry.get("side", 1.0))
		var br: Vector3 = entry.get("base_rot", Vector3.ZERO)
		var hover_sway: float = sin(t * 4.6) * 0.055
		var target_rot := Vector3(br.x + hover_sway * 0.4, br.y + side * hover_sway, br.z)
		var target_scl := Vector3.ONE
		if is_dash:
			target_rot = Vector3(br.x + deg_to_rad(14.0), br.y + side * deg_to_rad(30.0), br.z)
			target_scl = Vector3(0.95, 0.95, 1.16)
		elif is_active:
			target_rot = Vector3(br.x - deg_to_rad(12.0), br.y - side * deg_to_rad(24.0), br.z)
			target_scl = Vector3(1.12, 1.12, 1.22)
		elif is_guard:
			target_rot = Vector3(br.x, br.y - side * deg_to_rad(36.0), br.z)
		wpiv.rotation = wpiv.rotation.lerp(target_rot, blend)
		wpiv.scale = wpiv.scale.lerp(target_scl, blend)

	var plumes: Array = anim_parts.get("plumes", [])
	for p_item in plumes:
		var ppiv: Node3D = p_item as Node3D
		if is_instance_valid(ppiv):
			var flicker: float = 0.92 + sin(t * 28.0) * 0.14
			var p_len: float = (1.78 if is_dash else (1.42 if is_active else 0.95)) * flicker
			ppiv.scale = ppiv.scale.lerp(Vector3(1.0, p_len, 1.0), blend)

	var drones: Array = anim_parts.get("drones", [])
	for item in drones:
		var entry: Dictionary = item
		var dpiv: Node3D = entry.get("node") as Node3D
		if not is_instance_valid(dpiv):
			continue
		var bp: Vector3 = entry.get("base_pos", Vector3.ZERO)
		var br: Vector3 = entry.get("base_rot", Vector3.ZERO)
		var idx: int = int(entry.get("index", 0))
		var side: float = float(entry.get("side", 1.0))
		var bob: float = sin(t * 4.4 + float(idx) * 0.95) * 0.055
		var drift_x: float = cos(t * 2.8 + float(idx) * 1.1) * 0.03
		var target_pos: Vector3 = bp + Vector3(drift_x, bob, 0.0)
		var target_rot := Vector3(br.x, br.y, sin(t * 3.0 + float(idx)) * 0.18)

		if is_active:
			target_pos = Vector3(bp.x * 1.22, bp.y + 0.04, bp.z + 0.28)
			target_rot = Vector3(0.0, 0.0, dpiv.rotation.z + dt * 4.5)
		elif is_guard:
			target_pos = Vector3(bp.x * 0.72, bp.y - 0.06, bp.z + 0.42)
			target_rot = Vector3(0.0, -side * deg_to_rad(18.0), 0.0)
		elif is_dash:
			target_pos = Vector3(bp.x * 0.92, bp.y, bp.z - 0.14)

		dpiv.position = dpiv.position.lerp(target_pos, blend)
		dpiv.rotation = dpiv.rotation.lerp(target_rot, blend)
