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
	# TRIAL 5 (QA-02): HEAVY PALADIN/SAVAGE STRICT CAUSAL SEQUENCE
	#   C1 -> C2 (Grounded Kneel) -> C3 (Slam -> Actual State.DOWNED) -> X1 (Actual OTG Hit while Downed -> Recovery)
	# ==========================================================================
	var t5_errs: Array[String] = []
	for w in BODY_MORPH.WEAPON_ORDER:
		await _reset_trial(p, e, BODY_MORPH.BODY_HEAVY, w, 1.48)
		var hp0 := e.hp
		var tick := 0
		var t_kneel := -1
		var t_down := -1
		var t_otg := -1
		var hits := 0
		var seq := e.hit_reaction_seq
		for _c in 3:
			await _tap(KEY_C, 2)
			for _f in 15:
				await _step(1)
				tick += 1
				if e.hit_reaction_seq != seq:
					hits += 1
					seq = e.hit_reaction_seq
				if t_kneel < 0 and e.hit_reaction_kind == "kneel" and e.is_on_floor():
					t_kneel = tick
				if t_down < 0 and e.state == FighterBase.State.DOWNED:
					t_down = tick
		# Wait for Heavy C3 recovery to finish, then chase-dash cleanly to downed victim for OTG X1!
		for _rec in 24:
			if p.state in [FighterBase.State.IDLE, FighterBase.State.MOVE]:
				break
			await _step(1)
			tick += 1
			if t_down < 0 and e.state == FighterBase.State.DOWNED:
				t_down = tick
		await _tap(KEY_RIGHT, 2)
		await _step(2)
		_key(KEY_RIGHT, true)
		for _f in 66:
			await _step(1)
			tick += 1
			if t_down < 0 and e.state == FighterBase.State.DOWNED:
				t_down = tick
			if t_down >= 0 and (e.global_position.x - p.global_position.x) <= 1.65:
				break
		_key(KEY_RIGHT, false)
		for _f2 in 24:
			if t_down >= 0 and e.state == FighterBase.State.DOWNED:
				break
			await _step(1)
			tick += 1
			if t_down < 0 and e.state == FighterBase.State.DOWNED:
				t_down = tick
		var hp_before_otg := e.hp
		var was_downed_before_x := (e.state == FighterBase.State.DOWNED)
		var otg_dist := e.global_position.x - p.global_position.x
		await _tap(KEY_X, 2)
		for _f in 28:
			await _step(1)
			tick += 1
			if e.hit_reaction_seq != seq:
				hits += 1
				seq = e.hit_reaction_seq
				if t_otg < 0 and t_down >= 0 and (was_downed_before_x or e._down_otg_used or e.hp < hp_before_otg - 0.1):
					t_otg = tick
		var dmg := hp0 - e.hp
		var seq_ok := (t_kneel > 0 and t_down > t_kneel and t_otg >= t_down and hits >= 4 and dmg >= 14.0)
		if not seq_ok:
			t5_errs.append("%s(t_kneel=%d t_down=%d t_otg=%d hits=%d dmg=%.1f down_before_x=%s dx=%.2f otg_used=%s e_st=%d)" % [w, t_kneel, t_down, t_otg, hits, dmg, str(was_downed_before_x), otg_dist, str(e._down_otg_used), int(e.state)])
	_assert(t5_errs.is_empty(), "Trial 5 (QA-02): Heavy Strict Causal C2(Kneel)->C3(Downed)->X(OTG) (3 weapons)", " | ".join(t5_errs))

	# ==========================================================================
	# TRIAL 6 (QA-01 / HIT-01..03 / MOT-01..04): REAL TWO-FIGHTER BOUND-SKELETON CAUSALITY CONTRACTS
	#   Replaces unbound mock checks with actual PlayerFighter -> EnemyAIFighter hit detection & Skeleton3D bone checks!
	# ==========================================================================
	# 6A) Jab = Grounded In-Place Short Flinch (NO launch, NO down, NO wild cheering-arm / -0.34 backbend!)
	await _reset_trial(p, e, BODY_MORPH.BODY_BALANCED, BODY_MORPH.WEAPON_BARE, 1.40)
	var jab_peak_vy := 0.0
	var jab_downed := false
	var jab_react := ""
	var jab_rot_x := 0.0
	var jab_hip_drop := 0.0
	var jab_seq := e.hit_reaction_seq
	await _tap(KEY_C, 2)
	for _f in 18:
		await _step(1)
		if e.hit_reaction_seq != jab_seq:
			jab_seq = e.hit_reaction_seq
			jab_react = e.hit_reaction_kind
			if e.sd_rig != null and e.sd_rig._choreographer != null:
				jab_rot_x = absf(e.sd_rig._choreographer.out_body_rot.x)
				jab_hip_drop = e.sd_rig._choreographer._tgt_hips_y_offset
		jab_peak_vy = maxf(jab_peak_vy, e.velocity.y)
		if e.state == FighterBase.State.DOWNED:
			jab_downed = true
	_assert(
		jab_react == "light" and jab_peak_vy <= 0.25 and not jab_downed and jab_rot_x <= 0.16 and jab_hip_drop >= -0.05,
		"Trial 6A (HIT-02): Jab -> crisp in-place light flinch (no launch/down/over-bend)",
		"react=%s vy=%.2f down=%s rot_x=%.2f hip_drop=%.3f" % [jab_react, jab_peak_vy, str(jab_downed), jab_rot_x, jab_hip_drop]
	)

	# 6B) Body Hook (Balanced C3) & Abdominal Knee Strike (Agile C3, MOT-03) -> Standing body_crumple + bent knee!
	await _reset_trial(p, e, BODY_MORPH.BODY_BALANCED, BODY_MORPH.WEAPON_BARE, 1.40)
	var c3_react := ""
	var c3_spine_x := 0.0
	var c3_grounded := false
	var c3_seq := e.hit_reaction_seq
	for step_c in 3:
		await _tap(KEY_C, 2)
		for _f in 11:
			await _step(1)
			if e.hit_reaction_seq != c3_seq:
				c3_seq = e.hit_reaction_seq
				if step_c == 2:
					c3_react = e.hit_reaction_kind
					c3_grounded = e.is_on_floor()
					await _step(1)
					if e.sd_rig != null and e.sd_rig._choreographer != null:
						c3_spine_x = e.sd_rig._choreographer._tgt_spine.x
	_assert(
		c3_react == "body_crumple" and c3_grounded and c3_spine_x >= 0.40,
		"Trial 6B-1 (HIT-02): Balanced C3 Body Hook -> grounded standing body_crumple gut-fold",
		"react=%s flr=%s spine_x=%.2f" % [c3_react, str(c3_grounded), c3_spine_x]
	)

	await _reset_trial(p, e, BODY_MORPH.BODY_AGILE, BODY_MORPH.WEAPON_BARE, 1.40)
	var knee_react := ""
	var knee_shin_bend := 0.0
	var knee_sock := ""
	var knee_seq := e.hit_reaction_seq
	for step_k in 3:
		await _tap(KEY_C, 2)
		for _f in 10:
			await _step(1)
			if step_k == 2 and p.state == FighterBase.State.ATTACK and p._attack_phase == "active":
				knee_sock = str(p._active_move.get("emit_socket", ""))
				if p.sd_rig != null and p.sd_rig._choreographer != null:
					knee_shin_bend = maxf(knee_shin_bend, p.sd_rig._choreographer._tgt_sn_r.x)
			if e.hit_reaction_seq != knee_seq:
				knee_seq = e.hit_reaction_seq
				if step_k == 2:
					knee_react = e.hit_reaction_kind
	_assert(
		knee_sock == "right_knee" and knee_shin_bend >= 1.45 and knee_react == "body_crumple",
		"Trial 6B-2 (MOT-03): Agile C3 Abdominal Knee Strike -> bent right knee + body_crumple",
		"sock=%s shin_bend=%.2f react=%s" % [knee_sock, knee_shin_bend, knee_react]
	)

	# 6C) HIT-01 Regression: Airborne Rising & Falling Victims NEVER receive grounded kneel (ground STILL kneels!)
	await _reset_trial(p, e, BODY_MORPH.BODY_BALANCED, BODY_MORPH.WEAPON_BARE, 1.45)
	var x1_mv: Dictionary = (p.style_cfg.get("x_combo", []) as Array)[0] as Dictionary
	# Rising airborne target (y=1.50, vy=+4.0)
	e.global_position = Vector3(0.75, 1.50, 0.0)
	e.velocity = Vector3(0.0, 4.0, 0.0)
	p._active_move = x1_mv
	e.receive_hit(p, float(x1_mv.get("damage", 4.2)), Vector3.RIGHT, float(x1_mv.get("kb_horiz", 0.26)), float(x1_mv.get("kb_vert", 0.0)), float(x1_mv.get("hitstun", 0.90)), Color.ORANGE, false, false, false, false, 0.0, false, "kneel")
	var rise_react := e.hit_reaction_kind
	var rise_y := e.global_position.y
	# Falling airborne target (y=1.40, vy=-3.5)
	await _reset_trial(p, e, BODY_MORPH.BODY_BALANCED, BODY_MORPH.WEAPON_BARE, 1.45)
	e.global_position = Vector3(0.75, 1.40, 0.0)
	e.velocity = Vector3(0.0, -3.5, 0.0)
	p._active_move = x1_mv
	e.receive_hit(p, float(x1_mv.get("damage", 4.2)), Vector3.RIGHT, float(x1_mv.get("kb_horiz", 0.26)), float(x1_mv.get("kb_vert", 0.0)), float(x1_mv.get("hitstun", 0.90)), Color.ORANGE, false, false, false, false, 0.0, false, "kneel")
	var fall_react := e.hit_reaction_kind
	# Grounded neutral target MUST still kneel!
	await _reset_trial(p, e, BODY_MORPH.BODY_BALANCED, BODY_MORPH.WEAPON_BARE, 1.45)
	await _tap(KEY_X, 2)
	var gnd_kneel_react := ""
	var gnd_kneel_drop := 0.0
	for _f in 18:
		await _step(1)
		if e.hit_reaction_kind == "kneel":
			gnd_kneel_react = "kneel"
			if e.sd_rig != null and e.sd_rig._choreographer != null:
				gnd_kneel_drop = minf(gnd_kneel_drop, e.sd_rig._choreographer._tgt_hips_y_offset)
	_assert(
		rise_react != "kneel" and rise_y >= 1.20 and fall_react != "kneel" and gnd_kneel_react == "kneel" and gnd_kneel_drop <= -0.22,
		"Trial 6C (HIT-01): Airborne rising/falling NEVER kneel; grounded X1 cleanly kneels",
		"rise=%s(y=%.2f) fall=%s gnd=%s(drop=%.2f)" % [rise_react, rise_y, fall_react, gnd_kneel_react, gnd_kneel_drop]
	)

	# 6D) MOT-01 & MOT-02 Regression: Bound Skeleton3D Bone Heights & Contact Limb Match!
	# Agile C4 (emit_socket=right_foot): RIGHT foot must kick high (> left foot by >= 0.35m!)
	await _reset_trial(p, e, BODY_MORPH.BODY_AGILE, BODY_MORPH.WEAPON_BARE, 1.40)
	var c4_rf_y := 0.0
	var c4_lf_y := 0.0
	var c4_sock := ""
	for step_c4 in 4:
		await _tap(KEY_C, 2)
		for _f in 10:
			await _step(1)
			if step_c4 == 3 and p.state == FighterBase.State.ATTACK and p._attack_phase == "active":
				c4_sock = str(p._active_move.get("emit_socket", ""))
				if p.sd_rig != null and p.sd_rig._skeleton != null:
					var sk: Skeleton3D = p.sd_rig._skeleton
					var rfi := sk.find_bone("DEF-foot.R")
					var lfi := sk.find_bone("DEF-foot.L")
					if rfi >= 0 and lfi >= 0:
						var ry := (sk.global_transform * sk.get_bone_global_pose(rfi)).origin.y
						var ly := (sk.global_transform * sk.get_bone_global_pose(lfi)).origin.y
						if ry > c4_rf_y:
							c4_rf_y = ry
							c4_lf_y = ly
	# Agile X1 (발목 스윕 킥, emit_socket=left_foot): LEFT foot sweeps LOW (<= 0.58m, NEVER chest-high 1.12m!)
	await _reset_trial(p, e, BODY_MORPH.BODY_AGILE, BODY_MORPH.WEAPON_BARE, 1.45)
	var x1_lf_max_y := 0.0
	var x1_rf_max_y := 0.0
	var x1_sock := ""
	await _tap(KEY_X, 2)
	for _f in 18:
		await _step(1)
		if p.state == FighterBase.State.ATTACK and p._attack_phase == "active":
			x1_sock = str(p._active_move.get("emit_socket", ""))
			if p.sd_rig != null and p.sd_rig._skeleton != null:
				var sk2: Skeleton3D = p.sd_rig._skeleton
				var rfi2 := sk2.find_bone("DEF-foot.R")
				var lfi2 := sk2.find_bone("DEF-foot.L")
				if rfi2 >= 0 and lfi2 >= 0:
					x1_rf_max_y = maxf(x1_rf_max_y, (sk2.global_transform * sk2.get_bone_global_pose(rfi2)).origin.y)
					x1_lf_max_y = maxf(x1_lf_max_y, (sk2.global_transform * sk2.get_bone_global_pose(lfi2)).origin.y)
	_assert(
		c4_sock == "right_foot" and c4_rf_y > c4_lf_y + 0.35 and x1_sock == "left_foot" and x1_lf_max_y <= 0.58 and x1_rf_max_y <= 0.58,
		"Trial 6D (MOT-01/02): Agile C4 kicks with right_foot; Agile X1 sweeps LOW ankle height",
		"c4(%s R=%.2f L=%.2f) x1(%s L=%.2f R=%.2f)" % [c4_sock, c4_rf_y, c4_lf_y, x1_sock, x1_lf_max_y, x1_rf_max_y]
	)

	# 6E) HIT-03 & MOT-04 Regression: Launch has NO mandatory 388-deg spin + Recovery does NOT freeze 60%!
	var ch = CHOREO_SCRIPT.new()
	ch._eval_hit_reaction("launch", 0.55, Vector3(0.0, 0.0, -1.0), 1.0, 1.0)
	var launch_yaw_abs: float = absf(ch.out_body_rot.y)
	var rec_u_35: float = CHOREO_SCRIPT._recovery_snap_u(0.35)
	var jab_win: Vector4 = CHOREO_SCRIPT._get_mocap_timing_window("cmu/Jab")
	_assert(
		launch_yaw_abs <= 0.45 and rec_u_35 >= 0.08 and jab_win.y <= 0.16 and jab_win.z >= 0.25,
		"Trial 6E (HIT-03/MOT-04): Clean non-helicopter launch, smooth recovery (no 60% freeze) & calibrated jab peak",
		"launch_yaw=%.2f rec_u_35=%.2f jab_win=%s" % [launch_yaw_abs, rec_u_35, str(jab_win)]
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
