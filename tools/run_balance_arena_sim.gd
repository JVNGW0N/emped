extends SceneTree

## EMPED Wave 13 — Headless AI-vs-AI 1:1 Balance Arena Simulator
## Runs deterministic symmetric HARD-AI 1:1 matches across all 19 mercenaries
## (or a sharded subset via --shard=K --shards=N) on the real Jolt physics engine.
##
## Usage:
##   godot --headless --fixed-fps 60 --rendering-method gl_compatibility --path C:\dev\emped -s res://tools/run_balance_arena_sim.gd -- --shard=0 --shards=10 --out=... --seed=20261202 --max-sec=35 --rounds=1

var _arena_node: Node3D
var _projectiles_node: Node3D
var _effects_node: Node3D
var _fighter_a: EnemyAIFighter
var _fighter_b: EnemyAIFighter

var _ko_reason_a: String = ""
var _ko_reason_b: String = ""
var _dmg_taken_a: float = 0.0
var _dmg_taken_b: float = 0.0


func _init() -> void:
	call_deferred("_run")


func _parse_args() -> Dictionary:
	var cfg := {
		"shard": 0,
		"shards": 1,
		"out": "",
		"seed": 20261202,
		"max_sec": 35.0,
		"rounds": 1,
		"stage": "SKY_ARENA",
		"pair_limit": -1,
		"roster": "all",
	}
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.is_empty():
		args = OS.get_cmdline_args()
	for raw in args:
		var s := str(raw)
		if not s.begins_with("--"):
			continue
		var eq := s.find("=")
		if eq < 0:
			continue
		var k := s.substr(2, eq - 2).strip_edges().to_lower()
		var v := s.substr(eq + 1).strip_edges()
		match k:
			"shard":
				cfg["shard"] = maxi(0, int(v))
			"shards":
				cfg["shards"] = maxi(1, int(v))
			"out":
				cfg["out"] = v
			"seed":
				cfg["seed"] = int(v)
			"max-sec", "max_sec":
				cfg["max_sec"] = clampf(float(v), 5.0, 120.0)
			"rounds":
				cfg["rounds"] = clampi(int(v), 1, 10)
			"stage":
				cfg["stage"] = v.to_upper()
			"pair-limit", "pair_limit":
				cfg["pair_limit"] = int(v)
			"roster":
				cfg["roster"] = v.to_lower()
	return cfg


func _setup_arena(stage_name: String) -> void:
	Engine.time_scale = 1.0
	RigMeshBuilder.prewarm_core()
	CombatProjectile.prewarm()

	var world_root := Node3D.new()
	world_root.name = "BalanceSimWorld"
	root.add_child(world_root)

	_arena_node = Node3D.new()
	_arena_node.name = "Arena"
	world_root.add_child(_arena_node)

	_projectiles_node = Node3D.new()
	_projectiles_node.name = "Projectiles"
	world_root.add_child(_projectiles_node)

	_effects_node = Node3D.new()
	_effects_node.name = "Effects"
	world_root.add_child(_effects_node)

	var st_id := ArenaBuilder.StageId.ROOFTOP_RING if stage_name == "ROOFTOP_RING" else ArenaBuilder.StageId.SKY_ARENA
	ArenaBuilder.build_arena(_arena_node, st_id)

	_fighter_a = _create_sim_fighter("SimLeft")
	_fighter_b = _create_sim_fighter("SimRight")
	world_root.add_child(_fighter_a)
	world_root.add_child(_fighter_b)

	_fighter_a.ko_or_ringout.connect(func(_f: FighterBase, reason: String) -> void:
		if _ko_reason_a == "":
			_ko_reason_a = reason
	)
	_fighter_b.ko_or_ringout.connect(func(_f: FighterBase, reason: String) -> void:
		if _ko_reason_b == "":
			_ko_reason_b = reason
	)


func _create_sim_fighter(node_name: String) -> EnemyAIFighter:
	var f := EnemyAIFighter.new()
	f.name = node_name
	f.style_id = CharacterStyleData.StyleId.BRAWLER
	f.accessory_id = CharacterStyleData.AccessoryId.RUBBER_FIST
	f.team_id = -1
	f.training_infinite_mp = false
	f.projectiles_parent = _projectiles_node
	f.vfx_parent = _effects_node
	f.camera_rig = null
	f.set_difficulty(EnemyAIFighter.Difficulty.HARD)
	f.set_boss_wave(0)
	f.set_reaction_speed(1.0)
	f.set_brain_mode(EnemyAIFighter.BrainMode.FIGHT)
	return f


func _clear_transient_entities() -> void:
	for p in _projectiles_node.get_children():
		_projectiles_node.remove_child(p)
		p.queue_free()
	VfxHelper.recycle_children(_effects_node)


func _prepare_fighter(f: EnemyAIFighter, opp: EnemyAIFighter, acc_id: CharacterStyleData.AccessoryId, spawn_pos: Vector3, face_dir: Vector3, strafe_sign: float) -> void:
	f.is_dead_or_respawning = false
	f.visible = true
	f.set_physics_process(true)
	f.training_infinite_mp = false
	f.team_id = -1
	f.clear_decoupled_skills()
	f.reset_pve_modifiers(false)

	var native_style := CharacterStyleData.get_mercenary_native_style(int(acc_id)) as CharacterStyleData.StyleId
	f.apply_style(native_style, true)
	f.equip_accessory(acc_id)
	f.recompute_resource_caps(true, false)
	f.reset_for_match(spawn_pos, face_dir)
	f.stocks = 1
	f.opponent = opp
	f.set_difficulty(EnemyAIFighter.Difficulty.HARD)
	f.set_boss_wave(0)
	f.set_reaction_speed(1.0)
	f.set_brain_mode(EnemyAIFighter.BrainMode.FIGHT)
	f._ai_strafe_sign = strafe_sign
	f._ai_attack_cooldown = 0.55


func _run_single_match(
	match_idx: int,
	left_acc: CharacterStyleData.AccessoryId,
	right_acc: CharacterStyleData.AccessoryId,
	match_seed: int,
	max_frames: int
) -> Dictionary:
	Engine.time_scale = 1.0
	seed(match_seed)
	_clear_transient_entities()
	_ko_reason_a = ""
	_ko_reason_b = ""
	_dmg_taken_a = 0.0
	_dmg_taken_b = 0.0

	_prepare_fighter(_fighter_a, _fighter_b, left_acc, Vector3(-4.8, 0.05, 0.0), Vector3.RIGHT, 1.0)
	_prepare_fighter(_fighter_b, _fighter_a, right_acc, Vector3(4.8, 0.05, 0.0), Vector3.LEFT, -1.0)

	_fighter_a.damage_taken_hook = func(d: float) -> void:
		_dmg_taken_a += d
	_fighter_b.damage_taken_hook = func(d: float) -> void:
		_dmg_taken_b += d

	var prev_seq_a := _fighter_a._attack_cast_seq
	var prev_seq_b := _fighter_b._attack_cast_seq
	var specials_a := 0
	var specials_b := 0
	var basics_a := 0
	var basics_b := 0
	var mp_spent_a := 0.0
	var mp_spent_b := 0.0
	var prev_mp_a := _fighter_a.mp
	var prev_mp_b := _fighter_b.mp
	var mp_gained_a := 0.0
	var mp_gained_b := 0.0
	var awk_a := false
	var awk_b := false
	var frames_elapsed := 0

	for f_idx in max_frames:
		await physics_frame
		frames_elapsed = f_idx + 1
		if not is_finite(Engine.time_scale) or Engine.time_scale < 0.99:
			Engine.time_scale = 1.0

		if _fighter_a.is_awakened:
			awk_a = true
		if _fighter_b.is_awakened:
			awk_b = true

		if _fighter_a._attack_cast_seq != prev_seq_a:
			prev_seq_a = _fighter_a._attack_cast_seq
			if _is_special_move(_fighter_a._active_move):
				specials_a += 1
				mp_spent_a += float(_fighter_a._last_mp_spent_amount)
				_fighter_a._last_mp_spent_amount = 0.0
			elif not _fighter_a._active_move.is_empty():
				basics_a += 1
		if _fighter_b._attack_cast_seq != prev_seq_b:
			prev_seq_b = _fighter_b._attack_cast_seq
			if _is_special_move(_fighter_b._active_move):
				specials_b += 1
				mp_spent_b += float(_fighter_b._last_mp_spent_amount)
				_fighter_b._last_mp_spent_amount = 0.0
			elif not _fighter_b._active_move.is_empty():
				basics_b += 1

		var d_mp_a := _fighter_a.mp - prev_mp_a
		if d_mp_a > 0.001 and d_mp_a < 11.0:
			mp_gained_a += d_mp_a
		prev_mp_a = _fighter_a.mp

		var d_mp_b := _fighter_b.mp - prev_mp_b
		if d_mp_b > 0.001 and d_mp_b < 11.0:
			mp_gained_b += d_mp_b
		prev_mp_b = _fighter_b.mp

		var dead_a := _fighter_a.is_dead_or_respawning or _fighter_a.stocks <= 0 or _ko_reason_a != ""
		var dead_b := _fighter_b.is_dead_or_respawning or _fighter_b.stocks <= 0 or _ko_reason_b != ""
		if dead_a or dead_b:
			break

	var dead_a_end := _fighter_a.is_dead_or_respawning or _fighter_a.stocks <= 0 or _ko_reason_a != ""
	var dead_b_end := _fighter_b.is_dead_or_respawning or _fighter_b.stocks <= 0 or _ko_reason_b != ""
	var hp_pct_a := clampf(_fighter_a.hp / maxf(_fighter_a.max_hp, 1.0), 0.0, 1.0)
	var hp_pct_b := clampf(_fighter_b.hp / maxf(_fighter_b.max_hp, 1.0), 0.0, 1.0)

	var left_score := 0.5
	var right_score := 0.5
	var outcome := "TIMEOUT_DRAW"
	if dead_a_end and dead_b_end:
		left_score = 0.5
		right_score = 0.5
		outcome = "DOUBLE_KO"
	elif dead_b_end:
		left_score = 1.0
		right_score = 0.0
		outcome = "RING_OUT" if _ko_reason_b.to_upper().contains("RING") else "KO"
	elif dead_a_end:
		left_score = 0.0
		right_score = 1.0
		outcome = "RING_OUT" if _ko_reason_a.to_upper().contains("RING") else "KO"
	else:
		if absf(hp_pct_a - hp_pct_b) < 0.005:
			left_score = 0.5
			right_score = 0.5
			outcome = "TIMEOUT_DRAW"
		elif hp_pct_a > hp_pct_b:
			left_score = 1.0
			right_score = 0.0
			outcome = "TIMEOUT"
		else:
			left_score = 0.0
			right_score = 1.0
			outcome = "TIMEOUT"

	var cfg_a := CharacterStyleData.get_accessory_config(left_acc)
	var cfg_b := CharacterStyleData.get_accessory_config(right_acc)
	return {
		"idx": match_idx,
		"left_id": int(left_acc),
		"right_id": int(right_acc),
		"left_name": str(cfg_a.get("short", "")),
		"right_name": str(cfg_b.get("short", "")),
		"left_score": left_score,
		"right_score": right_score,
		"outcome": outcome,
		"duration_sec": snappedf(float(frames_elapsed) / 60.0, 0.01),
		"left_dmg_dealt": snappedf(_dmg_taken_b, 0.1),
		"right_dmg_dealt": snappedf(_dmg_taken_a, 0.1),
		"left_hp_pct": snappedf(hp_pct_a * 100.0, 0.1),
		"right_hp_pct": snappedf(hp_pct_b * 100.0, 0.1),
		"left_awk": awk_a,
		"right_awk": awk_b,
		"left_basics": basics_a,
		"right_basics": basics_b,
		"left_specials": specials_a,
		"right_specials": specials_b,
		"left_mp_spent": snappedf(mp_spent_a, 0.1),
		"right_mp_spent": snappedf(mp_spent_b, 0.1),
		"left_mp_gained": snappedf(mp_gained_a, 0.1),
		"right_mp_gained": snappedf(mp_gained_b, 0.1),
	}


static func _is_special_move(mv: Dictionary) -> bool:
	if mv.is_empty():
		return false
	if bool(mv.get("is_special_skill", false)) or bool(mv.get("awakened_skill", false)):
		return true
	var mid := str(mv.get("id", ""))
	return mid.begins_with("a_") or mid.begins_with("z_") or mid.begins_with("d_z_") or mid.begins_with("j_z_") or mid.begins_with("awk_")


func _run() -> void:
	var cfg := _parse_args()
	var t_start := Time.get_ticks_msec()
	_setup_arena(str(cfg["stage"]))
	await physics_frame
	await physics_frame

	var accs := CharacterStyleData.get_playable_roster_ids() if str(cfg["roster"]) == "elite6" else CharacterStyleData.get_all_accessory_ids()
	var pairs: Array[Dictionary] = []
	var rounds := int(cfg["rounds"])
	for r in rounds:
		for i in accs.size():
			for j in accs.size():
				if i == j:
					continue
				pairs.append({
					"round": r,
					"left": accs[i],
					"right": accs[j],
				})

	var shard := int(cfg["shard"])
	var shards := int(cfg["shards"])
	var seed_base := int(cfg["seed"])
	var max_frames := int(round(float(cfg["max_sec"]) * 60.0))
	var pair_limit := int(cfg["pair_limit"])

	var results: Array[Dictionary] = []
	for idx in pairs.size():
		if idx % shards != shard:
			continue
		if pair_limit > 0 and results.size() >= pair_limit:
			break
		var p: Dictionary = pairs[idx]
		var match_seed := seed_base + idx * 7919 + 17
		var rec := await _run_single_match(
			idx,
			p["left"] as CharacterStyleData.AccessoryId,
			p["right"] as CharacterStyleData.AccessoryId,
			match_seed,
			max_frames
		)
		results.append(rec)

	var roster: Array[Dictionary] = []
	if shard == 0:
		for a_id in accs:
			var cfg_r := CharacterStyleData.get_accessory_config(a_id)
			var st_id := CharacterStyleData.get_mercenary_native_style(int(a_id)) as CharacterStyleData.StyleId
			var eff_s := CharacterStyleData.get_effective_stats(st_id, a_id)
			roster.append({
				"id": int(a_id),
				"short": str(cfg_r.get("short", "")),
				"name": str(cfg_r.get("name", "")),
				"universe": str(cfg_r.get("universe", "")),
				"archetype": str(cfg_r.get("archetype", "")),
				"role_badge": str(cfg_r.get("role_badge", "")),
				"max_hp": float(cfg_r.get("max_hp", 100.0)),
				"native_style": int(st_id),
				"stats": eff_s,
			})

	var elapsed_ms := Time.get_ticks_msec() - t_start
	var payload := {
		"shard": shard,
		"shards": shards,
		"matches": results.size(),
		"elapsed_ms": elapsed_ms,
		"stage": str(cfg["stage"]),
		"max_sec": float(cfg["max_sec"]),
		"rounds": rounds,
		"roster": roster,
		"records": results,
	}

	var out_path := str(cfg["out"])
	if out_path != "":
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		if f == null:
			printerr("Failed to write shard output: " + out_path)
			quit(1)
			return
		f.store_string(JSON.stringify(payload))
		f.close()

	print("[SHARD %d/%d] matches=%d elapsed_ms=%d out=%s" % [shard, shards, results.size(), elapsed_ms, out_path])
	quit(0)
