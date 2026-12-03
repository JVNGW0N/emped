extends SceneTree

# ==============================================================================
# EMPED Non-Destructive "Jungwon MP Combo Profile" QA Suite
# Verifies:
#  1) Non-destructive "default" <-> "jungwon_mp" toggle + ?profile=jungwon_mp URL query
#  2) Agile 0-MP basic combo vs MP Air-XC -> 2nd [V] re-jump extension (strictly gated!)
#  3) Balanced 0-MP 1-bounce combo vs MP 2nd-bounce (Dash XC > Z+X damage) + 3rd bounce blocked
#  4) Heavy 0-MP Dash-X -> X-Hold vs MP Dash-X -> Guard-Ignoring XC Grab -> Homerun Ring-Out!
#  5) Full interop with 1323 Defender Agency (HIT_TAKEN_MP_GAIN=3.5 + VV Escape -28 MP)
# ==============================================================================

const BODY_MORPH := preload("res://scripts/body_morph_data.gd")
const JUNGWON_PROFILE := preload("res://scripts/jungwon_combo_profile.gd")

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

func _tap_xc(hold_frames: int = 2) -> void:
	_key(KEY_C, true)
	_key(KEY_X, true)
	await _step(hold_frames)
	_key(KEY_C, false)
	_key(KEY_X, false)

func _dash_right(hold_frames: int = 5) -> void:
	await _tap(KEY_RIGHT, 2)
	await _step(2)
	_key(KEY_RIGHT, true)
	await _step(hold_frames)

func _release_all_keys() -> void:
	for k in _held_keys.keys().duplicate():
		_key(k as Key, false)
	_held_keys.clear()
	for act in ["move_left", "move_right", "move_up", "move_down", "jump", "attack_weak", "attack_strong", "skill_special", "dash", "grab"]:
		if Input.is_action_pressed(act):
			Input.action_release(act)

func _reset_jw(main: MainGame, p: PlayerFighter, e: EnemyAIFighter, bm: String, wep: String, prof: String, dist: float = 1.42, guard_dummy: bool = false) -> void:
	_release_all_keys()
	p.touch_release_all()
	main.set_combat_profile(prof, false)
	p.equip_body_morph(bm, true)
	p.equip_body_weapon(wep, true)
	e.equip_body_morph(BODY_MORPH.BODY_BALANCED, true)
	e.equip_body_weapon(BODY_MORPH.WEAPON_BARE, true)
	p.training_infinite_mp = false
	e.training_infinite_mp = false
	p.input_blocked = false
	p.reset_for_match(Vector3(-dist * 0.5, 0.05, 0.0), Vector3.RIGHT)
	e.reset_for_match(Vector3(dist * 0.5, 0.05, 0.0), Vector3.LEFT)
	e.set_brain_mode(EnemyAIFighter.BrainMode.DUMMY_GUARD if guard_dummy else EnemyAIFighter.BrainMode.DUMMY_IDLE)
	e._ai_attack_cooldown = 999.0
	p.max_hp = 100.0
	p.hp = 100.0
	e.max_hp = 100.0
	e.hp = 100.0
	p.mp = 0.0
	e.mp = 0.0
	await _step(5)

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

	# ==========================================================================
	# JW-01: URL QUERY PARSER + 1-CLICK UI TOGGLE + ZERO DEFAULT DESTRUCTION
	# ==========================================================================
	var url_ok := (
		MainGame.parse_profile_from_url_query("https://emped-team.github.io/emped/?profile=jungwon_mp") == "jungwon_mp"
		and MainGame.parse_profile_from_url_query("?room=ABCD&profile=jungwon_mp#play") == "jungwon_mp"
		and MainGame.parse_profile_from_url_query("?profile=default") == "default"
		and MainGame.parse_profile_from_url_query("") == "default"
	)
	main.set_combat_profile("default", false)
	p.equip_body_morph(BODY_MORPH.BODY_BALANCED, true)
	var def_cx_bnc := bool((p.style_cfg.get("cx_branch", {}) as Dictionary).get("causes_bounce", false))
	# Simulate 1-click HQ toggle -> jungwon_mp -> 1-click Lobby toggle -> default
	main.hud._hq_profile_btn.pressed.emit()
	var after_hq_click := main.get_combat_profile()
	var jw_btn_txt := main.hud._hq_profile_btn.text
	var jw_cx_bnc := bool((p.style_cfg.get("cx_branch", {}) as Dictionary).get("causes_bounce", false))
	main.hud._lobby_profile_btn.pressed.emit()
	var after_lobby_click := main.get_combat_profile()
	var restored_cx_bnc := bool((p.style_cfg.get("cx_branch", {}) as Dictionary).get("causes_bounce", false))
	_assert(
		url_ok and (not def_cx_bnc) and after_hq_click == "jungwon_mp" and jw_btn_txt.contains("정원") and jw_cx_bnc and after_lobby_click == "default" and (not restored_cx_bnc),
		"JW-01: URL ?profile=jungwon_mp + 1-click Lobby/HQ toggle + non-destructive default restore",
		"url=%s hq=%s(%s) jwBnc=%s lob=%s restBnc=%s" % [str(url_ok), after_hq_click, jw_btn_txt, str(jw_cx_bnc), after_lobby_click, str(restored_cx_bnc)]
	)

	# ==========================================================================
	# JW-02: AGILE JUNGWON 0-MP COMBO VS MP AIR-XC -> 2ND [V] RE-JUMP COMBO
	# ==========================================================================
	# (a) 0-MP Basic: C -> X(Somersault) -> V -> Air C -> Air C -> Air X(Slam)
	#     + verify 2nd V WITHOUT Air XC is strictly rejected!
	await _reset_jw(main, p, e, BODY_MORPH.BODY_AGILE, BODY_MORPH.WEAPON_BARE, "jungwon_mp", 1.38)
	p.mp = 0.0
	await _tap(KEY_C, 2)
	await _step(6)
	await _tap(KEY_X, 2) # cx_branch Somersault!
	for _f in 12:
		await _step(1)
		if e.global_position.y >= 0.95 and p._attack_landed_this_move:
			break
	await _tap(KEY_V, 2)
	await _step(6)
	await _tap(KEY_C, 2)
	await _step(8)
	await _tap(KEY_C, 2)
	await _step(7)
	# Try pressing V WITHOUT Air XC -> MUST NOT re-jump!
	await _tap(KEY_V, 1)
	var no_xc_rejump_blocked := (not p._air_rejump_used)
	# Finish with Air X dive slam!
	await _tap(KEY_X, 2)
	await _step(36)
	var agile_0mp_dmg := 100.0 - e.hp

	# (b) 0-MP attempting Air XC -> blocked!
	await _reset_jw(main, p, e, BODY_MORPH.BODY_AGILE, BODY_MORPH.WEAPON_BARE, "jungwon_mp", 1.38)
	p.mp = 0.0
	await _tap(KEY_C, 2)
	await _step(6)
	await _tap(KEY_X, 2)
	for _f in 12:
		await _step(1)
		if e.global_position.y >= 0.95 and p._attack_landed_this_move:
			break
	await _tap(KEY_V, 2)
	await _step(6)
	await _tap(KEY_C, 2)
	await _step(8)
	p.mp = 0.0 # Force 0 MP right before Air XC attempt!
	await _tap_xc(2)
	await _step(4)
	await _tap(KEY_V, 2)
	var zero_mp_air_xc_blocked := (not p._jw_air_xc_landed and not p._air_rejump_used)
	await _step(35)

	# (c) MP Extension: C -> X -> V -> Air C -> Air C -> Air XC (-18 MP) -> 2nd V -> Air C -> Air C!
	await _reset_jw(main, p, e, BODY_MORPH.BODY_AGILE, BODY_MORPH.WEAPON_BARE, "jungwon_mp", 1.38)
	p.mp = 50.0
	await _tap(KEY_C, 2)
	await _step(6)
	await _tap(KEY_X, 2)
	for _f in 12:
		await _step(1)
		if e.global_position.y >= 0.95 and p._attack_landed_this_move:
			break
	await _tap(KEY_V, 2)
	await _step(6)
	await _tap(KEY_C, 2)
	await _step(8)
	await _tap(KEY_C, 2)
	await _step(8)
	await _tap_xc(2) # Air XC MP Uppercut!
	for _f in 12:
		await _step(1)
		if p._jw_air_xc_landed:
			break
	await _tap(KEY_V, 2) # 2nd [V] Re-Jump!
	var mp_rejump_fired := p._air_rejump_used
	await _step(5)
	await _tap(KEY_C, 2)
	await _step(8)
	await _tap(KEY_C, 2)
	await _step(34)
	var agile_mp_dmg := 100.0 - e.hp
	_assert(
		no_xc_rejump_blocked and zero_mp_air_xc_blocked and mp_rejump_fired and agile_0mp_dmg >= 9.0 and agile_mp_dmg > agile_0mp_dmg + 2.0,
		"JW-02: Agile Jungwon 0-MP combo vs MP Air-XC -> 2nd [V] extension",
		"noXCBlk=%s 0mpBlk=%s mpRej=%s dmg0=%.1f dmgMP=%.1f" % [
			str(no_xc_rejump_blocked), str(zero_mp_air_xc_blocked), str(mp_rejump_fired), agile_0mp_dmg, agile_mp_dmg
		]
	)

	# ==========================================================================
	# JW-03: BALANCED JUNGWON 0-MP 1-BOUNCE VS MP 2ND-BOUNCE (DASH XC > Z+X) + NO 3RD BOUNCE
	# ==========================================================================
	# (a) 0-MP: C -> C -> X (1st Bounce) -> Dash C (Pickup) -> X (Blowback Finish)
	await _reset_jw(main, p, e, BODY_MORPH.BODY_BALANCED, BODY_MORPH.WEAPON_GLOVES, "jungwon_mp", 1.38)
	p.mp = 0.0
	await _tap(KEY_C, 2)
	await _step(8)
	await _tap(KEY_C, 2)
	await _step(8)
	await _tap(KEY_X, 2) # cx_branch 1st Ground Bounce!
	for _f in 14:
		await _step(1)
		if e._ground_bounce_done:
			break
	var saw_b1 := (e._victim_jw_bounce_count == 1)
	await _dash_right(2)
	await _tap(KEY_C, 2) # Dash C pickup!
	_key(KEY_RIGHT, false)
	await _step(10)
	await _tap(KEY_X, 2) # Blowback X finish!
	await _step(26)
	var bal_0mp_dmg := 100.0 - e.hp

	# (b) Easy-Mode MP (Z+X): C -> C -> X -> Dash C -> Z+X (2nd Bounce) -> Dash C -> X
	await _reset_jw(main, p, e, BODY_MORPH.BODY_BALANCED, BODY_MORPH.WEAPON_GLOVES, "jungwon_mp", 1.38)
	p.mp = 60.0
	await _tap(KEY_C, 2)
	await _step(8)
	await _tap(KEY_C, 2)
	await _step(8)
	await _tap(KEY_X, 2)
	await _step(12)
	await _dash_right(2)
	await _tap(KEY_C, 2)
	_key(KEY_RIGHT, false)
	await _step(9)
	_key(KEY_Z, true)
	await _step(2)
	await _tap(KEY_X, 2) # Z+X easy 2nd bounce!
	_key(KEY_Z, false)
	for _f in 16:
		await _step(1)
		if e._victim_jw_bounce_count == 2:
			break
	var saw_zx_b2 := (e._victim_jw_bounce_count == 2)
	await _dash_right(2)
	await _tap(KEY_C, 2)
	_key(KEY_RIGHT, false)
	await _step(9)
	await _tap(KEY_X, 2)
	await _step(24)
	var bal_zx_dmg := 100.0 - e.hp

	# (c) High-Skill Manual MP (Dash XC): C -> C -> X -> Dash C -> Dash XC (2nd Bounce) -> Dash C -> X
	await _reset_jw(main, p, e, BODY_MORPH.BODY_BALANCED, BODY_MORPH.WEAPON_GLOVES, "jungwon_mp", 1.38)
	p.mp = 80.0
	await _tap(KEY_C, 2)
	await _step(8)
	await _tap(KEY_C, 2)
	await _step(8)
	await _tap(KEY_X, 2)
	await _step(12)
	await _dash_right(2)
	await _tap(KEY_C, 2)
	_key(KEY_RIGHT, false)
	for _f in 22:
		await _step(1)
		if p._can_dash_cancel_now() or p.state != FighterBase.State.ATTACK:
			break
	var bnc_before_dxc := e._victim_jw_bounce_count
	await _dash_right(1)
	await _tap_xc(2) # Dash XC manual high-damage 2nd bounce!
	var dxc_mode := p._special_mode
	_key(KEY_RIGHT, false)
	var saw_dxc_b2 := false
	var max_bnc_seen := e._victim_jw_bounce_count
	for _f in 24:
		await _step(1)
		max_bnc_seen = maxi(max_bnc_seen, e._victim_jw_bounce_count)
		if e._victim_jw_bounce_count == 2:
			saw_dxc_b2 = true
			break
	await _dash_right(2)
	await _tap(KEY_C, 2)
	_key(KEY_RIGHT, false)
	await _step(10)
	await _tap(KEY_X, 2)
	await _step(24)
	var bal_dxc_dmg := 100.0 - e.hp

	# (d) 3rd Bounce Strictly Blocked!
	await _reset_jw(main, p, e, BODY_MORPH.BODY_BALANCED, BODY_MORPH.WEAPON_GLOVES, "jungwon_mp", 1.35)
	e._victim_combo_ext_used = true
	e._victim_combo_ext_kind = "ground_bound"
	e._victim_jw_bounce_count = 2
	p._active_move = {"id": "jw_bal_zx_hook", "causes_bounce": true, "jw_mp_second_bounce": true}
	e.receive_hit(p, 5.2, Vector3.RIGHT, 0.5, -8.0, 1.0, Color.ORANGE, false, false, true, true, 6.6)
	var third_bounce_blocked := (e._victim_jw_bounce_count == 2 and e._pending_knockdown)

	_assert(
		saw_b1 and saw_zx_b2 and saw_dxc_b2 and third_bounce_blocked and bal_0mp_dmg >= 8.5 and bal_zx_dmg > bal_0mp_dmg + 1.5 and bal_dxc_dmg > bal_zx_dmg + 1.5,
		"JW-03: Balanced Jungwon 0-MP vs Z+X vs Dash-XC (Dash-XC > Z+X > 0-MP) + 3rd bounce blocked",
		"b1=%s zxB2=%s dxcB2=%s(pre=%d,max=%d,mode=%s) noB3=%s d0=%.1f dZX=%.1f dDXC=%.1f" % [
			str(saw_b1), str(saw_zx_b2), str(saw_dxc_b2), bnc_before_dxc, max_bnc_seen, dxc_mode, str(third_bounce_blocked), bal_0mp_dmg, bal_zx_dmg, bal_dxc_dmg
		]
	)

	# ==========================================================================
	# JW-04: HEAVY JUNGWON 0-MP DASH-X->X-HOLD VS MP GUARD-IGNORING XC GRAB -> HOMERUN!
	# ==========================================================================
	# (a) 0-MP Basic: Dash X (Strong Stagger) -> X Hold (Full Charge Knockback)
	await _reset_jw(main, p, e, BODY_MORPH.BODY_HEAVY, BODY_MORPH.WEAPON_SWORD, "jungwon_mp", 2.30, false)
	p.mp = 0.0
	await _dash_right(6)
	await _tap(KEY_X, 2) # Dash X shoulder ram!
	_key(KEY_RIGHT, false)
	for _f in 16:
		await _step(1)
		if p._attack_landed_this_move and p.state != FighterBase.State.ATTACK:
			break
	var ex_pre_0mp := e.global_position.x
	_key(KEY_X, true)
	await _step(26) # >= 0.36s full charge!
	_key(KEY_X, false)
	await _step(32)
	var heavy_0mp_dmg := 100.0 - e.hp
	var heavy_0mp_disp := e.global_position.x - ex_pre_0mp

	# (b) MP Extension vs GUARDING DUMMY: Dash X -> XC (Guard-Ignoring Command Grab!) -> X Hold (Ring-Out Homerun!)
	await _reset_jw(main, p, e, BODY_MORPH.BODY_HEAVY, BODY_MORPH.WEAPON_SWORD, "jungwon_mp", 2.30, true)
	p.mp = 50.0
	await _dash_right(6)
	await _tap(KEY_X, 2) # Dash X into guarding foe -> sets _jw_after_dx_timer!
	_key(KEY_RIGHT, false)
	for _f in 12:
		await _step(1)
		if p._jw_after_dx_timer > 0.0:
			break
	await _tap_xc(2) # XC -> jw_heavy_cmd_grab (ignores guard, high bounce!)
	var grab_bounced_guard := false
	var peak_grab_y := 0.0
	for _f in 60:
		await _step(1)
		peak_grab_y = maxf(peak_grab_y, e.global_position.y)
		if e._ground_bounce_done and e.state == FighterBase.State.STUNNED:
			grab_bounced_guard = true
		if grab_bounced_guard and p.state != FighterBase.State.ATTACK:
			break
	var pst_before_x := int(p.state)
	var pcan_chg := p.can_start_charge_strong()
	var ex_pre_hr := e.global_position.x
	_key(KEY_X, true)
	await _step(24) # Full charge (0.26s threshold after grab!) while foe descends!
	var in_chg_before_rel := (p.state == FighterBase.State.CHARGING)
	var chg_el := p._charge_elapsed
	_key(KEY_X, false)
	var hr_mode := ""
	var max_hr_kb := 0.0
	for _f in 36:
		await _step(1)
		if p.state == FighterBase.State.ATTACK and hr_mode == "":
			hr_mode = p._special_mode + ":" + str(p._active_move.get("id", ""))
		peak_grab_y = maxf(peak_grab_y, e.global_position.y)
		max_hr_kb = maxf(max_hr_kb, e.knockback_vel.length())
	var heavy_mp_dmg := 100.0 - e.hp
	var heavy_mp_disp := e.global_position.x - ex_pre_hr
	_assert(
		grab_bounced_guard and peak_grab_y >= 1.50 and max_hr_kb >= 22.0 and heavy_0mp_dmg >= 10.0 and heavy_mp_dmg > heavy_0mp_dmg + 1.5 and heavy_mp_disp > heavy_0mp_disp + 1.5,
		"JW-04: Heavy Jungwon 0-MP vs Guard-Ignoring XC Grab -> Full-Charge Homerun Ring-Out!",
		"grabBnc=%s pst=%d canC=%s chg=%s(%.2f) mv=%s peakY=%.2f hrKB=%.1f d0=%.1f dMP=%.1f disp0=%.2f dispMP=%.2f ey=%.2f" % [
			str(grab_bounced_guard), pst_before_x, str(pcan_chg), str(in_chg_before_rel), chg_el, hr_mode, peak_grab_y, max_hr_kb, heavy_0mp_dmg, heavy_mp_dmg, heavy_0mp_disp, heavy_mp_disp, e.global_position.y
		]
	)

	# ==========================================================================
	# JW-05: JUNGWON PROFILE + 1323 DEFENDER VV ESCAPE INTEROPERABILITY
	# ==========================================================================
	await _reset_jw(main, p, e, BODY_MORPH.BODY_BALANCED, BODY_MORPH.WEAPON_BARE, "jungwon_mp", 1.38)
	p.mp = 22.0
	# P takes 2 hits (+7.0 MP -> 29.0 MP) including Jungwon cx_branch 1st bound -> P triggers VV escape!
	e._active_move = {"id": "c1"}
	p.receive_hit(e, 2.5, Vector3.LEFT, 0.5, 0.0, 0.5, Color.WHITE)
	e._active_move = {"id": "cx_branch", "causes_bounce": true}
	p.receive_hit(e, 4.0, Vector3.LEFT, 0.5, -7.0, 1.05, Color.ORANGE, false, false, true, true, 6.6)
	var jw_def_mp := p.mp
	await _tap(KEY_V, 1)
	await _step(1)
	await _tap(KEY_V, 1)
	var jw_vv_ok := (p.combo_escapes_used == 1 and p.state == FighterBase.State.IDLE and is_equal_approx(p.mp, jw_def_mp - 28.0))
	_assert(jw_vv_ok, "JW-05: Defender +3.5 MP/hit & VV escape (-28 MP) work seamlessly in Jungwon profile", "preMP=%.1f postMP=%.1f st=%d" % [jw_def_mp, p.mp, int(p.state)])

	# Always leave global profile back on "default" on exit
	main.set_combat_profile("default", false)
	_release_all_keys()
	main.queue_free()
	await _step(2)
	if _failures.is_empty():
		print("=== VERIFY_JUNGWON_COMBO_PROFILE_PASS: %d passed, 0 failed ===" % _passed)
		quit(0)
	else:
		printerr("=== VERIFY_JUNGWON_COMBO_PROFILE_FAIL: %d passed, %d failed ===" % [_passed, _failures.size()])
		quit(1)
