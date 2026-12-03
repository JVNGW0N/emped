class_name ChallengeCampaignData
extends RefCounted

## 3 Theme Challenge Campaigns (Prototype LAB Mode — gated behind ?lab=1 on Web).
##
## Campaigns (6 stages each, 1~3 min pacing per stage, Giant Boss finale <= BOSS_SCALE_CAP 2.75):
##   1. grand_line  — 위대한 항로 (원피스 섬 단위 6스테이지 · 최종 거대 보스: 백수 카이도우 2.48x~2.72x)
##   2. marineford  — 정상전쟁 (원피스 마린포드 6스테이지 · 신규 거대 보스: 흰수염 2.45x~2.70x)
##   3. ninja_war   — 닌자대전 (나루토 제4차 대전 6스테이지 · 최종 거대 보스: 완성체 스사노오 이타치 2.38x~2.68x)
##
## Reuses ALL 19 existing AccessoryIds (0..18) across the 3 campaigns as challenge enemies & bosses
## while applying ChallengeSkillSanitizer fair-play rules (0 BS skills) to every encounter.
## Pure Korean/ASCII strings only (zero emojis/Hanja in UI text for NanumGothic WebGL2 safety).

const CSD := preload("res://scripts/character_style_data.gd")
const BOSS_PATS := preload("res://scripts/challenge/challenge_boss_patterns.gd")
const SANITIZER := preload("res://scripts/challenge/challenge_skill_sanitizer.gd")

const CAMPAIGN_GRAND_LINE := "grand_line"
const CAMPAIGN_MARINEFORD := "marineford"
const CAMPAIGN_NINJA_WAR := "ninja_war"

static var _campaigns_cache: Array[Dictionary] = []


static func get_all_campaigns() -> Array[Dictionary]:
	if _campaigns_cache.is_empty():
		_campaigns_cache = _build_campaigns()
	return _campaigns_cache.duplicate(true)


static func get_campaign_ids() -> Array[String]:
	return [CAMPAIGN_GRAND_LINE, CAMPAIGN_MARINEFORD, CAMPAIGN_NINJA_WAR]


static func get_campaign(campaign_id: String) -> Dictionary:
	for c in get_all_campaigns():
		if str(c["id"]) == campaign_id:
			return c
	return {}


static func get_stage(campaign_id: String, stage_num: int) -> Dictionary:
	var c := get_campaign(campaign_id)
	if c.is_empty():
		return {}
	var stages: Array = c.get("stages", [])
	var idx := stage_num - 1
	if idx < 0 or idx >= stages.size():
		return {}
	return (stages[idx] as Dictionary).duplicate(true)


static func get_recycled_accessory_ids() -> Array[int]:
	var seen := {}
	for c in get_all_campaigns():
		for st in c.get("stages", []):
			for e in (st as Dictionary).get("enemies", []):
				var aid := int((e as Dictionary).get("accessory_id", -1))
				if aid >= 0:
					seen[aid] = true
	var out: Array[int] = []
	for k in seen.keys():
		out.append(int(k))
	out.sort()
	return out


static func _make_enemy(
	enemy_name: String,
	style_id: CSD.StyleId,
	acc_id: CSD.AccessoryId,
	hp: float,
	diff: String,
	spawn_pos: Vector3,
	atk_mult: float = 0.85,
	is_boss: bool = false,
	is_escort: bool = false,
	scale_mult: float = 1.0,
	is_elite: bool = false,
	challenge_char_id: String = ""
) -> Dictionary:
	return {
		"name": enemy_name,
		"style_id": style_id,
		"accessory_id": acc_id,
		"hp": hp,
		"atk_mult": atk_mult,
		"difficulty": diff,
		"stocks": 1,
		"is_boss": is_boss,
		"is_escort": is_escort,
		"is_elite": is_elite,
		"scale_mult": clampf(scale_mult, 1.0, SANITIZER.BOSS_SCALE_CAP),
		"spawn_pos": spawn_pos,
		"challenge_fair_kit": true,
		"challenge_character_id": challenge_char_id,
	}


static func _make_fair_telegraph(
	id: String,
	label: String,
	shape: String,
	radius: float,
	charge_sec: float,
	damage: float,
	color: Color,
	phase_min: int = 1,
	anchor: String = "target",
	length: float = 10.0,
	width: float = 2.6,
	kb_horiz: float = 13.0,
	safezone_ratio: float = 0.34,
	punish_recovery_sec: float = 0.90,
	quake_fx: bool = false
) -> Dictionary:
	return {
		"id": id,
		"label": label,
		"shape": shape,
		"radius": radius,
		"length": length,
		"width": width,
		"charge_sec": maxf(SANITIZER.MIN_BOSS_TELEGRAPH_SEC, charge_sec),
		"damage": clampf(damage, 6.0, SANITIZER.MAX_BOSS_TELEGRAPH_DAMAGE),
		"hitstun": 0.70,
		"breaks_guard": false,
		"homing": 0.0,
		"kb_horiz": kb_horiz,
		"color": color,
		"phase_min": phase_min,
		"anchor": anchor,
		"safezone_ratio": safezone_ratio,
		"punish_recovery_sec": maxf(SANITIZER.BOSS_MIN_PUNISH_RECOVERY_SEC, punish_recovery_sec),
		"quake_fx": quake_fx,
	}


static func _make_stage(
	stage_num: int,
	island_name: String,
	title: String,
	gimmick: String,
	arena_stage: String,
	par_time_sec: float,
	enemies: Array[Dictionary],
	boss_config: Dictionary = {},
	is_mid_boss: bool = false
) -> Dictionary:
	return {
		"wave": stage_num,
		"stage_num": stage_num,
		"island": island_name,
		"title": "%s — %s" % [island_name, title],
		"short_title": island_name,
		"stage": arena_stage,
		"par_time_sec": clampf(par_time_sec, 65.0, 175.0), # 1~3 min pacing per stage
		"gimmick": gimmick,
		"is_mid_boss": is_mid_boss,
		"is_final_boss": not boss_config.is_empty(),
		"challenge_fair_rules": true,
		"enemies": enemies,
		"boss_config": boss_config,
	}


static func _build_campaigns() -> Array[Dictionary]:
	return [
		_build_grand_line_campaign(),
		_build_marineford_campaign(),
		_build_ninja_war_campaign(),
	]


# ==============================================================================
# CAMPAIGN 1: 위대한 항로 (원피스 · 섬 단위 6스테이지 · 최종 거대 보스 카이도우)
# ==============================================================================
static func _build_grand_line_campaign() -> Dictionary:
	var stages: Array[Dictionary] = [
		_make_stage(
			1,
			"사막 요새 사막 항구",
			"화권과 천공 수호단 선봉",
			"기본 콤보 워밍업 · 예고 후 회피/가드 리듬 학습",
			"SKY_ARENA",
			80.0,
			[
				_make_enemy("화권 화염 권투사", CSD.StyleId.BRAWLER, CSD.AccessoryId.FLAME_GAUNTLET, 48.0, "EASY", Vector3(5.2, 0.35, -3.0), 0.72, false, false, 1.0, false, "op_ace"),
				_make_enemy("탄성 스트라이커", CSD.StyleId.BRAWLER, CSD.AccessoryId.RUBBER_FIST, 52.0, "EASY", Vector3(5.2, 0.35, 3.0), 0.72, false, false, 1.0, false, "op_luffy"),
			]
		),
		_make_stage(
			2,
			"부유 군도 제도 광장",
			"초신성 도전단와 기갑 병기",
			"공간 전술가 견제 + 광선병 2연사(비유도) 회피 공방",
			"ROOFTOP_RING",
			95.0,
			[
				_make_enemy("공간 공간 전술가", CSD.StyleId.ESPER, CSD.AccessoryId.OP_LAW, 64.0, "NORMAL", Vector3(5.4, 0.35, -3.2), 0.80, false, false, 1.0, false, "op_law"),
				_make_enemy("기갑 병기 경비병", CSD.StyleId.SPY, CSD.AccessoryId.CYBER_BLADE, 56.0, "NORMAL", Vector3(5.4, 0.35, 3.2), 0.78, false, false, 1.08, false, "op_pacifista"),
			]
		),
		_make_stage(
			3,
			"빙화 연구소 빙염섬",
			"삼도류 검호와 거인 중갑병",
			"근접 검격 가드 반격 + 중력 해머 후딜 역습",
			"SKY_ARENA",
			105.0,
			[
				_make_enemy("삼검 질풍 검객", CSD.StyleId.WIND_SAMURAI, CSD.AccessoryId.WIND_KATANA, 72.0, "NORMAL", Vector3(5.8, 0.35, -3.4), 0.82, false, false, 1.0, false, "op_zoro"),
				_make_enemy("중력 갑주 거인병", CSD.StyleId.BRAWLER, CSD.AccessoryId.GRAVITY_HAMMER, 76.0, "NORMAL", Vector3(5.8, 0.35, 3.4), 0.82, false, false, 1.22, false, "op_giant_guard"),
			]
		),
		_make_stage(
			4,
			"신세계 요새 수비대 추격전",
			"[구간 보스] 빙결과 광속의 대장",
			"빙결 지속 0.9초 상한 · 광속 빔 직선 회피 후 반격",
			"ROOFTOP_RING",
			120.0,
			[
				_make_enemy("[중보스] 빙결 집행관", CSD.StyleId.ESPER, CSD.AccessoryId.ADMIRAL_ICE, 96.0, "HARD", Vector3(5.6, 0.35, -3.0), 0.86, false, false, 1.25, true, "op_aokiji"),
				_make_enemy("광속 집행관", CSD.StyleId.SPY, CSD.AccessoryId.ADMIRAL_LIGHT, 78.0, "HARD", Vector3(5.6, 0.35, 3.2), 0.84, false, false, 1.12, false, "op_kizaru"),
			],
			{},
			true
		),
		_make_stage(
			5,
			"적월 성채 꽃의 도읍",
			"[구간 보스] 진홍의 천공 패왕",
			"투기 파동 검기 가드/회피 후 후딜 집중 공략",
			"SKY_ARENA",
			125.0,
			[
				_make_enemy("[중보스] 천공 패왕", CSD.StyleId.WIND_SAMURAI, CSD.AccessoryId.OP_SHANKS, 118.0, "HARD", Vector3(5.8, 0.35, -2.6), 0.88, false, false, 1.35, true, "op_shanks"),
				_make_enemy("적월 성채 낭인 검객", CSD.StyleId.WIND_SAMURAI, CSD.AccessoryId.LOL_YASUO, 74.0, "HARD", Vector3(5.8, 0.35, 3.6), 0.82, false, false, 1.0, false, "op_wano_samurai"),
			],
			{},
			true
		),
		_make_stage(
			6,
			"적월 성채 해골 돔",
			"[FINAL BOSS] 거대 패왕 청룡 투신",
			"2.48x -> 2.72x 거대 보스 · 모든 강공격 장판 예고 -> 회피/가드 -> 0.9초 반격 틈!",
			"SKY_ARENA",
			150.0,
			[
				_make_enemy("[BOSS] 청룡 투신", CSD.StyleId.BRAWLER, CSD.AccessoryId.OP_KAIDO, 210.0, "BOSS", Vector3(5.4, 0.35, 0.0), 0.92, true, false, 2.48, true, "op_kaido"),
				_make_enemy("[호위] 백수 화염 간부", CSD.StyleId.BRAWLER, CSD.AccessoryId.FLAME_GAUNTLET, 58.0, "HARD", Vector3(6.0, 0.35, -4.8), 0.78, false, true, 1.0, false, "op_king_guard"),
			],
			{
				"id": "boss_challenge_kaido",
				"name": "패왕 청룡 투신",
				"boss_kit_id": BOSS_PATS.KIT_KAIDO,
				"challenge_character_id": "op_kaido",
				"max_hp": 210.0,
				"max_stagger": 66.0,
				"stagger_duration": 4.8,
				"stagger_damage_mult": 1.70,
				"stagger_reward_mult": 1.35,
				"counter_bonus_mp": 30.0,
				"counter_cdr_sec": 2.5,
				"boss_scale": 2.48,
				"phase2_scale_mult": 1.10, # 2.48 * 1.10 = 2.73 <= 2.75 BOSS_SCALE_CAP
				"awakening_form": "kaido_dragon",
				"awakening_title": "거대 청룡 각성 · 화룡 폭염!!",
				"phase2_callout": "청룡 투신 청룡 각성! 장판 예고 중 강타 카운터 브레이크 또는 착지 후 0.9초 반격 틈을 노려라!",
				"archetype_tip": "모든 장판은 가드/회피 가능! 화룡 폭염 링은 보스 발밑 안전지대로 돌입하라!",
				"phase2_atk_mult": 1.14,
				"enrage_radius": 7.2,
				"enrage_damage": 15.0,
				"telegraphs": [
					_make_fair_telegraph("chal_kaido_bagua", "팔재계 · 뇌격 강타", "cone", 9.6, 1.44, 14.0, Color(0.68, 0.22, 0.98), 1, "self", 10.0, 3.0, 15.0, 0.34, 0.92),
					_make_fair_telegraph("chal_kaido_bolo", "열식 · 화염 포효", "line", 2.8, 1.40, 14.0, Color(1.0, 0.36, 0.08), 1, "self", 14.0, 3.0, 14.0, 0.34, 0.95),
					_make_fair_telegraph("chal_kaido_ring", "화룡 폭염 · 안전지대 링", "ring", 13.0, 1.85, 16.0, Color(1.0, 0.28, 0.12), 2, "self", 13.0, 3.0, 16.0, 0.34, 1.05),
				],
			}
		),
	]

	return {
		"id": CAMPAIGN_GRAND_LINE,
		"code": "GL",
		"universe": "오리지널 · 천공 항로",
		"title": "천공 항로",
		"subtitle": "섬 단위 6스테이지 항해 · 최종 거대 보스 청룡 투신",
		"accent": Color(1.0, 0.44, 0.14),
		"boss_preview_name": "거대 패왕 청룡 투신 (2.48x -> 2.73x)",
		"stage_count": stages.size(),
		"par_time_sec": 620.0,
		"recommended_power": 120,
		"stages": stages,
	}


# ==============================================================================
# CAMPAIGN 2: 정상전쟁 (원피스 마린포드 · 6스테이지 · 신규 거대 보스 흰수염!)
# ==============================================================================
static func _build_marineford_campaign() -> Dictionary:
	var stages: Array[Dictionary] = [
		_make_stage(
			1,
			"철벽 요새 외곽 만",
			"기갑 병기 포위선 돌파",
			"요새 수비대 광선 병기 직선 빔(비유도) 회피 후 근접 돌파",
			"SKY_ARENA",
			85.0,
			[
				_make_enemy("요새 수비대 기갑 병기 PX-1", CSD.StyleId.SPY, CSD.AccessoryId.CYBER_BLADE, 50.0, "EASY", Vector3(5.2, 0.35, -3.0), 0.74, false, false, 1.12, false, "op_pacifista"),
				_make_enemy("요새 수비대 광선 포격병", CSD.StyleId.ESPER, CSD.AccessoryId.LOL_LUX, 48.0, "EASY", Vector3(5.2, 0.35, 3.0), 0.74, false, false, 1.05, false, "op_marine_beam"),
			]
		),
		_make_stage(
			2,
			"오리스 광장 처형대 앞",
			"화권과 천공 수호단 혈투",
			"처형대 앞 고속 난전 · 가드 반격과 낙법 무적 활용",
			"SKY_ARENA",
			95.0,
			[
				_make_enemy("화권 화염 권투사", CSD.StyleId.BRAWLER, CSD.AccessoryId.FLAME_GAUNTLET, 68.0, "NORMAL", Vector3(5.6, 0.35, -3.2), 0.80, false, false, 1.0, false, "op_ace"),
				_make_enemy("탄성 스트라이커", CSD.StyleId.BRAWLER, CSD.AccessoryId.RUBBER_FIST, 66.0, "NORMAL", Vector3(5.6, 0.35, 3.2), 0.80, false, false, 1.0, false, "op_luffy"),
			]
		),
		_make_stage(
			3,
			"빙하 해협 격돌",
			"빙결 & 광속 집행관",
			"빙결 0.9초 상한 · 광속 연사 억제(2발 제한) 공정 공방",
			"ROOFTOP_RING",
			115.0,
			[
				_make_enemy("빙결 집행관", CSD.StyleId.ESPER, CSD.AccessoryId.ADMIRAL_ICE, 80.0, "HARD", Vector3(5.6, 0.35, -3.2), 0.84, false, false, 1.15, false, "op_aokiji"),
				_make_enemy("광속 집행관", CSD.StyleId.SPY, CSD.AccessoryId.ADMIRAL_LIGHT, 76.0, "HARD", Vector3(5.6, 0.35, 3.2), 0.84, false, false, 1.12, false, "op_kizaru"),
			]
		),
		_make_stage(
			4,
			"붉은 개의 진격",
			"[구간 보스] 마그마 집행관",
			"강력 용암 돌진 예고 후 측면 회피 -> 거인 중장 먼저 각개격파",
			"SKY_ARENA",
			125.0,
			[
				_make_enemy("[중보스] 마그마 집행관", CSD.StyleId.BRAWLER, CSD.AccessoryId.ADMIRAL_MAGMA, 118.0, "HARD", Vector3(5.8, 0.35, -2.6), 0.88, false, false, 1.38, true, "op_akainu"),
				_make_enemy("요새 수비대 거인 중장", CSD.StyleId.BRAWLER, CSD.AccessoryId.GRAVITY_HAMMER, 74.0, "HARD", Vector3(5.8, 0.35, 3.6), 0.82, false, false, 1.32, false, "op_giant_vice_admiral"),
			],
			{},
			true
		),
		_make_stage(
			5,
			"전쟁 종결의 난입",
			"[구간 보스] 진홍의 천공 패왕 & 공간 전술가",
			"전장 난입 2인 협공 · 공간 전술가 공간 텔레포트 제거 -> 정면 검격 승부",
			"SKY_ARENA",
			125.0,
			[
				_make_enemy("[중보스] 천공 패왕", CSD.StyleId.WIND_SAMURAI, CSD.AccessoryId.OP_SHANKS, 122.0, "HARD", Vector3(5.8, 0.35, -2.8), 0.88, false, false, 1.40, true, "op_shanks"),
				_make_enemy("공간 공간 전술가", CSD.StyleId.ESPER, CSD.AccessoryId.OP_LAW, 74.0, "HARD", Vector3(5.8, 0.35, 3.6), 0.84, false, false, 1.0, false, "op_law"),
			],
			{},
			true
		),
		_make_stage(
			6,
			"철벽 요새 중앙 광장",
			"[FINAL BOSS] 세계 최강의 사나이 · 거대 대지 거신",
			"2.45x -> 2.70x 신규 거대 보스 · 대지 진동 지진 예고(1.3~1.9초) -> 회피/가드 -> 1.0초 반격 틈!",
			"SKY_ARENA",
			155.0,
			[
				_make_enemy("[BOSS] 대지 거신 타이탄", CSD.StyleId.BRAWLER, CSD.AccessoryId.GRAVITY_HAMMER, 225.0, "BOSS", Vector3(5.4, 0.35, 0.0), 0.92, true, false, 2.45, true, "op_whitebeard"),
				_make_enemy("[호위] 2번대 대장 화염 권투사", CSD.StyleId.BRAWLER, CSD.AccessoryId.FLAME_GAUNTLET, 60.0, "HARD", Vector3(6.0, 0.35, -4.8), 0.78, false, true, 1.0, false, "op_ace"),
			],
			{
				"id": "boss_challenge_whitebeard",
				"name": "대지 거신 타이탄",
				"boss_kit_id": BOSS_PATS.KIT_WHITEBEARD,
				"challenge_character_id": "op_whitebeard",
				"max_hp": 225.0,
				"max_stagger": 70.0,
				"stagger_duration": 4.8,
				"stagger_damage_mult": 1.70,
				"stagger_reward_mult": 1.35,
				"counter_bonus_mp": 32.0,
				"counter_cdr_sec": 2.6,
				"boss_scale": 2.45,
				"phase2_scale_mult": 1.10, # 2.45 * 1.10 = 2.70 <= 2.75 BOSS_SCALE_CAP
				"awakening_form": "haki_emperor",
				"awakening_title": "대지 진동 극의 · 대기를 가르는 진동!!",
				"phase2_callout": "대지 거신 진동 해방! 대기 균열·해진 링 예고 시 보스 발밑 안전지대 진입 후 1.0초 반격 틈을 찔러라!",
				"archetype_tip": "모든 지진·진동 공격은 예고 장판 후 발동하며 가드/회피 가능! 강타 카운터 브레이크 시 1.7배 폭딜!",
				"phase2_atk_mult": 1.14,
				"enrage_radius": 7.2,
				"enrage_damage": 15.0,
				"telegraphs": [
					_make_fair_telegraph("wb_quake_punch_crack", "대지 진동 · 대기 균열 강타", "cone", 9.2, 1.48, 14.0, Color(0.76, 0.94, 1.0), 1, "self", 10.0, 3.0, 14.5, 0.34, 0.95, true),
					_make_fair_telegraph("wb_naginata_quake_slam", "거신 창극 · 진동 분쇄", "circle", 6.0, 1.56, 15.0, Color(0.32, 0.74, 1.0), 1, "target", 10.0, 3.0, 15.5, 0.36, 1.00, true),
					_make_fair_telegraph("wb_seaquake_tsunami_ring", "해진 · 철벽 요새 대지진 링", "ring", 13.0, 1.90, 16.0, Color(0.32, 0.74, 1.0), 2, "self", 13.0, 3.0, 16.0, 0.34, 1.10, true),
				],
			}
		),
	]

	return {
		"id": CAMPAIGN_MARINEFORD,
		"code": "MF",
		"universe": "오리지널 · 천공 항로",
		"title": "정상전쟁",
		"subtitle": "철벽 요새 6스테이지 총력전 · 신규 거대 보스 대지 거신 (지진·진동)",
		"accent": Color(0.32, 0.78, 1.0),
		"boss_preview_name": "신규 거대 보스 대지 거신 (2.45x -> 2.70x)",
		"stage_count": stages.size(),
		"par_time_sec": 640.0,
		"recommended_power": 180,
		"stages": stages,
	}


# ==============================================================================
# CAMPAIGN 3: 닌자대전 (나루토 · 6스테이지 · 최종 거대 보스 스사노오 이타치)
# ==============================================================================
static func _build_ninja_war_campaign() -> Dictionary:
	var stages: Array[Dictionary] = [
		_make_stage(
			1,
			"은빛 숲 전초 기지",
			"나선과 뇌전의 시험",
			"나선 투사 분신 & 뇌전 자객 뇌전 찌르기(섬광 도약 즉시 텔레포트 제거) 정면 승부",
			"SKY_ARENA",
			85.0,
			[
				_make_enemy("나선 격투가", CSD.StyleId.BRAWLER, CSD.AccessoryId.RASENGAN_SCROLL, 52.0, "EASY", Vector3(5.2, 0.35, -3.0), 0.74, false, false, 1.0, false, "nr_naruto"),
				_make_enemy("뇌전 찌르기 뇌전 자객", CSD.StyleId.SPY, CSD.AccessoryId.LIGHTNING_CLAW, 50.0, "EASY", Vector3(5.2, 0.35, 3.0), 0.74, false, false, 1.0, false, "nr_sasuke"),
			]
		),
		_make_stage(
			2,
			"안개 숲 그림자 매복",
			"은밀 경비대 그림자 & 체술 닌자",
			"그림자 표창 비유도 회피 · 근접 체술 가드 반격 연습",
			"ROOFTOP_RING",
			100.0,
			[
				_make_enemy("은밀 경비대 그림자 암살자", CSD.StyleId.SPY, CSD.AccessoryId.LOL_ZED, 66.0, "NORMAL", Vector3(5.4, 0.35, -3.2), 0.80, false, false, 1.0, false, "nr_anbu_shadow"),
				_make_enemy("체술 마스터 폭풍 무투가", CSD.StyleId.BRAWLER, CSD.AccessoryId.LOL_LEESIN, 68.0, "NORMAL", Vector3(5.4, 0.35, 3.2), 0.80, false, false, 1.0, false, "nr_taijutsu_master"),
			]
		),
		_make_stage(
			3,
			"풍둔 협곡 돌파",
			"풍둔 검객 & 광둔 술사",
			"회오리 띄우기 가드 + 광선 직선 회피 후 각개격파",
			"SKY_ARENA",
			105.0,
			[
				_make_enemy("풍둔 검객 심연 검성", CSD.StyleId.WIND_SAMURAI, CSD.AccessoryId.LOL_YASUO, 72.0, "NORMAL", Vector3(5.8, 0.35, -3.2), 0.82, false, false, 1.0, false, "nr_wind_shinobi"),
				_make_enemy("광둔 술사 프리즘 마도사", CSD.StyleId.ESPER, CSD.AccessoryId.LOL_LUX, 66.0, "NORMAL", Vector3(5.8, 0.35, 3.2), 0.82, false, false, 1.0, false, "nr_light_kunoichi"),
			]
		),
		_make_stage(
			4,
			"붉은 구름의 선봉",
			"[구간 보스] 선인 나선 투사 & 주인 뇌전 자객",
			"대옥 나선환 선딜 읽고 회피 -> 콤보 3타 제한으로 무한 경직 0",
			"SKY_ARENA",
			120.0,
			[
				_make_enemy("[중보스] 선인 나선 투사", CSD.StyleId.BRAWLER, CSD.AccessoryId.RASENGAN_SCROLL, 108.0, "HARD", Vector3(5.8, 0.35, -2.8), 0.86, false, false, 1.25, true, "nr_sage_naruto"),
				_make_enemy("주인 뇌전 자객", CSD.StyleId.SPY, CSD.AccessoryId.LIGHTNING_CLAW, 86.0, "HARD", Vector3(5.8, 0.35, 3.4), 0.84, false, false, 1.08, false, "nr_curse_sasuke"),
			],
			{},
			true
		),
		_make_stage(
			5,
			"비 마을 신의 심판",
			"[구간 보스] 중력 심판관 천도",
			"중력 흡인 인력 후 중력 폭풍 가드/낙법 무적 탈출 -> 후딜 반격",
			"ROOFTOP_RING",
			130.0,
			[
				_make_enemy("[중보스] 중력 심판관 천도", CSD.StyleId.ESPER, CSD.AccessoryId.NARUTO_PAIN, 126.0, "HARD", Vector3(5.8, 0.35, -2.4), 0.88, false, false, 1.38, true, "nr_pain"),
				_make_enemy("그림자 교단 그림자 호위", CSD.StyleId.SPY, CSD.AccessoryId.LOL_ZED, 70.0, "HARD", Vector3(5.8, 0.35, 3.8), 0.82, false, false, 1.0, false, "nr_akatsuki_scout"),
			],
			{},
			true
		),
		_make_stage(
			6,
			"결전의 협곡",
			"[FINAL BOSS] 거신 완성체 거신 아바타 환영 대사제",
			"2.38x -> 2.68x 거신 아바타 · 봉인검/흑염 장판 예고 -> 회피/가드 -> 0.9초 반격 틈!",
			"SKY_ARENA",
			150.0,
			[
				_make_enemy("[BOSS] 환영 대사제 · 거신 아바타", CSD.StyleId.ESPER, CSD.AccessoryId.NARUTO_ITACHI, 200.0, "BOSS", Vector3(5.4, 0.35, 0.0), 0.92, true, false, 2.38, true, "nr_itachi_susanoo"),
				_make_enemy("[호위] 중력 심판관", CSD.StyleId.ESPER, CSD.AccessoryId.NARUTO_PAIN, 62.0, "HARD", Vector3(6.0, 0.35, -4.8), 0.78, false, true, 1.0, false, "nr_pain"),
			],
			{
				"id": "boss_challenge_itachi",
				"name": "환영 대사제 · 완성체 거신 아바타",
				"boss_kit_id": BOSS_PATS.KIT_SUSANOO_ITACHI,
				"challenge_character_id": "nr_itachi_susanoo",
				"max_hp": 200.0,
				"max_stagger": 64.0,
				"stagger_duration": 4.6,
				"stagger_damage_mult": 1.70,
				"stagger_reward_mult": 1.35,
				"counter_bonus_mp": 30.0,
				"counter_cdr_sec": 2.5,
				"boss_scale": 2.38,
				"phase2_scale_mult": 1.13, # 2.38 * 1.13 = 2.69 <= 2.75 BOSS_SCALE_CAP
				"awakening_form": "susanoo",
				"awakening_title": "심안 · 완성체 거신 아바타 강림!!",
				"phase2_callout": "완성체 거신 아바타 강림! 봉인의 대검·흑염 3연쇄 예고 시 강타 카운터 또는 발밑 안전지대로 반격하라!",
				"archetype_tip": "호위 중력 심판관 먼저 정리 후 거신 아바타 장판 충전 중 강타 카운터 브레이크로 1.7배 폭딜!",
				"phase2_atk_mult": 1.15,
				"enrage_radius": 7.0,
				"enrage_damage": 15.0,
				"telegraphs": [
					_make_fair_telegraph("chal_itachi_totsuka", "거신 아바타 · 봉인의 대검", "cone", 9.2, 1.44, 14.0, Color(1.0, 0.38, 0.08), 1, "self", 9.5, 3.2, 14.5, 0.34, 0.92),
					_make_fair_telegraph("chal_itachi_amaterasu", "흑염 흑염 지대", "circle", 5.0, 1.32, 13.0, Color(0.76, 0.14, 0.32), 1, "target", 10.0, 2.8, 12.5, 0.34, 0.95),
					_make_fair_telegraph("chal_itachi_ring", "광옥의 곡옥 대결계", "ring", 12.8, 1.85, 16.0, Color(1.0, 0.42, 0.10), 2, "self", 12.8, 3.0, 16.0, 0.34, 1.05),
				],
			}
		),
	]

	return {
		"id": CAMPAIGN_NINJA_WAR,
		"code": "NW",
		"universe": "나선 투사",
		"title": "닌자대전",
		"subtitle": "나선 투사 4차 대전 6스테이지 · 최종 거대 보스 완성체 거신 아바타 환영 대사제",
		"accent": Color(1.0, 0.54, 0.12),
		"boss_preview_name": "거신 완성체 거신 아바타 환영 대사제 (2.38x -> 2.69x)",
		"stage_count": stages.size(),
		"par_time_sec": 620.0,
		"recommended_power": 160,
		"stages": stages,
	}
