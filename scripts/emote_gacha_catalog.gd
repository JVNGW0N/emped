class_name EmoteGachaCatalog
extends RefCounted

## HeroCraft (by BioForge) PVP Victory & Taunt Emote Random Box Catalog.
## 100% Original, IP-safe, Zero P2W (0 combat stats), shared across all 3 body types
## (body_agile / body_balanced / body_heavy) and all 19 mercenary rigs.

const TIER_ORDER: PackedStringArray = ["common", "rare", "epic", "legendary"]

const TIER_WEIGHTS: Dictionary = {
	"common": 50.0,
	"rare": 30.0,
	"epic": 15.0,
	"legendary": 5.0,
}

const TIER_META: Dictionary = {
	"common": {
		"id": "common",
		"rank": 0,
		"label": "일반",
		"badge": "[일반]",
		"weight": 50.0,
		"color_hex": "#94A3B8",
		"color": Color(0.580, 0.639, 0.722, 1.0),
		"dup_tokens": 35,
		"dup_coins": 30,
		"exchange_tokens": 60,
	},
	"rare": {
		"id": "rare",
		"rank": 1,
		"label": "레어",
		"badge": "[레어]",
		"weight": 30.0,
		"color_hex": "#38BDF8",
		"color": Color(0.220, 0.741, 0.973, 1.0),
		"dup_tokens": 75,
		"dup_coins": 60,
		"exchange_tokens": 120,
	},
	"epic": {
		"id": "epic",
		"rank": 2,
		"label": "에픽",
		"badge": "[에픽]",
		"weight": 15.0,
		"color_hex": "#A855F7",
		"color": Color(0.659, 0.333, 0.969, 1.0),
		"dup_tokens": 140,
		"dup_coins": 100,
		"exchange_tokens": 200,
	},
	"legendary": {
		"id": "legendary",
		"rank": 3,
		"label": "전설",
		"badge": "[전설]",
		"weight": 5.0,
		"color_hex": "#F59E0B",
		"color": Color(0.961, 0.620, 0.043, 1.0),
		"dup_tokens": 280,
		"dup_coins": 180,
		"exchange_tokens": 300,
	},
}

const STARTER_EMOTE_IDS: Array[String] = [
	"emote_dust_shoulder",
	"emote_yawn_stretch",
]

const COMPATIBLE_BODIES: Array[String] = [
	"body_agile",
	"body_balanced",
	"body_heavy",
]

const EMOTES: Array[Dictionary] = [
	{
		"id": "emote_dust_shoulder",
		"net_index": 0,
		"tier": "common",
		"tier_label": "일반",
		"name": "어깨 먼지 툭툭",
		"tagline": "땀도 안 났네~",
		"desc": "여유롭게 양쪽 어깨 먼지를 툭툭 털어내는 기본 비틱 세리머니.",
		"duration": 2.2,
		"loop": true,
		"sfx": "emote_taunt_spark",
		"camera_zoom": false,
		"vfx_style": "none",
		"accent_hex": "#94A3B8",
		"accent_color": Color(0.580, 0.639, 0.722, 1.0),
		"p2w": false,
		"stat_bonus": 0,
		"starter": true,
		"meme_seed": false,
		"body_compatible": ["body_agile", "body_balanced", "body_heavy"],
	},
	{
		"id": "emote_yawn_stretch",
		"net_index": 1,
		"tier": "common",
		"tier_label": "일반",
		"name": "하품 & 기지개",
		"tagline": "벌써 끝났어?",
		"desc": "입을 가리고 크게 하품한 뒤 양팔을 쭉 뻗어 기지개를 켜는 여유 도발.",
		"duration": 2.4,
		"loop": true,
		"sfx": "emote_taunt_spark",
		"camera_zoom": false,
		"vfx_style": "none",
		"accent_hex": "#94A3B8",
		"accent_color": Color(0.580, 0.639, 0.722, 1.0),
		"p2w": false,
		"stat_bonus": 0,
		"starter": true,
		"meme_seed": false,
		"body_compatible": ["body_agile", "body_balanced", "body_heavy"],
	},
	{
		"id": "emote_slow_clap",
		"net_index": 2,
		"tier": "rare",
		"tier_label": "레어",
		"name": "조롱 박수 짝짝짝",
		"tagline": "어이구~ 잘 싸웠다~",
		"desc": "고개를 끄덕이며 느릿느릿 세 박자로 치는 얄미운 조롱 박수.",
		"duration": 2.5,
		"loop": true,
		"sfx": "emote_taunt_spark",
		"camera_zoom": false,
		"vfx_style": "none",
		"accent_hex": "#38BDF8",
		"accent_color": Color(0.220, 0.741, 0.973, 1.0),
		"p2w": false,
		"stat_bonus": 0,
		"starter": false,
		"meme_seed": false,
		"body_compatible": ["body_agile", "body_balanced", "body_heavy"],
	},
	{
		"id": "emote_come_on_finger",
		"net_index": 3,
		"tier": "rare",
		"tier_label": "레어",
		"name": "손가락 까딱 도발",
		"tagline": "더 덤벼봐~",
		"desc": "한 손을 허리에 얹고 손끝을 까딱이며 상대를 부르는 정통 격투 도발.",
		"duration": 2.0,
		"loop": true,
		"sfx": "emote_taunt_spark",
		"camera_zoom": false,
		"vfx_style": "none",
		"accent_hex": "#38BDF8",
		"accent_color": Color(0.220, 0.741, 0.973, 1.0),
		"p2w": false,
		"stat_bonus": 0,
		"starter": false,
		"meme_seed": false,
		"body_compatible": ["body_agile", "body_balanced", "body_heavy"],
	},
	{
		"id": "emote_arms_crossed_no",
		"net_index": 4,
		"tier": "rare",
		"tier_label": "레어",
		"name": "팔짱 끼고 고개 젓기",
		"tagline": "아직 10년은 일러",
		"desc": "단단히 팔짱을 낀 채 천천히 고개를 저으며 실력 차이를 각인시키는 포즈.",
		"duration": 2.4,
		"loop": true,
		"sfx": "emote_taunt_spark",
		"camera_zoom": false,
		"vfx_style": "none",
		"accent_hex": "#38BDF8",
		"accent_color": Color(0.220, 0.741, 0.973, 1.0),
		"p2w": false,
		"stat_bonus": 0,
		"starter": false,
		"meme_seed": false,
		"body_compatible": ["body_agile", "body_balanced", "body_heavy"],
	},
	{
		"id": "emote_backflip_pose",
		"net_index": 5,
		"tier": "epic",
		"tier_label": "에픽",
		"name": "백플립 히어로 착지",
		"tagline": "가볍네, 가벼워!",
		"desc": "시원하게 공중 뒤공중제비를 돈 뒤 히어로 착지 후 주먹을 치켜드는 간지 세리머니.",
		"duration": 2.6,
		"loop": true,
		"sfx": "gacha_open_epic",
		"camera_zoom": false,
		"vfx_style": "none",
		"accent_hex": "#A855F7",
		"accent_color": Color(0.659, 0.333, 0.969, 1.0),
		"p2w": false,
		"stat_bonus": 0,
		"starter": false,
		"meme_seed": false,
		"body_compatible": ["body_agile", "body_balanced", "body_heavy"],
	},
	{
		"id": "emote_shadow_boxing",
		"net_index": 6,
		"tier": "epic",
		"tier_label": "에픽",
		"name": "쉐도우 복싱 원투 지목",
		"tagline": "다음 타자는 너다!",
		"desc": "경쾌한 원투 훅 어퍼컷 쉐도우 복싱 후 카메라 정면을 손가락으로 콕 지목!",
		"duration": 2.6,
		"loop": true,
		"sfx": "gacha_open_epic",
		"camera_zoom": false,
		"vfx_style": "none",
		"accent_hex": "#A855F7",
		"accent_color": Color(0.659, 0.333, 0.969, 1.0),
		"p2w": false,
		"stat_bonus": 0,
		"starter": false,
		"meme_seed": false,
		"body_compatible": ["body_agile", "body_balanced", "body_heavy"],
	},
	{
		"id": "emote_air_guitar_star",
		"net_index": 7,
		"tier": "epic",
		"tier_label": "에픽",
		"name": "무릎 슬라이딩 에어기타",
		"tagline": "무대 찢었다!!",
		"desc": "단독 스포트라이트 아래 무릎 슬라이딩으로 열정적인 락스타 에어기타 연주!",
		"duration": 2.8,
		"loop": true,
		"sfx": "gacha_open_epic",
		"camera_zoom": false,
		"vfx_style": "single_spotlight",
		"accent_hex": "#C084FC",
		"accent_color": Color(0.753, 0.518, 0.988, 1.0),
		"p2w": false,
		"stat_bonus": 0,
		"starter": false,
		"meme_seed": false,
		"body_compatible": ["body_agile", "body_balanced", "body_heavy"],
	},
	{
		"id": "emote_take_the_l",
		"net_index": 8,
		"tier": "epic",
		"tier_label": "에픽",
		"name": "L을 가져가 스텝",
		"tagline": "L 챙겨가세요~",
		"desc": "한 손을 이마에 L자로 대고 좌우 발을 번갈아 차며 깡충 뛰는 네온 홀로그램 L 비틱 스텝!",
		"duration": 3.2,
		"loop": true,
		"sfx": "emote_take_the_l",
		"camera_zoom": true,
		"vfx_style": "neon_l_hologram",
		"accent_hex": "#22F5A8",
		"accent_color": Color(0.133, 0.961, 0.659, 1.0),
		"p2w": false,
		"stat_bonus": 0,
		"starter": false,
		"meme_seed": true,
		"body_compatible": ["body_agile", "body_balanced", "body_heavy"],
	},
	{
		"id": "emote_cream_cheese_honey",
		"net_index": 9,
		"tier": "legendary",
		"tier_label": "전설",
		"name": "크림치즈허니 스웨이",
		"tagline": "달달하게 발렸죠?~",
		"desc": "중독성 넘치는 상체 바운스와 천진난만한 손짓·골반 스웨이, 핑크/골드 하트 스파클 + 승리 줌인!",
		"duration": 3.4,
		"loop": true,
		"sfx": "emote_cream_cheese_honey",
		"camera_zoom": true,
		"vfx_style": "sparkle_hearts",
		"accent_hex": "#FF78B4",
		"accent_color": Color(1.0, 0.471, 0.706, 1.0),
		"p2w": false,
		"stat_bonus": 0,
		"starter": false,
		"meme_seed": true,
		"body_compatible": ["body_agile", "body_balanced", "body_heavy"],
	},
	{
		"id": "emote_golden_crown_throne",
		"net_index": 10,
		"tier": "legendary",
		"tier_label": "전설",
		"name": "황금 왕관 강림 & 패자 군림",
		"tagline": "왕관의 무게를 견뎌라!",
		"desc": "머리 위로 회전 강림하는 3D 황금 왕관과 황금 오라 링, 축포 컨페티가 쏟아지는 절대 군주 세리머니!",
		"duration": 3.4,
		"loop": true,
		"sfx": "emote_legendary_crown",
		"camera_zoom": true,
		"vfx_style": "golden_crown",
		"accent_hex": "#F59E0B",
		"accent_color": Color(0.961, 0.620, 0.043, 1.0),
		"p2w": false,
		"stat_bonus": 0,
		"starter": false,
		"meme_seed": false,
		"body_compatible": ["body_agile", "body_balanced", "body_heavy"],
	},
	{
		"id": "emote_thunder_overlord",
		"net_index": 11,
		"tier": "legendary",
		"tier_label": "전설",
		"name": "천뢰 강림 패왕 포즈",
		"tagline": "하늘도 내 편이다!!",
		"desc": "하늘에서 먹선 지그재그 천뢰가 내리꽂히며 바닥 균열이 퍼지는 압도적 패왕 세리머니!",
		"duration": 3.4,
		"loop": true,
		"sfx": "emote_legendary_thunder",
		"camera_zoom": true,
		"vfx_style": "thunder_overlord",
		"accent_hex": "#38D9FF",
		"accent_color": Color(0.220, 0.851, 1.0, 1.0),
		"p2w": false,
		"stat_bonus": 0,
		"starter": false,
		"meme_seed": false,
		"body_compatible": ["body_agile", "body_balanced", "body_heavy"],
	},
	{
		"id": "emote_spotlight_dance_party",
		"net_index": 12,
		"tier": "legendary",
		"tier_label": "전설",
		"name": "승리의 스포트라이트 댄스 파티",
		"tagline": "오늘의 주인공은 나야!",
		"desc": "3색 프리즘 스포트라이트와 폭죽 컨페티 속에서 360도 턴과 디스코 피날레를 터뜨리는 파티 댄스!",
		"duration": 3.6,
		"loop": true,
		"sfx": "emote_legendary_dance",
		"camera_zoom": true,
		"vfx_style": "spotlight_dance",
		"accent_hex": "#FACC15",
		"accent_color": Color(0.980, 0.800, 0.082, 1.0),
		"p2w": false,
		"stat_bonus": 0,
		"starter": false,
		"meme_seed": false,
		"body_compatible": ["body_agile", "body_balanced", "body_heavy"],
	},
]

static var _by_id_cache: Dictionary = {}


static func _ensure_cache() -> void:
	if not _by_id_cache.is_empty():
		return
	for item in EMOTES:
		_by_id_cache[str(item["id"])] = item


static func get_all_emotes() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for item in EMOTES:
		out.append((item as Dictionary).duplicate(true))
	return out


static func get_emote_ids() -> PackedStringArray:
	var ids := PackedStringArray()
	for item in EMOTES:
		ids.append(str(item["id"]))
	return ids


static func has_emote(emote_id: String) -> bool:
	_ensure_cache()
	return _by_id_cache.has(emote_id.strip_edges())


static func get_emote(emote_id: String) -> Dictionary:
	_ensure_cache()
	var clean := emote_id.strip_edges()
	if _by_id_cache.has(clean):
		return (_by_id_cache[clean] as Dictionary).duplicate(true)
	return {}


static func get_emotes_by_tier(tier: String) -> Array[Dictionary]:
	var clean_t := tier.strip_edges().to_lower()
	var out: Array[Dictionary] = []
	for item in EMOTES:
		if str(item["tier"]) == clean_t:
			out.append((item as Dictionary).duplicate(true))
	return out


static func get_emote_ids_by_tier(tier: String) -> Array[String]:
	var clean_t := tier.strip_edges().to_lower()
	var out: Array[String] = []
	for item in EMOTES:
		if str(item["tier"]) == clean_t:
			out.append(str(item["id"]))
	return out


static func get_starter_emote_ids() -> Array[String]:
	var out: Array[String] = []
	for sid in STARTER_EMOTE_IDS:
		out.append(str(sid))
	return out


static func get_tier_meta(tier: String) -> Dictionary:
	var clean_t := tier.strip_edges().to_lower()
	if TIER_META.has(clean_t):
		return (TIER_META[clean_t] as Dictionary).duplicate(true)
	return (TIER_META["common"] as Dictionary).duplicate(true)


static func get_tier_weight(tier: String) -> float:
	var clean_t := tier.strip_edges().to_lower()
	return float(TIER_WEIGHTS.get(clean_t, 0.0))


static func get_total_tier_weight() -> float:
	var total := 0.0
	for t in TIER_ORDER:
		total += float(TIER_WEIGHTS.get(t, 0.0))
	return total


static func get_tier_rank(tier: String) -> int:
	var clean_t := tier.strip_edges().to_lower()
	if TIER_META.has(clean_t):
		return int((TIER_META[clean_t] as Dictionary).get("rank", 0))
	return 0


static func get_duplicate_refund(tier: String) -> Dictionary:
	var meta := get_tier_meta(tier)
	return {
		"tokens": int(meta.get("dup_tokens", 35)),
		"coins": int(meta.get("dup_coins", 30)),
	}


static func get_exchange_token_cost(tier: String) -> int:
	var meta := get_tier_meta(tier)
	return int(meta.get("exchange_tokens", 120))


static func get_probability_disclosure() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for tier_key in TIER_ORDER:
		var meta := get_tier_meta(tier_key)
		var tier_items := get_emote_ids_by_tier(tier_key)
		var cnt := tier_items.size()
		var weight := float(meta["weight"])
		var per_item := (weight / float(cnt)) if cnt > 0 else 0.0
		out.append({
			"tier": tier_key,
			"label": str(meta["label"]),
			"badge": str(meta["badge"]),
			"color_hex": str(meta["color_hex"]),
			"weight_pct": weight,
			"item_count": cnt,
			"per_item_pct": snappedf(per_item, 0.01),
			"dup_tokens": int(meta["dup_tokens"]),
			"dup_coins": int(meta["dup_coins"]),
			"exchange_tokens": int(meta["exchange_tokens"]),
		})
	return out


static func get_net_emote_index(emote_id: String) -> int:
	_ensure_cache()
	var clean := emote_id.strip_edges()
	if _by_id_cache.has(clean):
		return int((_by_id_cache[clean] as Dictionary).get("net_index", 0))
	return -1


static func get_emote_id_by_net_index(net_idx: int) -> String:
	if net_idx >= 0 and net_idx < EMOTES.size():
		return str((EMOTES[net_idx] as Dictionary).get("id", "emote_dust_shoulder"))
	return "emote_dust_shoulder"
