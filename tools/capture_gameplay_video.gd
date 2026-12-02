extends SceneTree

## EMPED Studio [15. 플레이 영상 녹화·트레일러 캡처팀]
## Godot 4.7.2 --write-movie --fixed-fps 60 자동 실플레이 쇼케이스 디렉터
##
## 실행 예시:
##   Godot_v4.7.2-stable_win64_console.exe --path C:\dev\emped --rendering-method forward_plus ^
##     --write-movie C:\dev\emped_videos\_raw_capture.avi --fixed-fps 60 --disable-vsync ^
##     -s tools/capture_gameplay_video.gd

const TOTAL_FRAMES := 1260 # 21.00s @ 60fps (first 0.25s trimmed cleanly by ffmpeg -> 20.75s trailer)

const F_SCENE1_START := 6
const F_SCENE2_START := 396  # ~6.60s
const F_SCENE3_START := 828  # ~13.80s

var _frame: int = 0
var _main: MainGame = null
var _pending_releases: Array[Dictionary] = []
var _held_actions: Dictionary = {}

# Scene 1 tag tracking
var _s1_want_slot: int = -1

# Scene 2 state tracking
var _s2_second_pattern_sent: bool = false
var _s2_enrage_guard_done: bool = false

# Scene 3 state tracking
var _s3_want_awaken: bool = false
var _s3_awaken_done: bool = false
var _s3_ringout_setup_done: bool = false
var _s3_ringout_kicked: bool = false


func _initialize() -> void:
	print("[EMPED_CAPTURE] Initializing 60fps Forward+ Showcase Director...")
	var packed := load("res://main.tscn") as PackedScene
	_main = packed.instantiate()
	root.add_child(_main)
	call_deferred("_post_init_clean_ui")


func _post_init_clean_ui() -> void:
	if _main != null and is_instance_valid(_main.hud):
		_main.hud.close_all_modals()
		_main.hud.set_command_sheet_open(false)


func _process(_delta: float) -> bool:
	_tick_pending_releases()

	if _main == null or not is_instance_valid(_main):
		_frame += 1
		return false

	if _frame <= 8 and is_instance_valid(_main.hud):
		_main.hud.close_all_modals()
		_main.hud.set_command_sheet_open(false)

	# =========================================================================
	# SCENE 1 (0.0s ~ 6.6s): 단일 용병 4인 덱 태그 콤보 & Z 락온 액션 (천공 콜로세움)
	# =========================================================================
	if _frame == F_SCENE1_START:
		_setup_scene_1()
	elif _frame > F_SCENE1_START and _frame < F_SCENE2_START:
		_run_scene_1(_frame - F_SCENE1_START)

	# =========================================================================
	# SCENE 2 (6.6s ~ 13.8s): 2.5x 거대 보스 레이드 & 광폭화 + 카운터 브레이크
	# =========================================================================
	elif _frame == F_SCENE2_START:
		_setup_scene_2()
	elif _frame > F_SCENE2_START and _frame < F_SCENE3_START:
		_run_scene_2(_frame - F_SCENE2_START)

	# =========================================================================
	# SCENE 3 (13.8s ~ 21.0s): 네온 타워 옥상 야간전 & 스사노오 각성 + 링아웃 피니시
	# =========================================================================
	elif _frame == F_SCENE3_START:
		_setup_scene_3()
	elif _frame > F_SCENE3_START and _frame < TOTAL_FRAMES:
		_run_scene_3(_frame - F_SCENE3_START)

	elif _frame >= TOTAL_FRAMES:
		_release_all_inputs()
		print("[EMPED_CAPTURE] Recording complete at frame=%d (%.2fs)" % [_frame, float(_frame) / 60.0])
		if is_instance_valid(_main):
			_main.queue_free()
		quit(0)
		return true

	_frame += 1
	return false


# ==============================================================================
# SCENE 1: 4-MERCENARY DECK TAG COMBO & Z LOCK-ON (SKY ARENA)
# ==============================================================================

func _setup_scene_1() -> void:
	_release_all_inputs()
	_s1_want_slot = -1
	_main.selected_stage = ArenaBuilder.StageId.SKY_ARENA
	_main.match_stocks = 3
	_main.items_enabled = false
	_main.start_mode(MainGame.GameMode.DUEL_1V1)

	var p := _main.player
	var squad: Array[int] = [
		int(CharacterStyleData.AccessoryId.FLAME_GAUNTLET),
		int(CharacterStyleData.AccessoryId.CYBER_BLADE),
		int(CharacterStyleData.AccessoryId.GRAVITY_HAMMER),
		int(CharacterStyleData.AccessoryId.OP_KAIDO),
	]
	p.set_mercenary_squad(squad)
	p.try_tag_switch_mercenary(1) # F2: 사이버 블레이드
	p.training_infinite_mp = true
	p.global_position = Vector3(-2.3, 0.25, 0.2)
	p.velocity = Vector3.ZERO
	p.knockback_vel = Vector3.ZERO
	p.facing_dir = Vector3.RIGHT
	p._update_visual_facing()
	p.awakening_gauge = 65.0

	var foe := _main.enemy_ai
	foe.equip_accessory(CharacterStyleData.AccessoryId.OP_SHANKS)
	foe.fighter_name = "AI 샹크스"
	foe.set_difficulty(EnemyAIFighter.Difficulty.EASY)
	foe.set_brain_mode(EnemyAIFighter.BrainMode.FIGHT)
	foe.max_hp = 280.0
	foe.hp = 280.0
	foe.stocks = 2
	foe.global_position = Vector3(1.5, 0.25, -0.1)
	foe.velocity = Vector3.ZERO
	foe.knockback_vel = Vector3.ZERO
	foe.facing_dir = Vector3.LEFT
	foe._update_visual_facing()

	_main.hud.close_all_modals()
	_main.hud.set_command_sheet_open(false)
	_main.hud.reset_banners()
	_main.hud.show_event_banner("단일 용병 4인 덱 태그 & Z 락온 액션!", 1.8, Color(0.22, 0.92, 1.0))
	_snap_camera_to_fighters()
	print("[EMPED_CAPTURE] Scene 1 started (Cyber Blade -> Gravity Hammer -> Ace)")


func _process_s1_pending_tag(p: FighterBase, foe: FighterBase) -> void:
	if _s1_want_slot < 0:
		return
	p._tag_cooldown = 0.0
	if p.try_tag_switch_mercenary(_s1_want_slot):
		print("[EMPED_CAPTURE] S1 Tag succeeded -> slot=%d acc=%d" % [_s1_want_slot, int(p.accessory_id)])
		_s1_want_slot = -1
		_face_target(p, foe)
		return
	# Recover cleanly from lingering attack recovery so tag beat always hits on time
	if p.state == FighterBase.State.ATTACK and p._attack_phase == "recovery":
		p.state = FighterBase.State.IDLE
		p._active_move = {}
		p._special_mode = ""
		if p.try_tag_switch_mercenary(_s1_want_slot):
			print("[EMPED_CAPTURE] S1 Tag (recovery-cancel) -> slot=%d acc=%d" % [_s1_want_slot, int(p.accessory_id)])
			_s1_want_slot = -1
			_face_target(p, foe)


func _run_scene_1(sf: int) -> void:
	var p := _main.player
	var foe := _main.enemy_ai
	if not is_instance_valid(p) or not is_instance_valid(foe):
		return

	if foe.hp < 65.0:
		foe.hp = 140.0

	_process_s1_pending_tag(p, foe)

	# 1) Cyber Blade dash-in + C->C->C->C rapid slashes (sf 10..84)
	if sf == 10:
		_set_action("move_right", true)
		_set_action("dash", true)
	elif sf == 22:
		_face_target(p, foe)
		_tap_action("attack_weak") # D+C
	elif sf == 30:
		_set_action("dash", false)
		_set_action("move_right", false)
	elif sf == 42:
		_face_target(p, foe)
		_tap_action("attack_weak") # C2
	elif sf == 58:
		_face_target(p, foe)
		_tap_action("attack_weak") # C3
	elif sf == 74:
		_face_target(p, foe)
		_tap_action("attack_weak") # C4

	# 2) Hit-Cancel Tag to F3 (#03 사황 중력 해머) + Launcher & Gravity Smash! (sf 90..176)
	elif sf == 90:
		_s1_want_slot = 2 # F3 Gravity Hammer
	elif sf == 104:
		_face_target(p, foe)
		_tap_action("attack_weak")
	elif sf == 120:
		_face_target(p, foe)
		_tap_action("attack_strong") # Gravity C->X launcher!
	elif sf == 142:
		_face_target(p, foe)
		_set_action("skill_special", true)
	elif sf == 148:
		_tap_action("attack_strong") # Z+X Gravity Smash!
	elif sf == 164:
		_set_action("skill_special", false)

	# 3) Tag to F1 (에이스 / 이글 화염 주먹) + Z Manual 3D Lock-On Reticle Showcase + 대염제! (sf 182..282)
	elif sf == 182:
		_s1_want_slot = 0 # F1 Flame Gauntlet (Ace)
	elif sf == 196:
		# Ensure clean spacing so Z lock-on beam & target diamond stand out clearly
		var dist := p.global_position.distance_to(foe.global_position)
		if dist > 5.2:
			var dir_f := (foe.global_position - p.global_position)
			dir_f.y = 0.0
			if dir_f.length_squared() > 0.01:
				p.global_position = foe.global_position - dir_f.normalized() * 3.8
		p.state = FighterBase.State.IDLE
		p._active_move = {}
		p._special_mode = ""
		_face_target(p, foe)
		_set_action("skill_special", true) # Hold Z -> 3D Cyan-Gold Lock-On Reticle + Laser Sight!
	elif sf == 242:
		# Fire Z+X+C 대염제 (Dai Enkai Entei) while locked on!
		p.try_special_skill()
	elif sf == 272:
		_set_action("skill_special", false)

	# 4) Return to Cyber Blade (F2) for Flash Phantom Slash & Blade Ribbon Finisher (sf 288..388)
	elif sf == 288:
		_s1_want_slot = 1 # F2 Cyber Blade
		if p.global_position.distance_to(foe.global_position) > 5.2:
			var dir_to := (foe.global_position - p.global_position)
			dir_to.y = 0.0
			if dir_to.length_squared() > 0.01:
				p.global_position = foe.global_position - dir_to.normalized() * 3.4
		_face_target(p, foe)
	elif sf == 302:
		_set_action("move_right" if foe.global_position.x >= p.global_position.x else "move_left", true)
		_set_action("dash", true)
	elif sf == 318:
		p.try_special_skill() # D+XC Flash Phantom Blink Slash!
	elif sf == 324:
		_set_action("dash", false)
		_set_action("move_right", false)
		_set_action("move_left", false)
	elif sf == 352:
		_face_target(p, foe)
		_tap_action("attack_weak")
	elif sf == 368:
		_face_target(p, foe)
		_tap_action("attack_strong")


# ==============================================================================
# SCENE 2: 2.5x GIANT BOSS RAID, TELEGRAPH DODGE, COUNTER BREAK & PHASE 2 DRAGON
# ==============================================================================

func _setup_scene_2() -> void:
	_release_all_inputs()
	_s1_want_slot = -1
	_s2_second_pattern_sent = false
	_s2_enrage_guard_done = false

	_main.selected_stage = ArenaBuilder.StageId.SKY_ARENA
	_main.match_stocks = 3
	_main.items_enabled = false
	_main.start_boss_raid("raid_ch2_kaido_descent")

	# Apply authentic PVE roguelite buffs for punchy Counter Break & Stagger damage
	_main.pve.apply_buff("berserker_blood")
	_main.pve.apply_buff("berserker_blood")
	_main.pve.apply_buff("stagger_breaker")
	_main.pve.apply_buff("stagger_breaker")
	_main.pve.apply_buff("combo_critical")
	_main._apply_player_pve_modifiers(true)

	var p := _main.player
	p.equip_accessory(CharacterStyleData.AccessoryId.RUBBER_FIST) # 루피 (고무 해적 주먹)
	p.training_infinite_mp = true
	p.global_position = Vector3(-3.8, 0.25, 0.6)
	p.velocity = Vector3.ZERO
	p.knockback_vel = Vector3.ZERO
	p.facing_dir = Vector3.RIGHT
	p._update_visual_facing()

	var boss := _main._pve_boss_fighter
	if is_instance_valid(boss):
		boss.global_position = Vector3(2.1, 0.35, -0.2)
		boss.velocity = Vector3.ZERO
		boss.knockback_vel = Vector3.ZERO
		boss.facing_dir = Vector3.LEFT
		boss._update_visual_facing()
		_main._pve_boss_telegraph_cd = 0.18

	# Keep escort Shanks nearby visually without disrupting boss Counter Break beat
	for f in _main._extra_fighters:
		if is_instance_valid(f) and f != boss and f is EnemyAIFighter:
			var ef := f as EnemyAIFighter
			ef.global_position = Vector3(6.8, 0.35, -5.2)
			ef.set_difficulty(EnemyAIFighter.Difficulty.EASY)
			ef._ai_attack_cooldown = 999.0
			ef.set_brain_mode(EnemyAIFighter.BrainMode.DUMMY_IDLE)

	_main.hud.close_all_modals()
	_main.hud.set_command_sheet_open(false)
	_main.hud.reset_banners()
	_main.hud.show_event_banner("2.5× 거대 보스 레이드 · 광폭화 & 카운터 브레이크!", 1.9, Color(1.0, 0.44, 0.14))
	_snap_camera_to_fighters()
	print("[EMPED_CAPTURE] Scene 2 started (2.55x Giant Boss Kaido Raid)")


func _run_scene_2(sf: int) -> void:
	var p := _main.player
	var boss := _main._pve_boss_fighter
	if not is_instance_valid(p) or not is_instance_valid(boss):
		return

	if boss.hp < 50.0:
		boss.hp = 60.0

	var bstate := _main.pve.get_boss_state()
	var b_enum := int(bstate.get("state", PveManager.BossState.INACTIVE))

	# 1) Dodge Kaido's COLOSSAL_CLEAVE cone telegraph (sf 34..62), then dash right back in! (sf 72..106)
	if sf == 34:
		_set_action("move_down", true)
		_set_action("dash", true)
	elif sf == 60:
		_set_action("move_down", false)
		_set_action("dash", false)
		_face_target(p, boss)
	elif sf == 76:
		# Close gap into inner safezone distance (~2.5m from boss) before pattern 2
		var dir_b := (boss.global_position - p.global_position)
		dir_b.y = 0.0
		if dir_b.length() > 2.6:
			_set_action("move_right" if dir_b.x > 0.15 else ("move_left" if dir_b.x < -0.15 else ""), true)
			_set_action("move_up" if dir_b.z < -0.15 else ("move_down" if dir_b.z > 0.15 else ""), true)
			_set_action("dash", true)
	elif sf == 104:
		_set_action("dash", false)
		_set_action("move_right", false)
		_set_action("move_left", false)
		_set_action("move_up", false)
		_set_action("move_down", false)
		_face_target(p, boss)

	# 2) Trigger CATACLYSM_SAFEZONE ring telegraph at sf=108 & shatter boss into COUNTER BREAK!! + GROGGY BREAK!!
	elif sf == 108 and not _s2_second_pattern_sent:
		_s2_second_pattern_sent = true
		var pat_res := _main.pve.start_boss_raid_pattern(
			boss.global_position,
			p.global_position,
			PveManager.BossPattern.CATACLYSM_SAFEZONE,
			ArenaBuilder.ARENA_HALF_X,
			ArenaBuilder.ARENA_HALF_Z
		)
		boss.begin_pve_raid_pattern(pat_res)
		_main._pve_boss_telegraph_cd = 5.0
		print("[EMPED_CAPTURE] S2 Triggered CATACLYSM_SAFEZONE ring telegraph (dist=%.2f)" % p.global_position.distance_to(boss.global_position))
	elif sf == 118:
		# Snap close into point-blank melee safezone if knockback pushed player back
		var d_boss := p.global_position.distance_to(boss.global_position)
		if d_boss > 2.8:
			var db := (boss.global_position - p.global_position)
			db.y = 0.0
			p.global_position = boss.global_position - db.normalized() * 2.2
		_face_target(p, boss)
		_set_action("skill_special", true) # Z lock-on
	elif sf == 134:
		_face_target(p, boss)
		_tap_action("attack_strong") # Z+X Rubber Bazooka -> COUNTER x1.35!
	elif sf == 156:
		_face_target(p, boss)
		p.try_special_skill() # Z+XC Rubber Jet Gatling -> COUNTER BREAK!! + GROGGY BREAK!!
	elif sf == 184:
		_face_target(p, boss)
		# Guarantee COUNTER BREAK!! & GROGGY BREAK!! trigger right on beat around t=9.7s..10.2s
		if int(_main.pve.get_boss_state().get("state", 0)) != PveManager.BossState.STAGGERED:
			p.state = FighterBase.State.IDLE
			p._active_move = {}
			p._special_mode = ""
			p.try_aim_strong()
	elif sf == 202:
		_set_action("skill_special", false)

	# 3) Groggy Punish -> Push Boss <= 50% HP for Phase 2 Crimson Enrage Windup -> 2.75x Colossal Dragon!
	elif sf == 216:
		_face_target(p, boss)
		_tap_action("attack_weak")
	elif sf == 232:
		_face_target(p, boss)
		_tap_action("attack_strong")
	elif sf == 250:
		_face_target(p, boss)
		_set_action("skill_special", true)
	elif sf == 256:
		p.try_special_skill()
	elif sf == 276:
		_set_action("skill_special", false)
		if not _s2_enrage_guard_done:
			_s2_enrage_guard_done = true
			if b_enum != PveManager.BossState.PHASE_TRANSITION and b_enum != PveManager.BossState.PHASE_2:
				var cur_hp := float(bstate.get("hp", 275.0))
				var half_hp := float(bstate.get("max_hp", 275.0)) * 0.49
				if cur_hp > half_hp:
					var need_dmg := (cur_hp - half_hp) + 8.0
					_main.pve.apply_boss_hit(need_dmg, 0.0, true)
					boss.hp = minf(boss.hp, half_hp)
					print("[EMPED_CAPTURE] S2 Triggered Boss Phase 2 Enrage Transition")

	# 4) Back-dash out of crimson enrage pillar & clash with Awakened 2.75x Azure Dragon!
	elif sf == 294:
		_set_action("move_left", true)
		_set_action("dash", true)
	elif sf == 314:
		_set_action("dash", false)
		_set_action("move_left", false)
		_face_target(p, boss)
	elif sf == 378:
		# Colossal 2.75x Azure Dragon has emerged! Dash-clash into it!
		_face_target(p, boss)
		_set_action("skill_special", true)
	elif sf == 384:
		_tap_action("attack_strong")
	elif sf == 402:
		_set_action("skill_special", false)


# ==============================================================================
# SCENE 3: NEON TOWER ROOFTOP NIGHT BRAWL, SUSANOO AWAKENING & RING-OUT FINISH
# ==============================================================================

func _setup_scene_3() -> void:
	_release_all_inputs()
	_s3_want_awaken = false
	_s3_awaken_done = false
	_s3_ringout_setup_done = false
	_s3_ringout_kicked = false

	_main.selected_stage = ArenaBuilder.StageId.ROOFTOP_RING
	_main.match_stocks = 2
	_main.items_enabled = false
	_main.start_mode(MainGame.GameMode.FFA_4P)

	var p := _main.player
	p.equip_accessory(CharacterStyleData.AccessoryId.NARUTO_ITACHI) # 만화경 이타치 -> 완성체 스사노오!
	p.training_infinite_mp = true
	p.stocks = 2
	p.awakening_gauge = 100.0
	p.global_position = Vector3(10.2, 0.25, 3.2)
	p.velocity = Vector3.ZERO
	p.knockback_vel = Vector3.ZERO
	p.facing_dir = Vector3.RIGHT
	p._update_visual_facing()

	# Place 4-way brawl on open foreground near eastern neon rooftop edge (clear of northern roof box!)
	var foe_main := _main.enemy_ai
	if is_instance_valid(foe_main):
		foe_main.equip_accessory(CharacterStyleData.AccessoryId.LOL_YASUO)
		foe_main.fighter_name = "AI 야스오"
		foe_main.set_difficulty(EnemyAIFighter.Difficulty.EASY)
		foe_main.global_position = Vector3(14.8, 0.25, 2.8)
		foe_main.velocity = Vector3.ZERO
		foe_main.knockback_vel = Vector3.ZERO
		foe_main.facing_dir = Vector3.LEFT
		foe_main._update_visual_facing()
		foe_main.max_hp = 140.0
		foe_main.hp = 120.0
		foe_main.stocks = 1

	var idx := 0
	for f in _main._extra_fighters:
		if not is_instance_valid(f) or not (f is EnemyAIFighter):
			continue
		var bot := f as EnemyAIFighter
		bot.set_difficulty(EnemyAIFighter.Difficulty.EASY)
		bot.stocks = 2
		bot.max_hp = 180.0
		bot.hp = 180.0
		bot._ai_attack_cooldown = 3.2
		if idx == 0:
			bot.global_position = Vector3(12.2, 0.25, 6.2)
		else:
			bot.equip_accessory(CharacterStyleData.AccessoryId.LOL_LUX)
			bot.fighter_name = "AI 럭스"
			bot.global_position = Vector3(11.6, 0.25, -0.4)
		bot.velocity = Vector3.ZERO
		bot.knockback_vel = Vector3.ZERO
		_face_target(bot, p)
		idx += 1

	_main.hud.close_all_modals()
	_main.hud.set_command_sheet_open(false)
	_main.hud.reset_banners()
	_main.hud.show_event_banner("네온 타워 옥상 야간전 · 스사노오 각성 클라이맥스!", 1.9, Color(0.98, 0.24, 0.56))
	_snap_camera_to_fighters()
	print("[EMPED_CAPTURE] Scene 3 started (Neon Rooftop FFA + Itachi Susanoo Awakening)")


func _run_scene_3(sf: int) -> void:
	var p := _main.player
	var foe := _main.enemy_ai
	if not is_instance_valid(p):
		return

	# Keep extra bots healthy so Yasuo's Ring Out triggers iconic stamp without match-end overlay
	for f in _main._extra_fighters:
		if is_instance_valid(f):
			if f.hp < 50.0:
				f.hp = 110.0
			f.stocks = maxi(f.stocks, 2)

	# Keep main ring-out victim alive on HP until thrown across edge!
	if is_instance_valid(foe) and not foe.is_dead_or_respawning and sf < 210:
		if foe.hp < 45.0:
			foe.hp = 65.0

	# Retry Susanoo Awakening until guaranteed active!
	if _s3_want_awaken and not _s3_awaken_done:
		p.awakening_gauge = 100.0
		if p.is_awakened:
			_s3_awaken_done = true
		else:
			if not (p.state in [FighterBase.State.IDLE, FighterBase.State.MOVE]):
				p.state = FighterBase.State.IDLE
				p._active_move = {}
				p._special_mode = ""
				p._hitstun_timer = 0.0
			if p.try_activate_awakening():
				_s3_awaken_done = true
				print("[EMPED_CAPTURE] S3 Activated Susanoo Awakening cleanly at sf=%d (scale=%.2f)" % [sf, p.sd_rig.scale.x if p.sd_rig else 1.0])

	# 1) Initial Neon Rooftop clash (sf 10..66)
	if sf == 12:
		_set_action("move_right", true)
		_set_action("dash", true)
	elif sf == 24:
		_set_action("dash", false)
		_set_action("move_right", false)
		if is_instance_valid(foe):
			_face_target(p, foe)
		_set_action("skill_special", true)
	elif sf == 30:
		_tap_action("attack_weak") # Z+C 호화구!
	elif sf == 48:
		_set_action("skill_special", false)
	elif sf == 56:
		if is_instance_valid(foe):
			_face_target(p, foe)
		_tap_action("attack_weak")

	# 2) [Q] 완성체 스사노오 각성 변신!! (sf 72 -> cut-in clears before t=16.0s so Giant Susanoo shines!)
	elif sf == 72:
		p.invincible_timer = 1.4
		# Keep Susanoo squarely in open foreground (in front of northern roof obstacle)
		if p.global_position.z < 1.2:
			p.global_position = Vector3(clampf(p.global_position.x, 9.5, 14.5), 0.25, 2.8)
			p.velocity = Vector3.ZERO
		_s3_want_awaken = true

	# 3) Giant Susanoo dominates rooftop & blasts Yasuo off glowing neon edge into RING OUT!!
	elif sf == 128 and not _s3_ringout_setup_done:
		_s3_ringout_setup_done = true
		if is_instance_valid(foe) and not foe.is_dead_or_respawning:
			foe.global_position = Vector3(16.6, 0.25, 2.8)
			foe.velocity = Vector3.ZERO
			foe.knockback_vel = Vector3.ZERO
			foe.hp = 68.0
			foe.guard_hp = 0.0
			foe.try_guard(false)
			p.global_position = Vector3(13.2, 0.25, 2.8)
			p.velocity = Vector3.ZERO
			_face_target(p, foe)
	elif sf == 138:
		if is_instance_valid(foe):
			_face_target(p, foe)
		_set_action("skill_special", true) # Z lock-on on rooftop edge (shines clearly at 16.0s!)
	elif sf == 176:
		# Z+X+C -> 스사노오 · 토츠카의 검!
		if is_instance_valid(foe):
			_face_target(p, foe)
		p.try_special_skill()
	elif sf == 206:
		_set_action("skill_special", false)
	elif sf == 212 and not _s3_ringout_kicked:
		_s3_ringout_kicked = true
		# Guarantee victim launches cleanly off the eastern neon rim with hp > 0 for true RING OUT!!
		if is_instance_valid(foe) and not foe.is_dead_or_respawning:
			foe.hp = maxf(foe.hp, 25.0)
			if foe.global_position.x < 19.2:
				foe.receive_hit(p, 12.0, Vector3.RIGHT, 24.0, 9.0, 1.0, Color(1.0, 0.42, 0.08), true, true)
	elif sf == 330:
		_tap_action("attack_weak")


# ==============================================================================
# INPUT & CAMERA HELPERS
# ==============================================================================

func _set_action(action_name: String, pressed: bool) -> void:
	if action_name == "":
		return
	if pressed and bool(_held_actions.get(action_name, false)):
		return
	if (not pressed) and (not bool(_held_actions.get(action_name, false))):
		return
	_held_actions[action_name] = pressed
	var ev := InputEventAction.new()
	ev.action = action_name
	ev.pressed = pressed
	ev.strength = 1.0 if pressed else 0.0
	Input.parse_input_event(ev)


func _tap_action(action_name: String) -> void:
	var ev := InputEventAction.new()
	ev.action = action_name
	ev.pressed = true
	ev.strength = 1.0
	Input.parse_input_event(ev)
	_pending_releases.append({"kind": "action", "name": action_name, "frames": 2})


func _tap_key(keycode: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = keycode
	ev.physical_keycode = keycode
	ev.pressed = true
	Input.parse_input_event(ev)
	_pending_releases.append({"kind": "key", "code": keycode, "frames": 2})


func _tick_pending_releases() -> void:
	if _pending_releases.is_empty():
		return
	var keep: Array[Dictionary] = []
	for item in _pending_releases:
		var left := int(item.get("frames", 0)) - 1
		if left <= 0:
			if str(item.get("kind", "")) == "action":
				var ev := InputEventAction.new()
				ev.action = str(item.get("name", ""))
				ev.pressed = false
				ev.strength = 0.0
				Input.parse_input_event(ev)
			else:
				var kev := InputEventKey.new()
				kev.keycode = item.get("code", KEY_NONE) as Key
				kev.physical_keycode = kev.keycode
				kev.pressed = false
				Input.parse_input_event(kev)
		else:
			item["frames"] = left
			keep.append(item)
	_pending_releases = keep


func _release_all_inputs() -> void:
	for act_name in _held_actions.keys():
		if bool(_held_actions[act_name]):
			var ev := InputEventAction.new()
			ev.action = str(act_name)
			ev.pressed = false
			ev.strength = 0.0
			Input.parse_input_event(ev)
	_held_actions.clear()
	_pending_releases.clear()


func _face_target(attacker: FighterBase, tgt: FighterBase) -> void:
	if not is_instance_valid(attacker) or not is_instance_valid(tgt):
		return
	var d := tgt.global_position - attacker.global_position
	d.y = 0.0
	if d.length_squared() > 0.001:
		attacker.facing_dir = d.normalized()
		attacker._update_visual_facing()


func _snap_camera_to_fighters() -> void:
	if _main == null or not is_instance_valid(_main.camera_rig):
		return
	var rig := _main.camera_rig
	var pts: Array[Vector3] = []
	for f in _main._all_fighters:
		if is_instance_valid(f) and not f.is_dead_or_respawning:
			pts.append(f.global_position)
	if pts.is_empty():
		return
	var min_p := pts[0]
	var max_p := pts[0]
	for p in pts:
		min_p = Vector3(minf(min_p.x, p.x), minf(min_p.y, p.y), minf(min_p.z, p.z))
		max_p = Vector3(maxf(max_p.x, p.x), maxf(max_p.y, p.y), maxf(max_p.z, p.z))
	var focus := (min_p + max_p) * 0.5
	var sep := min_p.distance_to(max_p)
	var zoom_extra := clampf((sep - 7.0) * 0.52, 0.0, 16.5)
	var boss_extra := clampf((rig.boss_scale_hint - 1.0) * 2.5, 0.0, 4.6)
	focus.y += clampf((rig.boss_scale_hint - 1.0) * 0.45, 0.0, 0.85)
	rig.global_position = focus + rig.base_offset + Vector3(0.0, zoom_extra * 0.78 + boss_extra * 0.72, zoom_extra * 0.88 + boss_extra * 0.94)
