extends SceneTree

# ==============================================================================
# BioForge x HeroCraft — Gate 2: Host vs Guest 3D Skeleton Motion & Visual Compare QA
# Verifies actual 3D Skeleton3D limb bone rotation deltas (Quaternion.angle_to() deg)
# across a 2-world RTT relay (Host authoritative vs Guest self puppet + opponent puppet):
#   HG-01: Host screen Balanced C-C-C & X-X -> actual Skeleton3D limb bone delta > 15.0 deg
#   HG-02: Guest screen (PlayerFighter net_client_puppet=true AND RemotePlayerFighter)
#          Balanced C-C-C & X-X -> actual Skeleton3D limb bone delta > 15.0 deg
#   HG-03: When HEROCRAFT_CAPTURE_DIR is set & non-headless (Forward+ GPU), auto-save
#          Side-by-Side RGBA8 PNG (host_vs_guest_motion_compare.png) with labels & deltas;
#          in headless gl_compatibility mode, skip PNG cleanly (< 25s).
# ==============================================================================

const BODY_MORPH := preload("res://scripts/body_morph_data.gd")
const FONT_PATH := "res://assets/fonts/NanumGothic-Regular.ttf"

const LIMB_SLOTS: Array[Dictionary] = [
	{"key": "upper_arm_L", "group": "arm", "aliases": ["DEF-upper_arm.L", "LeftUpperArm", "mixamorig:LeftArm", "upper_arm.L"]},
	{"key": "upper_arm_R", "group": "arm", "aliases": ["DEF-upper_arm.R", "RightUpperArm", "mixamorig:RightArm", "upper_arm.R"]},
	{"key": "forearm_L", "group": "arm", "aliases": ["DEF-forearm.L", "LeftLowerArm", "mixamorig:LeftForeArm", "forearm.L"]},
	{"key": "forearm_R", "group": "arm", "aliases": ["DEF-forearm.R", "RightLowerArm", "mixamorig:RightForeArm", "forearm.R"]},
	{"key": "thigh_L", "group": "leg", "aliases": ["DEF-thigh.L", "LeftUpperLeg", "mixamorig:LeftUpLeg", "thigh.L"]},
	{"key": "thigh_R", "group": "leg", "aliases": ["DEF-thigh.R", "RightUpperLeg", "mixamorig:RightUpLeg", "thigh.R"]},
	{"key": "shin_L", "group": "leg", "aliases": ["DEF-shin.L", "LeftLowerLeg", "mixamorig:LeftLeg", "shin.L"]},
	{"key": "shin_R", "group": "leg", "aliases": ["DEF-shin.R", "RightLowerLeg", "mixamorig:RightLeg", "shin.R"]},
]

const MIN_BONE_DELTA_DEG := 15.0
const ONE_WAY_FRAMES := 2 # ~66ms RTT (2 physics ticks each way @ 60Hz)
const PANEL_W := 640
const PANEL_H := 480
const DIVIDER_PX := 16

var _passed: int = 0
var _failed: int = 0
var _ui_font: Font = null

func _initialize() -> void:
	call_deferred("_run")

func _assert(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("[PASS] %s%s" % [label, (" :: " + detail) if detail != "" else ""])
	else:
		_failed += 1
		printerr("[FAIL] %s%s" % [label, (" :: " + detail) if detail != "" else ""])

func _step(n: int = 1) -> void:
	for _i in n:
		await physics_frame

func _send_key(code: Key, pressed: bool, target_vp: SubViewport = null) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = pressed
	ev.echo = false
	Input.parse_input_event(ev)
	Input.flush_buffered_events()
	if target_vp != null:
		target_vp.push_input(ev)

func _find_skeleton_recursive(node: Node) -> Skeleton3D:
	if node == null:
		return null
	if node is Skeleton3D:
		return node as Skeleton3D
	for ch in node.get_children():
		var found := _find_skeleton_recursive(ch)
		if found != null:
			return found
	return null

func _resolve_skeleton(f: FighterBase) -> Skeleton3D:
	if f == null or f.sd_rig == null:
		return null
	if f.sd_rig._skeleton != null and is_instance_valid(f.sd_rig._skeleton):
		return f.sd_rig._skeleton
	return _find_skeleton_recursive(f.sd_rig)

func _current_clip(f: FighterBase) -> String:
	if f == null or f.sd_rig == null:
		return ""
	if f.sd_rig._anim_player != null and is_instance_valid(f.sd_rig._anim_player):
		var cur := str(f.sd_rig._anim_player.current_animation)
		if cur != "":
			return cur
	return str(f.sd_rig._current_anim)

func _sample_limb_rotations(f: FighterBase) -> Dictionary:
	var out: Dictionary = {"_count": 0}
	var skel := _resolve_skeleton(f)
	if skel == null:
		return out
	var count := 0
	for slot in LIMB_SLOTS:
		var aliases: Array = slot["aliases"]
		var bi := -1
		var matched_name := ""
		for a_name in aliases:
			var idx := skel.find_bone(str(a_name))
			if idx >= 0:
				bi = idx
				matched_name = str(a_name)
				break
		if bi >= 0:
			var k := str(slot["key"])
			out[k] = skel.get_bone_pose_rotation(bi).normalized()
			out[k + "_name"] = matched_name
			out[k + "_grp"] = str(slot["group"])
			count += 1
	out["_count"] = count
	return out

func _measure_limb_delta(rest_map: Dictionary, cur_map: Dictionary) -> Dictionary:
	var best_deg := 0.0
	var best_bone := "none"
	var best_arm := 0.0
	var best_leg := 0.0
	for slot in LIMB_SLOTS:
		var k := str(slot["key"])
		if rest_map.has(k) and cur_map.has(k):
			var q0: Quaternion = rest_map[k]
			var q1: Quaternion = cur_map[k]
			var deg := rad_to_deg(q0.angle_to(q1))
			if deg > best_deg:
				best_deg = deg
				best_bone = str(cur_map.get(k + "_name", k))
			if str(slot["group"]) == "arm":
				best_arm = maxf(best_arm, deg)
			else:
				best_leg = maxf(best_leg, deg)
	return {
		"max_deg": best_deg,
		"bone": best_bone,
		"arm_deg": best_arm,
		"leg_deg": best_leg,
	}

func _make_fighter(script_path: String, parent: Node, bm: String, is_puppet: bool, vfx_node: Node) -> FighterBase:
	var f: FighterBase = load(script_path).new()
	f.net_client_puppet = is_puppet
	f.vfx_parent = vfx_node
	parent.add_child(f)
	f.equip_body_morph(bm, true)
	f.equip_body_weapon(BODY_MORPH.WEAPON_BARE, true)
	f.reset_for_match(Vector3.ZERO, Vector3.RIGHT)
	f.max_hp = 500.0
	f.hp = 500.0
	return f

func _build_world_stage(world_root: Node3D, visual_mode: bool, title_text: String, badge_color: Color) -> Dictionary:
	# Physics floor (identical in both headless and visual modes)
	var floor_body := StaticBody3D.new()
	var floor_col := CollisionShape3D.new()
	var floor_box := BoxShape3D.new()
	floor_box.size = Vector3(40.0, 1.0, 40.0)
	floor_col.shape = floor_box
	floor_body.position = Vector3(0.0, -0.5, 0.0)
	floor_body.add_child(floor_col)
	world_root.add_child(floor_body)

	var vfx_root := Node3D.new()
	vfx_root.name = "VfxRoot"
	world_root.add_child(vfx_root)

	var refs: Dictionary = {"vfx": vfx_root, "title_lbl": null, "info_lbl": null}
	if not visual_mode:
		return refs

	# Studio daytime lighting + sky for crisp Forward+ visual verification
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.18, 0.44, 0.82)
	sky_mat.sky_horizon_color = Color(0.68, 0.82, 0.96)
	sky_mat.ground_bottom_color = Color(0.16, 0.20, 0.28)
	sky_mat.ground_horizon_color = Color(0.45, 0.54, 0.66)
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.65
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var wenv := WorldEnvironment.new()
	wenv.environment = env
	world_root.add_child(wenv)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42.0, 26.0, 0.0)
	sun.light_energy = 1.35
	sun.light_color = Color(1.0, 0.97, 0.92)
	sun.shadow_enabled = true
	world_root.add_child(sun)

	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-18.0, -142.0, 0.0)
	fill.light_energy = 0.45
	fill.light_color = Color(0.75, 0.88, 1.0)
	world_root.add_child(fill)

	# Stylized arena floor slab + contrast ring markers (medium slate so cel characters & VFX pop cleanly)
	var deck := MeshInstance3D.new()
	var deck_mesh := BoxMesh.new()
	deck_mesh.size = Vector3(18.0, 0.4, 14.0)
	deck.mesh = deck_mesh
	deck.position = Vector3(0.0, -0.2, 0.0)
	var deck_mat := StandardMaterial3D.new()
	deck_mat.albedo_color = Color(0.54, 0.60, 0.68)
	deck_mat.roughness = 0.88
	deck.material_override = deck_mat
	world_root.add_child(deck)

	var line_mat := StandardMaterial3D.new()
	line_mat.albedo_color = badge_color.lerp(Color(0.18, 0.22, 0.30), 0.25)
	line_mat.roughness = 0.6
	for z_off in [-2.2, 0.0, 2.2]:
		var strip := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(14.0, 0.015, 0.06)
		strip.mesh = sm
		strip.position = Vector3(0.0, 0.008, z_off)
		strip.material_override = line_mat
		world_root.add_child(strip)

	var cam := Camera3D.new()
	cam.fov = 40.0
	cam.position = Vector3(0.0, 2.55, 6.40)
	world_root.add_child(cam)
	cam.look_at(Vector3(0.0, 1.05, 0.0), Vector3.UP)
	cam.current = true
	refs["cam"] = cam

	# Crisp top banner overlay inside SubViewport
	var cl := CanvasLayer.new()
	cl.layer = 10
	world_root.add_child(cl)

	var bar := ColorRect.new()
	bar.color = Color(0.05, 0.07, 0.12, 0.86)
	bar.position = Vector2(0.0, 0.0)
	bar.size = Vector2(float(PANEL_W), 66.0)
	cl.add_child(bar)

	var accent := ColorRect.new()
	accent.color = badge_color
	accent.position = Vector2(0.0, 62.0)
	accent.size = Vector2(float(PANEL_W), 4.0)
	cl.add_child(accent)

	var title_lbl := Label.new()
	title_lbl.text = title_text
	title_lbl.position = Vector2(14.0, 6.0)
	title_lbl.size = Vector2(float(PANEL_W - 28), 26.0)
	title_lbl.add_theme_color_override("font_color", badge_color)
	title_lbl.add_theme_font_size_override("font_size", 18)
	if _ui_font != null:
		title_lbl.add_theme_font_override("font", _ui_font)
	cl.add_child(title_lbl)

	var info_lbl := Label.new()
	info_lbl.text = "Initializing..."
	info_lbl.position = Vector2(14.0, 34.0)
	info_lbl.size = Vector2(float(PANEL_W - 28), 24.0)
	info_lbl.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0))
	info_lbl.add_theme_font_size_override("font_size", 14)
	if _ui_font != null:
		info_lbl.add_theme_font_override("font", _ui_font)
	cl.add_child(info_lbl)

	refs["title_lbl"] = title_lbl
	refs["info_lbl"] = info_lbl
	return refs

func _compose_compare_png(out_path: String, h_top: Image, g_top: Image, h_bot: Image, g_bot: Image) -> bool:
	var imgs: Array[Image] = [h_top, g_top, h_bot, g_bot]
	for im in imgs:
		if im == null or im.is_empty():
			return false
		im.convert(Image.FORMAT_RGBA8)
	var total_w := PANEL_W * 2 + DIVIDER_PX * 3
	var total_h := PANEL_H * 2 + DIVIDER_PX * 3
	var canvas := Image.create_empty(total_w, total_h, false, Image.FORMAT_RGBA8)
	canvas.fill(Color(0.06, 0.08, 0.13, 1.0))
	var src_r := Rect2i(0, 0, PANEL_W, PANEL_H)
	canvas.blit_rect(h_top, src_r, Vector2i(DIVIDER_PX, DIVIDER_PX))
	canvas.blit_rect(g_top, src_r, Vector2i(DIVIDER_PX * 2 + PANEL_W, DIVIDER_PX))
	canvas.blit_rect(h_bot, src_r, Vector2i(DIVIDER_PX, DIVIDER_PX * 2 + PANEL_H))
	canvas.blit_rect(g_bot, src_r, Vector2i(DIVIDER_PX * 2 + PANEL_W, DIVIDER_PX * 2 + PANEL_H))
	var dir_path := out_path.get_base_dir()
	if dir_path != "":
		DirAccess.make_dir_recursive_absolute(dir_path)
	var err := canvas.save_png(out_path)
	return err == OK and FileAccess.file_exists(out_path)

func _run() -> void:
	var capture_dir := OS.get_environment("HEROCRAFT_CAPTURE_DIR").strip_edges()
	var is_headless := DisplayServer.get_name() == "headless"
	var want_capture := (not is_headless) and (capture_dir != "")
	if FileAccess.file_exists(FONT_PATH):
		_ui_font = load(FONT_PATH) as Font

	# Build two completely isolated 3D physics + rendering worlds via SubViewport(own_world_3d=true)
	var host_vp := SubViewport.new()
	host_vp.own_world_3d = true
	host_vp.size = Vector2i(PANEL_W, PANEL_H) if want_capture else Vector2i(64, 64)
	host_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if want_capture else SubViewport.UPDATE_DISABLED
	if want_capture:
		host_vp.msaa_3d = Viewport.MSAA_4X

	var guest_vp := SubViewport.new()
	guest_vp.own_world_3d = true
	guest_vp.handle_input_locally = true
	guest_vp.size = Vector2i(PANEL_W, PANEL_H) if want_capture else Vector2i(64, 64)
	guest_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if want_capture else SubViewport.UPDATE_DISABLED
	if want_capture:
		guest_vp.msaa_3d = Viewport.MSAA_4X

	var ui_shell: Control = null
	if want_capture:
		ui_shell = Control.new()
		ui_shell.set_anchors_preset(Control.PRESET_FULL_RECT)
		root.add_child(ui_shell)
		var hbox := HBoxContainer.new()
		hbox.position = Vector2.ZERO
		hbox.size = Vector2(float(PANEL_W * 2), float(PANEL_H))
		ui_shell.add_child(hbox)
		var c1 := SubViewportContainer.new()
		c1.custom_minimum_size = Vector2(float(PANEL_W), float(PANEL_H))
		c1.stretch = false
		c1.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c1.focus_mode = Control.FOCUS_NONE
		c1.add_child(host_vp)
		hbox.add_child(c1)
		var c2 := SubViewportContainer.new()
		c2.custom_minimum_size = Vector2(float(PANEL_W), float(PANEL_H))
		c2.stretch = false
		c2.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c2.focus_mode = Control.FOCUS_NONE
		c2.add_child(guest_vp)
		hbox.add_child(c2)
	else:
		root.add_child(host_vp)
		root.add_child(guest_vp)

	var host_world := Node3D.new()
	host_world.name = "HostWorld"
	host_vp.add_child(host_world)
	var guest_world := Node3D.new()
	guest_world.name = "GuestWorld"
	guest_vp.add_child(guest_world)

	var h_stage := _build_world_stage(host_world, want_capture, "HOST SCREEN · Authoritative (BioForge HeroCraft)", Color(0.22, 0.90, 1.0))
	var g_stage := _build_world_stage(guest_world, want_capture, "GUEST SCREEN · Client Puppet + 66ms RTT (BioForge HeroCraft)", Color(1.0, 0.78, 0.24))

	var h_net := NetManager.new()
	var g_net := NetManager.new()
	host_world.add_child(h_net)
	guest_world.add_child(g_net)
	h_net.current_ping_ms = 45
	g_net.current_ping_ms = 45
	h_net.reset_snapshot_compression()
	g_net.reset_snapshot_compression()

	# Balanced bare_fist fighters on both Host and Guest worlds
	var host_p1: PlayerFighter = _make_fighter("res://scripts/player.gd", host_world, BODY_MORPH.BODY_BALANCED, false, h_stage["vfx"]) as PlayerFighter
	var host_guest_auth: RemotePlayerFighter = _make_fighter("res://scripts/remote_player.gd", host_world, BODY_MORPH.BODY_BALANCED, false, h_stage["vfx"]) as RemotePlayerFighter
	var guest_host_puppet: RemotePlayerFighter = _make_fighter("res://scripts/remote_player.gd", guest_world, BODY_MORPH.BODY_BALANCED, true, g_stage["vfx"]) as RemotePlayerFighter
	var guest_p2: PlayerFighter = _make_fighter("res://scripts/player.gd", guest_world, BODY_MORPH.BODY_BALANCED, true, g_stage["vfx"]) as PlayerFighter

	# Keep ONLY authoritative Host fighters in global SceneTree "fighters" group so Guest puppets never push Host fighters!
	guest_host_puppet.remove_from_group("fighters")
	guest_p2.remove_from_group("fighters")

	host_p1.input_blocked = true
	guest_p2.input_blocked = false
	guest_p2.bind_net_manager(g_net)

	host_p1.opponent = host_guest_auth
	host_guest_auth.opponent = host_p1
	guest_p2.opponent = guest_host_puppet
	guest_host_puppet.opponent = guest_p2

	var rctx := {"frame": 0, "c2h": [], "h2c": []}
	guest_p2.net_input_packet.connect(func(pkt: Dictionary) -> void:
		(rctx["c2h"] as Array).append({"deliver": int(rctx["frame"]) + ONE_WAY_FRAMES, "pkt": pkt.duplicate(true)})
	)
	g_net.game_packet.connect(func(_from_p: int, pkt: Dictionary) -> void:
		if str(pkt.get("k", "")) == "snap":
			var farr: Array = pkt.get("f", [])
			if farr.size() >= 2:
				guest_host_puppet.apply_net_snapshot(farr[0])
				guest_p2.apply_net_snapshot(farr[1])
	)

	var reset_both_worlds := func(dist: float) -> void:
		(rctx["c2h"] as Array).clear()
		(rctx["h2c"] as Array).clear()
		h_net.reset_snapshot_compression()
		g_net.reset_snapshot_compression()
		host_p1.reset_for_match(Vector3(-dist * 0.5, 0.05, 0.0), Vector3.RIGHT)
		host_guest_auth.reset_for_match(Vector3(dist * 0.5, 0.05, 0.0), Vector3.LEFT)
		guest_host_puppet.reset_for_match(Vector3(-dist * 0.5, 0.05, 0.0), Vector3.RIGHT)
		guest_p2.reset_for_match(Vector3(dist * 0.5, 0.05, 0.0), Vector3.LEFT)
		for ftr in [host_p1, host_guest_auth, guest_host_puppet, guest_p2]:
			ftr.max_hp = 500.0
			ftr.hp = 500.0
			ftr.mp = 0.0

	var step_relay_one := func() -> void:
		rctx["frame"] = int(rctx["frame"]) + 1
		var cur_f := int(rctx["frame"])
		var keep_c2h: Array = []
		for item in (rctx["c2h"] as Array):
			if int(item["deliver"]) <= cur_f:
				var p: Dictionary = item["pkt"]
				if str(p.get("k", "")) == "in":
					host_guest_auth.apply_remote_input(p)
			else:
				keep_c2h.append(item)
		rctx["c2h"] = keep_c2h

		await _step(1)

		if cur_f % 2 == 0:
			var raw_s := {"k": "snap", "f": [host_p1.to_net_snapshot(), host_guest_auth.to_net_snapshot()]}
			var comp_s := h_net._compress_outbound_snapshot(raw_s)
			(rctx["h2c"] as Array).append({"deliver": cur_f + ONE_WAY_FRAMES, "raw": JSON.stringify({"t": "msg", "from": 1, "data": comp_s})})

		var ready_h2c: Array[String] = []
		var keep_h2c: Array = []
		for item in (rctx["h2c"] as Array):
			if int(item["deliver"]) <= cur_f:
				ready_h2c.append(str(item["raw"]))
			else:
				keep_h2c.append(item)
		rctx["h2c"] = keep_h2c
		if not ready_h2c.is_empty():
			g_net.process_packet_batch(ready_h2c)

	var capture_pair_if_better := func(cap_slot: Dictionary, label_prefix: String, f_host: FighterBase, f_guest: FighterBase, d_host: Dictionary, d_guest: Dictionary) -> void:
		if not want_capture:
			return
		var hd := float(d_host["max_deg"])
		var gd := float(d_guest["max_deg"])
		var both_attacking := (f_host.state == FighterBase.State.ATTACK and f_guest.state == FighterBase.State.ATTACK)
		var both_active := (f_host._attack_phase == "active" and f_guest._attack_phase == "active")
		var any_active := (f_host._attack_phase == "active" or f_guest._attack_phase == "active")
		var score := minf(hd, gd)
		if both_attacking:
			score += 60.0
		if both_active:
			score += 120.0
		elif any_active:
			score += 55.0
		if score <= float(cap_slot["best_score"]) + 4.0 and cap_slot["h_img"] != null:
			return
		if minf(hd, gd) < MIN_BONE_DELTA_DEG and cap_slot["h_img"] != null:
			return
		cap_slot["best_score"] = score
		cap_slot["meta"] = "H:%s@%s(%s,%.1f°) G:%s@%s(%s,%.1f°)" % [
			str(f_host._active_move.get("id", "")), str(f_host.global_position.snapped(Vector3(0.05, 0.05, 0.05))), f_host._attack_phase, hd,
			str(f_guest._active_move.get("id", "")), str(f_guest.global_position.snapped(Vector3(0.05, 0.05, 0.05))), f_guest._attack_phase, gd
		]
		var h_lbl: Label = h_stage["info_lbl"]
		var g_lbl: Label = g_stage["info_lbl"]
		if h_lbl != null:
			h_lbl.text = "%s | Move:%s(%s) | Δ:%.1f°(%s) | F#%d" % [
				label_prefix, str(f_host._active_move.get("id", "idle")), f_host._attack_phase,
				hd, str(d_host["bone"]), int(rctx["frame"])
			]
		if g_lbl != null:
			g_lbl.text = "%s | Move:%s(%s) | Δ:%.1f°(%s) | F#%d" % [
				label_prefix, str(f_guest._active_move.get("id", "idle")), f_guest._attack_phase,
				gd, str(d_guest["bone"]), int(rctx["frame"])
			]
		var h_cam: Camera3D = h_stage.get("cam", null)
		var g_cam: Camera3D = g_stage.get("cam", null)
		if h_cam != null:
			var h_mid := (host_p1.global_position + host_guest_auth.global_position) * 0.5
			h_cam.position = Vector3(h_mid.x, 2.40, h_mid.z + 5.80)
			h_cam.look_at(Vector3(h_mid.x, 1.02, h_mid.z), Vector3.UP)
		if g_cam != null:
			var g_mid := (guest_host_puppet.global_position + guest_p2.global_position) * 0.5
			g_cam.position = Vector3(g_mid.x, 2.40, g_mid.z + 5.80)
			g_cam.look_at(Vector3(g_mid.x, 1.02, g_mid.z), Vector3.UP)
		await process_frame
		await process_frame
		var img_h := host_vp.get_texture().get_image()
		var img_g := guest_vp.get_texture().get_image()
		if img_h != null and img_g != null:
			img_h.convert(Image.FORMAT_RGBA8)
			img_g.convert(Image.FORMAT_RGBA8)
			cap_slot["h_img"] = img_h
			cap_slot["g_img"] = img_g

	# Warm up fighters & verify Skeleton3D limb bones exist on all 4 instances
	reset_both_worlds.call(1.90)
	for _w in 14:
		await step_relay_one.call()

	var skel_counts: Array[int] = [
		int(_sample_limb_rotations(host_p1)["_count"]),
		int(_sample_limb_rotations(host_guest_auth)["_count"]),
		int(_sample_limb_rotations(guest_host_puppet)["_count"]),
		int(_sample_limb_rotations(guest_p2)["_count"]),
	]

	var cap_row1 := {"best_score": -1.0, "h_img": null, "g_img": null}
	var cap_row2 := {"best_score": -1.0, "h_img": null, "g_img": null}

	# ==========================================================================
	# PHASE 1: Host Balanced C-C-C -> host_p1 (Host) vs guest_host_puppet (Guest)
	# ==========================================================================
	reset_both_worlds.call(1.75)
	for _s1 in 12:
		await step_relay_one.call()
	var rest_h_p1 := _sample_limb_rotations(host_p1)
	var rest_g_hp := _sample_limb_rotations(guest_host_puppet)

	var h_p1_ccc_deg := 0.0
	var h_p1_ccc_bone := "none"
	var g_hp_ccc_deg := 0.0
	var g_hp_ccc_bone := "none"
	var h_p1_ccc_moves: Array[String] = []
	var g_hp_ccc_moves: Array[String] = []
	var h_p1_ccc_clip := ""
	var g_hp_ccc_clip := ""

	for hit_i in 3:
		host_p1.try_weak_attack()
		var wait_f := 16 if hit_i < 2 else 34
		for _f in wait_f:
			await step_relay_one.call()
			var dh := _measure_limb_delta(rest_h_p1, _sample_limb_rotations(host_p1))
			var dg := _measure_limb_delta(rest_g_hp, _sample_limb_rotations(guest_host_puppet))
			if host_p1.state == FighterBase.State.ATTACK:
				var hm := str(host_p1._active_move.get("id", ""))
				if hm != "" and not (hm in h_p1_ccc_moves):
					h_p1_ccc_moves.append(hm)
				if float(dh["max_deg"]) > h_p1_ccc_deg:
					h_p1_ccc_deg = float(dh["max_deg"])
					h_p1_ccc_bone = str(dh["bone"])
					h_p1_ccc_clip = _current_clip(host_p1)
			if guest_host_puppet.state == FighterBase.State.ATTACK:
				var gm := str(guest_host_puppet._active_move.get("id", ""))
				if gm != "" and not (gm in g_hp_ccc_moves):
					g_hp_ccc_moves.append(gm)
				if float(dg["max_deg"]) > g_hp_ccc_deg:
					g_hp_ccc_deg = float(dg["max_deg"])
					g_hp_ccc_bone = str(dg["bone"])
					g_hp_ccc_clip = _current_clip(guest_host_puppet)
			if want_capture and (host_p1.state == FighterBase.State.ATTACK or guest_host_puppet.state == FighterBase.State.ATTACK):
				await capture_pair_if_better.call(cap_row1, "Host C-C-C", host_p1, guest_host_puppet, dh, dg)

	# ==========================================================================
	# PHASE 2: Host Balanced X-X -> host_p1 (Host) vs guest_host_puppet (Guest)
	# ==========================================================================
	reset_both_worlds.call(1.80)
	for _s2 in 12:
		await step_relay_one.call()
	rest_h_p1 = _sample_limb_rotations(host_p1)
	rest_g_hp = _sample_limb_rotations(guest_host_puppet)

	var h_p1_xx_deg := 0.0
	var h_p1_xx_bone := "none"
	var g_hp_xx_deg := 0.0
	var g_hp_xx_bone := "none"
	var h_p1_xx_moves: Array[String] = []
	var g_hp_xx_moves: Array[String] = []

	for hit_i in 2:
		host_p1.try_strong_attack()
		var wait_f := 20 if hit_i == 0 else 36
		for _f in wait_f:
			await step_relay_one.call()
			var dh := _measure_limb_delta(rest_h_p1, _sample_limb_rotations(host_p1))
			var dg := _measure_limb_delta(rest_g_hp, _sample_limb_rotations(guest_host_puppet))
			if host_p1.state == FighterBase.State.ATTACK:
				var hm := str(host_p1._active_move.get("id", ""))
				if hm != "" and not (hm in h_p1_xx_moves):
					h_p1_xx_moves.append(hm)
				if float(dh["max_deg"]) > h_p1_xx_deg:
					h_p1_xx_deg = float(dh["max_deg"])
					h_p1_xx_bone = str(dh["bone"])
			if guest_host_puppet.state == FighterBase.State.ATTACK:
				var gm := str(guest_host_puppet._active_move.get("id", ""))
				if gm != "" and not (gm in g_hp_xx_moves):
					g_hp_xx_moves.append(gm)
				if float(dg["max_deg"]) > g_hp_xx_deg:
					g_hp_xx_deg = float(dg["max_deg"])
					g_hp_xx_bone = str(dg["bone"])

	# ==========================================================================
	# PHASE 3: Guest Balanced C-C-C (Real KEY_C -> guest_p2 puppet + host_guest_auth)
	# ==========================================================================
	reset_both_worlds.call(1.75)
	for _s3 in 12:
		await step_relay_one.call()
	var rest_g_p2 := _sample_limb_rotations(guest_p2)
	var rest_h_ga := _sample_limb_rotations(host_guest_auth)

	var g_p2_ccc_deg := 0.0
	var g_p2_ccc_bone := "none"
	var h_ga_ccc_deg := 0.0
	var h_ga_ccc_bone := "none"
	var g_p2_ccc_moves: Array[String] = []
	var h_ga_ccc_moves: Array[String] = []

	for hit_i in 3:
		_send_key(KEY_C, true, guest_vp)
		for _h in 2:
			await step_relay_one.call()
			var dg := _measure_limb_delta(rest_g_p2, _sample_limb_rotations(guest_p2))
			var dh := _measure_limb_delta(rest_h_ga, _sample_limb_rotations(host_guest_auth))
			if guest_p2.state == FighterBase.State.ATTACK:
				var gm := str(guest_p2._active_move.get("id", ""))
				if gm != "" and not (gm in g_p2_ccc_moves): g_p2_ccc_moves.append(gm)
				if float(dg["max_deg"]) > g_p2_ccc_deg:
					g_p2_ccc_deg = float(dg["max_deg"])
					g_p2_ccc_bone = str(dg["bone"])
			if host_guest_auth.state == FighterBase.State.ATTACK:
				var hm := str(host_guest_auth._active_move.get("id", ""))
				if hm != "" and not (hm in h_ga_ccc_moves): h_ga_ccc_moves.append(hm)
				if float(dh["max_deg"]) > h_ga_ccc_deg:
					h_ga_ccc_deg = float(dh["max_deg"])
					h_ga_ccc_bone = str(dh["bone"])
		_send_key(KEY_C, false, guest_vp)
		var wait_f := 16 if hit_i < 2 else 34
		for _f in wait_f:
			await step_relay_one.call()
			var dg := _measure_limb_delta(rest_g_p2, _sample_limb_rotations(guest_p2))
			var dh := _measure_limb_delta(rest_h_ga, _sample_limb_rotations(host_guest_auth))
			if guest_p2.state == FighterBase.State.ATTACK:
				var gm := str(guest_p2._active_move.get("id", ""))
				if gm != "" and not (gm in g_p2_ccc_moves): g_p2_ccc_moves.append(gm)
				if float(dg["max_deg"]) > g_p2_ccc_deg:
					g_p2_ccc_deg = float(dg["max_deg"])
					g_p2_ccc_bone = str(dg["bone"])
			if host_guest_auth.state == FighterBase.State.ATTACK:
				var hm := str(host_guest_auth._active_move.get("id", ""))
				if hm != "" and not (hm in h_ga_ccc_moves): h_ga_ccc_moves.append(hm)
				if float(dh["max_deg"]) > h_ga_ccc_deg:
					h_ga_ccc_deg = float(dh["max_deg"])
					h_ga_ccc_bone = str(dh["bone"])

	# ==========================================================================
	# PHASE 4: Guest Balanced X-X (Real KEY_X short taps -> guest_p2 + host_guest_auth)
	# ==========================================================================
	reset_both_worlds.call(1.80)
	for _s4 in 12:
		await step_relay_one.call()
	rest_g_p2 = _sample_limb_rotations(guest_p2)
	rest_h_ga = _sample_limb_rotations(host_guest_auth)

	var g_p2_xx_deg := 0.0
	var g_p2_xx_bone := "none"
	var h_ga_xx_deg := 0.0
	var h_ga_xx_bone := "none"
	var g_p2_xx_moves: Array[String] = []
	var h_ga_xx_moves: Array[String] = []

	for hit_i in 2:
		_send_key(KEY_X, true, guest_vp)
		for _h in 2:
			await step_relay_one.call()
			var dg := _measure_limb_delta(rest_g_p2, _sample_limb_rotations(guest_p2))
			var dh := _measure_limb_delta(rest_h_ga, _sample_limb_rotations(host_guest_auth))
			if guest_p2.state == FighterBase.State.ATTACK:
				var gm := str(guest_p2._active_move.get("id", ""))
				if gm != "" and not (gm in g_p2_xx_moves): g_p2_xx_moves.append(gm)
				if float(dg["max_deg"]) > g_p2_xx_deg:
					g_p2_xx_deg = float(dg["max_deg"])
					g_p2_xx_bone = str(dg["bone"])
			if host_guest_auth.state == FighterBase.State.ATTACK:
				var hm := str(host_guest_auth._active_move.get("id", ""))
				if hm != "" and not (hm in h_ga_xx_moves): h_ga_xx_moves.append(hm)
				if float(dh["max_deg"]) > h_ga_xx_deg:
					h_ga_xx_deg = float(dh["max_deg"])
					h_ga_xx_bone = str(dh["bone"])
		_send_key(KEY_X, false, guest_vp)
		var wait_f := 22 if hit_i == 0 else 38
		for _f in wait_f:
			await step_relay_one.call()
			var dg := _measure_limb_delta(rest_g_p2, _sample_limb_rotations(guest_p2))
			var dh := _measure_limb_delta(rest_h_ga, _sample_limb_rotations(host_guest_auth))
			if guest_p2.state == FighterBase.State.ATTACK:
				var gm := str(guest_p2._active_move.get("id", ""))
				if gm != "" and not (gm in g_p2_xx_moves): g_p2_xx_moves.append(gm)
				if float(dg["max_deg"]) > g_p2_xx_deg:
					g_p2_xx_deg = float(dg["max_deg"])
					g_p2_xx_bone = str(dg["bone"])
			if host_guest_auth.state == FighterBase.State.ATTACK:
				var hm := str(host_guest_auth._active_move.get("id", ""))
				if hm != "" and not (hm in h_ga_xx_moves): h_ga_xx_moves.append(hm)
				if float(dh["max_deg"]) > h_ga_xx_deg:
					h_ga_xx_deg = float(dh["max_deg"])
					h_ga_xx_bone = str(dh["bone"])
			if want_capture and (host_guest_auth.state == FighterBase.State.ATTACK or guest_p2.state == FighterBase.State.ATTACK):
				await capture_pair_if_better.call(cap_row2, "Guest X-X", host_guest_auth, guest_p2, dh, dg)

	# Release input cleanly
	_send_key(KEY_C, false)
	_send_key(KEY_X, false)
	Input.action_release("attack_weak")
	Input.action_release("attack_strong")

	# ==========================================================================
	# ASSERTIONS: HG-01, HG-02, HG-03
	# ==========================================================================
	var skel_ok: bool = (skel_counts[0] >= 8 and skel_counts[1] >= 8 and skel_counts[2] >= 8 and skel_counts[3] >= 8)

	var hg1_ok: bool = (
		skel_ok
		and h_p1_ccc_deg > MIN_BONE_DELTA_DEG
		and h_p1_xx_deg > MIN_BONE_DELTA_DEG
		and h_ga_ccc_deg > MIN_BONE_DELTA_DEG
		and h_ga_xx_deg > MIN_BONE_DELTA_DEG
	)
	_assert(
		hg1_ok,
		"HG-01: Host Skeleton3D limb rotation delta > 15.0 deg on Balanced C-C-C & X-X",
		"bones=%s | HostP1 CCC=%.1f°(%s,mv=%s,clip=%s) XX=%.1f°(%s,mv=%s) | HostGuestAuth CCC=%.1f°(%s,mv=%s) XX=%.1f°(%s,mv=%s)" % [
			str(skel_counts),
			h_p1_ccc_deg, h_p1_ccc_bone, str(h_p1_ccc_moves), h_p1_ccc_clip,
			h_p1_xx_deg, h_p1_xx_bone, str(h_p1_xx_moves),
			h_ga_ccc_deg, h_ga_ccc_bone, str(h_ga_ccc_moves),
			h_ga_xx_deg, h_ga_xx_bone, str(h_ga_xx_moves)
		]
	)

	var hg2_ok: bool = (
		skel_ok
		and g_p2_ccc_deg > MIN_BONE_DELTA_DEG
		and g_p2_xx_deg > MIN_BONE_DELTA_DEG
		and g_hp_ccc_deg > MIN_BONE_DELTA_DEG
		and g_hp_xx_deg > MIN_BONE_DELTA_DEG
	)
	_assert(
		hg2_ok,
		"HG-02: Guest Skeleton3D limb rotation delta > 15.0 deg (PlayerFighter puppet + RemotePlayerFighter) on C-C-C & X-X",
		"GuestSelf(puppet) CCC=%.1f°(%s,mv=%s) XX=%.1f°(%s,mv=%s) | GuestOpp(Remote) CCC=%.1f°(%s,mv=%s,clip=%s) XX=%.1f°(%s,mv=%s)" % [
			g_p2_ccc_deg, g_p2_ccc_bone, str(g_p2_ccc_moves),
			g_p2_xx_deg, g_p2_xx_bone, str(g_p2_xx_moves),
			g_hp_ccc_deg, g_hp_ccc_bone, str(g_hp_ccc_moves), g_hp_ccc_clip,
			g_hp_xx_deg, g_hp_xx_bone, str(g_hp_xx_moves)
		]
	)

	if want_capture:
		var out_png := capture_dir.path_join("host_vs_guest_motion_compare.png")
		var saved_ok := _compose_compare_png(
			out_png,
			cap_row1["h_img"] as Image, cap_row1["g_img"] as Image,
			cap_row2["h_img"] as Image, cap_row2["g_img"] as Image
		)
		var fsize := 0
		if saved_ok:
			var fa := FileAccess.open(out_png, FileAccess.READ)
			if fa != null:
				fsize = fa.get_length()
				fa.close()
		_assert(
			saved_ok and fsize > 4096,
			"HG-03: Forward+ GPU side-by-side RGBA8 compare PNG saved (Host vs Guest C-C-C & X-X)",
			"path=%s bytes=%d row1=[%s] row2=[%s]" % [out_png, fsize, str(cap_row1.get("meta", "")), str(cap_row2.get("meta", ""))]
		)
	else:
		_assert(
			true,
			"HG-03: Headless/no-capture mode — PNG save skipped cleanly (set HEROCRAFT_CAPTURE_DIR on Forward+ GPU to capture)",
			"display=%s capture_dir='%s'" % [DisplayServer.get_name(), capture_dir]
		)

	if ui_shell != null:
		ui_shell.queue_free()
	else:
		host_vp.queue_free()
		guest_vp.queue_free()
	await process_frame

	print("=== VERIFY_HOST_GUEST_VISUAL_MOTION SUMMARY: %d passed, %d failed ===" % [_passed, _failed])
	if _failed == 0:
		print("VERIFY_HOST_GUEST_VISUAL_MOTION_PASS")
		quit(0)
	else:
		quit(1)
