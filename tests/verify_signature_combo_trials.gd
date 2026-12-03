extends SceneTree

# ==============================================================================
# EMPED #17 예시콤보·실전검수팀 (Combo Trial & Combat Polish Inspection Suite)
# Suite #18:
#  1) Agile Aqua Gear signature air combo (Dash -> D+X -> [V] Chase -> V+C -> V+X) x 3 weapons
#  2) Agile Ground->Launch->Air combo (C1->C2->C3->X -> [V] Chase -> V+C -> V+X)
#  3) Balanced Sol/Taekwondo ground bounce combo (C1->C2->C3->C4 BOUNCE -> C1->C2->X) x 3 weapons
#  4) Balanced Guard-Crush D-hold combo (Guarding foe -> X hold -> C1->C2->X)
#  5) Heavy Paladin/Savage Berserker Kneel->Slam->OTG combo (C1->C2 kneel -> C3 slam -> X OTG) x 3 weapons
#  6) Pose Quality Gate (No wooden hit-reactions, TRUE -0.32m 1-knee kneel, upright slam hoist, frame-1 impact snap)
#  7) Mobile Touch Pad Layout (1280x720 + Phone 844x390, 0 overlap, 0 OOB) & Simultaneous Multi-Touch Execution
# ==============================================================================

const BODY_MORPH := preload("res://scripts/body_morph_data.gd")
const CHOREO_SCRIPT := preload("res://scripts/rig/combat_motion_choreographer.gd")

var _passed: int = 0
var _failures: Array[String] = []
var _held_keys: Dictionary = {}

func _init() -> void:
	call_deferred("_run")

func _step(n: int) -> void:
	for _i in n:
		await physics_frame

func _assert(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("[PASS] %s" % label)
	else:
		var msg := "%s :: %s" % [label, detail] if detail != "" else label
		_failures.append(msg)
		print("[FAIL] %s" % msg)

func _key(code: Key, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = pressed
	ev.echo = false
	if pressed:
		_held_keys[code] = true
	else:
		_held_keys.erase(code)
	Input.parse_input_event(ev)

func _tap(code: Key, hold_frames: int = 2) -> void:
	_key(code, true)
	await _step(hold_frames)
	_key(code, false)

func _release_all_keys() -> void:
	for k in _held_keys.keys().duplicate():
		_key(k as Key, false)
	_held_keys.clear()
	for act in ["move_left", "move_right", "move_up", "move_down", "jump", "attack_weak", "attack_strong", "skill_special", "dash", "grab"]:
		if Input.is_action_pressed(act):
			Input.action_release(act)

func _reset_trial(p: PlayerFighter, e: EnemyAIFighter, bm: String, w: String, dist: float = 1.45, guard_dummy: bool = false) -> void:
	_release_all_keys()
	p.touch_release_all()
	p.equip_body_morph(bm, true)
	p.equip_body_weapon(w, true)
	e.equip_body_morph(BODY_MORPH.BODY_BALANCED, true)
	e.equip_body_weapon(BODY_MORPH.WEAPON_BARE, true)
	p.training_infinite_mp = false
	e.training_infinite_mp = false
	p.input_blocked = false
	p.reset_for_match(Vector3(-dist * 0.5, 0.05, 0.0), Vector3.RIGHT)
	e.reset_for_match(Vector3(dist * 0.5, 0.05, 0.0), Vector3.LEFT)
	e.set_brain_mode(EnemyAIFighter.BrainMode.DUMMY_GUARD if guard_dummy else EnemyAIFighter.BrainMode.DUMMY_IDLE)
	e._ai_attack_cooldown = 999.0
	e.max_hp = 300.0
	e.hp = 300.0
	p.max_hp = 300.0
	p.hp = 300.0
	await _step(5)

func _touch(idx: int, pressed: bool, pos: Vector2) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = idx
	ev.pressed = pressed
	ev.position = pos
	Input.parse_input_event(ev)

func _drag(idx: int, pos: Vector2) -> void:
	var ev := InputEventScreenDrag.new()
	ev.index = idx
	ev.position = pos
	Input.parse_input_event(ev)

func _verify_pad_layout(pad: Control, vp_sz: Vector2, tag: String) -> void:
	root.size = Vector2i(int(vp_sz.x), int(vp_sz.y))
	await _step(3)
	pad._relayout()
	await _step(2)
	# Godot canvas_items + expand scales wide phone viewports (e.g. 844x390 -> ~1558x720 canvas coords)
	var canvas_sz: Vector2 = pad.get_viewport_rect().size
	var rects: Dictionary = pad.get_button_rects()
	var keys := rects.keys()
	var oob: Array[String] = []
	var overlaps: Array[String] = []
	for k in keys:
		var r: Rect2 = rects[k]
		if r.position.x < -2.0 or r.position.y < -2.0 or r.end.x > canvas_sz.x + 2.0 or r.end.y > canvas_sz.y + 2.0:
			oob.append("%s=%s (vp=%s)" % [str(k), str(r), str(canvas_sz)])
	for i in keys.size():
		for j in range(i + 1, keys.size()):
			var ka := str(keys[i])
			var kb := str(keys[j])
			var ra: Rect2 = rects[ka]
			var rb: Rect2 = rects[kb]
			var ca: Vector2 = ra.get_center()
			var cb: Vector2 = rb.get_center()
			var rad_sum: float = (ra.size.x + rb.size.x) * 0.5
			if ca.distance_to(cb) < rad_sum - 2.0:
				overlaps.append("%s<->%s (d=%.1f < %.1f)" % [ka, kb, ca.distance_to(cb), rad_sum])
	_assert(oob.is_empty(), "MobileTouchPad bounds clean (%s)" % tag, "OOB: %s" % ", ".join(oob))
	_assert(overlaps.is_empty(), "MobileTouchPad 0 circular overlaps (%s)" % tag, "Overlaps: %s" % ", ".join(overlaps))

func _run() -> void:
	var main: MainGame = load("res://main.tscn").instantiate()
	root.add_child(main)
	await _step(8)
	main.hud.close_all_modals()
	if main.tutorial != null and main.tutorial.active:
		main.tutorial.stop_tutorial(false)
	main.selected_stage = ArenaBuilder.StageId.SKY_ARENA
	main.start_mode(MainGame.GameMode.DUEL_1V1)
	await _step(8)

	var p: PlayerFighter = main.player
	var e: EnemyAIFighter = main.enemy_ai
	p.input_blocked = false

	# ==========================================================================
	# TRIAL 1: AGILE AQUA GEAR AIR COMBO (Dash -> D+X -> [V] -> V+C -> V+X) x 3 Weapons
	# ==========================================================================
	var t1_errs: Array[String] = []
	for w in BODY_MORPH.WEAPON_ORDER:
		await _reset_trial(p, e, BODY_MORPH.BODY_AGILE, w, 2.35)
		var hp0 := e.hp
		var peak_ey := 0.0
		var saw_air_chase := false
		var saw_bounce := false
		var hit_events := 0
		var last_seq := e.hit_reaction_seq

		# Double-tap RIGHT -> Dash
		await _tap(KEY_RIGHT, 2)
		await _step(2)
		_key(KEY_RIGHT, true)
		await _step(8)
		# D+X Sky Kick Launch!
		await _tap(KEY_X, 2)
		_key(KEY_RIGHT, false)
		for _f in 18:
			await _step(1)
			if e.hit_reaction_seq != last_seq:
				hit_events += 1
				last_seq = e.hit_reaction_seq
			peak_ey = maxf(peak_ey, e.global_position.y)
		# Press [V] Aqua Air Chase!
		await _tap(KEY_V, 2)
		for _f in 8:
			await _step(1)
			if not p.is_on_floor() and p.global_position.y >= 0.45:
				saw_air_chase = true
			peak_ey = maxf(peak_ey, e.global_position.y)
		# V+C Air multi-hit!
		await _tap(KEY_C, 2)
		for _f in 22:
			await _step(1)
			if e.hit_reaction_seq != last_seq:
				hit_events += 1
				last_seq = e.hit_reaction_seq
			peak_ey = maxf(peak_ey, e.global_position.y)
		# V+X Air slam bound!
		await _tap(KEY_X, 2)
		for _f in 32:
			await _step(1)
			if e.hit_reaction_seq != last_seq:
				hit_events += 1
				last_seq = e.hit_reaction_seq
			if e._ground_bounce_done or e._pending_ground_bounce:
				saw_bounce = true
		var dmg := hp0 - e.hp
		if peak_ey < 1.35 or not saw_air_chase or hit_events < 4 or dmg < 9.5:
			t1_errs.append("%s(peak=%.2f chase=%s hits=%d dmg=%.1f bounce=%s)" % [w, peak_ey, str(saw_air_chase), hit_events, dmg, str(saw_bounce)])
	_assert(t1_errs.is_empty(), "Trial 1: Agile Aqua Gear Dash->D+X->[V]->V+C->V+X (3 weapons)", " | ".join(t1_errs))

	# ==========================================================================
	# TRIAL 2: AGILE GROUND->LAUNCH->AIR (C1->C2->C3->X -> [V] -> V+C -> V+X)
	# ==========================================================================
	await _reset_trial(p, e, BODY_MORPH.BODY_AGILE, BODY_MORPH.WEAPON_BARE, 1.40)
	var t2_hp0 := e.hp
	var t2_peak := 0.0
	var t2_hits := 0
	var t2_seq := e.hit_reaction_seq
	for _c in 3:
		await _tap(KEY_C, 2)
		for _f in 8:
			await _step(1)
			if e.hit_reaction_seq != t2_seq:
				t2_hits += 1
				t2_seq = e.hit_reaction_seq
	# C->X Sanji Sky Kick Launch
	await _tap(KEY_X, 2)
	for _f in 18:
		await _step(1)
		if e.hit_reaction_seq != t2_seq:
			t2_hits += 1
			t2_seq = e.hit_reaction_seq
		t2_peak = maxf(t2_peak, e.global_position.y)
	# [V] Chase -> V+C -> V+X
	await _tap(KEY_V, 2)
	await _step(6)
	await _tap(KEY_C, 2)
	for _f in 22:
		await _step(1)
		if e.hit_reaction_seq != t2_seq:
			t2_hits += 1
			t2_seq = e.hit_reaction_seq
	await _tap(KEY_X, 2)
	for _f in 28:
		await _step(1)
		if e.hit_reaction_seq != t2_seq:
			t2_hits += 1
			t2_seq = e.hit_reaction_seq
	var t2_dmg := t2_hp0 - e.hp
	_assert(
		t2_peak >= 1.35 and t2_hits >= 5 and t2_dmg >= 8.5,
		"Trial 2: Agile Ground->Launch->Air (C-C-C-X->V->V+C->V+X)",
		"peak=%.2f hits=%d dmg=%.1f" % [t2_peak, t2_hits, t2_dmg]
	)

	# ==========================================================================
	# TRIAL 3: BALANCED SOL/TAEKWONDO BOUNCE COMBO (C1->C2->C3->C4 BOUNCE -> C1->C2->X) x 3 Weapons
	# ==========================================================================
	var t3_errs: Array[String] = []
	for w in BODY_MORPH.WEAPON_ORDER:
		await _reset_trial(p, e, BODY_MORPH.BODY_BALANCED, w, 1.40)
		var hp0 := e.hp
		var saw_bounce := false
		var hits := 0
		var seq := e.hit_reaction_seq
		for _c in 4:
			await _tap(KEY_C, 2)
			for _f in 11:
				await _step(1)
				if e.hit_reaction_seq != seq:
					hits += 1
					seq = e.hit_reaction_seq
				if e._ground_bounce_done or e._pending_ground_bounce:
					saw_bounce = true
		# Wait for bounce catch window, step forward slightly & follow up C1->C2->X!
		_key(KEY_RIGHT, true)
		for _f in 14:
			await _step(1)
			if e._ground_bounce_done or e._pending_ground_bounce:
				saw_bounce = true
		_key(KEY_RIGHT, false)
		for _fu in 2:
			await _tap(KEY_C, 2)
			for _f in 10:
				await _step(1)
				if e.hit_reaction_seq != seq:
					hits += 1
					seq = e.hit_reaction_seq
		await _tap(KEY_X, 2)
		for _f in 22:
			await _step(1)
			if e.hit_reaction_seq != seq:
				hits += 1
				seq = e.hit_reaction_seq
		var dmg := hp0 - e.hp
		if not saw_bounce or hits < 6 or dmg < 9.5:
			t3_errs.append("%s(bounce=%s hits=%d dmg=%.1f)" % [w, str(saw_bounce), hits, dmg])
	_assert(t3_errs.is_empty(), "Trial 3: Balanced C1->C2->C3->C4 BOUNCE -> C1->C2->X (3 weapons)", " | ".join(t3_errs))

	# ==========================================================================
	# TRIAL 4: BALANCED GUARD-CRUSH D-HOLD COMBO (Guarding Foe -> X Hold -> C1->C2->X)
	# ==========================================================================
	await _reset_trial(p, e, BODY_MORPH.BODY_BALANCED, BODY_MORPH.WEAPON_GLOVES, 1.55, true)
	var t4_hp0 := e.hp
	var t4_broke_guard := false
	_key(KEY_X, true)
	await _step(34)
	_key(KEY_X, false)
	for _f in 28:
		await _step(1)
		if e.state == FighterBase.State.STUNNED or e.state == FighterBase.State.DOWNED:
			t4_broke_guard = true
	# Follow up into stunned/bounced enemy!
	_key(KEY_RIGHT, true)
	await _step(6)
	_key(KEY_RIGHT, false)
	await _tap(KEY_C, 2)
	await _step(10)
	await _tap(KEY_C, 2)
	await _step(10)
	await _tap(KEY_X, 2)
	await _step(22)
	var t4_dmg := t4_hp0 - e.hp
	_assert(
		t4_broke_guard and t4_dmg >= 10.0,
		"Trial 4: Balanced Guard-Crush D-Hold -> Follow-up Combo",
		"broke_guard=%s dmg=%.1f" % [str(t4_broke_guard), t4_dmg]
	)

	# ==========================================================================
	# TRIAL 5: HEAVY PALADIN/SAVAGE KNEEL->SLAM->OTG (C1->C2 kneel -> C3 slam -> X OTG) x 3 Weapons
	# ==========================================================================
	var t5_errs: Array[String] = []
	for w in BODY_MORPH.WEAPON_ORDER:
		await _reset_trial(p, e, BODY_MORPH.BODY_HEAVY, w, 1.48)
		var hp0 := e.hp
		var saw_kneel := false
		var saw_down := false
		var hits := 0
		var seq := e.hit_reaction_seq
		for _c in 3:
			await _tap(KEY_C, 2)
			for _f in 15:
				await _step(1)
				if e.hit_reaction_seq != seq:
					hits += 1
					seq = e.hit_reaction_seq
				if e.hit_reaction_kind == "kneel":
					saw_kneel = true
				if e.state == FighterBase.State.DOWNED:
					saw_down = true
		# Wait for slam knockdown then step in and scrape OTG with X!
		for _f in 16:
			await _step(1)
			if e.state == FighterBase.State.DOWNED:
				saw_down = true
		_key(KEY_RIGHT, true)
		await _step(8)
		_key(KEY_RIGHT, false)
		await _tap(KEY_X, 2)
		for _f in 26:
			await _step(1)
			if e.hit_reaction_seq != seq:
				hits += 1
				seq = e.hit_reaction_seq
		var dmg := hp0 - e.hp
		if not saw_kneel or hits < 3 or dmg < 13.5:
			t5_errs.append("%s(kneel=%s down=%s hits=%d dmg=%.1f)" % [w, str(saw_kneel), str(saw_down), hits, dmg])
	_assert(t5_errs.is_empty(), "Trial 5: Heavy C1->C2(Kneel)->C3(Slam)->X(OTG) (3 weapons)", " | ".join(t5_errs))

	# ==========================================================================
	# TRIAL 6: POSE QUALITY GATE (No Wooden Hit-Reactions, True Kneel, Frame-1 Impact Snap!)
	# ==========================================================================
	var ch = CHOREO_SCRIPT.new()
	# 6A) Light hit reaction dramatic whiplash & alternating L/R jaw whip
	ch.notify_hit_reaction()
	ch._eval_hit_reaction("light", 0.12, Vector3(0.0, 0.0, -1.0), 1.0, 1.0)
	var light_pitch_1: float = absf(ch.out_body_rot.x)
	var light_spine_y_1: float = ch._tgt_spine.y
	var light_hip_drop_1: float = ch._tgt_hips_y_offset
	ch.notify_hit_reaction()
	ch._eval_hit_reaction("light", 0.12, Vector3(0.0, 0.0, -1.0), 1.0, 1.2)
	var light_spine_y_2: float = ch._tgt_spine.y
	_assert(
		light_pitch_1 >= 0.28 and light_hip_drop_1 <= -0.08 and (light_spine_y_1 * light_spine_y_2 < -0.15),
		"Trial 6A: Light Hit-Reaction dramatic whiplash + L/R alternation",
		"pitch=%.2f drop=%.2f sy1=%.2f sy2=%.2f" % [light_pitch_1, light_hip_drop_1, light_spine_y_1, light_spine_y_2]
	)

	# 6B) Heavy hit reaction deep C-shape gut fold
	ch.notify_hit_reaction()
	ch._eval_hit_reaction("heavy", 0.18, Vector3(0.0, 0.0, -1.0), 1.0, 1.5)
	_assert(
		ch._tgt_spine.x >= 0.60 and ch._tgt_hips_y_offset <= -0.14,
		"Trial 6B: Heavy Hit-Reaction deep 44-deg C-shape gut fold",
		"spine_x=%.2f drop=%.2f" % [ch._tgt_spine.x, ch._tgt_hips_y_offset]
	)

	# 6C) Kneel hit reaction TRUE 1-knee-down drop (-0.32m!)
	ch.notify_hit_reaction()
	ch._eval_hit_reaction("kneel", 0.25, Vector3(0.0, 0.0, -1.0), 1.0, 2.0)
	_assert(
		ch._tgt_hips_y_offset <= -0.26 and ch._tgt_th_l.x <= -0.95 and ch._tgt_sn_r.x >= 1.45,
		"Trial 6C: Lost Saga Kneel TRUE 1-knee-down silhouette",
		"drop=%.2f th_l=%.2f sn_r=%.2f" % [ch._tgt_hips_y_offset, ch._tgt_th_l.x, ch._tgt_sn_r.x]
	)

	# 6D) Savage ground slam: upright windup (NO -57 deg limbo lean!) + frame-1 active impact snap!
	ch._eval_attack(1.0, "windup", "heavy_slam", 0.35, "sword", 0.80, "savage_ground_slam")
	var windup_total_back: float = ch.out_body_rot.x + ch._tgt_hips.x + ch._tgt_spine.x
	ch._eval_attack(1.2, "active", "heavy_slam", 0.40, "sword", 0.0, "savage_ground_slam")
	var active_f1_spine: float = ch._tgt_spine.x
	var active_f1_rot: float = ch.out_body_rot.x
	_assert(
		windup_total_back >= -0.35 and active_f1_spine >= 0.45 and active_f1_rot >= 0.22,
		"Trial 6D: Savage Slam upright hoist + frame-1 crushing impact snap",
		"windup_back=%.2f active_f1_spine=%.2f rot=%.2f" % [windup_total_back, active_f1_spine, active_f1_rot]
	)

	# 6E) Sword slash active frame 1 snaps >= 65% through swing arc!
	ch._eval_attack(1.5, "active", "sword_c1", 0.40, "sword", 0.0, "sword_slash_right")
	_assert(
		ch._tgt_ua_r.y >= 1.25 and ch._tgt_spine.y >= 0.55,
		"Trial 6E: Sword Slash frame-1 snap-through (no mid-chest hitstop freeze)",
		"ua_r_y=%.2f spine_y=%.2f" % [ch._tgt_ua_r.y, ch._tgt_spine.y]
	)

	# ==========================================================================
	# TRIAL 7: MOBILE VIRTUAL TOUCH PAD LAYOUT (1280x720 + 844x390) & MULTI-TOUCH EXECUTION
	# ==========================================================================
	var pad: Control = main.hud.get_touch_pad()
	_assert(pad != null, "Trial 7A: MobileTouchPad mounted in GameHUD")
	main.hud.set_touch_pad_enabled(true)
	await _step(3)
	_assert(pad.visible and not main.hud._cmd_sheet_wrap.visible, "Trial 7B: Pad toggle ON hides desktop cheat-sheet cleanly")

	await _verify_pad_layout(pad, Vector2(1280.0, 720.0), "1280x720 Desktop")
	await _verify_pad_layout(pad, Vector2(844.0, 390.0), "844x390 Phone Landscape")
	# Restore standard 1280x720 for touch execution checks
	await _verify_pad_layout(pad, Vector2(1280.0, 720.0), "1280x720 Restore")

	var rects: Dictionary = pad.get_button_rects()
	var joy_c: Vector2 = (rects["joystick"] as Rect2).get_center()
	var joy_r: float = (rects["joystick"] as Rect2).size.x * 0.5
	var c_pos: Vector2 = (rects["c"] as Rect2).get_center()
	var x_pos: Vector2 = (rects["x"] as Rect2).get_center()
	var v_pos: Vector2 = (rects["v"] as Rect2).get_center()
	var g_pos: Vector2 = (rects["guard"] as Rect2).get_center()
	var zc_pos: Vector2 = (rects["zc"] as Rect2).get_center()
	var f_pos: Vector2 = (rects["grab"] as Rect2).get_center()

	# 7C) Simultaneous Multi-Touch: Finger 0 moves+auto-dashes right while Finger 1 taps C combo!
	await _reset_trial(p, e, BODY_MORPH.BODY_BALANCED, BODY_MORPH.WEAPON_BARE, 1.85)
	var x0 := p.global_position.x
	var hp_touch0 := e.hp
	var saw_touch_dash := false
	_touch(0, true, joy_c)
	_drag(0, joy_c + Vector2(joy_r * 0.96, 0.0)) # Outer ring auto-dash right!
	for _f in 10:
		await _step(1)
		if p.is_dashing:
			saw_touch_dash = true
	var moved_dx := p.global_position.x - x0
	# Keep Finger 0 holding Joystick while Finger 1 taps C twice!
	_touch(1, true, c_pos)
	await _step(2)
	_touch(1, false, c_pos)
	await _step(10)
	_touch(1, true, c_pos)
	await _step(2)
	_touch(1, false, c_pos)
	await _step(14)
	_touch(0, false, joy_c)
	_assert(
		moved_dx >= 0.45 and saw_touch_dash and (hp_touch0 - e.hp) > 1.0,
		"Trial 7C: Multi-Touch Joystick Auto-Dash + Simultaneous C Combo",
		"dx=%.2f dash=%s dmg=%.1f" % [moved_dx, str(saw_touch_dash), hp_touch0 - e.hp]
	)

	# 7D) Touch X Hold (D-Hold Charge) -> Release, V Jump, Guard Hold, Z+C Skill, F Grab
	await _reset_trial(p, e, BODY_MORPH.BODY_BALANCED, BODY_MORPH.WEAPON_BARE, 1.50)
	var saw_charge := false
	var hp_chg0 := e.hp
	_touch(2, true, x_pos)
	for _f in 30:
		await _step(1)
		if p.state == FighterBase.State.CHARGING:
			saw_charge = true
	_touch(2, false, x_pos)
	await _step(20)
	var chg_dmg := hp_chg0 - e.hp
	_assert(saw_charge and chg_dmg > 2.0, "Trial 7D: Touch X Hold D-Charge & Release", "charge=%s dmg=%.1f" % [str(saw_charge), chg_dmg])

	await _reset_trial(p, e, BODY_MORPH.BODY_AGILE, BODY_MORPH.WEAPON_BARE, 2.20)
	_touch(3, true, v_pos)
	await _step(4)
	var jumped_touch := (not p.is_on_floor()) or p.velocity.y > 1.0
	_touch(3, false, v_pos)
	for _land in 90:
		await _step(1)
		if p.is_on_floor():
			break
	await _step(3)

	_touch(4, true, g_pos)
	await _step(4)
	var guarded_touch := (p.state == FighterBase.State.GUARD)
	var g_dbg := "st=%d flr=%s th=%s y=%.2f" % [int(p.state), str(p.is_on_floor()), str(p.touch_guard_held), p.global_position.y]
	_touch(4, false, g_pos)
	await _step(4)

	p.mp = p.max_mp
	_touch(5, true, zc_pos)
	await _step(4)
	var zc_fired := (p.state == FighterBase.State.ATTACK)
	_touch(5, false, zc_pos)
	await _step(22)

	await _reset_trial(p, e, BODY_MORPH.BODY_HEAVY, BODY_MORPH.WEAPON_BARE, 1.15)
	_touch(6, true, f_pos)
	await _step(4)
	var grab_fired := (p.state == FighterBase.State.THROW_WINDUP or p.state == FighterBase.State.GRAB_HOLD or p.state == FighterBase.State.ATTACK)
	_touch(6, false, f_pos)
	await _step(6)
	_assert(
		jumped_touch and guarded_touch and zc_fired and grab_fired,
		"Trial 7E: Touch V-Jump, Guard, Z+C Skill, F-Grab all functional",
		"v=%s g=%s(%s) zc=%s f=%s" % [str(jumped_touch), str(guarded_touch), g_dbg, str(zc_fired), str(grab_fired)]
	)

	# 7F) Modal opens -> Touch Pad auto-hides & resets touches cleanly
	main.hud.show_lobby()
	await _step(3)
	var hidden_on_lobby := not pad.visible
	main.hud.close_all_modals()
	await _step(3)
	var restored_on_close := pad.visible
	main.hud.set_touch_pad_enabled(false)
	await _step(2)
	_assert(hidden_on_lobby and restored_on_close and not pad.visible, "Trial 7F: Touch Pad auto-hides on modals & toggles OFF cleanly")

	print("=== #17 COMBO TRIALS SUMMARY: PASSED=%d FAILED=%d ===" % [_passed, _failures.size()])
	if _failures.is_empty():
		print("VERIFY_SIGNATURE_COMBO_TRIALS_PASS")
		quit(0)
	else:
		for f in _failures:
			print("  FAIL: %s" % f)
		quit(1)
