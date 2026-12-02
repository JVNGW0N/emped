class_name MotionLibraryLoader
extends RefCounted

# Process-wide cached loader for EMPED's retargeted CC0 (KayKit) and Commercial-OK (CMU)
# AnimationLibrary resources mapped onto base_fighter.glb's 53-bone DEF-* skeleton.
# Loads each .tres resource at most once per process (0 ms per-fighter spawn overhead).

const KAYKIT_LIB_PATH := "res://assets/models/animations/emped_kaykit_cc0.tres"
const CMU_LIB_PATH := "res://assets/models/animations/emped_cmu_martial.tres"

static var _kk_lib: AnimationLibrary = null
static var _kk_checked: bool = false
static var _cmu_lib: AnimationLibrary = null
static var _cmu_checked: bool = false

static func get_kaykit_library() -> AnimationLibrary:
	if _kk_checked:
		return _kk_lib
	_kk_checked = true
	if ResourceLoader.exists(KAYKIT_LIB_PATH):
		var res: Resource = ResourceLoader.load(KAYKIT_LIB_PATH)
		if res is AnimationLibrary:
			_kk_lib = res as AnimationLibrary
	return _kk_lib

static func get_cmu_library() -> AnimationLibrary:
	if _cmu_checked:
		return _cmu_lib
	_cmu_checked = true
	if ResourceLoader.exists(CMU_LIB_PATH):
		var res: Resource = ResourceLoader.load(CMU_LIB_PATH)
		if res is AnimationLibrary:
			_cmu_lib = res as AnimationLibrary
	return _cmu_lib

static func attach_to_player(ap: AnimationPlayer) -> int:
	if ap == null or not is_instance_valid(ap):
		return 0
	var kk_lib: AnimationLibrary = get_kaykit_library()
	if kk_lib != null and not ap.has_animation_library("kk"):
		ap.add_animation_library("kk", kk_lib)
	var cmu_lib: AnimationLibrary = get_cmu_library()
	if cmu_lib != null and not ap.has_animation_library("cmu"):
		ap.add_animation_library("cmu", cmu_lib)
	return get_total_clip_count(ap)

static func get_total_clip_count(ap: AnimationPlayer) -> int:
	if ap == null or not is_instance_valid(ap):
		return 0
	return ap.get_animation_list().size()

static func get_clip_breakdown(ap: AnimationPlayer) -> Dictionary:
	var counts := {
		"base": 0,
		"ual2": 0,
		"kk": 0,
		"cmu": 0,
		"total": 0,
	}
	if ap == null or not is_instance_valid(ap):
		return counts
	var anims: PackedStringArray = ap.get_animation_list()
	counts["total"] = anims.size()
	for a_name in anims:
		if a_name.begins_with("ual2/"):
			counts["ual2"] = int(counts["ual2"]) + 1
		elif a_name.begins_with("kk/"):
			counts["kk"] = int(counts["kk"]) + 1
		elif a_name.begins_with("cmu/"):
			counts["cmu"] = int(counts["cmu"]) + 1
		else:
			counts["base"] = int(counts["base"]) + 1
	return counts
