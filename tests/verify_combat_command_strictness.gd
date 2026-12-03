extends SceneTree

# ==============================================================================
# HeroCraft P0 Combat Strictness & Unified Jungwon Standard Regression Suite
# Verifies all 6 contracts from CEO 2220 P0 Hotfix:
#  1) Unified single Jungwon combat standard (no default/jungwon split, toggles hidden)
#  2) Generic F-key grab disabled across ALL 3 bodies; ONLY Heavy XC command grab exists
#  3) C x 20 rapid mash caps cleanly at <= 3 hits + knockdown (0 infinite loops!)
#  4) Strict cx_branch command matching (Agile C->X only, Balanced C->C->X only + DashC->X,
#     neutral >= 0.50s wait after C -> normal X1)
#  5) Readable 3-body attack tempo (windup >= 0.095s, active >= 0.115s, recovery >= 0.220s,
#     chain cancel blocked before windup + active * 0.76) + slimmed multi-hits
#  6) IPS Off-by-one fix: max 12 hits (forced knockdown on hit #12, zero 13th hit!)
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
	Input.flush_buffered_events()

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

func _dash_right(hold_frames: int = 6) -> void:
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

func _reset_pair(p: PlayerFighter, e: EnemyAIFighter, bm: String, wep: String = BODY_MORPH.WEAPON_BARE, dist: float = 1.40, guard_dummy: bool = false) -> void:
	_release_all_keys()
	p.touch_release_all()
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
	p.max_hp = 200.0
	p.hp = 200.0
	e.max_hp = 200.0
	e.hp = 200.0
	p.mp = 0.0
	e.mp = 0.0
	await _step(6)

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
	# 1) UNIFIED JUNGWON SINGLE STANDARD (NO DEFAULT SPLIT, UI TOGGLES HIDDEN)
	# ==========================================================================
	var boot_is_jw := JUNGWON_PROFILE.is_jungwon(p) and main.get_combat_profile() == JUNGWON_PROFILE.PROFILE_JUNGWON
	JUNGWON_PROFILE.set_active_profile("default")
	var forced_jw := (
		JUNGWON_PROFILE.get_active_profile() == JUNGWON_PROFILE.PROFILE_JUNGWON
		and JUNGWON_PROFILE.normalize_profile("default") == JUNGWON_PROFILE.PROFILE_JUNGWON
		and MainGame.parse_profile_from_url_query("?profile=default") == JUNGWON_PROFILE.PROFILE_JUNGWON
		and main.toggle_combat_profile() == JUNGWON_PROFILE.PROFILE_JUNGWON
	)
	var toggles_hidden := (not main.hud._hq_profile_btn.visible) and (not main.hud._lobby_profile_btn.visible)
	_assert(
		boot_is_jw and forced_jw and toggles_hidden,
		"CS-01: Unified Jungwon standard locked on boot + UI profile toggle hidden",
		"boot=%s forced=%s hqVis=%s lobVis=%s" % [str(boot_is_jw), str(forced_jw), str(main.hud._hq_profile_btn.visible), str(main.hud._lobby_profile_btn.visible)]
	)

	# ==========================================================================
	# 2) GRAB AUTHORITY: AGILE/BALANCED/HEAVY F-GRAB BLOCKED; ONLY HEAVY XC GRAB
	# ==========================================================================
	var f_grab_errs: Array[String] = []
	for bm in BODY_MORPH.BODY_ORDER:
		await _reset_pair(p, e, bm, BODY_MORPH.WEAPON_BARE, 1.35, true)
		var direct_ok := p.try_grab()
		var st_after_direct := int(p.state)
		await _tap(KEY_F, 2)
		await _step(6)
		if direct_ok or st_after_direct == int(FighterBase.State.GRAB_HOLD) or p.state == FighterBase.State.GRAB_HOLD:
			f_grab_errs.append("%s(direct=%s st=%d)" % [bm, str(direct_ok), int(p.state)])
	# Heavy XC command grab vs guarding dummy MUST still work!
	await _reset_pair(p, e, BODY_MORPH.BODY_HEAVY, BODY_MORPH.WEAPON_SWORD, 2.25, true)
	p.mp = 50.0
	await _dash_right(6)
	await _tap(KEY_X, 2)
	_key(KEY_RIGHT, false)
	for _f in 18:
		await _step(1)
		if p._jw_after_dx_timer > 0.0:
			break
	await _tap_xc(2)
	var heavy_xc_grab_bounced := false
	for _f in 48:
		await _step(1)
		if e._ground_bounce_done:
			heavy_xc_grab_bounced = true
			break
	_assert(
		f_grab_errs.is_empty() and heavy_xc_grab_bounced,
		"CS-02: Generic F-grab blocked on all 3 bodies; Heavy XC command grab bypasses guard",
		"f_errs=%s heavyXC=%s" % [str(f_grab_errs), str(heavy_xc_grab_bounced)]
	)

	# ==========================================================================
	# 3) C x 20 RAPID MASH -> STRICT <= 3 HITS + KNOCKDOWN (ZERO 4/11/13 LOOP!)
	# ==========================================================================
	var mash_errs: Array[String] = []
	for bm in BODY_MORPH.BODY_ORDER:
		await _reset_pair(p, e, bm, BODY_MORPH.WEAPON_BARE, 1.40, false)
		var max_combo_hits := 0
		var hit_events := 0
		var saw_kd := false
		var seen_moves: Array[String] = []
		var last_seq := e.hit_reaction_seq
		for _m in 20:
			await _tap(KEY_C, 1)
			for _sf in 3:
				await _step(1)
				if p.state == FighterBase.State.ATTACK:
					var mid := str(p._active_move.get("id", ""))
					if mid != "" and (seen_moves.is_empty() or seen_moves[seen_moves.size() - 1] != mid):
						seen_moves.append(mid)
				if e.hit_reaction_seq != last_seq:
					last_seq = e.hit_reaction_seq
					hit_events += 1
				max_combo_hits = maxi(max_combo_hits, e._victim_combo_hits)
				if e.state == FighterBase.State.DOWNED or e._pending_knockdown:
					saw_kd = true
		for _tail in 40:
			await _step(1)
			if e.hit_reaction_seq != last_seq:
				last_seq = e.hit_reaction_seq
				hit_events += 1
			max_combo_hits = maxi(max_combo_hits, e._victim_combo_hits)
			if e.state == FighterBase.State.DOWNED or e._pending_knockdown:
				saw_kd = true
		if max_combo_hits > 3 or hit_events > 3 or hit_events < 2 or not saw_kd or seen_moves.has("c4"):
			mash_errs.append("%s(maxC=%d hits=%d kd=%s seq=%s)" % [bm, max_combo_hits, hit_events, str(saw_kd), str(seen_moves)])
	_assert(
		mash_errs.is_empty(),
		"CS-03: C x 20 mash caps at <= 3 hits + knockdown on Agile/Balanced/Heavy (zero infinite loop)",
		" | ".join(mash_errs)
	)

	# ==========================================================================
	# 4) STRICT CX_BRANCH COMMAND MATCHING (C->X vs C->C->X vs C->C->C->X vs 0.5s WAIT)
	# ==========================================================================
	# (4a) Agile: C->X fires cx_branch; C->C->X and C->C->C->X MUST NOT fire cx_branch!
	await _reset_pair(p, e, BODY_MORPH.BODY_AGILE, BODY_MORPH.WEAPON_BARE, 1.40, false)
	await _tap(KEY_C, 2)
	await _step(8)
	await _tap(KEY_X, 2)
	var agile_cx_ok := false
	for _f in 24:
		await _step(1)
		if p.state == FighterBase.State.ATTACK and str(p._active_move.get("id", "")) == "cx_branch":
			agile_cx_ok = true
			break

	await _reset_pair(p, e, BODY_MORPH.BODY_AGILE, BODY_MORPH.WEAPON_BARE, 1.40, false)
	await _tap(KEY_C, 2)
	await _step(11)
	await _tap(KEY_C, 2)
	await _step(8)
	await _tap(KEY_X, 2)
	var agile_ccx_blocked := true
	for _f in 26:
		await _step(1)
		if p.state == FighterBase.State.ATTACK and str(p._active_move.get("id", "")) == "cx_branch":
			agile_ccx_blocked = false

	await _reset_pair(p, e, BODY_MORPH.BODY_AGILE, BODY_MORPH.WEAPON_BARE, 1.40, false)
	await _tap(KEY_C, 2)
	await _step(11)
	await _tap(KEY_C, 2)
	await _step(11)
	await _tap(KEY_C, 2)
	await _step(8)
	await _tap(KEY_X, 2)
	var agile_cccx_blocked := true
	for _f in 28:
		await _step(1)
		if p.state == FighterBase.State.ATTACK and str(p._active_move.get("id", "")) == "cx_branch":
			agile_cccx_blocked = false

	# (4b) Balanced: C->C->X fires cx_branch; C->X and C->C->C->X MUST NOT fire cx_branch!
	await _reset_pair(p, e, BODY_MORPH.BODY_BALANCED, BODY_MORPH.WEAPON_BARE, 1.40, false)
	await _tap(KEY_C, 2)
	await _step(12)
	await _tap(KEY_C, 2)
	await _step(10)
	await _tap(KEY_X, 2)
	var bal_ccx_ok := false
	for _f in 26:
		await _step(1)
		if p.state == FighterBase.State.ATTACK and str(p._active_move.get("id", "")) == "cx_branch":
			bal_ccx_ok = true
			break

	await _reset_pair(p, e, BODY_MORPH.BODY_BALANCED, BODY_MORPH.WEAPON_BARE, 1.40, false)
	await _tap(KEY_C, 2)
	await _step(8)
	await _tap(KEY_X, 2)
	var bal_cx_blocked := true
	for _f in 26:
		await _step(1)
		if p.state == FighterBase.State.ATTACK and str(p._active_move.get("id", "")) == "cx_branch":
			bal_cx_blocked = false

	await _reset_pair(p, e, BODY_MORPH.BODY_BALANCED, BODY_MORPH.WEAPON_BARE, 1.40, false)
	await _tap(KEY_C, 2)
	await _step(12)
	await _tap(KEY_C, 2)
	await _step(12)
	await _tap(KEY_C, 2)
	await _step(10)
	await _tap(KEY_X, 2)
	var bal_cccx_blocked := true
	for _f in 28:
		await _step(1)
		if p.state == FighterBase.State.ATTACK and str(p._active_move.get("id", "")) == "cx_branch":
			bal_cccx_blocked = false

	# (4c) Waiting >= 0.50s (32f) after C -> tapping X MUST fire normal x1, NEVER cx_branch!
	await _reset_pair(p, e, BODY_MORPH.BODY_AGILE, BODY_MORPH.WEAPON_BARE, 1.40, false)
	await _tap(KEY_C, 2)
	await _step(32) # 0.53s > 0.50s!
	await _tap(KEY_X, 2)
	var wait_move_id := ""
	for _f in 18:
		await _step(1)
		if p.state == FighterBase.State.ATTACK and wait_move_id == "":
			wait_move_id = str(p._active_move.get("id", ""))
			break
	var wait_is_x1 := (wait_move_id == "x1")

	_assert(
		agile_cx_ok and agile_ccx_blocked and agile_cccx_blocked and bal_ccx_ok and bal_cx_blocked and bal_cccx_blocked and wait_is_x1,
		"CS-04: Strict cx_branch matching (Agile C->X only, Balanced C->C->X only, >=0.5s wait -> X1)",
		"ag(cx=%s ccxBlk=%s cccxBlk=%s) bal(ccx=%s cxBlk=%s cccxBlk=%s) waitMv=%s" % [
			str(agile_cx_ok), str(agile_ccx_blocked), str(agile_cccx_blocked),
			str(bal_ccx_ok), str(bal_cx_blocked), str(bal_cccx_blocked), wait_move_id
		]
	)

	# ==========================================================================
	# 5) READABLE TEMPO (windup >= 0.095s, cancel >= w + a*0.76) + SLIMMED HITS
	# ==========================================================================
	var tempo_errs: Array[String] = []
	for bm in BODY_MORPH.BODY_ORDER:
		for w in BODY_MORPH.WEAPON_ORDER:
			p.equip_body_morph(bm, true)
			p.equip_body_weapon(w, true)
			var c_list: Array = p.style_cfg.get("c_combo", [])
			if c_list.size() != 3:
				tempo_errs.append("%s/%s:c_len=%d" % [bm, w, c_list.size()])
			for mv in c_list:
				p._active_move = mv
				var t: Vector3 = p._get_attack_timings()
				if t.x < 0.095 or t.y < 0.115 or t.z < 0.220:
					tempo_errs.append("%s/%s/%s(t=%s)" % [bm, w, str(mv.get("id", "")), str(t)])
				if str(mv.get("id", "")) == "c3" and t.z < 0.300:
					tempo_errs.append("%s/%s/c3_rec=%.3f" % [bm, w, t.z])
	# Verify chain cancel is blocked before windup + active * 0.76!
	await _reset_pair(p, e, BODY_MORPH.BODY_AGILE, BODY_MORPH.WEAPON_BARE, 1.40, false)
	p._active_move = p.style_cfg["c_combo"][0]
	p.state = FighterBase.State.ATTACK
	p._special_mode = ""
	p._is_chain_finisher_attack = false
	p._attack_landed_this_move = true
	p._attack_hit_done = true
	p._just_frame_hit_elapsed = 0.01 # Even inside JF window, must NOT bypass 0.76!
	var t_ag: Vector3 = p._get_attack_timings()
	p._attack_elapsed = t_ag.x + t_ag.y * 0.50
	var early_cancel_blocked := not p._can_chain_cancel_now("c")
	p._attack_elapsed = t_ag.x + t_ag.y * 0.80
	var late_cancel_allowed := p._can_chain_cancel_now("c")
	p.state = FighterBase.State.IDLE
	# Verify slimmed multi-hits
	var ag_cfg := BODY_MORPH.get_body_weapon_config(BODY_MORPH.BODY_AGILE, BODY_MORPH.WEAPON_BARE)
	var bal_cfg := BODY_MORPH.get_body_weapon_config(BODY_MORPH.BODY_BALANCED, BODY_MORPH.WEAPON_BARE)
	var hits_slim_ok := (
		int((ag_cfg["air_x"] as Dictionary).get("hits", 1)) == 1
		and int((ag_cfg["specials"]["a_s"] as Dictionary).get("hits", 1)) <= 2
		and int((ag_cfg["specials"]["a_b"] as Dictionary).get("hits", 1)) == 1
		and int((ag_cfg["specials"]["a_x"] as Dictionary).get("hits", 1)) <= 3
		and int((bal_cfg["specials"]["a_x"] as Dictionary).get("hits", 1)) <= 2
	)
	_assert(
		tempo_errs.is_empty() and early_cancel_blocked and late_cancel_allowed and hits_slim_ok,
		"CS-05: 3-Body readable tempo (windup>=0.095s, cancel>=0.76 active) + slimmed multi-hits",
		"errs=%s earlyBlk=%s lateOk=%s slim=%s" % [str(tempo_errs.slice(0, 4)), str(early_cancel_blocked), str(late_cancel_allowed), str(hits_slim_ok)]
	)

	# ==========================================================================
	# 6) IPS OFF-BY-ONE FIX: HARD CAP AT 12 HITS (ZERO 13TH HIT POSSIBLE!)
	# ==========================================================================
	await _reset_pair(p, e, BODY_MORPH.BODY_AGILE, BODY_MORPH.WEAPON_BARE, 1.40, false)
	e.max_hp = 500.0
	e.hp = 500.0
	p._active_move = {"id": "c1", "damage": 1.0}
	var forced_kd_hit_num := -1
	for hi in range(1, 15):
		p._attack_cast_seq += 1
		e._victim_combo_damage_accum = 0.0 # Isolate pure hit-count IPS cap from damage cap
		e.receive_hit(p, 0.5, Vector3.RIGHT, 0.2, 0.0, 0.45, Color.CYAN, false, false)
		if e._victim_ips_kd_forced:
			forced_kd_hit_num = hi
			break
	_assert(
		forced_kd_hit_num == 12 and e._victim_combo_hits <= 12 and e._pending_knockdown,
		"CS-06: IPS Off-by-one fixed — forced knockdown at hit #12 (max <= 12, zero 13th hit)",
		"kdHit=%d comboHits=%d pendKD=%s" % [forced_kd_hit_num, e._victim_combo_hits, str(e._pending_knockdown)]
	)

	main.queue_free()
	await process_frame
	print("=== COMBAT COMMAND STRICTNESS SUMMARY: %d passed, %d failed ===" % [_passed, _failures.size()])
	quit(0 if _failures.is_empty() else 1)
