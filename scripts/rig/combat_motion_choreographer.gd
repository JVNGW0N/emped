class_name CombatMotionChoreographer
extends RefCounted

# Full-body procedural combat & hit-reaction choreographer for 53-bone Skeleton3D + body_pivot.
# Zero per-frame Array/Dictionary allocations; all bone rest data and blend state are pre-cached.

const MOTION_LIBRARY_LOADER := preload("res://scripts/rig/motion_library_loader.gd")

const MOTION_STYLES: PackedStringArray = [
	"jab_left",
	"cross_right",
	"body_hook_left",
	"uppercut_launch",
	"sky_upper_launch",
	"sky_kick_launch",
	"aqua_rising_launch",
	"savage_ground_slam",
	"bounce_axe_slam",
	"roundhouse_kick",
	"knee_strike",
	"low_sweep_kick",
	"spin_slash_360",
	"iaido_draw_slash",
	"sword_slash_right",
	"sword_slash_left",
	"overhead_slam",
	"rapid_flurry",
	"kunai_throw",
	"rasengan_charge",
	"beam_cast",
	"air_dive_kick",
	"dash_shoulder_ram",
	"grab_throw",
	"guard_counter",
	"mixamo_lead_jab",
	"mixamo_cross_punch",
	"mixamo_hook_punch",
	"mixamo_uppercut",
	"mixamo_roundhouse_kick",
	"mixamo_mma_kick",
	"mixamo_chapa_giratoria",
	"mixamo_flying_kick",
	"mixamo_mutant_swiping",
	"mixamo_martelo_kick",
	"mixamo_chapa_kick",
	"mixamo_bencao_kick",
	"mixamo_armada_kick",
	"mixamo_meia_lua",
]

const PROCEDURAL_SIGNATURE_STYLES: PackedStringArray = [
	"sky_upper_launch",
	"sky_kick_launch",
	"aqua_rising_launch",
	"savage_ground_slam",
	"bounce_axe_slam",
	"knee_strike",
	"low_sweep_kick",
	"body_hook_left",
]

const HIT_KINDS: PackedStringArray = [
	"light",
	"body_crumple",
	"low_stagger",
	"air_hit",
	"heavy",
	"kneel",
	"launch",
	"knockback",
	"downed",
	"wall_splat",
	"ground_bounce",
	"screw_spin",
	"screw_slide",
	"escape_backflip",
	"escape_tech_stand",
]

const SWORD_ARCHETYPES: PackedStringArray = ["sword", "dual_sword", "heavy"]
const _CLIPS_HIT_LIGHT: PackedStringArray = ["Hit_Chest", "Hit_Head", "kk/Hit_A"]
const _CLIPS_HIT_HEAVY: PackedStringArray = ["Hit_Chest", "Hit_Head", "kk/Hit_A"]
const _CLIPS_HIT_KNEEL: PackedStringArray = ["Idle", "Hit_Chest"]
# Never play Death01 under procedural out_body_rot.x=-1.42 (double-lays character straight through the floor!)
const _CLIPS_HIT_DOWNED: PackedStringArray = ["Idle", "Hit_Head"]
const _CLIPS_JUMP_HIT: PackedStringArray = ["ual2/Hit_Knockback", "kk/Hit_B", "Jump", "Hit_Head"]
const _CLIPS_IDLE_HIT: PackedStringArray = ["Hit_Chest", "Hit_Head", "kk/Hit_A", "Idle"]
# Elite 6 signature melee clip pools (forward-facing, zero 90-110 deg sideways hips drift!)
const _CLIPS_LEESIN_PALM: PackedStringArray = ["cmu/martial_punch_strike", "cmu/karate_lunge_punch", "kk/Melee_Unarmed_Attack_Punch_A"]
const _CLIPS_LEESIN_KICK: PackedStringArray = ["kk/Melee_Unarmed_Attack_Kick", "cmu/brawler_heavy_kick", "cmu/karate_front_kick"]
const _CLIPS_LEESIN_HEAVY_KICK: PackedStringArray = ["cmu/brawler_heavy_kick", "cmu/karate_front_kick", "kk/Melee_Unarmed_Attack_Kick"]
const _CLIPS_LEESIN_FLURRY: PackedStringArray = ["cmu/combo_punch_and_kick", "cmu/karate_heian_combo", "kk/Melee_Unarmed_Attack_Kick"]
const _CLIPS_SHANKS_A: PackedStringArray = ["ual2/Sword_Regular_A", "ual2/Sword_Regular_B", "ual2/Sword_Regular_C", "Sword_Attack"]
const _CLIPS_SHANKS_B: PackedStringArray = ["ual2/Sword_Regular_B", "ual2/Sword_Regular_C", "ual2/Sword_Regular_A", "Sword_Attack"]
const _CLIPS_SHANKS_C: PackedStringArray = ["ual2/Sword_Regular_C", "ual2/Sword_Heavy_Combo", "ual2/Sword_Regular_A", "Sword_Attack"]
const _CLIPS_SHANKS_DASH: PackedStringArray = ["ual2/Sword_Dash", "ual2/Sword_Regular_C", "ual2/Sword_Regular_A", "Sword_Attack"]
const _CLIPS_LUFFY_PUNCH: PackedStringArray = ["cmu/karate_lunge_punch", "kk/Melee_Unarmed_Attack_Punch_A", "cmu/martial_punch_strike", "Punch_Cross"]
const _CLIPS_LUFFY_FLURRY: PackedStringArray = ["cmu/boxing_combo_a", "cmu/martial_punch_strike", "cmu/boxing_jab_cross", "kk/Melee_Unarmed_Attack_Punch_A"]
const _CLIPS_PUNCH_JAB: PackedStringArray = ["cmu/boxing_jab_cross", "cmu/karate_lunge_punch", "kk/Melee_Unarmed_Attack_Punch_A", "Punch_Jab", "ual2/Melee_Hook", "Idle"]
const _CLIPS_PUNCH_CROSS: PackedStringArray = ["cmu/martial_punch_strike", "cmu/boxing_combo_a", "kk/Melee_Unarmed_Attack_Punch_A", "ual2/Melee_Hook", "Punch_Cross", "Idle"]
const _CLIPS_PUNCH_UPPER: PackedStringArray = ["cmu/boxing_hook_upper", "cmu/karate_elbow_combo", "kk/Melee_Unarmed_Attack_Punch_A", "Punch_Cross", "Idle"]
const _CLIPS_PUNCH_FLURRY: PackedStringArray = ["cmu/punch_heavy_combo", "cmu/boxing_sparring_a", "cmu/punch_left_combo", "kk/Melee_Unarmed_Attack_Punch_A", "Punch_Jab", "Idle"]
const _CLIPS_PUNCH_SLAM: PackedStringArray = ["cmu/punch_heavy_combo", "kk/Melee_1H_Attack_Jump_Chop", "kk/Melee_Unarmed_Attack_Punch_A", "Punch_Cross", "Idle"]
const _CLIPS_PUNCH_KNIFEHAND: PackedStringArray = ["cmu/karate_knifehand_strike", "cmu/boxing_combo_b", "kk/Melee_Unarmed_Attack_Punch_A", "ual2/Melee_Hook", "Idle"]
const _CLIPS_KICK_ROUNDHOUSE: PackedStringArray = ["cmu/karate_roundhouse_kick", "cmu/karate_front_kick", "cmu/karate_side_kick", "kk/Melee_Unarmed_Attack_Kick", "ual2/NinjaJump_Idle", "Jump", "Idle"]
const _CLIPS_KICK_FRONT: PackedStringArray = ["cmu/karate_front_kick", "cmu/kick_front_right", "cmu/karate_roundhouse_kick", "kk/Melee_Unarmed_Attack_Kick", "ual2/NinjaJump_Idle", "Idle"]
const _CLIPS_KICK_DIVE: PackedStringArray = ["cmu/karate_side_kick", "cmu/karate_roundhouse_kick", "cmu/karate_front_kick", "kk/Melee_Unarmed_Attack_Kick", "ual2/NinjaJump_Idle", "Jump", "Idle"]
const _CLIPS_DASH_SHOULDER: PackedStringArray = ["cmu/karate_lunge_punch", "kk/Dodge_Forward", "kk/Melee_Unarmed_Attack_Punch_A", "ual2/Melee_Hook", "Idle"]
const _CLIPS_GRAB_THROW: PackedStringArray = ["kk/Throw", "ual2/OverhandThrow", "kk/PickUp", "Punch_Cross", "Idle"]
const _CLIPS_UNARMED_THROW: PackedStringArray = ["kk/Throw", "kk/Ranged_Magic_Shoot", "ual2/OverhandThrow", "Spell_Simple_Shoot", "Punch_Cross"]
const _CLIPS_MAGIC_BEAM: PackedStringArray = ["kk/Ranged_Magic_Shoot", "kk/Ranged_Magic_Spellcasting", "kk/Ranged_Magic_Summon", "Spell_Simple_Shoot", "Idle"]
const _CLIPS_MAGIC_CHARGE: PackedStringArray = ["kk/Ranged_Magic_Spellcasting", "kk/Ranged_Magic_Summon", "kk/Ranged_Magic_Raise", "Spell_Simple_Shoot", "Idle"]
const _CLIPS_AWAKENING_TAUNT: PackedStringArray = ["kk/Skeletons_Taunt", "kk/Skeletons_Awaken_Standing", "kk/Ranged_Magic_Summon", "Idle"]
const _CLIPS_GUARD_COUNTER: PackedStringArray = ["kk/Melee_Block_Attack", "cmu/karate_knifehand_strike", "cmu/karate_low_block", "ual2/Sword_Block", "Idle"]
const _CLIPS_DODGE_FWD: PackedStringArray = ["kk/Dodge_Forward", "cmu/acro_dive_roll", "Roll", "Idle"]
const _CLIPS_DODGE_BACK: PackedStringArray = ["kk/Dodge_Backward", "kk/Dodge_Left", "Roll", "Idle"]
const _CLIPS_DODGE_LEFT: PackedStringArray = ["kk/Dodge_Left", "kk/Dodge_Forward", "Roll", "Idle"]
const _CLIPS_DODGE_RIGHT: PackedStringArray = ["kk/Dodge_Right", "kk/Dodge_Forward", "Roll", "Idle"]
const _CLIPS_JUMP_IDLE: PackedStringArray = ["kk/Jump_Idle", "ual2/NinjaJump_Idle", "Jump", "Idle"]
const _CLIPS_SWORD_A: PackedStringArray = ["kk/Melee_1H_Attack_Slice_Diagonal", "ual2/Sword_Regular_A", "Sword_Attack", "Sword_Idle"]
const _CLIPS_SWORD_B: PackedStringArray = ["kk/Melee_1H_Attack_Slice_Horizontal", "cmu/swordplay_slash_a", "ual2/Sword_Regular_B", "Sword_Attack", "Sword_Idle"]
const _CLIPS_SWORD_C: PackedStringArray = ["kk/Melee_1H_Attack_Stab", "cmu/swordplay_slash_b", "ual2/Sword_Regular_C", "Sword_Attack", "Sword_Idle"]
const _CLIPS_SWORD_IAIDO: PackedStringArray = ["cmu/swordplay_slash_c", "kk/Melee_1H_Attack_Slice_Diagonal", "ual2/Sword_Regular_C", "Sword_Attack"]
const _CLIPS_SWORD_HEAVY: PackedStringArray = ["kk/Melee_1H_Attack_Jump_Chop", "kk/Melee_1H_Attack_Chop", "ual2/Sword_Heavy_Combo", "ual2/Sword_Regular_C", "Sword_Attack"]
const _CLIPS_SWORD_DASH: PackedStringArray = ["kk/Melee_1H_Attack_Stab", "ual2/Sword_Dash", "ual2/Sword_Regular_C", "Sword_Attack"]
const _CLIPS_SWORD_SPIN: PackedStringArray = ["kk/Melee_2H_Attack_Spin", "cmu/acro_pirouette_spin", "ual2/Sword_Regular_C", "Sword_Attack"]
const _CLIPS_DUAL_A: PackedStringArray = ["kk/Melee_Dualwield_Attack_Slice", "ual2/Sword_Regular_A", "Sword_Attack"]
const _CLIPS_DUAL_B: PackedStringArray = ["kk/Melee_Dualwield_Attack_Chop", "ual2/Sword_Regular_B", "Sword_Attack"]
const _CLIPS_DUAL_C: PackedStringArray = ["kk/Melee_Dualwield_Attack_Stab", "ual2/Sword_Regular_C", "Sword_Attack"]
const _CLIPS_DUAL_SPIN: PackedStringArray = ["kk/Melee_2H_Attack_Spinning", "kk/Melee_Dualwield_Attack_Slice", "ual2/Sword_Regular_C", "Sword_Attack"]
const _CLIPS_HEAVY_CHOP: PackedStringArray = ["kk/Melee_2H_Attack_Chop", "kk/Melee_2H_Attack_Slice", "ual2/Sword_Heavy_Combo", "Sword_Attack"]
const _CLIPS_HEAVY_SLICE: PackedStringArray = ["kk/Melee_2H_Attack_Slice", "kk/Melee_2H_Attack_Stab", "ual2/Sword_Heavy_Combo", "Sword_Attack"]
const _CLIPS_HEAVY_SPIN: PackedStringArray = ["kk/Melee_2H_Attack_Spin", "kk/Melee_2H_Attack_Spinning", "kk/Melee_2H_Attack_Chop", "ual2/Sword_Regular_C"]
const _CLIPS_HEAVY_STAB: PackedStringArray = ["kk/Melee_2H_Attack_Stab", "kk/Melee_2H_Attack_Chop", "ual2/Sword_Dash", "Sword_Attack"]
const _CLIPS_SWORD_IDLE: PackedStringArray = ["kk/Melee_2H_Idle", "Sword_Idle", "Idle"]
const _CLIPS_IDLE_ONLY: PackedStringArray = ["kk/Idle_A", "Idle"]

# Mixamo real-mocap clip candidate pools (0% procedural bone override when active)
const _CLIPS_MIXAMO_LEAD_JAB: PackedStringArray = ["mixamo/Lead_Jab", "Punch_Jab", "Idle"]
const _CLIPS_MIXAMO_CROSS_PUNCH: PackedStringArray = ["mixamo/Cross_Punch", "Punch_Cross", "Idle"]
const _CLIPS_MIXAMO_HOOK_PUNCH: PackedStringArray = ["mixamo/Hook_Punch", "ual2/Melee_Hook", "Punch_Cross", "Idle"]
const _CLIPS_MIXAMO_UPPERCUT: PackedStringArray = ["mixamo/Uppercut", "Punch_Cross", "Idle"]
const _CLIPS_MIXAMO_ROUNDHOUSE_KICK: PackedStringArray = ["mixamo/Roundhouse_Kick", "cmu/karate_roundhouse_kick", "Idle"]
const _CLIPS_MIXAMO_MMA_KICK: PackedStringArray = ["mixamo/Mma_Kick", "cmu/karate_front_kick", "Idle"]
const _CLIPS_MIXAMO_CHAPA_GIRATORIA: PackedStringArray = ["mixamo/Chapa_Giratoria_2", "cmu/karate_roundhouse_kick", "Idle"]
const _CLIPS_MIXAMO_FLYING_KICK: PackedStringArray = ["mixamo/Flying_Kick", "cmu/karate_side_kick", "Idle"]
const _CLIPS_MIXAMO_MUTANT_SWIPING: PackedStringArray = ["mixamo/Mutant_Swiping", "ual2/Melee_Hook", "Idle"]
const _CLIPS_MIXAMO_MARTELO_KICK: PackedStringArray = ["mixamo_capoeira/martelo_2", "mixamo/Roundhouse_Kick", "Idle"]
const _CLIPS_MIXAMO_CHAPA_KICK: PackedStringArray = ["mixamo_capoeira/chapa_2", "mixamo/Mma_Kick", "Idle"]
const _CLIPS_MIXAMO_BENCAO_KICK: PackedStringArray = ["mixamo_capoeira/bencao", "mixamo/Mma_Kick", "Idle"]
const _CLIPS_MIXAMO_ARMADA_KICK: PackedStringArray = ["mixamo_capoeira/armada", "mixamo/Chapa_Giratoria_2", "Idle"]
const _CLIPS_MIXAMO_MEIA_LUA: PackedStringArray = ["mixamo_capoeira/meia_lua_de_compasso", "mixamo/Chapa_Giratoria_2", "Idle"]
const _CLIPS_MIXAMO_GUARD: PackedStringArray = ["mixamo/Center_Block", "ual2/Sword_Block", "Crouch_Idle", "Idle"]
const _CLIPS_MIXAMO_HIT_HEAD: PackedStringArray = ["mixamo/Head_Hit", "Hit_Head", "Hit_Chest"]
const _CLIPS_MIXAMO_HIT_BODY: PackedStringArray = ["mixamo/Hit_To_Body", "Hit_Chest", "Hit_Head"]
const _CLIPS_MIXAMO_HIT_STOMACH: PackedStringArray = ["mixamo/Stomach_Hit", "Hit_Chest", "Hit_Head"]
const _CLIPS_MIXAMO_DOWNED: PackedStringArray = ["mixamo/Knocked_Down", "Idle", "Hit_Head"]
const _CLIPS_MIXAMO_GETUP: PackedStringArray = ["mixamo/Getting_Up", "ual2/LayToIdle", "Roll", "Idle"]

enum BoneSlot {
	HIPS = 0,
	SPINE1,
	SPINE2,
	SPINE3,
	NECK,
	HEAD,
	SHOULDER_L,
	UARM_L,
	FARM_L,
	HAND_L,
	SHOULDER_R,
	UARM_R,
	FARM_R,
	HAND_R,
	THIGH_L,
	SHIN_L,
	FOOT_L,
	THIGH_R,
	SHIN_R,
	FOOT_R,
	COUNT,
}

const BONE_CANDIDATES := [
	["DEF-hips", "Hips", "J_Bip_C_Hips", "mixamorig:Hips", "hips"],
	["DEF-spine.001", "Spine", "J_Bip_C_Spine", "mixamorig:Spine", "spine.001"],
	["DEF-spine.002", "Chest", "J_Bip_C_Chest", "mixamorig:Spine1", "spine.002"],
	["DEF-spine.003", "UpperChest", "J_Bip_C_UpperChest", "mixamorig:Spine2", "spine.003"],
	["DEF-neck", "Neck", "J_Bip_C_Neck", "mixamorig:Neck", "neck"],
	["DEF-head", "Head", "J_Bip_C_Head", "mixamorig:Head", "head"],
	["DEF-shoulder.L", "LeftShoulder", "J_Bip_L_Shoulder", "mixamorig:LeftShoulder", "shoulder.L"],
	["DEF-upper_arm.L", "LeftUpperArm", "J_Bip_L_UpperArm", "mixamorig:LeftArm", "upper_arm.L"],
	["DEF-forearm.L", "LeftLowerArm", "J_Bip_L_LowerArm", "mixamorig:LeftForeArm", "forearm.L"],
	["DEF-hand.L", "LeftHand", "J_Bip_L_Hand", "mixamorig:LeftHand", "hand.L"],
	["DEF-shoulder.R", "RightShoulder", "J_Bip_R_Shoulder", "mixamorig:RightShoulder", "shoulder.R"],
	["DEF-upper_arm.R", "RightUpperArm", "J_Bip_R_UpperArm", "mixamorig:RightArm", "upper_arm.R"],
	["DEF-forearm.R", "RightLowerArm", "J_Bip_R_LowerArm", "mixamorig:RightForeArm", "forearm.R"],
	["DEF-hand.R", "RightHand", "J_Bip_R_Hand", "mixamorig:RightHand", "hand.R"],
	["DEF-thigh.L", "LeftUpperLeg", "J_Bip_L_UpperLeg", "mixamorig:LeftUpLeg", "thigh.L"],
	["DEF-shin.L", "LeftLowerLeg", "J_Bip_L_LowerLeg", "mixamorig:LeftLeg", "shin.L"],
	["DEF-foot.L", "LeftFoot", "J_Bip_L_Foot", "mixamorig:LeftFoot", "foot.L"],
	["DEF-thigh.R", "RightUpperLeg", "J_Bip_R_UpperLeg", "mixamorig:RightUpLeg", "thigh.R"],
	["DEF-shin.R", "RightLowerLeg", "J_Bip_R_LowerLeg", "mixamorig:RightLeg", "shin.R"],
	["DEF-foot.R", "RightFoot", "J_Bip_R_Foot", "mixamorig:RightFoot", "foot.R"],
]

var _skeleton: Skeleton3D = null
var _bone_idx: PackedInt32Array = PackedInt32Array()
var _parent_rest_g: Array[Quaternion] = []
var _parent_rest_g_inv: Array[Quaternion] = []
var _local_rest_rot: Array[Quaternion] = []
var _local_rest_pos: Array[Vector3] = []
var _tgt_hips_y_offset: float = 0.0
var _cur_hips_y_offset: float = 0.0
var _hips_pos_dirty: bool = false

# Output body_pivot targets computed in-place (zero allocation)
var out_body_pos: Vector3 = Vector3.ZERO
var out_body_rot: Vector3 = Vector3.ZERO
var out_body_scale: Vector3 = Vector3.ONE
var out_blend_speed: float = 20.0
var out_instant_snap: bool = false
var out_wrap_yaw_on_entry: bool = false
# Wave 27 ground-contact leg modes (0=none, 1=plant foot, 2=kneel knee on floor, 3=foot at height) + contact-fit lunge weight.
const LEG_NONE := 0
const LEG_PLANT := 1
const LEG_KNEEL := 2
const LEG_HEIGHT := 3
var out_leg_ik_l: int = 0
var out_leg_ik_r: int = 0
var out_leg_ik_h_l: float = 0.0
var out_leg_ik_h_r: float = 0.0
var out_leg_ik_w: float = 0.0
var out_contact_fit: float = 0.0
var out_contact_fit_max: float = 0.6

# Smoothly interpolated bone target Eulers in character model space (+X=Left, +Y=Up, +Z=Forward)
var _cur_hips := Vector3.ZERO
var _cur_spine := Vector3.ZERO
var _cur_head := Vector3.ZERO
var _cur_sh_l := Vector3.ZERO
var _cur_ua_l := Vector3.ZERO
var _cur_fa_l := Vector3.ZERO
var _cur_hand_l := Vector3.ZERO
var _cur_sh_r := Vector3.ZERO
var _cur_ua_r := Vector3.ZERO
var _cur_fa_r := Vector3.ZERO
var _cur_hand_r := Vector3.ZERO
var _cur_th_l := Vector3.ZERO
var _cur_sn_l := Vector3.ZERO
var _cur_ft_l := Vector3.ZERO
var _cur_th_r := Vector3.ZERO
var _cur_sn_r := Vector3.ZERO
var _cur_ft_r := Vector3.ZERO

var _w_hips: float = 0.0
var _w_spine: float = 0.0
var _w_head: float = 0.0
var _w_arm_l: float = 0.0
var _w_arm_r: float = 0.0
var _w_leg_l: float = 0.0
var _w_leg_r: float = 0.0

# Frame targets reset before each evaluation
var _tgt_hips := Vector3.ZERO
var _tgt_spine := Vector3.ZERO
var _tgt_head := Vector3.ZERO
var _tgt_sh_l := Vector3.ZERO
var _tgt_ua_l := Vector3.ZERO
var _tgt_fa_l := Vector3.ZERO
var _tgt_hand_l := Vector3.ZERO
var _tgt_sh_r := Vector3.ZERO
var _tgt_ua_r := Vector3.ZERO
var _tgt_fa_r := Vector3.ZERO
var _tgt_hand_r := Vector3.ZERO
var _tgt_th_l := Vector3.ZERO
var _tgt_sn_l := Vector3.ZERO
var _tgt_ft_l := Vector3.ZERO
var _tgt_th_r := Vector3.ZERO
var _tgt_sn_r := Vector3.ZERO
var _tgt_ft_r := Vector3.ZERO

var _tw_hips: float = 0.0
var _tw_spine: float = 0.0
var _tw_head: float = 0.0
var _tw_arm_l: float = 0.0
var _tw_arm_r: float = 0.0
var _tw_leg_l: float = 0.0
var _tw_leg_r: float = 0.0

var _was_active_spin: bool = false
var _last_attack_id: String = ""
var limb_weight_mult: float = 1.0
var stance_profile: String = ""
var body_morph_profile: String = ""
var active_contact_limb: String = ""
var active_hit_zone: String = ""
var last_used_mocap_clip: bool = false
var last_used_mixamo_clip: bool = false
var _acc_head_attach: Node3D = null
var _last_attack_style: String = ""
var _last_phase: String = ""
var _hit_snap_pending: bool = false
var _snap_idle_next: bool = false
var _hit_alt_sign: float = 1.0
var _anim_player: AnimationPlayer = null

func _init() -> void:
	_bone_idx.resize(BoneSlot.COUNT)
	_parent_rest_g.resize(BoneSlot.COUNT)
	_parent_rest_g_inv.resize(BoneSlot.COUNT)
	_local_rest_rot.resize(BoneSlot.COUNT)
	_local_rest_pos.resize(BoneSlot.COUNT)
	for i in BoneSlot.COUNT:
		_bone_idx[i] = -1
		_parent_rest_g[i] = Quaternion.IDENTITY
		_parent_rest_g_inv[i] = Quaternion.IDENTITY
		_local_rest_rot[i] = Quaternion.IDENTITY
		_local_rest_pos[i] = Vector3.ZERO

func _find_anim_player_in_tree(node: Node) -> AnimationPlayer:
	if node == null:
		return null
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for ch in node.get_children():
		var found: AnimationPlayer = _find_anim_player_in_tree(ch)
		if found != null:
			return found
	return null

func _resolve_bound_anim_player(skel: Skeleton3D) -> AnimationPlayer:
	if skel == null:
		return null
	var cur: Node = skel
	for _depth in 4:
		var par: Node = cur.get_parent()
		if par == null:
			break
		var ap: AnimationPlayer = _find_anim_player_in_tree(par)
		if ap != null:
			return ap
		cur = par
	return null

func bind_skeleton(skel: Skeleton3D) -> void:
	_skeleton = skel
	_acc_head_attach = null
	_anim_player = null
	if skel == null:
		return
	_anim_player = _resolve_bound_anim_player(skel)
	if _anim_player != null and skel.find_bone("DEF-hips") >= 0:
		MOTION_LIBRARY_LOADER.attach_to_player(_anim_player)
	var hba := skel.get_node_or_null("HeadBoneAttach")
	if hba != null:
		_acc_head_attach = hba.get_node_or_null("AccessoryHeadAttach") as Node3D
	var bone_count: int = skel.get_bone_count()
	for slot in BoneSlot.COUNT:
		var cands: Array = BONE_CANDIDATES[slot]
		var found_idx: int = -1
		for cand_v in cands:
			var cand: String = str(cand_v)
			var idx: int = skel.find_bone(cand)
			if idx >= 0:
				found_idx = idx
				break
		if found_idx < 0:
			for cand_v in cands:
				var cand_l: String = str(cand_v).to_lower()
				for bi in bone_count:
					if skel.get_bone_name(bi).to_lower() == cand_l:
						found_idx = bi
						break
				if found_idx >= 0:
					break
		_bone_idx[slot] = found_idx
		if found_idx >= 0:
			var pi: int = skel.get_bone_parent(found_idx)
			var p_g: Quaternion = skel.get_bone_global_rest(pi).basis.orthonormalized().get_rotation_quaternion() if pi >= 0 else Quaternion.IDENTITY
			var b_rest: Transform3D = skel.get_bone_rest(found_idx)
			_parent_rest_g[slot] = p_g
			_parent_rest_g_inv[slot] = p_g.inverse()
			_local_rest_rot[slot] = b_rest.basis.orthonormalized().get_rotation_quaternion()
			_local_rest_pos[slot] = b_rest.origin

func notify_hit_reaction() -> void:
	_hit_snap_pending = true
	_hit_alt_sign = -_hit_alt_sign

func reset_pose() -> void:
	_reset_targets()
	_cur_hips_y_offset = 0.0
	_w_hips = 0.0
	_w_spine = 0.0
	_w_head = 0.0
	_w_arm_l = 0.0
	_w_arm_r = 0.0
	_w_leg_l = 0.0
	_w_leg_r = 0.0
	_cur_hips = Vector3.ZERO
	_cur_spine = Vector3.ZERO
	_cur_head = Vector3.ZERO
	_cur_sh_l = Vector3.ZERO
	_cur_ua_l = Vector3.ZERO
	_cur_fa_l = Vector3.ZERO
	_cur_hand_l = Vector3.ZERO
	_cur_sh_r = Vector3.ZERO
	_cur_ua_r = Vector3.ZERO
	_cur_fa_r = Vector3.ZERO
	_cur_hand_r = Vector3.ZERO
	_cur_th_l = Vector3.ZERO
	_cur_sn_l = Vector3.ZERO
	_cur_ft_l = Vector3.ZERO
	_cur_th_r = Vector3.ZERO
	_cur_sn_r = Vector3.ZERO
	_cur_ft_r = Vector3.ZERO
	out_body_pos = Vector3.ZERO
	out_body_rot = Vector3.ZERO
	out_body_scale = Vector3.ONE
	out_leg_ik_l = LEG_NONE
	out_leg_ik_r = LEG_NONE
	out_leg_ik_h_l = 0.0
	out_leg_ik_h_r = 0.0
	out_leg_ik_w = 0.0
	out_contact_fit = 0.0
	_was_active_spin = false
	_hit_snap_pending = false
	_snap_idle_next = true
	_last_attack_id = ""
	_last_attack_style = ""
	_last_phase = ""
	if _skeleton != null:
		var hips_i: int = _bone_idx[BoneSlot.HIPS]
		if hips_i >= 0:
			_skeleton.set_bone_pose_position(hips_i, _local_rest_pos[BoneSlot.HIPS])
		_hips_pos_dirty = false
		for slot in BoneSlot.COUNT:
			var bi: int = _bone_idx[slot]
			if bi >= 0:
				_skeleton.set_bone_pose_rotation(bi, _local_rest_rot[slot])

static func normalize_hit_kind(kind: String) -> String:
	if kind == "":
		return ""
	var low := kind.to_lower()
	if low in HIT_KINDS:
		return low
	return "light"

static func resolve_motion_style(
	explicit_style: String,
	attack_id: String,
	weapon_archetype: String,
	combo_step: int,
	state: int = 4
) -> String:
	if explicit_style != "":
		var low := explicit_style.to_lower()
		if low in MOTION_STYLES:
			return low
	return infer_motion_style(attack_id, weapon_archetype, combo_step, state)

static func infer_motion_style(
	attack_id: String,
	weapon_archetype: String,
	combo_step: int,
	state: int = 4
) -> String:
	if state == 6 or state == 7 or state == 12:
		return "grab_throw"

	var is_sword: bool = (weapon_archetype == "sword" or weapon_archetype == "dual_sword")
	var is_heavy: bool = (weapon_archetype == "heavy")
	var is_bladed_or_heavy: bool = is_sword or is_heavy

	match attack_id:
		"grab", "throw", "grab_throw", "c_grab", "a_s_shambles_grab":
			return "grab_throw"
		"air_x", "x_chase", "x_chase_2":
			return "overhead_slam" if is_heavy else "air_dive_kick"
		"j_z_hammer", "j_z_axe", "j_z_magma", "j_z_oodama", "j_z_shinra", "j_z_windwall", "j_z_prism", "j_z_zed_drop", "a_b_leesin_e", "d_z_safeguard":
			return "overhead_slam"
		"j_z_tempest", "a_s_leesin_q2":
			return "air_dive_kick"
		"x3", "z_hammer", "a_b_smash", "bat_swing", "z_kaido_flaming_dragon", "d_z_kaido_ragnaraku", "a_b_kaido_gust", "z_susanoo":
			return "overhead_slam"
		"x2", "cx_branch", "charge_break", "a_b_storm", "z_kirin":
			return "uppercut_launch"
		"x1":
			if is_heavy:
				return "overhead_slam"
			elif is_sword:
				return "iaido_draw_slash"
			return "uppercut_launch"
		"z_dragon_kick", "a_s_yata", "d_z_light_kick":
			return "roundhouse_kick"
		"c4":
			if is_sword:
				return "uppercut_launch"
			elif is_heavy:
				return "spin_slash_360"
			return "roundhouse_kick"
		"d_x":
			return "spin_slash_360" if is_bladed_or_heavy else "roundhouse_kick"
		"air_c":
			if is_sword:
				return "spin_slash_360"
			elif weapon_archetype == "fist":
				return "roundhouse_kick"
			return "kunai_throw"
		"d_z_cyclone", "a_b_tatsumaki", "z_sanzen", "a_s_pound", "c_chase", "d_z_gale", "a_b_zed_e":
			return "spin_slash_360"
		"a_s_yasuo_q3", "z_death_mark", "z_cyber", "a_s_shanks_slash", "z_kamusari", "d_z_gryphon", "a_s_hiraishin", "a_s_shambles", "d_z_crow_dash", "d_z_injection", "a_b_radio", "a_b_murakumo":
			return "iaido_draw_slash"
		"c3", "z_flame", "z_gatling", "z_ryusei", "a_s_clone", "d_z_asura", "z_last_breath":
			return "rapid_flurry"
		"a_s_zed_q", "a_s_twin", "a_s_partisan", "a_s_lux_q", "z_yasakani", "j_z_yasakani", "a_s_pull", "a_s_bansho":
			return "kunai_throw"
		"a_b_rasengan", "d_z_rasengan", "z_rasenshuriken", "a_b_chidori", "d_z_lightning", "a_s_pistol", "a_s_fireball", "a_s_meigo", "a_b_eruption", "a_b_icetime", "z_iceage", "d_z_ice_capsule", "z_emperor", "z_chibaku", "a_b_shinra":
			return "rasengan_charge"
		"z_final_spark", "a_b_laser", "j_z_rain", "a_b_lux_e", "a_s_leesin_q", "a_s_kaido_bolo", "z_bijuu_beam", "a_s_itachi_fireball", "a_b_amaterasu", "a_b_shanks_haki":
			return "beam_cast"
		"guard_counter":
			return "guard_counter"
		"d_c":
			return "iaido_draw_slash" if is_sword else "dash_shoulder_ram"
		"d_z_eruption", "d_z_hound", "d_z_jet", "d_z_spark", "d_z_zed_dash", "d_z_phantom", "a_b_yasuo_e":
			return "dash_shoulder_ram"
		"c1", "x_chase_1":
			return "iaido_draw_slash" if is_sword else "jab_left"
		"c2", "c5":
			if is_heavy and attack_id == "c5":
				return "overhead_slam"
			return "cross_right"

	if attack_id.begins_with("j_z_"):
		return "air_dive_kick"
	if attack_id.begins_with("d_z_"):
		return "iaido_draw_slash" if is_sword else "dash_shoulder_ram"
	if attack_id.begins_with("a_s_"):
		return "kunai_throw"
	if attack_id.begins_with("a_b_"):
		return "rasengan_charge"
	if attack_id.begins_with("z_"):
		return "spin_slash_360" if is_sword else "beam_cast"

	if combo_step > 0:
		match combo_step % 4:
			0:
				return "jab_left"
			1:
				return "cross_right"
			2:
				return "rapid_flurry"
			_:
				return "spin_slash_360" if is_bladed_or_heavy else "roundhouse_kick"
	return "cross_right"

static func is_mixamo_style(style_name: String) -> bool:
	return style_name.begins_with("mixamo_")

static func is_mixamo_clip_name(clip_name: String) -> bool:
	return clip_name.begins_with("mixamo/") or clip_name.begins_with("mixamo_capoeira/")

static func _pick_mixamo_style_clips(low_style: String) -> PackedStringArray:
	match low_style:
		"mixamo_lead_jab":
			return _CLIPS_MIXAMO_LEAD_JAB
		"mixamo_cross_punch":
			return _CLIPS_MIXAMO_CROSS_PUNCH
		"mixamo_hook_punch":
			return _CLIPS_MIXAMO_HOOK_PUNCH
		"mixamo_uppercut":
			return _CLIPS_MIXAMO_UPPERCUT
		"mixamo_roundhouse_kick":
			return _CLIPS_MIXAMO_ROUNDHOUSE_KICK
		"mixamo_mma_kick":
			return _CLIPS_MIXAMO_MMA_KICK
		"mixamo_chapa_giratoria":
			return _CLIPS_MIXAMO_CHAPA_GIRATORIA
		"mixamo_flying_kick":
			return _CLIPS_MIXAMO_FLYING_KICK
		"mixamo_mutant_swiping":
			return _CLIPS_MIXAMO_MUTANT_SWIPING
		"mixamo_martelo_kick":
			return _CLIPS_MIXAMO_MARTELO_KICK
		"mixamo_chapa_kick":
			return _CLIPS_MIXAMO_CHAPA_KICK
		"mixamo_bencao_kick":
			return _CLIPS_MIXAMO_BENCAO_KICK
		"mixamo_armada_kick":
			return _CLIPS_MIXAMO_ARMADA_KICK
		"mixamo_meia_lua":
			return _CLIPS_MIXAMO_MEIA_LUA
	return _CLIPS_MIXAMO_CROSS_PUNCH

func pick_base_clip_candidates(
	state: int,
	attack_phase: String,
	motion_style: String,
	weapon_archetype: String,
	hit_kind: String
) -> PackedStringArray:
	if hit_kind != "":
		if body_morph_profile != "":
			match hit_kind:
				"light":
					return _CLIPS_MIXAMO_HIT_HEAD
				"heavy":
					return _CLIPS_MIXAMO_HIT_BODY
				"low_stagger":
					return _CLIPS_MIXAMO_HIT_STOMACH
				"downed":
					return _CLIPS_MIXAMO_DOWNED
		match hit_kind:
			"light", "body_crumple", "low_stagger":
				return _CLIPS_HIT_LIGHT
			"heavy":
				return _CLIPS_HIT_HEAVY
			"kneel":
				return _CLIPS_HIT_KNEEL
			"downed", "screw_slide":
				return _CLIPS_HIT_DOWNED
			"launch", "knockback", "air_hit", "screw_spin", "escape_backflip":
				return _CLIPS_JUMP_HIT
			"wall_splat", "ground_bounce", "escape_tech_stand":
				return _CLIPS_IDLE_HIT

	var low_style: String = motion_style.to_lower()
	if state == 8 and body_morph_profile != "" and low_style != "guard_counter":
		return _CLIPS_MIXAMO_GUARD
	if state == 8 or low_style == "guard_counter":
		return _CLIPS_GUARD_COUNTER
	if state == 14 and body_morph_profile != "":
		return _CLIPS_MIXAMO_GETUP
	if state == 14 or low_style == "dodge" or low_style == "dodge_forward":
		return _CLIPS_DODGE_FWD
	if low_style == "dodge_backward":
		return _CLIPS_DODGE_BACK
	if low_style == "dodge_left":
		return _CLIPS_DODGE_LEFT
	if low_style == "dodge_right":
		return _CLIPS_DODGE_RIGHT
	if low_style == "awakening" or low_style == "taunt":
		return _CLIPS_AWAKENING_TAUNT

	if state == 4:
		if is_mixamo_style(low_style):
			return _pick_mixamo_style_clips(low_style)
		if body_morph_profile != "" and low_style == "roundhouse_kick":
			return _CLIPS_MIXAMO_ROUNDHOUSE_KICK
		if body_morph_profile != "" or low_style in PROCEDURAL_SIGNATURE_STYLES:
			return _CLIPS_IDLE_ONLY
		if low_style == "beam_cast":
			return _CLIPS_MAGIC_BEAM
		if low_style == "rasengan_charge":
			return _CLIPS_MAGIC_CHARGE
		if low_style == "kunai_throw":
			return _CLIPS_UNARMED_THROW
		if low_style == "grab_throw":
			return _CLIPS_GRAB_THROW

		# Elite 6 mercenary-specific basic-attack clip routing
		if stance_profile != "":
			match stance_profile:
				"lol_leesin":
					match low_style:
						"jab_left", "iaido_draw_slash":
							return _CLIPS_LEESIN_PALM
						"uppercut_launch", "air_dive_kick", "overhead_slam":
							return _CLIPS_LEESIN_HEAVY_KICK
						"rapid_flurry":
							return _CLIPS_LEESIN_FLURRY
						"dash_shoulder_ram":
							return _CLIPS_LEESIN_KICK
						_:
							return _CLIPS_LEESIN_KICK
				"op_kaido":
					match low_style:
						"overhead_slam", "uppercut_launch":
							return _CLIPS_HEAVY_CHOP
						"spin_slash_360":
							return _CLIPS_HEAVY_SPIN
						"dash_shoulder_ram", "iaido_draw_slash":
							return _CLIPS_HEAVY_STAB
						_:
							return _CLIPS_HEAVY_SLICE
				"lol_zed":
					match low_style:
						"jab_left", "iaido_draw_slash":
							return _CLIPS_DUAL_A
						"cross_right", "rapid_flurry", "overhead_slam", "uppercut_launch":
							return _CLIPS_DUAL_B
						"dash_shoulder_ram":
							return _CLIPS_DUAL_C
						"spin_slash_360":
							return _CLIPS_DUAL_SPIN
						_:
							return _CLIPS_DUAL_A
				"op_law":
					match low_style:
						"jab_left", "dash_shoulder_ram", "iaido_draw_slash":
							return _CLIPS_SWORD_C
						"cross_right", "uppercut_launch":
							return _CLIPS_SWORD_A
						"overhead_slam":
							return _CLIPS_SWORD_HEAVY
						"spin_slash_360":
							return _CLIPS_SWORD_SPIN
						_:
							return _CLIPS_SWORD_B
				"op_shanks":
					match low_style:
						"jab_left", "iaido_draw_slash":
							return _CLIPS_SHANKS_A
						"cross_right", "rapid_flurry":
							return _CLIPS_SHANKS_B
						"dash_shoulder_ram":
							return _CLIPS_SHANKS_DASH
						_:
							return _CLIPS_SHANKS_C
				"op_luffy":
					match low_style:
						"roundhouse_kick", "air_dive_kick":
							return _CLIPS_KICK_FRONT
						"rapid_flurry":
							return _CLIPS_LUFFY_FLURRY
						"uppercut_launch", "overhead_slam":
							return _CLIPS_PUNCH_SLAM
						_:
							return _CLIPS_LUFFY_PUNCH

		if low_style == "roundhouse_kick":
			return _CLIPS_KICK_ROUNDHOUSE
		if low_style == "air_dive_kick":
			return _CLIPS_KICK_DIVE

		if weapon_archetype == "heavy":
			match low_style:
				"overhead_slam", "uppercut_launch":
					return _CLIPS_HEAVY_CHOP
				"spin_slash_360":
					return _CLIPS_HEAVY_SPIN
				"dash_shoulder_ram", "iaido_draw_slash":
					return _CLIPS_HEAVY_STAB
				"jab_left", "cross_right", "rapid_flurry":
					return _CLIPS_HEAVY_SLICE
				_:
					return _CLIPS_SWORD_IDLE if attack_phase == "recovery" else _CLIPS_HEAVY_CHOP

		if weapon_archetype == "dual_sword":
			match low_style:
				"jab_left", "iaido_draw_slash":
					return _CLIPS_DUAL_A
				"cross_right", "rapid_flurry", "overhead_slam", "uppercut_launch":
					return _CLIPS_DUAL_B
				"dash_shoulder_ram":
					return _CLIPS_DUAL_C
				"spin_slash_360":
					return _CLIPS_DUAL_SPIN
				_:
					return _CLIPS_SWORD_IDLE if attack_phase == "recovery" else _CLIPS_DUAL_A

		if weapon_archetype == "sword":
			match low_style:
				"jab_left":
					return _CLIPS_SWORD_A
				"cross_right", "rapid_flurry":
					return _CLIPS_SWORD_B
				"iaido_draw_slash":
					return _CLIPS_SWORD_IAIDO
				"uppercut_launch", "overhead_slam":
					return _CLIPS_SWORD_HEAVY
				"dash_shoulder_ram":
					return _CLIPS_SWORD_DASH
				"spin_slash_360":
					return _CLIPS_SWORD_SPIN
				_:
					return _CLIPS_SWORD_IDLE if attack_phase == "recovery" else _CLIPS_SWORD_A

		match low_style:
			"jab_left":
				return _CLIPS_PUNCH_JAB
			"cross_right":
				return _CLIPS_PUNCH_CROSS
			"uppercut_launch":
				return _CLIPS_PUNCH_UPPER
			"overhead_slam":
				return _CLIPS_PUNCH_SLAM
			"rapid_flurry":
				return _CLIPS_PUNCH_FLURRY
			"iaido_draw_slash":
				return _CLIPS_PUNCH_KNIFEHAND
			"dash_shoulder_ram":
				return _CLIPS_DASH_SHOULDER
			"spin_slash_360":
				return _CLIPS_HEAVY_SPIN
			_:
				return _CLIPS_PUNCH_CROSS
	return _CLIPS_IDLE_ONLY

static func _recovery_snap_u(p: float, hold_frac: float = 0.16) -> float:
	# MOT-04: Brief 16% natural follow-through settle (2-3f), then smooth continuous recovery (NO 60% robotic freeze!)
	if p <= hold_frac:
		return 0.0
	var raw: float = clampf((p - hold_frac) / maxf(1.0 - hold_frac, 0.01), 0.0, 1.0)
	return raw * raw * (3.0 - 2.0 * raw)


func _get_active_mixamo_clip() -> String:
	if _anim_player == null or not is_instance_valid(_anim_player):
		return ""
	var cur: String = str(_anim_player.current_animation)
	if is_mixamo_clip_name(cur):
		return cur
	return ""

func _get_active_mocap_clip() -> String:
	if _anim_player == null or not is_instance_valid(_anim_player):
		return ""
	var cur: String = str(_anim_player.current_animation)
	if cur.begins_with("kk/") or cur.begins_with("cmu/"):
		return cur
	if stance_profile == "op_shanks" and cur.begins_with("ual2/Sword_"):
		return cur
	return ""

static func _get_mixamo_attack_window(clip_name: String) -> PackedFloat32Array:
	# Exact 5-point normalized curve [windup_start, windup_end, active_start, active_end, rec_end]
	# measured directly from Mixamo DEF-* tracks on base_fighter.glb (0% procedural bone override).
	match clip_name:
		"mixamo/Lead_Jab":
			return PackedFloat32Array([0.02, 0.18, 0.25, 0.66, 0.96])
		"mixamo/Cross_Punch":
			return PackedFloat32Array([0.24, 0.48, 0.50, 0.62, 0.95])
		"mixamo/Hook_Punch":
			return PackedFloat32Array([0.22, 0.45, 0.48, 0.63, 0.96])
		"mixamo/Uppercut":
			return PackedFloat32Array([0.14, 0.31, 0.33, 0.47, 0.95])
		"mixamo/Roundhouse_Kick":
			return PackedFloat32Array([0.18, 0.36, 0.39, 0.50, 0.88])
		"mixamo/Mma_Kick":
			return PackedFloat32Array([0.16, 0.35, 0.39, 0.51, 0.92])
		"mixamo/Chapa_Giratoria_2":
			return PackedFloat32Array([0.46, 0.71, 0.73, 0.83, 0.99])
		"mixamo/Flying_Kick":
			return PackedFloat32Array([0.03, 0.20, 0.23, 0.40, 0.88])
		"mixamo/Mutant_Swiping":
			return PackedFloat32Array([0.24, 0.46, 0.48, 0.56, 0.92])
		"mixamo_capoeira/martelo_2":
			return PackedFloat32Array([0.08, 0.28, 0.32, 0.50, 0.92])
		"mixamo_capoeira/chapa_2":
			return PackedFloat32Array([0.08, 0.30, 0.34, 0.56, 0.95])
		"mixamo_capoeira/bencao":
			return PackedFloat32Array([0.08, 0.30, 0.34, 0.54, 0.94])
		"mixamo_capoeira/armada", "mixamo_capoeira/meia_lua_de_compasso":
			return PackedFloat32Array([0.18, 0.42, 0.45, 0.62, 0.95])
	return PackedFloat32Array([0.08, 0.32, 0.35, 0.56, 0.95])

func _sync_mixamo_pose(
	clip_name: String,
	state: int,
	attack_phase: String,
	phase_progress: float,
	attack_progress: float,
	in_hit: bool,
	hit_progress: float,
	anim_time: float
) -> void:
	if _anim_player == null or not is_instance_valid(_anim_player) or clip_name == "":
		return
	var anim: Animation = _anim_player.get_animation(clip_name)
	if anim == null or anim.length <= 0.01:
		return
	var u: float = 0.0
	if state == 4 and not in_hit:
		var mw: PackedFloat32Array = _get_mixamo_attack_window(clip_name)
		var pp: float = clampf(phase_progress, 0.0, 1.0)
		u = clampf(attack_progress, 0.0, 1.0)
		if attack_phase == "windup":
			u = lerpf(mw[0], mw[1], pp)
		elif attack_phase == "active":
			u = lerpf(mw[2], mw[3], pp)
		elif attack_phase == "recovery":
			var rec_u: float = _recovery_snap_u(pp, 0.12)
			u = lerpf(mw[3], mw[4], rec_u)
	elif state == 8 and clip_name == "mixamo/Center_Block":
		u = 0.72 + 0.035 * sin(anim_time * 3.2)
	elif clip_name == "mixamo/Getting_Up":
		u = lerpf(0.56, 0.96, clampf(hit_progress, 0.0, 1.0))
	elif clip_name == "mixamo/Knocked_Down":
		u = lerpf(0.24, 0.86, clampf(hit_progress, 0.0, 1.0))
	elif clip_name == "mixamo/Head_Hit":
		u = lerpf(0.08, 0.88, clampf(hit_progress, 0.0, 1.0))
	elif clip_name == "mixamo/Hit_To_Body":
		u = lerpf(0.18, 0.88, clampf(hit_progress, 0.0, 1.0))
	elif clip_name == "mixamo/Stomach_Hit":
		u = lerpf(0.10, 0.88, clampf(hit_progress, 0.0, 1.0))
	else:
		u = clampf(hit_progress if in_hit else attack_progress, 0.0, 1.0)
	_anim_player.seek(clampf(u, 0.0, 0.999) * anim.length, true)
	_anim_player.advance(0.0)

static func _get_mocap_timing_window(clip_name: String) -> Vector4:
	# Returns Vector4(windup_start, windup_end, active_end, rec_end) calibrated per mocap clip family (MOT-04)
	var low := clip_name.to_lower()
	if "jab" in low:
		return Vector4(0.02, 0.14, 0.34, 0.94)
	if "cross" in low or "hook" in low or "punch" in low or "unarmed" in low:
		return Vector4(0.03, 0.20, 0.44, 0.94)
	if "kick" in low or "knee" in low:
		return Vector4(0.04, 0.24, 0.52, 0.95)
	if "sword" in low or "slash" in low or "slice" in low or "chop" in low or "stab" in low:
		return Vector4(0.04, 0.24, 0.50, 0.95)
	return Vector4(0.04, 0.22, 0.48, 0.95)

func _sync_mocap_attack_phase(clip_name: String, attack_phase: String, phase_progress: float, attack_progress: float) -> void:
	if _anim_player == null or not is_instance_valid(_anim_player) or clip_name == "":
		return
	var anim: Animation = _anim_player.get_animation(clip_name)
	if anim == null or anim.length <= 0.01:
		return
	var tw: Vector4 = _get_mocap_timing_window(clip_name)
	var pp: float = clampf(phase_progress, 0.0, 1.0)
	var u: float = clampf(attack_progress, 0.0, 1.0)
	if attack_phase == "windup":
		u = lerpf(tw.x, tw.y, pp)
	elif attack_phase == "active":
		var hit_snap: float = clampf(pp / 0.78, 0.0, 1.0)
		u = lerpf(tw.y + 0.02, tw.z, hit_snap)
	elif attack_phase == "recovery":
		var snap_u: float = _recovery_snap_u(pp, 0.16)
		u = lerpf(tw.z + 0.02, tw.w, snap_u)
	_anim_player.seek(u * anim.length, true)
	_anim_player.advance(0.0)

func evaluate(
	delta: float,
	anim_time: float,
	state: int,
	is_on_floor: bool,
	move_speed_ratio: float,
	attack_phase: String,
	attack_id: String,
	attack_progress: float,
	weapon_archetype: String,
	phase_progress: float,
	motion_style: String,
	hit_kind: String,
	hit_progress: float,
	hit_dir: Vector3,
	hit_intensity: float
) -> void:
	_reset_targets()
	out_body_pos = Vector3.ZERO
	out_body_rot = Vector3.ZERO
	out_body_scale = Vector3.ONE
	out_blend_speed = 18.0
	out_instant_snap = _snap_idle_next
	_snap_idle_next = false
	out_wrap_yaw_on_entry = false
	out_leg_ik_l = LEG_NONE
	out_leg_ik_r = LEG_NONE
	out_leg_ik_h_l = 0.0
	out_leg_ik_h_r = 0.0
	out_leg_ik_w = 0.0
	out_contact_fit = 0.0
	out_contact_fit_max = 0.6

	var in_hit: bool = (hit_kind != "" and state != 4)
	var mixamo_clip: String = _get_active_mixamo_clip()
	if mixamo_clip != "":
		# 2346 §3.2: 0% procedural bone/hips/yaw override when playing real Mixamo mocap!
		last_used_mixamo_clip = true
		last_used_mocap_clip = (not in_hit and state == 4)
		if _was_active_spin:
			out_wrap_yaw_on_entry = true
			_was_active_spin = false
		_cur_hips_y_offset = 0.0
		_hips_pos_dirty = false
		_w_hips = 0.0
		_w_spine = 0.0
		_w_head = 0.0
		_w_arm_l = 0.0
		_w_arm_r = 0.0
		_w_leg_l = 0.0
		_w_leg_r = 0.0
		if state == 4 and not in_hit:
			_last_attack_id = attack_id
			_last_attack_style = motion_style
			_last_phase = attack_phase
		out_instant_snap = true
		out_blend_speed = 32.0
		if stance_profile == "lol_lux":
			out_body_scale *= Vector3(0.92, 0.97, 0.94)
		_sync_mixamo_pose(mixamo_clip, state, attack_phase, phase_progress, attack_progress, in_hit, hit_progress, anim_time)
		return
	last_used_mixamo_clip = false

	if not in_hit and state != 4 and _hips_pos_dirty and _skeleton != null:
		_cur_hips_y_offset = 0.0
		var hips_reset_idx: int = _bone_idx[BoneSlot.HIPS]
		if hips_reset_idx >= 0:
			_skeleton.set_bone_pose_position(hips_reset_idx, _local_rest_pos[BoneSlot.HIPS])
		_hips_pos_dirty = false

	var is_procedural_sig: bool = (state == 4 and (body_morph_profile != "" or motion_style in PROCEDURAL_SIGNATURE_STYLES))
	var mocap_clip: String = "" if (is_procedural_sig or state == 11 or not is_on_floor) else _get_active_mocap_clip()
	last_used_mocap_clip = (not in_hit and mocap_clip != "" and state == 4)
	if last_used_mocap_clip:
		if _was_active_spin:
			out_wrap_yaw_on_entry = true
			_was_active_spin = false
		_last_attack_id = attack_id
		_last_attack_style = motion_style
		_last_phase = attack_phase
		_sync_mocap_attack_phase(mocap_clip, attack_phase, phase_progress, attack_progress)
		var pp_m: float = clampf(phase_progress, 0.0, 1.0)
		if attack_phase == "windup":
			out_body_pos = Vector3(0.0, 0.0, lerpf(-0.04, -0.14, pp_m))
			out_body_rot = Vector3(lerpf(-0.04, -0.12, pp_m), lerpf(-0.14, -0.34, pp_m), 0.0)
			out_body_scale = Vector3(1.05, 0.96, 1.05)
			out_blend_speed = 28.0
		elif attack_phase == "active":
			var apex_hold: float = clampf(pp_m / 0.55, 0.0, 1.0)
			out_body_pos = Vector3(0.0, 0.0, lerpf(0.06, 0.24, apex_hold))
			out_body_rot = Vector3(0.12, lerpf(-0.14, 0.24, apex_hold), 0.0)
			out_body_scale = Vector3(0.96, 1.03, 1.10)
			out_blend_speed = 36.0
			out_instant_snap = true
		elif attack_phase == "recovery":
			var rec_u: float = _recovery_snap_u(pp_m, 0.16)
			if stance_profile == "op_shanks":
				# Regal Shanks follow-through & hip-sheathe composure before returning to ready pose
				out_body_pos = Vector3(0.0, 0.0, lerpf(0.20, 0.0, rec_u))
				out_body_rot = Vector3(lerpf(0.08, 0.0, rec_u), lerpf(-0.22, 0.0, rec_u), lerpf(-0.05, 0.0, rec_u))
			else:
				out_body_pos = Vector3(0.0, 0.0, lerpf(0.20, 0.0, rec_u))
				out_body_rot = Vector3(lerpf(0.10, 0.0, rec_u), lerpf(0.20, 0.0, rec_u), 0.0)
			out_blend_speed = 26.0 if rec_u > 0.01 else 18.0
		else:
			out_blend_speed = 24.0
		# Universal Mocap HIPS Yaw Stabilizer: cancels 85-135 deg sideways/backward root-yaw baked into CMU/UAL2 clips
		# so fighters ALWAYS strike & recover cleanly facing their opponent (except intentional 360-spin moves)!
		var hips_i_m: int = _bone_idx[BoneSlot.HIPS]
		if _skeleton != null and hips_i_m >= 0 and motion_style != "spin_slash_360":
			var h_fwd: Vector3 = _skeleton.get_bone_global_pose(hips_i_m).basis.z
			var clip_yaw: float = atan2(h_fwd.x, h_fwd.z)
			var max_allow_yaw: float = 0.34 # ~19.5 deg natural combat twist
			if absf(clip_yaw) > max_allow_yaw:
				var excess_yaw: float = clip_yaw - clampf(clip_yaw, -max_allow_yaw, max_allow_yaw)
				out_body_rot.y = clampf(out_body_rot.y - excess_yaw, -PI, PI)
		if stance_profile == "lol_lux":
			out_body_scale *= Vector3(0.92, 0.97, 0.94)
		return

	if in_hit:
		if _was_active_spin:
			out_wrap_yaw_on_entry = true
			_was_active_spin = false
		_eval_hit_reaction(hit_kind, hit_progress, hit_dir, hit_intensity, anim_time)
	elif state == 4:
		_eval_attack(
			anim_time,
			attack_phase,
			attack_id,
			attack_progress,
			weapon_archetype,
			phase_progress,
			motion_style
		)
	elif state == 6 or state == 7 or state == 12:
		var g_phase: String = "windup" if (state == 6 or state == 12) else "active"
		_eval_attack(anim_time, g_phase, attack_id, 0.5, weapon_archetype, 0.5, "grab_throw")
	else:
		if _was_active_spin:
			out_wrap_yaw_on_entry = true
			_was_active_spin = false
		_eval_locomotion_and_status(anim_time, state, is_on_floor, move_speed_ratio, weapon_archetype)

	# Smoothly advance internal procedural bone states (instant snap on first frame of active strike or hit!)
	if stance_profile == "lol_lux":
		out_body_scale *= Vector3(0.92, 0.97, 0.94)
	if not in_hit and mocap_clip != "":
		return
	var bone_blend: float = 0.90 if out_instant_snap else clampf(delta * out_blend_speed, 0.0, 1.0)
	_step_bone_state(bone_blend)
	_apply_bones_to_skeleton()

func _reset_targets() -> void:
	_tgt_hips_y_offset = 0.0
	_tgt_hips = Vector3.ZERO
	_tgt_spine = Vector3.ZERO
	_tgt_head = Vector3.ZERO
	_tgt_sh_l = Vector3.ZERO
	_tgt_ua_l = Vector3.ZERO
	_tgt_fa_l = Vector3.ZERO
	_tgt_hand_l = Vector3.ZERO
	_tgt_sh_r = Vector3.ZERO
	_tgt_ua_r = Vector3.ZERO
	_tgt_fa_r = Vector3.ZERO
	_tgt_hand_r = Vector3.ZERO
	_tgt_th_l = Vector3.ZERO
	_tgt_sn_l = Vector3.ZERO
	_tgt_ft_l = Vector3.ZERO
	_tgt_th_r = Vector3.ZERO
	_tgt_sn_r = Vector3.ZERO
	_tgt_ft_r = Vector3.ZERO

	_tw_hips = 0.0
	_tw_spine = 0.0
	_tw_head = 0.0
	_tw_arm_l = 0.0
	_tw_arm_r = 0.0
	_tw_leg_l = 0.0
	_tw_leg_r = 0.0

func _eval_locomotion_and_status(
	t: float,
	state: int,
	is_on_floor: bool,
	move_speed_ratio: float,
	weapon_archetype: String
) -> void:
	out_blend_speed = 16.0
	match state:
		0: # IDLE — Naruto Storm / One Piece PW4 low-CoG asymmetric S-curve combat stances
			if not is_on_floor:
				# Crisp unmistakable mid-air jump tuck pose (Lost Saga / GetAmped readability!)
				out_body_rot = Vector3(0.18, 0.0, 0.0)
				out_body_scale = Vector3(0.95, 1.07, 0.95)
				_tgt_spine = Vector3(0.18, 0.0, 0.0)
				_tgt_ua_r = Vector3(0.0, 0.42, -0.52)
				_tgt_fa_r = Vector3(0.0, 1.25, 0.0)
				_tgt_ua_l = Vector3(0.0, -0.42, 0.52)
				_tgt_fa_l = Vector3(0.0, -1.25, 0.0)
				_tgt_th_l = Vector3(-1.05, 0.0, 0.14)
				_tgt_sn_l = Vector3(1.62, 0.0, 0.0)
				_tgt_th_r = Vector3(-0.62, 0.0, -0.14)
				_tgt_sn_r = Vector3(1.18, 0.0, 0.0)
				_tw_spine = 0.72
				_tw_arm_r = 0.78
				_tw_arm_l = 0.78
				_tw_leg_l = 0.92
				_tw_leg_r = 0.86
			else:
				_eval_combat_idle_stance(t, weapon_archetype)
		1: # MOVE
			if not is_on_floor:
				out_body_rot = Vector3(0.22, 0.0, 0.0)
				out_body_scale = Vector3(0.95, 1.07, 0.95)
				_tgt_spine = Vector3(0.20, 0.0, 0.0)
				_tgt_ua_r = Vector3(0.0, 0.36, -0.45)
				_tgt_fa_r = Vector3(0.0, 1.18, 0.0)
				_tgt_ua_l = Vector3(0.0, -0.36, 0.45)
				_tgt_fa_l = Vector3(0.0, -1.18, 0.0)
				_tgt_th_l = Vector3(-1.08, 0.0, 0.14)
				_tgt_sn_l = Vector3(1.65, 0.0, 0.0)
				_tgt_th_r = Vector3(-0.58, 0.0, -0.14)
				_tgt_sn_r = Vector3(1.15, 0.0, 0.0)
				_tw_spine = 0.72
				_tw_arm_r = 0.76
				_tw_arm_l = 0.76
				_tw_leg_l = 0.92
				_tw_leg_r = 0.86
			else:
				var spd_c: float = clampf(move_speed_ratio, 0.0, 1.35)
				out_body_rot.x = spd_c * 0.14
				out_body_pos.y = absf(sin(t * 11.5)) * 0.03 * spd_c
		2, 5: # DASH / CHASE_DASH
			out_body_rot.x = 0.30
			out_body_scale = Vector3(0.95, 0.98, 1.09)
			_tgt_spine = Vector3(0.24, 0.0, 0.0)
			_tgt_head = Vector3(-0.24, 0.0, 0.0)
			_tw_spine = 0.55
			_tw_head = 0.65
			if weapon_archetype in SWORD_ARCHETYPES:
				_tgt_ua_r = Vector3(0.10, -0.85, 0.85)
				_tgt_fa_r = Vector3(0.0, 0.25, 0.0)
				_tw_arm_r = 0.65
		3: # BRAKE
			out_body_pos.y = -0.09
			out_body_rot.x = -0.22
			_tgt_spine = Vector3(-0.20, 0.0, 0.0)
			_tw_spine = 0.55
		8: # GUARD
			out_body_pos.y = -0.10
			out_body_rot.x = 0.10
			out_body_scale = Vector3(1.05, 0.94, 1.05)
			_tgt_spine = Vector3(0.18, 0.0, 0.0)
			_tgt_ua_r = Vector3(0.0, 1.12, 0.48)
			_tgt_fa_r = Vector3(0.0, 1.68, -0.35)
			_tgt_ua_l = Vector3(0.0, -1.12, -0.48)
			_tgt_fa_l = Vector3(0.0, -1.68, 0.35)
			_tw_spine = 0.70
			_tw_arm_r = 0.92
			_tw_arm_l = 0.92
		9: # STUNNED fallback when hit timer has elapsed (feet planted upright — NEVER falls backward!)
			var wobble: float = sin(t * 24.0) * 0.08
			out_body_rot = Vector3(0.0, 0.0, wobble * 0.45)
			_tgt_spine = Vector3(-0.14, 0.0, wobble * 0.85)
			_tgt_head = Vector3(-0.20, wobble * 0.7, 0.0)
			_tw_spine = 0.65
			_tw_head = 0.75
		10: # DOWNED fallback: lying supine cleanly ON TOP of arena floor (never underground!)
			out_body_pos = Vector3(0.0, 0.04, 0.0)
			out_body_rot = Vector3(-1.26, 0.0, 0.0)
			_tgt_ua_r = Vector3(0.0, 0.15, 0.70)
			_tgt_ua_l = Vector3(0.0, -0.15, -0.70)
			_tgt_th_l = Vector3(-0.14, 0.0, 0.12)
			_tgt_sn_l = Vector3(0.28, 0.0, 0.0)
			_tgt_th_r = Vector3(-0.14, 0.0, -0.12)
			_tgt_sn_r = Vector3(0.28, 0.0, 0.0)
			_tw_arm_r = 0.60
			_tw_arm_l = 0.60
			_tw_leg_l = 0.65
			_tw_leg_r = 0.65
		11: # CHARGING (Lost Saga D꾹 — unmistakable per-body windup telegraph!)
			var vib: float = sin(t * 46.0) * 0.032
			if body_morph_profile == "body_heavy":
				# Savage Berserker D꾹: BOTH massive arms hoisted sky-high overhead, sturdy planted stance (no torpedo belly tilt)!
				out_body_pos = Vector3(vib, 0.02 + absf(sin(t * 14.0)) * 0.02, -0.06)
				out_body_rot = Vector3(-0.08, 0.0, vib * 0.6)
				out_body_scale = Vector3(1.08, 0.98, 1.08)
				_tgt_hips = Vector3(-0.06, 0.0, 0.0)
				_tgt_spine = Vector3(-0.18, 0.0, 0.0)
				_tgt_head = Vector3(0.14, 0.0, 0.0)
				_tgt_sh_r = Vector3(0.0, -0.10, -0.36)
				_tgt_ua_r = Vector3(0.0, 0.24, -1.72)
				_tgt_fa_r = Vector3(0.0, 0.58, -0.20)
				if weapon_archetype in SWORD_ARCHETYPES:
					_tgt_hand_r = Vector3(-0.42, 0.0, 0.0)
				_tgt_sh_l = Vector3(0.0, 0.10, 0.36)
				_tgt_ua_l = Vector3(0.0, -0.24, 1.72)
				_tgt_fa_l = Vector3(0.0, -0.58, 0.20)
				_tgt_th_l = Vector3(-0.46, 0.0, 0.20)
				_tgt_sn_l = Vector3(0.84, 0.0, 0.0)
				_tgt_ft_l = Vector3(-0.32, 0.0, 0.0)
				_tgt_th_r = Vector3(-0.36, 0.0, -0.20)
				_tgt_sn_r = Vector3(0.70, 0.0, 0.0)
				_tgt_ft_r = Vector3(-0.28, 0.0, 0.0)
				_tw_hips = 0.92
				_tw_spine = 0.98
				_tw_head = 0.92
				_tw_arm_r = 0.99
				_tw_arm_l = 0.99
				_tw_leg_l = 0.88
				_tw_leg_r = 0.88
			elif body_morph_profile == "body_balanced":
				# UFC Balanced D꾹: Right hammer-arm hoisted high overhead, left hand aimed at floor — screams Ground-Bounce Slam!
				out_body_pos = Vector3(vib * 0.8, 0.01, -0.06)
				out_body_rot = Vector3(-0.14, -0.24, 0.0)
				out_body_scale = Vector3(1.06, 0.96, 1.06)
				_tgt_hips = Vector3(-0.08, -0.22, 0.0)
				_tgt_spine = Vector3(-0.28, -0.34, 0.0)
				_tgt_head = Vector3(0.14, 0.44, 0.0)
				_tgt_sh_r = Vector3(0.0, -0.08, -0.34)
				_tgt_ua_r = Vector3(0.0, 0.28, -1.62)
				_tgt_fa_r = Vector3(0.0, 0.42, -0.18)
				_tgt_ua_l = Vector3(0.0, -1.18, -0.38)
				_tgt_fa_l = Vector3(0.0, -0.45, 0.0)
				_tgt_th_l = Vector3(-0.44, 0.0, 0.14)
				_tgt_sn_l = Vector3(0.80, 0.0, 0.0)
				_tgt_th_r = Vector3(0.24, 0.0, -0.14)
				_tgt_sn_r = Vector3(0.46, 0.0, 0.0)
				_tw_hips = 0.88
				_tw_spine = 0.96
				_tw_head = 0.90
				_tw_arm_r = 0.98
				_tw_arm_l = 0.92
				_tw_leg_l = 0.84
				_tw_leg_r = 0.84
			elif body_morph_profile == "body_agile":
				# Agile D꾹: Deep spring-loaded crouch coil with right kick-leg cocked — screams Aqua Rising Launch!
				out_body_pos = Vector3(vib * 0.6, -0.12, -0.08)
				out_body_rot = Vector3(0.22, -0.32, 0.0)
				out_body_scale = Vector3(1.12, 0.84, 1.10)
				_tgt_hips = Vector3(0.22, -0.28, 0.0)
				_tgt_spine = Vector3(0.40, -0.44, 0.0)
				_tgt_head = Vector3(-0.34, 0.56, 0.0)
				_tgt_ua_r = Vector3(0.0, -0.32, 0.98)
				_tgt_fa_r = Vector3(0.0, 1.55, 0.0)
				_tgt_ua_l = Vector3(0.0, -1.12, -0.42)
				_tgt_fa_l = Vector3(0.0, -1.45, 0.0)
				_tgt_th_l = Vector3(-0.82, 0.0, 0.14)
				_tgt_sn_l = Vector3(1.48, 0.0, 0.0)
				_tgt_ft_l = Vector3(-0.56, 0.0, 0.0)
				_tgt_th_r = Vector3(-0.68, 0.0, -0.18)
				_tgt_sn_r = Vector3(1.38, 0.0, 0.0)
				_tgt_ft_r = Vector3(-0.48, 0.0, 0.0)
				_tw_hips = 0.92
				_tw_spine = 0.96
				_tw_head = 0.92
				_tw_arm_r = 0.94
				_tw_arm_l = 0.94
				_tw_leg_l = 0.94
				_tw_leg_r = 0.94
			else:
				out_body_pos = Vector3(vib, -0.14, 0.0)
				out_body_rot.x = 0.16
				out_body_scale = Vector3(1.08, 0.89, 1.08)
				_tgt_spine = Vector3(0.22, -0.35, 0.0)
				_tgt_ua_r = Vector3(0.0, -0.35, 0.85)
				_tgt_fa_r = Vector3(0.0, 1.55, 0.0)
				_tgt_ua_l = Vector3(0.0, -0.95, -0.55)
				_tgt_fa_l = Vector3(0.0, -1.35, 0.0)
				_tgt_th_l = Vector3(-0.48, 0.0, 0.14)
				_tgt_sn_l = Vector3(0.88, 0.0, 0.0)
				_tgt_th_r = Vector3(-0.48, 0.0, -0.14)
				_tgt_sn_r = Vector3(0.88, 0.0, 0.0)
				_tw_spine = 0.85
				_tw_arm_r = 0.90
				_tw_arm_l = 0.90
				_tw_leg_l = 0.75
				_tw_leg_r = 0.75
		14: # WAKEUP_ROLL
			out_body_pos.y = -0.16
			out_body_scale = Vector3(1.06, 0.86, 1.06)
		15: # AIMING
			out_body_pos.y = -0.06
			out_body_rot.x = 0.10
			_tgt_spine = Vector3(0.12, 0.34, 0.0)
			_tgt_head = Vector3(-0.08, -0.30, 0.0)
			_tgt_ua_r = Vector3(0.0, 1.48, 0.08)
			_tgt_fa_r = Vector3(0.0, 0.20, 0.0)
			_tgt_ua_l = Vector3(0.0, -0.95, -0.55)
			_tgt_fa_l = Vector3(0.0, -1.45, 0.0)
			_tw_spine = 0.72
			_tw_head = 0.75
			_tw_arm_r = 0.88
			_tw_arm_l = 0.72

func _resolve_idle_stance_profile() -> String:
	if stance_profile != "":
		return stance_profile
	if _acc_head_attach == null or not is_instance_valid(_acc_head_attach) or not _acc_head_attach.visible:
		return ""
	var cnt: int = mini(_acc_head_attach.get_child_count(), 2)
	for i in cnt:
		var cname: StringName = _acc_head_attach.get_child(i).name
		if cname == &"LuffyStrawHat":
			return "op_luffy"
		if cname == &"ZoroBandana":
			return "op_zoro"
		if cname == &"AceCowboyHat":
			return "op_ace"
		if cname == &"AokijiCurlyHair":
			return "op_aokiji"
		if cname == &"NarutoSageHair":
			return "naruto_naruto"
		if cname == &"SasukeUchihaHair":
			return "naruto_sasuke"
	return ""

func _eval_combat_idle_stance(t: float, weapon_archetype: String) -> void:
	var br: float = sin(t * 3.1)
	var br_sub: float = sin(t * 3.1 + 0.7)
	out_blend_speed = 12.0

	match _resolve_idle_stance_profile():
		"lol_zed":
			# Naruto Storm Shinobi Assassin Crouch: low CoG, sharp S-curve twist, claws tucked in silhouette
			out_body_pos = Vector3(0.0, -0.004 + br * 0.006, 0.0)
			out_body_rot = Vector3(0.08, 0.0, 0.0)
			_tgt_hips = Vector3(0.06, -0.22, 0.0)
			_tgt_spine = Vector3(0.22 + br * 0.025, -0.34, 0.0)
			_tgt_head = Vector3(-0.22, 0.50, 0.0)
			# Lead left arm (+X) raised across chest guard; rear right arm (-X) coiled low & back
			_tgt_sh_l = Vector3(0.0, -0.08, 0.06)
			_tgt_ua_l = Vector3(0.15, -0.96, -0.82 + br_sub * 0.03)
			_tgt_fa_l = Vector3(0.0, -1.62, 0.0)
			_tgt_hand_l = Vector3(0.12, -0.22, -0.15)
			_tgt_sh_r = Vector3(0.0, -0.10, -0.05)
			_tgt_ua_r = Vector3(0.28, -0.52, 0.98 - br_sub * 0.03)
			_tgt_fa_r = Vector3(0.0, 0.72, 0.0)
			_tgt_hand_r = Vector3(-0.14, 0.14, 0.12)
			# Staggered shinobi wide stance with boots grounded at y=0
			_tgt_th_l = Vector3(-0.32, 0.14, 0.12)
			_tgt_sn_l = Vector3(0.52, 0.0, 0.0)
			_tgt_ft_l = Vector3(-0.18, 0.0, 0.0)
			_tgt_th_r = Vector3(0.20, -0.28, -0.14)
			_tgt_sn_r = Vector3(0.34, 0.0, 0.0)
			_tgt_ft_r = Vector3(-0.16, 0.0, 0.0)
			_tw_hips = 0.88
			_tw_spine = 0.92
			_tw_head = 0.92
			_tw_arm_l = 0.96
			_tw_arm_r = 0.96
			_tw_leg_l = 0.90
			_tw_leg_r = 0.90

		"lol_leesin":
			# Naruto Might Guy / Rock Lee Dragon Fist Kung-Fu Stance: lead crane/tiger check, rear fist chambered
			out_body_pos = Vector3(0.0, -0.005 + br * 0.006, 0.0)
			_tgt_hips = Vector3(0.03, 0.24, 0.0)
			_tgt_spine = Vector3(0.09 + br * 0.02, 0.34, 0.0)
			_tgt_head = Vector3(-0.08, -0.52, 0.0)
			# Lead left arm (+X) extended forward in poised martial guard
			_tgt_sh_l = Vector3(0.0, -0.12, 0.04)
			_tgt_ua_l = Vector3(0.0, -1.04, -0.62 + br_sub * 0.03)
			_tgt_fa_l = Vector3(0.0, -0.92, 0.0)
			# Rear right fist (-X) cocked firmly near ribs/chest
			_tgt_sh_r = Vector3(0.0, -0.12, -0.05)
			_tgt_ua_r = Vector3(0.0, 0.36, 0.96 - br_sub * 0.03)
			_tgt_fa_r = Vector3(0.0, 1.88, 0.0)
			# Wide athletic kung-fu bow-horse stance with boots grounded at y=0
			_tgt_th_l = Vector3(-0.30, 0.16, 0.12)
			_tgt_sn_l = Vector3(0.48, 0.0, 0.0)
			_tgt_ft_l = Vector3(-0.16, 0.0, 0.0)
			_tgt_th_r = Vector3(0.20, -0.30, -0.14)
			_tgt_sn_r = Vector3(0.32, 0.0, 0.0)
			_tgt_ft_r = Vector3(-0.16, 0.0, 0.0)
			_tw_hips = 0.88
			_tw_spine = 0.90
			_tw_head = 0.90
			_tw_arm_l = 0.95
			_tw_arm_r = 0.95
			_tw_leg_l = 0.90
			_tw_leg_r = 0.90

		"lol_yasuo":
			# One Piece Zoro / Iaido Ronin Wind Stance: left-lead coil so katana sweeps behind right hip cleanly inside own silhouette!
			out_body_pos = Vector3(0.0, 0.0 + br * 0.005, 0.0)
			_tgt_hips = Vector3(0.03, 0.24, 0.0)
			_tgt_spine = Vector3(0.11 + br * 0.02, 0.30, 0.0)
			_tgt_head = Vector3(-0.09, -0.46, 0.0)
			# Right sword arm (-X) drawn back-low at hip (-Z) pointing blade back-down cleanly behind own stance
			_tgt_sh_r = Vector3(0.0, -0.14, -0.06)
			_tgt_ua_r = Vector3(0.24, -0.58, 0.96 + br_sub * 0.025)
			_tgt_fa_r = Vector3(0.0, 0.72, 0.0)
			_tgt_hand_r = Vector3(0.28, -0.18, 0.10)
			# Left forearm (+X) raised diagonally in front as wind-guard poise
			_tgt_sh_l = Vector3(0.0, -0.08, 0.05)
			_tgt_ua_l = Vector3(0.0, -0.98, -0.72 - br_sub * 0.025)
			_tgt_fa_l = Vector3(0.0, -1.35, 0.0)
			# Poised staggered ronin stance with boots grounded at y=0
			_tgt_th_l = Vector3(-0.28, 0.14, 0.10)
			_tgt_sn_l = Vector3(0.44, 0.0, 0.0)
			_tgt_ft_l = Vector3(-0.15, 0.0, 0.0)
			_tgt_th_r = Vector3(0.18, -0.26, -0.12)
			_tgt_sn_r = Vector3(0.30, 0.0, 0.0)
			_tgt_ft_r = Vector3(-0.15, 0.0, 0.0)
			_tw_hips = 0.88
			_tw_spine = 0.90
			_tw_head = 0.90
			_tw_arm_l = 0.94
			_tw_arm_r = 0.96
			_tw_leg_l = 0.90
			_tw_leg_r = 0.90

		"lol_lux":
			# Demacian Light-Mage Heroine Stance: upright poise, staff held at graceful ~28-deg forward diagonal
			out_body_pos = Vector3(0.0, 0.0 + br * 0.005, 0.0)
			_tgt_hips = Vector3(0.0, 0.18, 0.0)
			_tgt_spine = Vector3(0.02 + br * 0.015, 0.18, 0.0)
			_tgt_head = Vector3(-0.02, -0.32, 0.0)
			# Right arm (-X) holds Demacian Staff tilted forward-outward so crystal glows neatly beside shoulder
			_tgt_sh_r = Vector3(0.0, 0.08, -0.04)
			_tgt_ua_r = Vector3(-0.14, 0.68, 0.72 + br_sub * 0.02)
			_tgt_fa_r = Vector3(0.0, 1.18, 0.0)
			_tgt_hand_r = Vector3(-0.42, 0.08, -0.18)
			# Left hand poised gracefully near chest/waist
			_tgt_sh_l = Vector3(0.0, -0.04, 0.04)
			_tgt_ua_l = Vector3(0.0, -0.62, -0.96 - br_sub * 0.02)
			_tgt_fa_l = Vector3(0.0, -1.42, 0.0)
			# Graceful staggered mage stance (zero wide frog squat, soles grounded!)
			_tgt_th_l = Vector3(-0.14, 0.08, 0.06)
			_tgt_sn_l = Vector3(0.22, 0.0, 0.0)
			_tgt_ft_l = Vector3(-0.08, 0.0, 0.0)
			_tgt_th_r = Vector3(0.10, -0.18, -0.08)
			_tgt_sn_r = Vector3(0.16, 0.0, 0.0)
			_tgt_ft_r = Vector3(-0.08, 0.0, 0.0)
			_tw_hips = 0.86
			_tw_spine = 0.88
			_tw_head = 0.90
			_tw_arm_l = 0.92
			_tw_arm_r = 0.96
			_tw_leg_l = 0.90
			_tw_leg_r = 0.90

		"op_luffy":
			# One Piece Gear 2 Pirate Captain Crouch: agile forward lean, rear right fist chambered, lead left check
			out_body_pos = Vector3(0.0, -0.008 + br * 0.006, 0.0)
			out_body_rot = Vector3(0.06, 0.0, 0.0)
			_tgt_hips = Vector3(0.06, -0.22, 0.0)
			_tgt_spine = Vector3(0.22 + br * 0.025, -0.28, 0.0)
			_tgt_head = Vector3(-0.24, 0.48, 0.0)
			_tgt_sh_r = Vector3(0.0, -0.08, -0.04)
			_tgt_ua_r = Vector3(0.14, -0.28, 1.02 - br_sub * 0.03)
			_tgt_fa_r = Vector3(0.0, 1.45, 0.0)
			_tgt_sh_l = Vector3(0.0, -0.10, 0.05)
			_tgt_ua_l = Vector3(0.0, -1.08, -0.74 + br_sub * 0.03)
			_tgt_fa_l = Vector3(0.0, -0.72, 0.0)
			_tgt_th_l = Vector3(-0.34, 0.14, 0.12)
			_tgt_sn_l = Vector3(0.54, 0.0, 0.0)
			_tgt_ft_l = Vector3(-0.22, 0.0, 0.0)
			_tgt_th_r = Vector3(0.20, -0.26, -0.14)
			_tgt_sn_r = Vector3(0.34, 0.0, 0.0)
			_tgt_ft_r = Vector3(-0.48, 0.0, 0.0)
			_tw_hips = 0.88
			_tw_spine = 0.92
			_tw_head = 0.92
			_tw_arm_l = 0.95
			_tw_arm_r = 0.95
			_tw_leg_l = 0.90
			_tw_leg_r = 0.90

		"op_zoro":
			# Santoryu 3-Sword Style Stance: left-lead coil, Enma swept cleanly back-right, Kitetsu poised forward-left
			out_body_pos = Vector3(0.0, -0.002 + br * 0.005, 0.0)
			_tgt_hips = Vector3(0.04, 0.26, 0.0)
			_tgt_spine = Vector3(0.12 + br * 0.02, 0.34, 0.0)
			_tgt_head = Vector3(-0.10, -0.56, 0.0)
			_tgt_sh_r = Vector3(0.0, -0.14, -0.05)
			_tgt_ua_r = Vector3(0.26, -0.74, 0.90 + br_sub * 0.02)
			_tgt_fa_r = Vector3(0.0, 0.42, 0.0)
			_tgt_hand_r = Vector3(0.14, -0.34, -0.10)
			_tgt_sh_l = Vector3(0.0, -0.10, 0.04)
			_tgt_ua_l = Vector3(0.04, -0.96, -0.82 - br_sub * 0.02)
			_tgt_fa_l = Vector3(0.0, -0.62, 0.0)
			_tgt_hand_l = Vector3(-0.18, 0.18, -0.12)
			_tgt_th_l = Vector3(-0.30, 0.14, 0.11)
			_tgt_sn_l = Vector3(0.48, 0.0, 0.0)
			_tgt_ft_l = Vector3(-0.16, 0.0, 0.0)
			_tgt_th_r = Vector3(0.18, -0.26, -0.12)
			_tgt_sn_r = Vector3(0.30, 0.0, 0.0)
			_tgt_ft_r = Vector3(-0.14, 0.0, 0.0)
			_tw_hips = 0.88
			_tw_spine = 0.90
			_tw_head = 0.92
			_tw_arm_l = 0.95
			_tw_arm_r = 0.96
			_tw_leg_l = 0.90
			_tw_leg_r = 0.90

		"op_ace":
			# Fire Fist Swagger Flame Guard: relaxed asymmetrical chest lean, left flame palm forward check, right Hiken cocked low
			out_body_pos = Vector3(0.0, -0.002 + br * 0.005, 0.0)
			_tgt_hips = Vector3(0.02, -0.20, 0.0)
			_tgt_spine = Vector3(0.05 + br * 0.02, -0.24, -0.04)
			_tgt_head = Vector3(-0.04, 0.42, 0.03)
			_tgt_sh_l = Vector3(0.0, -0.10, 0.04)
			_tgt_ua_l = Vector3(0.0, -1.06, -0.62 + br_sub * 0.025)
			_tgt_fa_l = Vector3(0.0, -1.02, 0.0)
			_tgt_sh_r = Vector3(0.0, -0.08, -0.04)
			_tgt_ua_r = Vector3(0.08, -0.14, 1.04 - br_sub * 0.025)
			_tgt_fa_r = Vector3(0.0, 1.38, 0.0)
			_tgt_th_l = Vector3(-0.22, 0.12, 0.10)
			_tgt_sn_l = Vector3(0.36, 0.0, 0.0)
			_tgt_ft_l = Vector3(-0.13, 0.0, 0.0)
			_tgt_th_r = Vector3(0.14, -0.20, -0.11)
			_tgt_sn_r = Vector3(0.24, 0.0, 0.0)
			_tgt_ft_r = Vector3(-0.12, 0.0, 0.0)
			_tw_hips = 0.86
			_tw_spine = 0.88
			_tw_head = 0.90
			_tw_arm_l = 0.94
			_tw_arm_r = 0.94
			_tw_leg_l = 0.88
			_tw_leg_r = 0.88

		"op_aokiji":
			# Admiral Kuzan Lazy-Cool Stance: tall slouched lean, Ice Saber relaxed low-diagonal beside right leg, left frost poise
			out_body_pos = Vector3(0.0, 0.0 + br * 0.004, 0.0)
			_tgt_hips = Vector3(0.0, 0.20, 0.0)
			_tgt_spine = Vector3(-0.03 + br * 0.015, 0.22, 0.05)
			_tgt_head = Vector3(0.04, -0.40, -0.03)
			_tgt_sh_r = Vector3(0.0, 0.04, -0.04)
			_tgt_ua_r = Vector3(0.14, 0.18, 1.04 + br_sub * 0.02)
			_tgt_fa_r = Vector3(0.0, 0.58, 0.0)
			_tgt_hand_r = Vector3(-0.22, -0.24, 0.10)
			_tgt_sh_l = Vector3(0.0, -0.04, 0.04)
			_tgt_ua_l = Vector3(0.0, -0.48, -0.96 - br_sub * 0.02)
			_tgt_fa_l = Vector3(0.0, -1.62, 0.0)
			_tgt_th_l = Vector3(-0.16, 0.08, 0.08)
			_tgt_sn_l = Vector3(0.26, 0.0, 0.0)
			_tgt_ft_l = Vector3(-0.10, 0.0, 0.0)
			_tgt_th_r = Vector3(0.12, -0.18, -0.09)
			_tgt_sn_r = Vector3(0.18, 0.0, 0.0)
			_tgt_ft_r = Vector3(-0.09, 0.0, 0.0)
			_tw_hips = 0.86
			_tw_spine = 0.88
			_tw_head = 0.90
			_tw_arm_l = 0.92
			_tw_arm_r = 0.95
			_tw_leg_l = 0.88
			_tw_leg_r = 0.88

		"naruto_naruto":
			# Shippuden Rasengan-Charge Shinobi Crouch: forward CoG lunge, Rasengan clear at right hip, left arm forward check
			out_body_pos = Vector3(0.0, -0.008 + br * 0.006, 0.0)
			_tgt_hips = Vector3(0.06, -0.24, 0.0)
			_tgt_spine = Vector3(0.22 + br * 0.025, -0.32, 0.0)
			_tgt_head = Vector3(-0.22, 0.52, 0.0)
			_tgt_sh_r = Vector3(0.0, 0.06, -0.04)
			_tgt_ua_r = Vector3(0.12, 0.52, 0.88 - br_sub * 0.025)
			_tgt_fa_r = Vector3(0.0, 1.24, 0.0)
			_tgt_hand_r = Vector3(0.0, -0.15, 0.0)
			_tgt_sh_l = Vector3(0.0, -0.10, 0.05)
			_tgt_ua_l = Vector3(0.0, -1.04, -0.70 + br_sub * 0.025)
			_tgt_fa_l = Vector3(0.0, -0.78, 0.0)
			_tgt_th_l = Vector3(-0.34, 0.14, 0.12)
			_tgt_sn_l = Vector3(0.54, 0.0, 0.0)
			_tgt_ft_l = Vector3(-0.18, 0.0, 0.0)
			_tgt_th_r = Vector3(0.22, -0.28, -0.14)
			_tgt_sn_r = Vector3(0.36, 0.0, 0.0)
			_tgt_ft_r = Vector3(-0.16, 0.0, 0.0)
			_tw_hips = 0.88
			_tw_spine = 0.92
			_tw_head = 0.92
			_tw_arm_l = 0.95
			_tw_arm_r = 0.96
			_tw_leg_l = 0.90
			_tw_leg_r = 0.90

		"naruto_sasuke":
			# Shippuden Uchiha Reverse/Low Kusanagi & Chidori Predator Poise: Kusanagi swept back low, Chidori dropped beside knee
			out_body_pos = Vector3(0.0, -0.003 + br * 0.005, 0.0)
			_tgt_hips = Vector3(0.04, 0.28, 0.0)
			_tgt_spine = Vector3(0.14 + br * 0.02, 0.34, 0.0)
			_tgt_head = Vector3(-0.14, -0.58, 0.0)
			_tgt_sh_r = Vector3(0.0, -0.14, -0.05)
			_tgt_ua_r = Vector3(0.24, -0.52, 0.98 + br_sub * 0.02)
			_tgt_fa_r = Vector3(0.0, 0.58, 0.0)
			_tgt_hand_r = Vector3(0.32, -0.22, 0.10)
			_tgt_sh_l = Vector3(0.0, -0.08, 0.04)
			_tgt_ua_l = Vector3(0.12, -0.82, -0.96 - br_sub * 0.02)
			_tgt_fa_l = Vector3(0.0, -0.62, 0.0)
			_tgt_th_l = Vector3(-0.30, 0.14, 0.11)
			_tgt_sn_l = Vector3(0.46, 0.0, 0.0)
			_tgt_ft_l = Vector3(-0.15, 0.0, 0.0)
			_tgt_th_r = Vector3(0.18, -0.26, -0.12)
			_tgt_sn_r = Vector3(0.30, 0.0, 0.0)
			_tgt_ft_r = Vector3(-0.14, 0.0, 0.0)
			_tw_hips = 0.88
			_tw_spine = 0.92
			_tw_head = 0.92
			_tw_arm_l = 0.95
			_tw_arm_r = 0.96
			_tw_leg_l = 0.90
			_tw_leg_r = 0.90

		"op_kaido":
			# Yonko Emperor Heavy Kanabo Shoulder-Rest Stance: broad intimidating chest + Hassaikai swung over right shoulder
			out_body_pos = Vector3(0.0, -0.014 + br * 0.008, 0.0)
			_tgt_hips = Vector3(0.04, 0.22, 0.0)
			_tgt_spine = Vector3(0.10 + br * 0.025, 0.28, 0.0)
			_tgt_head = Vector3(-0.08, -0.44, 0.0)
			_tgt_sh_r = Vector3(0.0, -0.10, -0.05)
			_tgt_ua_r = Vector3(0.16, 0.28, 1.08 + br_sub * 0.02)
			_tgt_fa_r = Vector3(0.0, 1.92, 0.0)
			_tgt_hand_r = Vector3(0.18, -0.22, 0.08)
			_tgt_sh_l = Vector3(0.0, -0.06, 0.04)
			_tgt_ua_l = Vector3(0.0, -0.78, -0.82 - br_sub * 0.02)
			_tgt_fa_l = Vector3(0.0, -1.12, 0.0)
			_tgt_th_l = Vector3(-0.30, 0.14, 0.14)
			_tgt_sn_l = Vector3(0.48, 0.0, 0.0)
			_tgt_ft_l = Vector3(-0.16, 0.0, 0.0)
			_tgt_th_r = Vector3(0.20, -0.26, -0.16)
			_tgt_sn_r = Vector3(0.32, 0.0, 0.0)
			_tgt_ft_r = Vector3(-0.14, 0.0, 0.0)
			_tw_hips = 0.88
			_tw_spine = 0.90
			_tw_head = 0.90
			_tw_arm_l = 0.92
			_tw_arm_r = 0.95
			_tw_leg_l = 0.90
			_tw_leg_r = 0.90

		"op_law":
			# Surgeon of Death Kikoku Shoulder-Rest Stance: calm oblique torso, Kikoku nodachi balanced over right shoulder
			out_body_pos = Vector3(0.0, -0.004 + br * 0.005, 0.0)
			_tgt_hips = Vector3(0.02, 0.22, 0.0)
			_tgt_spine = Vector3(0.04 + br * 0.015, 0.28, 0.0)
			_tgt_head = Vector3(-0.04, -0.46, 0.0)
			_tgt_sh_r = Vector3(0.0, -0.08, -0.04)
			_tgt_ua_r = Vector3(0.10, 0.34, 1.02 + br_sub * 0.02)
			_tgt_fa_r = Vector3(0.0, 1.88, 0.0)
			_tgt_hand_r = Vector3(-0.12, -0.18, 0.08)
			_tgt_sh_l = Vector3(0.0, -0.06, 0.04)
			_tgt_ua_l = Vector3(0.0, -0.52, -1.04 - br_sub * 0.02)
			_tgt_fa_l = Vector3(0.0, -0.82, 0.0)
			_tgt_th_l = Vector3(-0.22, 0.12, 0.09)
			_tgt_sn_l = Vector3(0.36, 0.0, 0.0)
			_tgt_ft_l = Vector3(-0.12, 0.0, 0.0)
			_tgt_th_r = Vector3(0.14, -0.22, -0.10)
			_tgt_sn_r = Vector3(0.24, 0.0, 0.0)
			_tgt_ft_r = Vector3(-0.12, 0.0, 0.0)
			_tw_hips = 0.86
			_tw_spine = 0.88
			_tw_head = 0.90
			_tw_arm_l = 0.92
			_tw_arm_r = 0.95
			_tw_leg_l = 0.88
			_tw_leg_r = 0.88

		"op_shanks":
			# Red-Haired Emperor One-Arm Iaido Draw Stance: calm upright poise, left arm tucked, right hand ready on Gryphon hilt
			out_body_pos = Vector3(0.0, 0.0 + br * 0.005, 0.0)
			_tgt_hips = Vector3(0.02, 0.24, 0.0)
			_tgt_spine = Vector3(0.04 + br * 0.015, 0.32, 0.0)
			_tgt_head = Vector3(-0.04, -0.50, 0.0)
			_tgt_sh_r = Vector3(0.0, -0.12, -0.05)
			_tgt_ua_r = Vector3(0.22, -0.46, 0.94 + br_sub * 0.02)
			_tgt_fa_r = Vector3(0.0, 0.88, 0.0)
			_tgt_hand_r = Vector3(0.26, -0.18, 0.10)
			_tgt_sh_l = Vector3(0.0, 0.02, 0.04)
			_tgt_ua_l = Vector3(0.0, -0.32, -1.16)
			_tgt_fa_l = Vector3(0.0, -1.72, 0.0)
			_tgt_th_l = Vector3(-0.20, 0.12, 0.09)
			_tgt_sn_l = Vector3(0.32, 0.0, 0.0)
			_tgt_ft_l = Vector3(-0.11, 0.0, 0.0)
			_tgt_th_r = Vector3(0.14, -0.22, -0.10)
			_tgt_sn_r = Vector3(0.22, 0.0, 0.0)
			_tgt_ft_r = Vector3(-0.11, 0.0, 0.0)
			_tw_hips = 0.86
			_tw_spine = 0.90
			_tw_head = 0.92
			_tw_arm_l = 0.94
			_tw_arm_r = 0.96
			_tw_leg_l = 0.88
			_tw_leg_r = 0.88

		_:
			# Upgraded Naruto/One Piece base combat stances for all other archetypes
			out_body_pos = Vector3(0.0, -0.012 + br * 0.006, 0.0)
			_tgt_hips = Vector3(0.02, 0.16, 0.0)
			_tgt_spine = Vector3(0.07 + br * 0.02, 0.22, 0.0)
			_tgt_head = Vector3(-0.06, -0.34, 0.0)
			_tgt_th_l = Vector3(-0.24, 0.12, 0.09)
			_tgt_sn_l = Vector3(0.40, 0.0, 0.0)
			_tgt_ft_l = Vector3(-0.14, 0.0, 0.0)
			_tgt_th_r = Vector3(0.16, -0.22, -0.10)
			_tgt_sn_r = Vector3(0.28, 0.0, 0.0)
			_tgt_ft_r = Vector3(-0.14, 0.0, 0.0)
			if weapon_archetype == "dual_sword":
				_tgt_ua_l = Vector3(0.0, -0.82, -0.86 + br_sub * 0.025)
				_tgt_fa_l = Vector3(0.0, -1.35, 0.0)
				_tgt_ua_r = Vector3(0.18, -0.25, 0.96 - br_sub * 0.025)
				_tgt_fa_r = Vector3(0.0, 0.95, 0.0)
			elif weapon_archetype == "sword":
				_tgt_ua_r = Vector3(0.18, 0.28, 1.02 + br_sub * 0.025)
				_tgt_fa_r = Vector3(0.0, 0.85, 0.0)
				_tgt_hand_r = Vector3(-0.15, -0.22, 0.10)
				_tgt_ua_l = Vector3(0.0, -0.78, -0.88 - br_sub * 0.025)
				_tgt_fa_l = Vector3(0.0, -1.42, 0.0)
			elif weapon_archetype == "heavy":
				_tgt_ua_r = Vector3(-0.18, 0.65, 0.78 + br_sub * 0.02)
				_tgt_fa_r = Vector3(0.0, 1.38, 0.0)
				_tgt_hand_r = Vector3(-0.65, 0.10, -0.10)
				_tgt_ua_l = Vector3(0.0, -0.68, -0.92 - br_sub * 0.02)
				_tgt_fa_l = Vector3(0.0, -1.38, 0.0)
			else:
				_tgt_ua_l = Vector3(0.0, -0.96, -0.66 + br_sub * 0.025)
				_tgt_fa_l = Vector3(0.0, -1.12, 0.0)
				_tgt_ua_r = Vector3(0.0, 0.42, 0.92 - br_sub * 0.025)
				_tgt_fa_r = Vector3(0.0, 1.78, 0.0)
			_tw_hips = 0.80
			_tw_spine = 0.84
			_tw_head = 0.86
			_tw_arm_l = 0.88
			_tw_arm_r = 0.88
			_tw_leg_l = 0.82
			_tw_leg_r = 0.82

func _eval_hit_reaction(
	kind: String,
	progress: float,
	dir: Vector3,
	intensity: float,
	t: float
) -> void:
	var amp: float = clampf(intensity, 0.4, 2.0)
	var d: Vector3 = dir.normalized() if dir.length_squared() > 0.001 else Vector3(0.0, 0.0, -1.0)
	if _hit_snap_pending:
		out_instant_snap = true
		_hit_snap_pending = false
	out_blend_speed = 36.0

	var impulse: float = sin(clampf(progress, 0.0, 1.0) * PI)
	var shake_x: float = sin(t * 72.0) * 0.022 * clampf(1.0 - progress * 2.4, 0.0, 1.0)
	var hit_side: float = (-1.0 if d.x > 0.18 else (1.0 if d.x < -0.18 else _hit_alt_sign))

	match kind:
		"light":
			# Contract HIT-02: Authentic in-place jab/head flinch!
			# Feet planted, crisp head & upper-shoulder snap back, compact bent defensive boxing arms (NO cheering overhead arm, NO full-body backbend!)
			var whiplash: float = clampf((1.0 if progress < 0.36 else lerpf(1.0, 0.25, (progress - 0.36) / 0.64)) * minf(amp, 1.15), 0.0, 1.15)
			out_body_pos = Vector3(d.x * 0.05 * whiplash + shake_x * 0.7, 0.0, -0.08 * whiplash)
			out_body_rot = Vector3(-0.08 * whiplash, -0.14 * hit_side * whiplash, -0.04 * hit_side * whiplash)
			out_body_scale = Vector3(1.0 + 0.04 * whiplash, 1.0 - 0.04 * whiplash, 1.0 + 0.04 * whiplash)
			_tgt_hips_y_offset = -0.025 * whiplash
			_tgt_hips = Vector3(-0.03 * whiplash, -0.08 * hit_side * whiplash, 0.03 * hit_side * whiplash)
			_tgt_spine = Vector3(-0.18 * whiplash, 0.26 * hit_side * whiplash, -0.08 * hit_side * whiplash)
			_tgt_head = Vector3(-0.34 * whiplash, 0.34 * hit_side * whiplash, 0.14 * hit_side * whiplash)
			# Compact bent boxing-guard recoil arms near chest/jaw (NEVER flung straight up overhead!)
			_tgt_sh_r = Vector3(0.0, -0.08, 0.06)
			_tgt_ua_r = Vector3(0.16, 0.42, 0.62)
			_tgt_fa_r = Vector3(0.0, 1.62, 0.0)
			_tgt_sh_l = Vector3(0.0, 0.08, -0.06)
			_tgt_ua_l = Vector3(0.16, -0.46, -0.62)
			_tgt_fa_l = Vector3(0.0, -1.62, 0.0)
			# Grounded planted feet with subtle knee absorption
			_tgt_th_l = Vector3(-0.18 * whiplash, 0.0, 0.10)
			_tgt_sn_l = Vector3(0.34 * whiplash, 0.0, 0.0)
			_tgt_ft_l = Vector3(-0.16 * whiplash, 0.0, 0.0)
			_tgt_th_r = Vector3(-0.14 * whiplash, 0.0, -0.10)
			_tgt_sn_r = Vector3(0.28 * whiplash, 0.0, 0.0)
			_tgt_ft_r = Vector3(-0.14 * whiplash, 0.0, 0.0)
			out_leg_ik_l = LEG_PLANT
			out_leg_ik_r = LEG_PLANT
			out_leg_ik_w = 0.90
			_tw_hips = 0.84
			_tw_spine = 0.94
			_tw_head = 0.98
			_tw_arm_r = 0.90
			_tw_arm_l = 0.90
			_tw_leg_l = 0.76
			_tw_leg_r = 0.76

		"body_crumple":
			# Contract HIT-02/03: Standing Abdominal Gut-Fold + Visible Knee Buckle (복부 접힘·배 감싸기·무릎 힘 풀림)!
			# Both feet stay planted; knees buckle forward while upper torso folds deeply around midsection!
			var b_rise: float = clampf(0.88 + progress * 1.8, 0.0, 1.0)
			var b_tail: float = clampf(1.0 - maxf(0.0, progress - 0.50) / 0.50, 0.42, 1.0)
			var fold_b: float = b_rise * b_tail * clampf(amp, 0.92, 1.20)
			out_body_pos = Vector3(d.x * 0.05 * fold_b + shake_x * 0.7, -0.07 * fold_b, -0.10 * fold_b)
			out_body_rot = Vector3(0.06 * fold_b, -0.10 * fold_b, -0.04 * fold_b)
			out_body_scale = Vector3(1.0 + 0.07 * fold_b, 1.0 - 0.08 * fold_b, 1.0 + 0.07 * fold_b)
			_tgt_hips_y_offset = -0.16 * fold_b
			_tgt_hips = Vector3(0.08 * fold_b, -0.08 * fold_b, 0.0)
			_tgt_spine = Vector3(0.68 * fold_b, -0.16 * fold_b, -0.06 * fold_b)
			_tgt_head = Vector3(0.24 * fold_b, 0.10 * fold_b, -0.06 * fold_b)
			# Both arms fold inward clutching ribs/stomach (unmistakable gut-hit read!)
			_tgt_sh_r = Vector3(0.0, 0.24, 0.14)
			_tgt_ua_r = Vector3(0.32, 1.14, 0.78)
			_tgt_fa_r = Vector3(0.0, 1.88, 0.0)
			_tgt_sh_l = Vector3(0.0, -0.24, -0.14)
			_tgt_ua_l = Vector3(0.32, -1.14, -0.78)
			_tgt_fa_l = Vector3(0.0, -1.88, 0.0)
			# Visibly buckled knees ("무릎 힘 풀림") locked onto the floor via LEG_PLANT!
			_tgt_th_l = Vector3(-0.76 * fold_b, 0.0, 0.12)
			_tgt_sn_l = Vector3(1.26 * fold_b, 0.0, 0.0)
			_tgt_ft_l = Vector3(-0.46 * fold_b, 0.0, 0.0)
			_tgt_th_r = Vector3(-0.68 * fold_b, 0.0, -0.12)
			_tgt_sn_r = Vector3(1.16 * fold_b, 0.0, 0.0)
			_tgt_ft_r = Vector3(-0.42 * fold_b, 0.0, 0.0)
			out_leg_ik_l = LEG_PLANT
			out_leg_ik_r = LEG_PLANT
			out_leg_ik_w = clampf(fold_b, 0.0, 1.0)
			_tw_hips = 0.96
			_tw_spine = 0.98
			_tw_head = 0.95
			_tw_arm_r = 0.96
			_tw_arm_l = 0.96
			_tw_leg_l = 0.96
			_tw_leg_r = 0.96

		"low_stagger":
			# Contract MOT-02: Low-kick / shin-sweep buckle! Lead knee buckles sharply, hips drop & pitch forward catching balance.
			var lw: float = clampf((1.0 if progress < 0.44 else lerpf(1.0, 0.35, (progress - 0.44) / 0.56)) * clampf(amp, 0.75, 1.15), 0.0, 1.15)
			out_body_pos = Vector3(0.05 * hit_side * lw + shake_x * 0.6, -0.05 * lw, -0.09 * lw)
			out_body_rot = Vector3(0.10 * lw, 0.18 * hit_side * lw, 0.14 * hit_side * lw)
			out_body_scale = Vector3(1.05, 0.94, 1.05)
			_tgt_hips_y_offset = -0.14 * lw
			_tgt_hips = Vector3(0.10 * lw, 0.16 * hit_side * lw, 0.12 * hit_side * lw)
			_tgt_spine = Vector3(0.32 * lw, -0.18 * hit_side * lw, -0.10 * hit_side * lw)
			_tgt_head = Vector3(-0.14 * lw, 0.16 * hit_side * lw, 0.0)
			_tgt_ua_r = Vector3(0.12, 0.34, 0.84)
			_tgt_fa_r = Vector3(0.0, 0.95, 0.0)
			_tgt_ua_l = Vector3(0.12, -0.34, -0.84)
			_tgt_fa_l = Vector3(0.0, -0.95, 0.0)
			# Asymmetric knee buckle (front shin swept out from under stance!)
			_tgt_th_l = Vector3(-0.68 * lw, 0.0, 0.18)
			_tgt_sn_l = Vector3(1.18 * lw, 0.0, 0.0)
			_tgt_ft_l = Vector3(-0.46 * lw, 0.0, 0.0)
			_tgt_th_r = Vector3(-0.22 * lw, 0.0, -0.16)
			_tgt_sn_r = Vector3(0.68 * lw, 0.0, 0.0)
			_tgt_ft_r = Vector3(-0.34 * lw, 0.0, 0.0)
			out_leg_ik_l = LEG_PLANT
			out_leg_ik_r = LEG_PLANT
			out_leg_ik_w = clampf(lw, 0.0, 1.0)
			_tw_hips = 0.92
			_tw_spine = 0.92
			_tw_head = 0.90
			_tw_arm_r = 0.86
			_tw_arm_l = 0.86
			_tw_leg_l = 0.96
			_tw_leg_r = 0.94

		"air_hit":
			# Contract HIT-01: Clean Airborne Hit Recoil (NEVER grounded kneel, NO forced 388-deg spin!)
			var ah: float = clampf(1.0 - progress * 0.35, 0.55, 1.0) * clampf(amp, 0.75, 1.2)
			out_body_pos = Vector3(d.x * 0.06 * ah, 0.06 * impulse, -0.10 * ah)
			out_body_rot = Vector3(-0.34 * ah, 0.22 * hit_side * ah, -0.16 * hit_side * ah)
			out_body_scale = Vector3(0.96, 1.05, 0.96)
			_tgt_hips = Vector3(-0.18 * ah, 0.0, 0.0)
			_tgt_spine = Vector3(-0.28 * ah, 0.20 * hit_side * ah, -0.10 * hit_side * ah)
			_tgt_head = Vector3(-0.30 * ah, 0.18 * hit_side * ah, 0.0)
			_tgt_ua_r = Vector3(0.10, 0.28, 0.42)
			_tgt_fa_r = Vector3(0.0, 1.15, 0.0)
			_tgt_ua_l = Vector3(0.10, -0.28, -0.42)
			_tgt_fa_l = Vector3(0.0, -1.15, 0.0)
			_tgt_th_l = Vector3(-0.48, 0.0, 0.16)
			_tgt_sn_l = Vector3(0.92, 0.0, 0.0)
			_tgt_th_r = Vector3(-0.22, 0.0, -0.16)
			_tgt_sn_r = Vector3(0.68, 0.0, 0.0)
			_tw_hips = 0.90
			_tw_spine = 0.94
			_tw_head = 0.92
			_tw_arm_r = 0.88
			_tw_arm_l = 0.88
			_tw_leg_l = 0.88
			_tw_leg_r = 0.88

		"kneel":
			# Contract HIT-01/03: Explicit Grounded Long Groggy 1-Knee-Down Kneel (한쪽 무릎 꿇기)!
			# Front left foot planted in 90-deg bend; back right knee rests DIRECTLY ON FLOOR with shin horizontal along ground (ZERO running stride / floating back foot!)
			var k_drop: float = clampf(0.84 + progress * 2.4, 0.0, 1.0)
			var k_hold: float = k_drop * (1.0 if progress < 0.84 else clampf(1.0 - (progress - 0.84) / 0.16, 0.68, 1.0))
			var dizzy_w: float = sin(t * 7.4) * 0.08 * k_hold
			var dizzy_c: float = cos(t * 7.4) * 0.06 * k_hold
			out_body_pos = Vector3(dizzy_w * 0.12 + shake_x * 0.35, -0.08 * k_hold, -0.06 * k_hold)
			out_body_rot = Vector3(0.08 * k_hold, dizzy_c * 0.25, dizzy_w * 0.30)
			out_body_scale = Vector3(1.04, 0.95, 1.04)
			_tgt_hips_y_offset = -0.34 * k_hold
			_tgt_hips = Vector3(0.10 * k_hold, dizzy_c * 0.24, dizzy_w * 0.24)
			_tgt_spine = Vector3(0.48 * k_hold, dizzy_w * 0.55, dizzy_w * 0.35)
			_tgt_head = Vector3(-0.16 * k_hold, sin(t * 6.2) * 0.18 * k_hold, 0.12 * k_hold + dizzy_w * 0.5)
			# Right arm clutches gut; left arm braces right above the planted front left knee!
			_tgt_sh_r = Vector3(0.0, 0.22, 0.16)
			_tgt_ua_r = Vector3(0.30, 1.12, 0.82)
			_tgt_fa_r = Vector3(0.0, 1.84, 0.0)
			_tgt_sh_l = Vector3(0.0, -0.14, -0.18)
			_tgt_ua_l = Vector3(0.24, -0.76, -0.78)
			_tgt_fa_l = Vector3(0.0, -0.96, 0.0)
			# Front left thigh horizontal + shin vertical; back right thigh vertical down to floor + shin folded horizontal back!
			_tgt_th_l = Vector3(-1.24 * k_hold, 0.0, 0.14)
			_tgt_sn_l = Vector3(1.38 * k_hold, 0.0, 0.0)
			_tgt_ft_l = Vector3(-0.18 * k_hold, 0.0, 0.0)
			_tgt_th_r = Vector3(0.14 * k_hold, 0.0, -0.12)
			_tgt_sn_r = Vector3(1.58 * k_hold, 0.0, 0.0)
			_tgt_ft_r = Vector3(0.46 * k_hold, 0.0, 0.0)
			out_leg_ik_l = LEG_PLANT
			out_leg_ik_r = LEG_KNEEL
			out_leg_ik_h_r = 0.088
			out_leg_ik_w = k_hold
			_tw_hips = 0.98
			_tw_spine = 0.98
			_tw_head = 0.96
			_tw_arm_r = 0.96
			_tw_arm_l = 0.96
			_tw_leg_l = 0.98
			_tw_leg_r = 0.98

		"downed":
			# GetAmped Flat Ground KO Sprawl with X X face angled cleanly toward quarter-view camera!
			var down_f: float = 1.0 if progress < 0.82 else clampf(1.0 - (progress - 0.82) / 0.18, 0.0, 1.0)
			out_body_pos = Vector3(0.0, 0.14 * down_f, 0.0)
			out_body_rot = Vector3(-1.42 * down_f, 0.0, 0.10 * down_f)
			out_body_scale = Vector3(1.02, 0.97, 1.02)
			_tgt_hips = Vector3(-0.06 * down_f, 0.0, 0.0)
			_tgt_spine = Vector3(0.06 * down_f, 0.0, 0.0)
			_tgt_head = Vector3(0.14 * down_f, 0.08 * down_f, 0.14 * down_f)
			_tgt_ua_r = Vector3(0.0, 0.18, -0.52 * down_f)
			_tgt_fa_r = Vector3(0.0, 0.30, 0.0)
			_tgt_ua_l = Vector3(0.0, -0.18, 0.52 * down_f)
			_tgt_fa_l = Vector3(0.0, -0.30, 0.0)
			_tgt_th_l = Vector3(-0.10 * down_f, 0.0, 0.18 * down_f)
			_tgt_sn_l = Vector3(0.16 * down_f, 0.0, 0.0)
			_tgt_th_r = Vector3(-0.08 * down_f, 0.0, -0.18 * down_f)
			_tgt_sn_r = Vector3(0.14 * down_f, 0.0, 0.0)
			_tw_hips = 0.92
			_tw_spine = 0.90
			_tw_head = 0.90
			_tw_arm_r = 0.92
			_tw_arm_l = 0.92
			_tw_leg_l = 0.90
			_tw_leg_r = 0.90

		"heavy":
			# Dramatic Tekken / Guilty Gear C-Shape Gut-Fold Stagger: 44-deg doubled-over crunch, deep knee buckle, arm clutching gut!
			var rise: float = clampf(0.84 + progress * 1.8, 0.0, 1.0)
			var tail: float = clampf(1.0 - maxf(0.0, progress - 0.50) / 0.50, 0.52, 1.0)
			var fold: float = rise * tail * minf(amp, 1.25)
			out_body_pos = Vector3(d.x * 0.14 * fold + shake_x * 1.3, 0.0, -0.28 * fold)
			out_body_rot = Vector3(0.28 * fold, -0.28 * fold, -0.12 * fold)
			out_body_scale = Vector3(1.0 + 0.13 * fold, 1.0 - 0.14 * fold, 1.0 + 0.13 * fold)
			_tgt_hips_y_offset = -0.18 * fold
			_tgt_hips = Vector3(0.24 * fold, -0.22 * fold, -0.10 * fold)
			_tgt_spine = Vector3(0.76 * fold, -0.44 * fold, -0.20 * fold)
			_tgt_head = Vector3(-0.34 * fold, 0.28 * fold, -0.18 * fold)
			# Right arm clutches gut deeply; left arm whips outward-high for unmistakable impact force!
			_tgt_sh_r = Vector3(0.0, 0.22, 0.16)
			_tgt_ua_r = Vector3(0.32, 1.12, 0.84)
			_tgt_fa_r = Vector3(0.0, 1.86, 0.0)
			_tgt_sh_l = Vector3(0.0, -0.24, -0.22)
			_tgt_ua_l = Vector3(-0.32, -0.58, -0.96)
			_tgt_fa_l = Vector3(0.0, -0.45, 0.0)
			# Deep buckled athletic knees
			_tgt_th_l = Vector3(-0.56 * fold, 0.0, 0.16)
			_tgt_sn_l = Vector3(1.06 * fold, 0.0, 0.0)
			_tgt_ft_l = Vector3(-0.46 * fold, 0.0, 0.0)
			_tgt_th_r = Vector3(-0.48 * fold, 0.0, -0.16)
			_tgt_sn_r = Vector3(0.94 * fold, 0.0, 0.0)
			_tgt_ft_r = Vector3(-0.42 * fold, 0.0, 0.0)
			_tw_hips = 0.96
			_tw_spine = 1.0
			_tw_head = 0.98
			_tw_arm_r = 0.96
			_tw_arm_l = 0.96
			_tw_leg_l = 0.94
			_tw_leg_r = 0.94

		"launch":
			# Contract HIT-03: Clean upward skyward pop along launch vector (chin & chest lifted up, NO arbitrary 388.8-deg helicopter spin!)
			var l_arc: float = clampf(1.0 - progress * 0.28, 0.62, 1.0)
			out_body_pos = Vector3(d.x * 0.06, 0.14 * impulse, d.z * 0.06)
			out_body_rot = Vector3(-0.56 * l_arc * minf(amp, 1.15), 0.16 * sin(progress * PI), -d.x * 0.18)
			out_body_scale = Vector3(0.95, 1.08, 0.95)
			_tgt_hips = Vector3(-0.24 * l_arc, 0.0, 0.0)
			_tgt_spine = Vector3(-0.46 * l_arc, 0.0, 0.0)
			_tgt_head = Vector3(-0.36 * l_arc, 0.0, 0.0)
			# Arms trailing slightly downward-outward from rising momentum (natural skyward lift!)
			_tgt_ua_r = Vector3(0.14, 0.28, 0.56)
			_tgt_fa_r = Vector3(0.0, 0.72, 0.0)
			_tgt_ua_l = Vector3(0.14, -0.28, -0.56)
			_tgt_fa_l = Vector3(0.0, -0.72, 0.0)
			_tgt_th_l = Vector3(-0.46, 0.0, 0.18)
			_tgt_sn_l = Vector3(1.02, 0.0, 0.0)
			_tgt_th_r = Vector3(0.22, 0.0, -0.18)
			_tgt_sn_r = Vector3(0.58, 0.0, 0.0)
			_tw_hips = 0.90
			_tw_spine = 0.94
			_tw_head = 0.92
			_tw_arm_r = 0.90
			_tw_arm_l = 0.90
			_tw_leg_l = 0.90
			_tw_leg_r = 0.90

		"knockback":
			# Clearly blown backward horizontally through the air (55 deg supine blowback, limbs thrown forward, unmistakably distinct from standing light/heavy stagger!)
			var k_env: float = clampf(1.0 - progress * 0.25, 0.55, 1.0)
			out_body_pos = Vector3(d.x * 0.16 * k_env, 0.22 * k_env, d.z * 0.18 * k_env)
			out_body_rot = Vector3(-0.96 * k_env, 0.0, -d.x * 0.42 * k_env)
			out_body_scale = Vector3(0.94, 0.96, 1.14)
			_tgt_hips = Vector3(-0.24 * k_env, 0.0, -d.x * 0.18)
			_tgt_spine = Vector3(-0.34 * k_env, 0.0, -d.x * 0.22)
			# Head lifted slightly toward camera so > < wince stays readable while flying back!
			_tgt_head = Vector3(0.28 * k_env, 0.0, 0.12)
			_tgt_ua_r = Vector3(0.0, 1.18, -0.45)
			_tgt_fa_r = Vector3(0.0, 0.35, 0.0)
			_tgt_ua_l = Vector3(0.0, -1.18, 0.45)
			_tgt_fa_l = Vector3(0.0, -0.35, 0.0)
			_tgt_th_l = Vector3(-0.32, 0.0, 0.16)
			_tgt_sn_l = Vector3(0.55, 0.0, 0.0)
			_tgt_th_r = Vector3(-0.22, 0.0, -0.16)
			_tgt_sn_r = Vector3(0.42, 0.0, 0.0)
			_tw_hips = 0.90
			_tw_spine = 0.94
			_tw_head = 0.88
			_tw_arm_r = 0.92
			_tw_arm_l = 0.92
			_tw_leg_l = 0.86
			_tw_leg_r = 0.86

		"wall_splat":
			# Flattened pancake against wall (0..0.42), then peels off elastically (0.42..1.0)
			var crush: float = 1.0 if progress < 0.42 else clampf(1.0 - (progress - 0.42) / 0.58, 0.0, 1.0)
			var peel: float = clampf((progress - 0.42) / 0.58, 0.0, 1.0)
			out_body_pos = d * (0.26 * crush) + Vector3(0.0, -0.04 * peel, 0.0)
			out_body_rot = Vector3(d.z * 0.22 * crush + 0.32 * peel, 0.0, -d.x * 0.25 * crush)
			out_body_scale = Vector3(
				lerpf(1.0, 1.32, crush),
				lerpf(1.0, 1.08, crush),
				lerpf(1.0, 0.56, crush)
			)
			_tgt_spine = Vector3(0.28 * peel, 0.0, 0.0)
			_tgt_head = Vector3(0.45 * peel - 0.20 * crush, 0.0, 0.18)
			# Starfish splat limbs
			_tgt_ua_r = Vector3(0.0, 0.15 * peel, -0.75 * crush + 0.65 * peel)
			_tgt_fa_r = Vector3(0.0, 0.25, 0.0)
			_tgt_ua_l = Vector3(0.0, -0.15 * peel, 0.75 * crush - 0.65 * peel)
			_tgt_fa_l = Vector3(0.0, -0.25, 0.0)
			_tgt_th_r = Vector3(-0.18 * peel, 0.0, -0.45 * crush)
			_tgt_sn_r = Vector3(0.35 * peel, 0.0, 0.0)
			_tgt_th_l = Vector3(-0.18 * peel, 0.0, 0.45 * crush)
			_tgt_sn_l = Vector3(0.35 * peel, 0.0, 0.0)
			_tw_spine = 0.90
			_tw_head = 0.90
			_tw_arm_r = 0.95
			_tw_arm_l = 0.95
			_tw_leg_r = 0.92
			_tw_leg_l = 0.92

		"ground_bounce":
			# Slammed supine ONTO the arena floor (0..0.30) then elastic upward rebound (0.30..1.0)
			var impact_flat: float = 1.0 - clampf(progress / 0.34, 0.0, 1.0)
			var rebound: float = sin(clampf((progress - 0.20) / 0.80, 0.0, 1.0) * PI)
			out_body_pos = Vector3(0.0, 0.16 * impact_flat + 0.50 * rebound + 0.14 * (1.0 - impact_flat), 0.0)
			out_body_rot = Vector3(lerpf(-1.26, -0.42, clampf(progress * 1.05, 0.0, 1.0)), 0.0, -d.x * 0.22)
			out_body_scale = Vector3(
				lerpf(0.95, 1.24, impact_flat),
				lerpf(1.12, 0.82, impact_flat),
				lerpf(0.95, 1.20, impact_flat)
			)
			_tgt_hips = Vector3(-0.18 * impact_flat + 0.12 * rebound, 0.0, 0.0)
			_tgt_spine = Vector3(-0.22 * impact_flat + 0.28 * rebound, 0.0, 0.0)
			_tgt_head = Vector3(-0.28 * impact_flat + 0.20 * rebound, 0.0, 0.0)
			_tgt_ua_r = Vector3(0.0, 0.35, -0.55 * impact_flat + 0.45 * rebound)
			_tgt_fa_r = Vector3(0.0, 0.35, 0.0)
			_tgt_ua_l = Vector3(0.0, -0.35, 0.55 * impact_flat - 0.45 * rebound)
			_tgt_fa_l = Vector3(0.0, -0.35, 0.0)
			_tgt_th_r = Vector3(-0.22 * impact_flat - 0.38 * rebound, 0.0, -0.24 * impact_flat)
			_tgt_sn_r = Vector3(0.32 * impact_flat + 0.72 * rebound, 0.0, 0.0)
			_tgt_th_l = Vector3(-0.22 * impact_flat - 0.38 * rebound, 0.0, 0.24 * impact_flat)
			_tgt_sn_l = Vector3(0.32 * impact_flat + 0.72 * rebound, 0.0, 0.0)
			out_leg_ik_l = LEG_NONE
			out_leg_ik_r = LEG_NONE
			out_leg_ik_w = 0.0
			_tw_hips = 0.85
			_tw_spine = 0.90
			_tw_head = 0.88
			_tw_arm_r = 0.92
			_tw_arm_l = 0.92
			_tw_leg_r = 0.88
			_tw_leg_l = 0.88

		"screw_spin":
			# Tekken 7 Horizontal Corkscrew Spin (360+ deg roll along Z while airborne toward floor!)
			out_instant_snap = true
			var spin_roll: float = progress * TAU * 1.15
			out_body_pos = Vector3(d.x * 0.12, 0.24, d.z * 0.12)
			out_body_rot = Vector3(-0.84, 0.0, spin_roll)
			out_body_scale = Vector3(0.95, 1.06, 0.95)
			_tgt_hips = Vector3(-0.18, 0.0, 0.0)
			_tgt_spine = Vector3(-0.26, 0.0, 0.0)
			_tgt_head = Vector3(0.20, 0.0, 0.0)
			_tgt_ua_r = Vector3(0.10, 0.42, 0.52)
			_tgt_fa_r = Vector3(0.0, 0.85, 0.0)
			_tgt_ua_l = Vector3(0.10, -0.42, -0.52)
			_tgt_fa_l = Vector3(0.0, -0.85, 0.0)
			_tgt_th_l = Vector3(-0.42, 0.0, 0.16)
			_tgt_sn_l = Vector3(0.58, 0.0, 0.0)
			_tgt_th_r = Vector3(-0.28, 0.0, -0.16)
			_tgt_sn_r = Vector3(0.46, 0.0, 0.0)
			out_leg_ik_l = LEG_NONE
			out_leg_ik_r = LEG_NONE
			out_leg_ik_w = 0.0
			_tw_hips = 0.94
			_tw_spine = 0.96
			_tw_head = 0.92
			_tw_arm_r = 0.92
			_tw_arm_l = 0.92
			_tw_leg_l = 0.92
			_tw_leg_r = 0.92

		"screw_slide":
			# Tekken 7 Supine Tailspin Slide: back/shoulders low on floor while BOTH legs hoist straight up to the sky!
			out_instant_snap = true
			var settle_s: float = clampf(1.0 - maxf(0.0, progress - 0.82) / 0.18 * 0.15, 0.85, 1.0)
			out_body_pos = Vector3(0.0, 0.18, 0.0)
			out_body_rot = Vector3(-1.46, 0.0, 0.0)
			out_body_scale = Vector3(1.02, 0.98, 1.02)
			_tgt_hips = Vector3(0.0, 0.0, 0.0)
			_tgt_spine = Vector3(0.12, 0.0, 0.0)
			_tgt_head = Vector3(0.22, 0.0, 0.08)
			_tgt_ua_r = Vector3(0.0, 0.24, -0.56)
			_tgt_fa_r = Vector3(0.0, 0.34, 0.0)
			_tgt_ua_l = Vector3(0.0, -0.24, 0.56)
			_tgt_fa_l = Vector3(0.0, -0.34, 0.0)
			# Both thighs pitched sharply toward chest (-1.52 rad) with shins straight -> both feet >= 1.05m above floor!
			_tgt_th_l = Vector3(-1.52 * settle_s, 0.0, 0.08)
			_tgt_sn_l = Vector3(0.04, 0.0, 0.0)
			_tgt_ft_l = Vector3(-0.18, 0.0, 0.0)
			_tgt_th_r = Vector3(-1.52 * settle_s, 0.0, -0.08)
			_tgt_sn_r = Vector3(0.04, 0.0, 0.0)
			_tgt_ft_r = Vector3(-0.18, 0.0, 0.0)
			out_leg_ik_l = LEG_NONE
			out_leg_ik_r = LEG_NONE
			out_leg_ik_w = 0.0
			_tw_hips = 0.98
			_tw_spine = 0.98
			_tw_head = 0.96
			_tw_arm_r = 0.94
			_tw_arm_l = 0.94
			_tw_leg_l = 1.0
			_tw_leg_r = 1.0

		"escape_backflip":
			# VV Air Combo Escape: 0.36s crisp 360-deg backward tuck somersault (inverted feet > head at midpoint!)
			out_instant_snap = true
			var tuck: float = sin(clampf(progress, 0.0, 1.0) * PI)
			out_body_pos = Vector3(0.0, 0.24 * tuck, 0.0)
			out_body_rot = Vector3(-TAU * clampf(progress, 0.0, 1.0), 0.0, 0.0)
			out_body_scale = Vector3(1.0, 1.0, 1.0)
			_tgt_hips = Vector3(0.18 * tuck, 0.0, 0.0)
			_tgt_spine = Vector3(0.42 * tuck, 0.0, 0.0)
			_tgt_head = Vector3(0.24 * tuck, 0.0, 0.0)
			_tgt_ua_r = Vector3(0.24 * tuck, 0.85 * tuck, 0.62 * tuck)
			_tgt_fa_r = Vector3(0.0, 1.45 * tuck, 0.0)
			_tgt_ua_l = Vector3(0.24 * tuck, -0.85 * tuck, -0.62 * tuck)
			_tgt_fa_l = Vector3(0.0, -1.45 * tuck, 0.0)
			_tgt_th_l = Vector3(-1.12 * tuck, 0.0, 0.12)
			_tgt_sn_l = Vector3(1.42 * tuck, 0.0, 0.0)
			_tgt_ft_l = Vector3(-0.24 * tuck, 0.0, 0.0)
			_tgt_th_r = Vector3(-1.12 * tuck, 0.0, -0.12)
			_tgt_sn_r = Vector3(1.42 * tuck, 0.0, 0.0)
			_tgt_ft_r = Vector3(-0.24 * tuck, 0.0, 0.0)
			out_leg_ik_l = LEG_NONE
			out_leg_ik_r = LEG_NONE
			out_leg_ik_w = 0.0
			_tw_hips = 0.96
			_tw_spine = 0.96
			_tw_head = 0.94
			_tw_arm_r = 0.94
			_tw_arm_l = 0.94
			_tw_leg_l = 0.96
			_tw_leg_r = 0.96

		"escape_tech_stand":
			# VV Ground-Bound Instant Tech Stand: 0.24s crisp elastic spring-up into ready combat stance!
			var kip: float = 1.0 - clampf(progress, 0.0, 1.0)
			out_body_pos = Vector3(0.0, -0.14 * kip, -0.10 * kip)
			out_body_rot = Vector3(0.26 * kip, 0.0, 0.0)
			out_body_scale = Vector3(1.0 + 0.06 * kip, 1.0 - 0.06 * kip, 1.0 + 0.06 * kip)
			_tgt_hips_y_offset = -0.12 * kip
			_tgt_hips = Vector3(0.12 * kip, 0.0, 0.0)
			_tgt_spine = Vector3(0.28 * kip, 0.0, 0.0)
			_tgt_head = Vector3(-0.14 * kip, 0.0, 0.0)
			_tgt_ua_r = Vector3(0.16, 0.48, 0.56)
			_tgt_fa_r = Vector3(0.0, 1.15, 0.0)
			_tgt_ua_l = Vector3(0.16, -0.48, -0.56)
			_tgt_fa_l = Vector3(0.0, -1.15, 0.0)
			_tgt_th_l = Vector3(-0.48 * kip, 0.0, 0.14)
			_tgt_sn_l = Vector3(0.88 * kip, 0.0, 0.0)
			_tgt_ft_l = Vector3(-0.36 * kip, 0.0, 0.0)
			_tgt_th_r = Vector3(-0.40 * kip, 0.0, -0.14)
			_tgt_sn_r = Vector3(0.76 * kip, 0.0, 0.0)
			_tgt_ft_r = Vector3(-0.32 * kip, 0.0, 0.0)
			if progress < 0.35:
				out_leg_ik_l = LEG_NONE
				out_leg_ik_r = LEG_NONE
				out_leg_ik_w = 0.0
			else:
				out_leg_ik_l = LEG_PLANT
				out_leg_ik_r = LEG_PLANT
				out_leg_ik_w = clampf((progress - 0.35) / 0.65, 0.0, 1.0)
			_tw_hips = 0.94
			_tw_spine = 0.94
			_tw_head = 0.92
			_tw_arm_r = 0.90
			_tw_arm_l = 0.90
			_tw_leg_l = 0.94
			_tw_leg_r = 0.94

func _eval_attack(
	t: float,
	attack_phase: String,
	attack_id: String,
	attack_progress: float,
	weapon_archetype: String,
	phase_progress: float,
	style: String
) -> void:
	var ph: String = attack_phase if attack_phase != "" else "active"
	var p: float = clampf(phase_progress if phase_progress > 0.0 else attack_progress, 0.0, 1.0)
	if ph == "recovery":
		p = _recovery_snap_u(p, 0.16)
	var changed_move: bool = (_last_attack_id != attack_id or _last_attack_style != style)
	var entering_active: bool = (ph == "active" and (_last_phase != "active" or p < 0.22 or changed_move))
	_last_attack_id = attack_id
	_last_attack_style = style
	_last_phase = ph

	if ph == "active":
		out_blend_speed = 36.0
		if entering_active:
			out_instant_snap = true
	elif ph == "windup":
		out_blend_speed = 28.0
		if changed_move:
			out_instant_snap = true
	else:
		out_blend_speed = 18.0

	var is_spin_active: bool = ((style == "spin_slash_360" or style == "aqua_rising_launch") and ph == "active")
	if _was_active_spin and not is_spin_active:
		out_wrap_yaw_on_entry = true
	_was_active_spin = is_spin_active

	var ease_out: float = 1.0 - pow(1.0 - p, 2.2)

	match style:
		"jab_left":
			if ph == "windup":
				# Compact upright boxing coil: BOTH boots firmly planted on floor (ZERO deep lunge / floating back leg!)
				out_body_pos = Vector3(0.0, -0.04, -0.05)
				out_body_rot = Vector3(0.05, 0.20, 0.0)
				out_body_scale = Vector3(1.04, 0.96, 1.03)
				_tgt_hips = Vector3(0.04, 0.22, 0.0)
				_tgt_spine = Vector3(0.08, 0.44, 0.0)
				_tgt_head = Vector3(-0.06, -0.48, 0.0)
				_tgt_sh_l = Vector3(0.0, 0.16, 0.04)
				_tgt_ua_l = Vector3(0.0, -0.82, -0.68)
				_tgt_fa_l = Vector3(0.0, -1.88, 0.0)
				_tgt_ua_r = Vector3(0.0, 0.98, 0.72)
				_tgt_fa_r = Vector3(0.0, 1.92, 0.0)
				_tgt_th_l = Vector3(-0.26, 0.0, 0.12)
				_tgt_sn_l = Vector3(0.48, 0.0, 0.0)
				_tgt_th_r = Vector3(0.12, 0.0, -0.12)
				_tgt_sn_r = Vector3(0.30, 0.0, 0.0)
				out_leg_ik_l = LEG_PLANT
				out_leg_ik_r = LEG_PLANT
				out_leg_ik_w = 0.95
				_tw_hips = 0.82
				_tw_spine = 0.92
				_tw_head = 0.88
				_tw_arm_l = 0.96
				_tw_arm_r = 0.90
				_tw_leg_l = 0.84
				_tw_leg_r = 0.84
			elif ph == "active":
				# Crisp upright boxing head-jab: left glove snaps straight to chin/jaw height while BOTH feet stay planted!
				out_blend_speed = 64.0
				out_body_pos = Vector3(0.0, -0.03, 0.16)
				out_body_rot = Vector3(0.06, -0.22, 0.0)
				out_body_scale = Vector3(0.97, 1.01, 1.08)
				_tgt_hips = Vector3(0.05, -0.26, 0.0)
				_tgt_spine = Vector3(0.08, -0.56, 0.0)
				_tgt_head = Vector3(-0.06, 0.58, 0.0)
				_tgt_sh_l = Vector3(0.0, -0.26, 0.10)
				_tgt_ua_l = Vector3(0.0, -0.82, 0.24)
				_tgt_fa_l = Vector3(0.0, -0.04, 0.0)
				_tgt_ua_r = Vector3(0.0, 0.96, 0.74)
				_tgt_fa_r = Vector3(0.0, 1.96, 0.0)
				_tgt_th_l = Vector3(-0.32, 0.0, 0.12)
				_tgt_sn_l = Vector3(0.54, 0.0, 0.0)
				_tgt_ft_l = Vector3(-0.22, 0.0, 0.0)
				_tgt_th_r = Vector3(0.16, 0.0, -0.12)
				_tgt_sn_r = Vector3(0.28, 0.0, 0.0)
				_tgt_ft_r = Vector3(-0.26, 0.0, 0.0)
				out_leg_ik_l = LEG_PLANT
				out_leg_ik_r = LEG_PLANT
				out_leg_ik_w = 1.0
				out_contact_fit = 0.72
				out_contact_fit_max = 0.28
				_tw_hips = 0.88
				_tw_spine = 0.96
				_tw_head = 0.92
				_tw_arm_l = 0.99
				_tw_arm_r = 0.92
				_tw_leg_l = 0.90
				_tw_leg_r = 0.90
			else:
				out_body_pos = Vector3(0.0, -0.02 * (1.0 - p), lerpf(0.14, 0.0, p))
				_tgt_spine = Vector3(0.06, lerpf(-0.40, -0.06, p), 0.0)
				_tgt_ua_l = Vector3(0.0, lerpf(-0.88, -0.85, p), lerpf(0.08, -0.75, p))
				_tgt_fa_l = Vector3(0.0, lerpf(-0.35, -1.65, p), 0.0)
				out_leg_ik_l = LEG_PLANT
				out_leg_ik_r = LEG_PLANT
				out_leg_ik_w = 1.0 - p
				_tw_spine = 0.70 * (1.0 - p * 0.6)
				_tw_arm_l = 0.78 * (1.0 - p * 0.6)

		"cross_right":
			var is_body_cross: bool = (active_hit_zone == "body")
			if ph == "windup":
				# Athletic UFC right-cross load with BOTH feet firmly planted
				out_body_pos = Vector3(0.0, -0.09 if is_body_cross else -0.05, -0.08)
				out_body_rot = Vector3(0.10 if is_body_cross else 0.06, -0.24, 0.0)
				out_body_scale = Vector3(1.06, 0.94, 1.04)
				_tgt_hips = Vector3(0.08, -0.32, 0.0)
				_tgt_spine = Vector3(0.14 if is_body_cross else 0.10, -0.54, 0.0)
				_tgt_head = Vector3(-0.10, 0.62, 0.0)
				_tgt_sh_r = Vector3(0.0, -0.22, 0.0)
				_tgt_ua_r = Vector3(0.0, 0.34, 0.88)
				_tgt_fa_r = Vector3(0.0, 1.92, 0.0)
				_tgt_ua_l = Vector3(0.0, -1.08, -0.44)
				_tgt_fa_l = Vector3(0.0, -1.42, 0.0)
				_tgt_th_l = Vector3(-0.32, 0.0, 0.12)
				_tgt_sn_l = Vector3(0.58, 0.0, 0.0)
				_tgt_th_r = Vector3(0.16, 0.0, -0.12)
				_tgt_sn_r = Vector3(0.34, 0.0, 0.0)
				out_leg_ik_l = LEG_PLANT
				out_leg_ik_r = LEG_PLANT
				out_leg_ik_w = 0.95
				_tw_hips = 0.84
				_tw_spine = 0.95
				_tw_head = 0.90
				_tw_arm_r = 0.96
				_tw_arm_l = 0.90
				_tw_leg_l = 0.86
				_tw_leg_r = 0.86
			elif ph == "active":
				# Grounded right straight (head height when head-zone, gut height when body-zone; BOTH feet planted!)
				out_blend_speed = 66.0
				out_body_pos = Vector3(0.0, -0.10 if is_body_cross else -0.04, 0.22)
				out_body_rot = Vector3(0.12 if is_body_cross else 0.07, 0.24, 0.0)
				out_body_scale = Vector3(0.95, 1.01, 1.12)
				_tgt_hips = Vector3(0.08 if is_body_cross else 0.05, 0.34, 0.0)
				_tgt_spine = Vector3(0.20 if is_body_cross else 0.10, 0.60, 0.0)
				_tgt_head = Vector3(-0.12, -0.68, 0.0)
				_tgt_sh_r = Vector3(0.0, 0.28, -0.06 if not is_body_cross else 0.06)
				_tgt_ua_r = Vector3(0.0, 0.56, 0.14 if is_body_cross else -0.20)
				_tgt_fa_r = Vector3(0.0, 0.10 if is_body_cross else 0.04, 0.0)
				_tgt_ua_l = Vector3(0.0, -0.38, -0.80)
				_tgt_fa_l = Vector3(0.0, -1.86, 0.0)
				_tgt_th_l = Vector3(-0.36, 0.0, 0.12)
				_tgt_sn_l = Vector3(0.60, 0.0, 0.0)
				_tgt_ft_l = Vector3(-0.24, 0.0, 0.0)
				_tgt_th_r = Vector3(0.20, 0.0, -0.12)
				_tgt_sn_r = Vector3(0.30, 0.0, 0.0)
				_tgt_ft_r = Vector3(-0.28, 0.0, 0.0)
				out_leg_ik_l = LEG_PLANT
				out_leg_ik_r = LEG_PLANT
				out_leg_ik_w = 1.0
				out_contact_fit = 0.76
				out_contact_fit_max = 0.32
				_tw_hips = 0.90
				_tw_spine = 0.98
				_tw_head = 0.94
				_tw_arm_r = 0.99
				_tw_arm_l = 0.92
				_tw_leg_l = 0.90
				_tw_leg_r = 0.90
			else:
				out_body_pos = Vector3(0.0, -0.02 * (1.0 - p), lerpf(0.18, 0.0, p))
				_tgt_spine = Vector3(lerpf(0.14, 0.05, p), lerpf(0.42, 0.08, p), 0.0)
				_tgt_ua_r = Vector3(0.0, lerpf(0.55, 0.50, p), lerpf(0.05, 0.85, p))
				_tgt_fa_r = Vector3(0.0, lerpf(0.35, 1.65, p), 0.0)
				out_leg_ik_l = LEG_PLANT
				out_leg_ik_r = LEG_PLANT
				out_leg_ik_w = 1.0 - p
				_tw_spine = 0.70 * (1.0 - p * 0.65)
				_tw_arm_r = 0.78 * (1.0 - p * 0.65)

		"sky_upper_launch":
			# Unmistakable Grounded Skyward Launcher (Shoryuken / Rising Uppercut / Vertical Upward Sword Slash!)
			# Keeps feet planted on the ground while rocketing fist/glove/blade straight up to the sky so player presses [V]!
			if ph == "windup":
				out_body_pos = Vector3(0.0, -0.14, -0.06)
				out_body_rot = Vector3(0.20, -0.44, 0.0)
				out_body_scale = Vector3(1.12, 0.84, 1.10)
				_tgt_hips = Vector3(0.24, -0.34, 0.0)
				_tgt_spine = Vector3(0.42, -0.52, 0.0)
				_tgt_head = Vector3(-0.34, 0.64, 0.0)
				_tgt_sh_r = Vector3(0.0, -0.14, 0.22)
				_tgt_ua_r = Vector3(0.0, 0.22, 1.24)
				_tgt_fa_r = Vector3(0.0, 1.48, 0.0)
				if weapon_archetype in SWORD_ARCHETYPES:
					_tgt_hand_r = Vector3(0.55, 0.0, 0.0)
				_tgt_ua_l = Vector3(0.0, -1.16, -0.38)
				_tgt_fa_l = Vector3(0.0, -1.48, 0.0)
				_tgt_th_l = Vector3(-0.84, 0.0, 0.14)
				_tgt_sn_l = Vector3(1.52, 0.0, 0.0)
				_tgt_ft_l = Vector3(-0.56, 0.0, 0.0)
				_tgt_th_r = Vector3(-0.68, 0.0, -0.18)
				_tgt_sn_r = Vector3(1.38, 0.0, 0.0)
				_tgt_ft_r = Vector3(-0.48, 0.0, 0.0)
				_tw_hips = 0.94
				_tw_spine = 0.98
				_tw_head = 0.94
				_tw_arm_r = 1.0
				_tw_arm_l = 0.94
				_tw_leg_l = 0.94
				_tw_leg_r = 0.94
			elif ph == "active":
				out_blend_speed = 64.0
				var rise_t: float = clampf(0.72 + p * 1.28, 0.0, 1.0)
				out_body_pos = Vector3(0.0, lerpf(0.01, 0.05, rise_t), lerpf(0.22, 0.34, rise_t))
				out_body_rot = Vector3(lerpf(0.10, -0.22, rise_t), lerpf(-0.28, 0.42, rise_t), 0.0)
				out_body_scale = Vector3(0.90, 1.18, 0.92)
				_tgt_hips = Vector3(lerpf(0.12, -0.18, rise_t), lerpf(-0.14, 0.36, rise_t), 0.0)
				_tgt_spine = Vector3(lerpf(0.18, -0.40, rise_t), lerpf(-0.20, 0.56, rise_t), 0.0)
				_tgt_head = Vector3(lerpf(-0.10, 0.24, rise_t), lerpf(0.24, -0.68, rise_t), 0.0)
				_tgt_sh_r = Vector3(0.0, 0.18, -0.40)
				_tgt_ua_r = Vector3(0.0, lerpf(1.08, 0.62, rise_t), lerpf(0.45, -1.72, rise_t))
				_tgt_fa_r = Vector3(0.0, lerpf(1.05, 0.10, rise_t), 0.0)
				if weapon_archetype in SWORD_ARCHETYPES:
					_tgt_hand_r = Vector3(lerpf(0.25, -0.35, rise_t), 0.0, 0.0)
				_tgt_ua_l = Vector3(0.0, -0.32, -0.86)
				_tgt_fa_l = Vector3(0.0, -1.35, 0.0)
				_tgt_th_l = Vector3(-0.46, 0.0, 0.14)
				_tgt_sn_l = Vector3(0.68, 0.0, 0.0)
				_tgt_th_r = Vector3(0.32, 0.0, -0.14)
				_tgt_sn_r = Vector3(0.38, 0.0, 0.0)
				_tw_hips = 0.96
				_tw_spine = 1.0
				_tw_head = 0.94
				_tw_arm_r = 1.0
				_tw_arm_l = 0.92
				_tw_leg_l = 0.88
				_tw_leg_r = 0.88
			else:
				out_body_pos = Vector3(0.0, lerpf(0.02, 0.0, p), lerpf(0.22, 0.0, p))
				out_body_rot = Vector3(lerpf(-0.18, 0.0, p), lerpf(0.30, 0.0, p), 0.0)
				_tgt_spine = Vector3(lerpf(-0.32, 0.04, p), lerpf(0.42, 0.0, p), 0.0)
				_tgt_ua_r = Vector3(0.0, lerpf(0.62, 0.45, p), lerpf(-1.62, 0.85, p))
				_tgt_fa_r = Vector3(0.0, lerpf(0.14, 1.35, p), 0.0)
				_tw_spine = 0.84 * (1.0 - p * 0.65)
				_tw_arm_r = 0.90 * (1.0 - p * 0.65)

		"sky_kick_launch":
			# Athletic Sanji / Taekwondo Forward-Rising Sky-Kick Launcher!
			# Sweeps FORWARD and UPWARD through the victim's chest/jaw (NO 1.9m vertical whiff over own head, NO -60 deg wooden plank lean!)
			var use_left_lk: bool = (active_contact_limb == "left_foot")
			var lk_sgn: float = -1.0 if use_left_lk else 1.0
			if ph == "windup":
				out_body_pos = Vector3(0.0, -0.10, 0.02)
				out_body_rot = Vector3(0.14, -0.28 * lk_sgn, 0.04 * lk_sgn)
				out_body_scale = Vector3(1.06, 0.92, 1.05)
				_tgt_hips = Vector3(0.14, -0.22 * lk_sgn, 0.04 * lk_sgn)
				_tgt_spine = Vector3(0.24, -0.32 * lk_sgn, 0.04 * lk_sgn)
				_tgt_head = Vector3(-0.20, 0.44 * lk_sgn, 0.0)
				_tgt_ua_l = Vector3(0.0, -0.62, -0.92)
				_tgt_fa_l = Vector3(0.0, -0.55, 0.0)
				_tgt_ua_r = Vector3(0.0, 0.35, 0.90)
				_tgt_fa_r = Vector3(0.0, 1.32, 0.0)
				if use_left_lk:
					_tgt_th_r = Vector3(-0.56, 0.0, -0.14)
					_tgt_sn_r = Vector3(1.06, 0.0, 0.0)
					_tgt_th_l = Vector3(-0.98, 0.0, 0.16)
					_tgt_sn_l = Vector3(1.76, 0.0, 0.0)
				else:
					_tgt_th_l = Vector3(-0.56, 0.0, 0.14)
					_tgt_sn_l = Vector3(1.06, 0.0, 0.0)
					_tgt_th_r = Vector3(-0.98, 0.0, -0.16)
					_tgt_sn_r = Vector3(1.76, 0.0, 0.0)
				out_leg_ik_l = LEG_PLANT
				out_leg_ik_r = LEG_PLANT
				out_leg_ik_w = 0.90
				_tw_hips = 0.94
				_tw_spine = 0.96
				_tw_head = 0.92
				_tw_arm_r = 0.92
				_tw_arm_l = 0.94
				_tw_leg_l = 0.96
				_tw_leg_r = 0.96
			elif ph == "active":
				out_blend_speed = 68.0
				var kick_u: float = clampf(ease_out, 0.0, 1.0)
				out_body_pos = Vector3(0.0, 0.0, lerpf(0.32, 0.38, kick_u))
				out_body_rot = Vector3(lerpf(-0.06, -0.12, kick_u), lerpf(0.12, 0.20, kick_u) * lk_sgn, lerpf(-0.06, -0.10, kick_u) * lk_sgn)
				out_body_scale = Vector3(0.96, 1.06, 0.98)
				_tgt_hips = Vector3(lerpf(-0.06, -0.12, kick_u), 0.14 * lk_sgn, -0.08 * lk_sgn)
				_tgt_spine = Vector3(lerpf(-0.08, -0.16, kick_u), 0.22 * lk_sgn, -0.08 * lk_sgn)
				_tgt_head = Vector3(lerpf(0.10, 0.18, kick_u), -0.26 * lk_sgn, 0.08 * lk_sgn)
				# Kicking foot slices forward into chest/chin on contact (-1.58 rad -> ~1.28m height & full forward leg reach!) then rises cleanly through jaw (~1.48m)!
				if use_left_lk:
					_tgt_th_r = Vector3(-0.22, 0.0, -0.14)
					_tgt_sn_r = Vector3(0.38, 0.0, 0.0)
					_tgt_ft_r = Vector3(-0.14, 0.0, 0.0)
					_tgt_th_l = Vector3(lerpf(-1.58, -1.78, kick_u), -0.08, 0.14)
					_tgt_sn_l = Vector3(0.08, 0.0, 0.0)
					_tgt_ft_l = Vector3(0.52, 0.0, 0.0)
					out_leg_ik_r = LEG_PLANT
				else:
					_tgt_th_l = Vector3(-0.22, 0.0, 0.14)
					_tgt_sn_l = Vector3(0.38, 0.0, 0.0)
					_tgt_ft_l = Vector3(-0.14, 0.0, 0.0)
					_tgt_th_r = Vector3(lerpf(-1.58, -1.78, kick_u), 0.08, -0.14)
					_tgt_sn_r = Vector3(0.08, 0.0, 0.0)
					_tgt_ft_r = Vector3(0.52, 0.0, 0.0)
					out_leg_ik_l = LEG_PLANT
				out_leg_ik_w = 1.0
				out_contact_fit = 1.0
				out_contact_fit_max = 0.72
				# Balanced martial-arts counter-arms (crisp silhouette, never falling backward!)
				_tgt_ua_l = Vector3(0.0, -0.36, -0.96)
				_tgt_fa_l = Vector3(0.0, -0.65, 0.0)
				_tgt_ua_r = Vector3(0.0, 0.36, 0.84)
				_tgt_fa_r = Vector3(0.0, 0.95, 0.0)
				_tw_hips = 0.96
				_tw_spine = 0.96
				_tw_head = 0.94
				_tw_leg_l = 0.98
				_tw_leg_r = 1.0
				_tw_arm_l = 0.92
				_tw_arm_r = 0.92
			else:
				# Natural knee-chambered downward set-down to grounded neutral stance!
				var rec_chamber: float = sin(p * PI)
				out_body_pos = Vector3(0.0, 0.0, lerpf(0.22, 0.0, p))
				out_body_rot = Vector3(lerpf(-0.12, 0.0, p), lerpf(0.16 * lk_sgn, 0.0, p), lerpf(-0.08 * lk_sgn, 0.0, p))
				if use_left_lk:
					_tgt_th_l = Vector3(lerpf(-1.65, -0.18, p), 0.0, lerpf(0.14, 0.0, p))
					_tgt_sn_l = Vector3(lerpf(0.32, 0.30, p) + rec_chamber * 0.65, 0.0, 0.0)
					out_leg_ik_r = LEG_PLANT
					out_leg_ik_l = LEG_PLANT if p > 0.65 else LEG_NONE
					_tw_leg_l = 0.94 * (1.0 - p * 0.55)
				else:
					_tgt_th_r = Vector3(lerpf(-1.65, -0.18, p), 0.0, lerpf(-0.14, 0.0, p))
					_tgt_sn_r = Vector3(lerpf(0.32, 0.30, p) + rec_chamber * 0.65, 0.0, 0.0)
					out_leg_ik_l = LEG_PLANT
					out_leg_ik_r = LEG_PLANT if p > 0.65 else LEG_NONE
					_tw_leg_r = 0.94 * (1.0 - p * 0.55)
				out_leg_ik_w = 1.0 - p * 0.5
				_tgt_spine = Vector3(lerpf(-0.14, 0.04, p), lerpf(0.16 * lk_sgn, 0.0, p), 0.0)
				_tw_spine = 0.80 * (1.0 - p * 0.65)

		"aqua_rising_launch":
			# GetAmped Aqua Gear / Juri Tensenrin unmistakable rising corkscrew high-kick air-launcher!
			if ph == "windup":
				out_body_pos = Vector3(0.0, -0.12, -0.06)
				out_body_rot = Vector3(0.20, -0.42, 0.0)
				out_body_scale = Vector3(1.12, 0.84, 1.10)
				_tgt_hips = Vector3(0.22, -0.34, 0.0)
				_tgt_spine = Vector3(0.38, -0.48, 0.0)
				_tgt_head = Vector3(-0.30, 0.60, 0.0)
				_tgt_ua_r = Vector3(0.0, -0.25, 1.05)
				_tgt_fa_r = Vector3(0.0, 1.48, 0.0)
				_tgt_ua_l = Vector3(0.0, -1.08, -0.45)
				_tgt_fa_l = Vector3(0.0, -1.42, 0.0)
				_tgt_th_l = Vector3(-0.82, 0.0, 0.14)
				_tgt_sn_l = Vector3(1.48, 0.0, 0.0)
				_tgt_ft_l = Vector3(-0.56, 0.0, 0.0)
				_tgt_th_r = Vector3(-0.68, 0.0, -0.18)
				_tgt_sn_r = Vector3(1.38, 0.0, 0.0)
				_tgt_ft_r = Vector3(-0.48, 0.0, 0.0)
				_tw_hips = 0.94
				_tw_spine = 0.96
				_tw_head = 0.92
				_tw_arm_r = 0.94
				_tw_arm_l = 0.94
				_tw_leg_l = 0.96
				_tw_leg_r = 0.96
			elif ph == "active":
				out_blend_speed = 64.0
				var aq_u: float = clampf(0.58 + ease_out * 0.42, 0.0, 1.0)
				out_body_pos = Vector3(0.0, lerpf(0.20, 0.56, aq_u), 0.22)
				out_body_rot = Vector3(-0.28, lerpf(-0.42, TAU - 0.32, aq_u), -0.30)
				out_body_scale = Vector3(0.88, 1.22, 0.88)
				_tgt_hips = Vector3(-0.24, 0.18, -0.24)
				_tgt_spine = Vector3(-0.32, 0.28, -0.26)
				_tgt_head = Vector3(-0.18, -0.34, 0.26)
				_tgt_th_r = Vector3(lerpf(-1.68, -2.20, aq_u), 0.20, -0.36)
				_tgt_sn_r = Vector3(0.06, 0.0, 0.0)
				_tgt_ft_r = Vector3(0.55, 0.0, 0.0)
				_tgt_th_l = Vector3(-0.68, 0.0, 0.22)
				_tgt_sn_l = Vector3(1.52, 0.0, 0.0)
				_tgt_sh_r = Vector3(0.0, 0.14, -0.24)
				_tgt_ua_r = Vector3(0.0, 0.42, -1.28)
				_tgt_fa_r = Vector3(0.0, 0.35, 0.0)
				_tgt_ua_l = Vector3(0.0, 0.48, -0.45)
				_tgt_fa_l = Vector3(0.0, -0.55, 0.0)
				_tw_hips = 0.96
				_tw_spine = 0.96
				_tw_head = 0.92
				_tw_leg_r = 1.0
				_tw_leg_l = 0.96
				_tw_arm_r = 0.96
				_tw_arm_l = 0.94
			else:
				out_body_pos = Vector3(0.0, lerpf(0.36, 0.0, p), lerpf(0.14, 0.0, p))
				out_body_rot = Vector3(lerpf(-0.18, 0.0, p), lerpf(-0.22, 0.0, p), lerpf(-0.16, 0.0, p))
				_tgt_th_r = Vector3(lerpf(-1.45, -0.22, p), 0.0, lerpf(-0.22, 0.0, p))
				_tgt_sn_r = Vector3(lerpf(0.55, 0.35, p), 0.0, 0.0)
				_tw_leg_r = 0.88 * (1.0 - p * 0.65)
				_tw_spine = 0.72 * (1.0 - p * 0.65)

		"savage_ground_slam":
			# Lost Saga Savage Berserker D-hold: grounded upright overhead hoist (ZERO awkward backward limbo bend!) -> instant frame-1 crushing ground-smash!
			if ph == "windup":
				var lift_u: float = clampf(p * 1.45, 0.30, 1.0)
				out_body_pos = Vector3(0.0, 0.06 * lift_u, -0.10)
				out_body_rot = Vector3(-0.05 * lift_u, 0.0, 0.0)
				out_body_scale = Vector3(1.06, 0.96 + 0.08 * lift_u, 1.06)
				_tgt_hips = Vector3(-0.04, 0.0, 0.0)
				_tgt_spine = Vector3(-0.14 * lift_u, 0.0, 0.0)
				_tgt_head = Vector3(0.12, 0.0, 0.0)
				_tgt_sh_r = Vector3(0.0, -0.12, -0.44)
				_tgt_ua_r = Vector3(0.0, 0.26, -1.78)
				_tgt_fa_r = Vector3(0.0, 0.48, -0.18)
				if weapon_archetype in SWORD_ARCHETYPES:
					_tgt_hand_r = Vector3(-0.38, 0.0, 0.0)
				_tgt_sh_l = Vector3(0.0, 0.12, 0.44)
				_tgt_ua_l = Vector3(0.0, -0.26, 1.78)
				_tgt_fa_l = Vector3(0.0, -0.48, 0.18)
				# Wide braced power-squat feet planted solid on floor!
				_tgt_th_l = Vector3(-0.46, 0.0, 0.22)
				_tgt_sn_l = Vector3(0.84, 0.0, 0.0)
				_tgt_ft_l = Vector3(-0.36, 0.0, 0.0)
				_tgt_th_r = Vector3(-0.42, 0.0, -0.22)
				_tgt_sn_r = Vector3(0.78, 0.0, 0.0)
				_tgt_ft_r = Vector3(-0.34, 0.0, 0.0)
				out_leg_ik_l = LEG_PLANT
				out_leg_ik_r = LEG_PLANT
				out_leg_ik_w = 0.95
				_tw_hips = 0.94
				_tw_spine = 0.98
				_tw_head = 0.92
				_tw_arm_r = 1.0
				_tw_arm_l = 1.0
				_tw_leg_l = 0.92
				_tw_leg_r = 0.92
			elif ph == "active":
				out_blend_speed = 68.0
				# Snap directly to crushing floor-impact apex on frame 1 so hitstop freezes at peak ground-smash silhouette!
				var slam_t: float = clampf(0.76 + p * 1.24, 0.0, 1.0)
				var impact_sq: float = clampf(0.68 + p * 1.32, 0.0, 1.0)
				out_body_pos = Vector3(0.0, lerpf(0.04, -0.06, slam_t), lerpf(0.12, 0.24, slam_t))
				out_body_rot = Vector3(lerpf(0.24, 0.34, slam_t), 0.0, 0.0)
				out_body_scale = Vector3(
					lerpf(1.00, 1.18, impact_sq),
					lerpf(1.02, 0.82, impact_sq),
					lerpf(1.00, 1.16, impact_sq)
				)
				_tgt_hips = Vector3(0.22 * slam_t, 0.0, 0.0)
				_tgt_spine = Vector3(lerpf(0.48, 0.64, slam_t), 0.0, 0.0)
				_tgt_head = Vector3(lerpf(-0.24, -0.40, slam_t), 0.0, 0.0)
				var arm_y: float = lerpf(0.96, 1.44, slam_t)
				var arm_z: float = lerpf(0.24, 0.80, slam_t)
				_tgt_sh_r = Vector3(0.0, 0.20 * slam_t, 0.26 * slam_t)
				_tgt_ua_r = Vector3(0.0, arm_y, arm_z)
				_tgt_fa_r = Vector3(0.0, 0.14, 0.0)
				if weapon_archetype in SWORD_ARCHETYPES:
					_tgt_hand_r = Vector3(lerpf(0.22, 0.48, slam_t), 0.0, 0.0)
				_tgt_sh_l = Vector3(0.0, -0.20 * slam_t, -0.26 * slam_t)
				_tgt_ua_l = Vector3(0.0, -arm_y, -arm_z)
				_tgt_fa_l = Vector3(0.0, -0.14, 0.0)
				_tgt_th_l = Vector3(-0.62, 0.0, 0.22)
				_tgt_sn_l = Vector3(1.04, 0.0, 0.0)
				_tgt_ft_l = Vector3(-0.42, 0.0, 0.0)
				_tgt_th_r = Vector3(0.22, 0.0, -0.22)
				_tgt_sn_r = Vector3(0.44, 0.0, 0.0)
				out_leg_ik_l = LEG_PLANT
				out_leg_ik_r = LEG_PLANT
				out_leg_ik_w = 1.0
				_tw_hips = 0.96
				_tw_spine = 1.0
				_tw_head = 0.94
				_tw_arm_r = 1.0
				_tw_arm_l = 1.0
				_tw_leg_l = 0.94
				_tw_leg_r = 0.94
			else:
				out_body_pos = Vector3(0.0, 0.0, lerpf(0.22, 0.0, p))
				out_body_rot = Vector3(lerpf(0.30, 0.0, p), 0.0, 0.0)
				out_body_scale = Vector3.ONE.lerp(Vector3(1.14, 0.84, 1.14), 1.0 - p)
				out_leg_ik_l = LEG_PLANT
				out_leg_ik_r = LEG_PLANT
				out_leg_ik_w = 1.0 - p
				_tgt_hips = Vector3(lerpf(0.24, 0.0, p), 0.0, 0.0)
				_tgt_spine = Vector3(lerpf(0.68, 0.06, p), 0.0, 0.0)
				_tgt_ua_r = Vector3(0.0, lerpf(1.40, 0.45, p), lerpf(0.76, 0.85, p))
				_tgt_ua_l = Vector3(0.0, lerpf(-1.40, -0.45, p), lerpf(-0.76, -0.85, p))
				_tgt_th_l = Vector3(lerpf(-0.72, -0.24, p), 0.0, 0.20 * (1.0 - p))
				_tgt_sn_l = Vector3(lerpf(1.18, 0.40, p), 0.0, 0.0)
				_tw_hips = 0.90 * (1.0 - p * 0.6)
				_tw_spine = 0.95 * (1.0 - p * 0.6)
				_tw_arm_r = 0.95 * (1.0 - p * 0.6)
				_tw_arm_l = 0.95 * (1.0 - p * 0.6)
				_tw_leg_l = 0.88 * (1.0 - p * 0.6)

		"bounce_axe_slam":
			# UFC Balanced unmistakable overhead axe-kick (bare fist) OR Helm-Splitter vertical sword chop (blade_sword) -> Ground Bounce!
			var is_sword_chop: bool = (weapon_archetype in SWORD_ARCHETYPES)
			if ph == "windup":
				out_body_pos = Vector3(0.0, 0.24 * clampf(p * 1.4, 0.25, 1.0), -0.06)
				out_body_rot = Vector3(-0.18, -0.14, -0.06 if is_sword_chop else -0.10)
				out_body_scale = Vector3(0.94, 1.12, 0.94)
				_tgt_hips = Vector3(-0.14, 0.0, -0.04 if is_sword_chop else -0.10)
				_tgt_spine = Vector3(-0.26, -0.18, -0.04 if is_sword_chop else -0.08)
				_tgt_head = Vector3(0.16, 0.20, 0.04 if is_sword_chop else 0.08)
				if is_sword_chop:
					# Clean grounded/hop Helm-Splitter overhead sword hoist (NO high axe-kick foot!)
					_tgt_th_r = Vector3(-0.56, 0.0, -0.16)
					_tgt_sn_r = Vector3(1.10, 0.0, 0.0)
					_tgt_th_l = Vector3(-0.52, 0.0, 0.16)
					_tgt_sn_l = Vector3(1.02, 0.0, 0.0)
					_tgt_sh_r = Vector3(0.0, -0.10, -0.34)
					_tgt_ua_r = Vector3(0.0, 0.22, -1.72)
					_tgt_fa_r = Vector3(0.0, 0.44, -0.14)
					_tgt_hand_r = Vector3(-0.36, 0.0, 0.0)
					_tgt_sh_l = Vector3(0.0, 0.10, 0.30)
					_tgt_ua_l = Vector3(0.0, -0.26, 1.56)
					_tgt_fa_l = Vector3(0.0, -0.48, 0.14)
				else:
					_tgt_th_r = Vector3(-2.06, 0.08, -0.18)
					_tgt_sn_r = Vector3(0.16, 0.0, 0.0)
					_tgt_ft_r = Vector3(0.45, 0.0, 0.0)
					_tgt_th_l = Vector3(-0.36, 0.0, 0.14)
					_tgt_sn_l = Vector3(0.68, 0.0, 0.0)
					_tgt_ua_r = Vector3(0.0, 0.24, -1.52)
					_tgt_fa_r = Vector3(0.0, 0.42, 0.0)
					_tgt_ua_l = Vector3(0.0, -1.08, -0.42)
					_tgt_fa_l = Vector3(0.0, -1.15, 0.0)
				_tw_hips = 0.92
				_tw_spine = 0.95
				_tw_head = 0.90
				_tw_leg_r = 1.0
				_tw_leg_l = 0.88
				_tw_arm_r = 0.98
				_tw_arm_l = 0.94
			elif ph == "active":
				out_blend_speed = 66.0
				var drop_t: float = clampf(0.76 + p * 1.24, 0.0, 1.0)
				out_body_pos = Vector3(0.0, lerpf(0.14, -0.01, drop_t), lerpf(0.18, 0.36, drop_t))
				out_body_rot = Vector3(lerpf(-0.10, 0.26, drop_t), 0.12, 0.0)
				out_body_scale = Vector3(lerpf(0.94, 1.16, drop_t), lerpf(1.10, 0.84, drop_t), lerpf(0.94, 1.16, drop_t))
				_tgt_hips = Vector3(0.18 * drop_t, 0.12, 0.0)
				_tgt_spine = Vector3(lerpf(-0.14, 0.52, drop_t), 0.20, 0.0)
				_tgt_head = Vector3(-0.26 * drop_t, -0.22, 0.0)
				if is_sword_chop:
					_tgt_th_l = Vector3(-0.66, 0.0, 0.16)
					_tgt_sn_l = Vector3(1.10, 0.0, 0.0)
					_tgt_th_r = Vector3(0.42, 0.0, -0.16)
					_tgt_sn_r = Vector3(0.46, 0.0, 0.0)
					_tgt_ua_r = Vector3(0.0, lerpf(0.55, 1.38, drop_t), lerpf(-1.35, 0.72, drop_t))
					_tgt_fa_r = Vector3(0.0, 0.14, 0.0)
					_tgt_hand_r = Vector3(lerpf(-0.28, 0.48, drop_t), 0.0, 0.0)
					_tgt_ua_l = Vector3(0.0, -0.52, -0.82)
					_tgt_fa_l = Vector3(0.0, -1.25, 0.0)
				else:
					_tgt_th_r = Vector3(lerpf(-1.95, -0.58, drop_t), 0.04, -0.10)
					_tgt_sn_r = Vector3(lerpf(0.10, 0.62, drop_t), 0.0, 0.0)
					_tgt_th_l = Vector3(0.32, 0.0, 0.12)
					_tgt_sn_l = Vector3(0.42, 0.0, 0.0)
					_tgt_ua_r = Vector3(0.0, lerpf(0.55, 1.32, drop_t), lerpf(-1.15, 0.62, drop_t))
					_tgt_fa_r = Vector3(0.0, 0.16, 0.0)
					_tgt_ua_l = Vector3(0.0, -0.45, -0.78)
					_tgt_fa_l = Vector3(0.0, -1.35, 0.0)
				_tw_hips = 0.94
				_tw_spine = 0.98
				_tw_head = 0.90
				_tw_leg_r = 1.0
				_tw_leg_l = 0.88
				_tw_arm_r = 0.98
				_tw_arm_l = 0.88
			else:
				out_body_pos = Vector3(0.0, 0.0, lerpf(0.26, 0.0, p))
				out_body_rot = Vector3(lerpf(0.22, 0.0, p), lerpf(0.10, 0.0, p), 0.0)
				out_body_scale = Vector3.ONE.lerp(Vector3(1.10, 0.90, 1.10), 1.0 - p)
				_tgt_spine = Vector3(lerpf(0.44, 0.06, p), 0.0, 0.0)
				_tgt_ua_r = Vector3(0.0, lerpf(1.22, 0.45, p), lerpf(0.56, 0.85, p))
				_tw_spine = 0.84 * (1.0 - p * 0.65)
				_tw_arm_r = 0.86 * (1.0 - p * 0.65)

		"uppercut_launch":
			if ph == "windup":
				# Deep coil -Y crouching down cleanly without sinking feet underground
				out_body_pos = Vector3(0.0, -0.10, -0.06)
				out_body_rot.x = 0.14
				out_body_scale = Vector3(1.10, 0.90, 1.08)
				_tgt_hips = Vector3(0.20, -0.32, 0.0)
				_tgt_spine = Vector3(0.36, -0.52, 0.0)
				_tgt_head = Vector3(-0.26, 0.50, 0.0)
				_tgt_ua_r = Vector3(0.0, 0.25, 1.15)
				_tgt_fa_r = Vector3(0.0, 1.55, 0.0)
				_tgt_ua_l = Vector3(0.0, -0.88, -0.58)
				_tgt_fa_l = Vector3(0.0, -1.45, 0.0)
				_tgt_th_l = Vector3(-0.68, 0.0, 0.12)
				_tgt_sn_l = Vector3(1.28, 0.0, 0.0)
				_tgt_th_r = Vector3(-0.68, 0.0, -0.12)
				_tgt_sn_r = Vector3(1.28, 0.0, 0.0)
				_tw_hips = 0.86
				_tw_spine = 0.94
				_tw_head = 0.86
				_tw_arm_r = 0.96
				_tw_arm_l = 0.86
				_tw_leg_l = 0.88
				_tw_leg_r = 0.88
			elif ph == "active":
				# Rising +Y skyward uppercut punching forward & up (+Z/+Y)
				out_body_pos = Vector3(0.0, lerpf(0.18, 0.30, ease_out), 0.22)
				out_body_rot.x = 0.06
				out_body_scale = Vector3(0.92, 1.16, 0.94)
				_tgt_hips = Vector3(-0.08, 0.32, 0.0)
				_tgt_spine = Vector3(-0.14, 0.56, 0.0)
				_tgt_head = Vector3(-0.24, -0.58, 0.0)
				_tgt_sh_r = Vector3(0.0, 0.20, -0.22)
				_tgt_ua_r = Vector3(0.0, 0.49, -1.05)
				_tgt_fa_r = Vector3(0.0, 0.42, -0.16)
				_tgt_ua_l = Vector3(0.0, -0.35, -0.78)
				_tgt_fa_l = Vector3(0.0, -1.45, 0.0)
				_tgt_th_r = Vector3(-1.18, 0.0, -0.08)
				_tgt_sn_r = Vector3(1.42, 0.0, 0.0)
				_tgt_th_l = Vector3(0.28, 0.0, 0.08)
				_tgt_sn_l = Vector3(0.24, 0.0, 0.0)
				_tw_hips = 0.88
				_tw_spine = 0.96
				_tw_head = 0.86
				_tw_arm_r = 0.98
				_tw_arm_l = 0.88
				_tw_leg_r = 0.94
				_tw_leg_l = 0.82
			else:
				out_body_pos = Vector3(0.0, lerpf(0.18, 0.0, p), lerpf(0.16, 0.0, p))
				_tgt_spine = Vector3(lerpf(-0.12, 0.05, p), lerpf(0.42, 0.0, p), 0.0)
				_tgt_ua_r = Vector3(0.0, 0.45, lerpf(-0.90, 0.65, p))
				_tgt_fa_r = Vector3(0.0, lerpf(0.65, 1.45, p), 0.0)
				_tw_spine = 0.68 * (1.0 - p * 0.65)
				_tw_arm_r = 0.72 * (1.0 - p * 0.65)

		"body_hook_left":
			# Contract HIT-02: Crouched rib/liver-height horizontal left body hook (BOTH feet planted, ZERO head/torso overlap!)
			if ph == "windup":
				out_body_pos = Vector3(0.0, -0.15, -0.05)
				out_body_rot = Vector3(0.10, 0.28, 0.04)
				out_body_scale = Vector3(1.05, 0.93, 1.04)
				_tgt_hips_y_offset = -0.05
				_tgt_hips = Vector3(0.08, 0.30, 0.0)
				_tgt_spine = Vector3(0.16, 0.48, 0.06)
				_tgt_head = Vector3(-0.10, -0.52, 0.0)
				_tgt_sh_l = Vector3(0.0, 0.22, -0.12)
				_tgt_ua_l = Vector3(0.0, -0.52, -1.02)
				_tgt_fa_l = Vector3(0.0, -1.58, 0.0)
				_tgt_ua_r = Vector3(0.0, 0.94, 0.72)
				_tgt_fa_r = Vector3(0.0, 1.90, 0.0)
				_tgt_th_l = Vector3(-0.48, 0.0, 0.14)
				_tgt_sn_l = Vector3(0.84, 0.0, 0.0)
				_tgt_th_r = Vector3(-0.24, 0.0, -0.14)
				_tgt_sn_r = Vector3(0.62, 0.0, 0.0)
				out_leg_ik_l = LEG_PLANT
				out_leg_ik_r = LEG_PLANT
				out_leg_ik_w = 0.95
				_tw_hips = 0.88
				_tw_spine = 0.94
				_tw_head = 0.90
				_tw_arm_l = 0.98
				_tw_arm_r = 0.90
				_tw_leg_l = 0.90
				_tw_leg_r = 0.90
			elif ph == "active":
				out_blend_speed = 64.0
				out_body_pos = Vector3(0.0, -0.16, 0.16)
				out_body_rot = Vector3(0.09, -0.26, -0.05)
				out_body_scale = Vector3(0.98, 0.98, 1.08)
				_tgt_hips_y_offset = -0.06
				_tgt_hips = Vector3(0.08, -0.30, 0.0)
				_tgt_spine = Vector3(0.16, -0.58, -0.06)
				_tgt_head = Vector3(-0.10, 0.62, 0.0)
				# Left fist digs horizontally into liver/abdomen while head/chest stay upright behind (zero torso penetration!)
				_tgt_sh_l = Vector3(0.0, -0.28, -0.08)
				_tgt_ua_l = Vector3(0.16, -1.06, -0.32)
				_tgt_fa_l = Vector3(0.0, -1.00, 0.0)
				_tgt_ua_r = Vector3(0.0, 0.96, 0.78)
				_tgt_fa_r = Vector3(0.0, 1.94, 0.0)
				_tgt_th_l = Vector3(-0.52, 0.0, 0.14)
				_tgt_sn_l = Vector3(0.90, 0.0, 0.0)
				_tgt_ft_l = Vector3(-0.36, 0.0, 0.0)
				_tgt_th_r = Vector3(-0.16, 0.0, -0.14)
				_tgt_sn_r = Vector3(0.56, 0.0, 0.0)
				_tgt_ft_r = Vector3(-0.34, 0.0, 0.0)
				out_leg_ik_l = LEG_PLANT
				out_leg_ik_r = LEG_PLANT
				out_leg_ik_w = 1.0
				out_contact_fit = 0.78
				out_contact_fit_max = 0.28
				_tw_hips = 0.92
				_tw_spine = 0.98
				_tw_head = 0.92
				_tw_arm_l = 0.99
				_tw_arm_r = 0.92
				_tw_leg_l = 0.94
				_tw_leg_r = 0.94
			else:
				out_body_pos = Vector3(0.0, lerpf(-0.14, 0.0, p), lerpf(0.14, 0.0, p))
				out_body_rot = Vector3(lerpf(0.08, 0.0, p), lerpf(-0.22, 0.0, p), 0.0)
				_tgt_hips_y_offset = lerpf(-0.05, 0.0, p)
				_tgt_spine = Vector3(lerpf(0.14, 0.04, p), lerpf(-0.46, 0.0, p), 0.0)
				_tgt_ua_l = Vector3(0.0, lerpf(-1.00, -0.82, p), lerpf(-0.36, -0.75, p))
				_tgt_fa_l = Vector3(0.0, lerpf(-1.05, -1.65, p), 0.0)
				out_leg_ik_l = LEG_PLANT
				out_leg_ik_r = LEG_PLANT
				out_leg_ik_w = 1.0 - p
				_tw_spine = 0.78 * (1.0 - p * 0.65)
				_tw_arm_l = 0.84 * (1.0 - p * 0.65)

		"roundhouse_kick":
			# Contract MOT-01: Active kicking leg ALWAYS driven by move's contact limb (emit_socket), NEVER hardcoded c2/c4 mismatch!
			var use_left_kick: bool = (active_contact_limb == "left_foot" or active_contact_limb == "left_knee")
			if active_contact_limb == "":
				use_left_kick = (attack_id == "c2")
			if attack_id == "air_c" and ph == "active":
				use_left_kick = (sin(t * 26.0) >= 0.0)
			var is_high_kick: bool = (active_hit_zone == "head" or attack_id == "c4" or attack_id == "air_c")
			var sgn: float = -1.0 if use_left_kick else 1.0
			if ph == "windup":
				out_body_pos = Vector3(0.0, -0.02, -0.04)
				out_body_rot = Vector3(0.0, 0.42 * sgn, -0.14 * sgn)
				_tgt_hips = Vector3(0.0, 0.30 * sgn, -0.15 * sgn)
				_tgt_spine = Vector3(0.06, 0.35 * sgn, -0.12 * sgn)
				_tgt_head = Vector3(0.0, -0.45 * sgn, 0.14 * sgn)
				if use_left_kick:
					_tgt_th_l = Vector3(-1.15, 0.0, 0.38)
					_tgt_sn_l = Vector3(1.78, 0.0, 0.0)
					_tgt_th_r = Vector3(-0.28, 0.0, -0.16)
					_tgt_sn_r = Vector3(0.52, 0.0, 0.0)
				else:
					_tgt_th_r = Vector3(-1.15, 0.0, -0.38)
					_tgt_sn_r = Vector3(1.78, 0.0, 0.0)
					_tgt_th_l = Vector3(-0.28, 0.0, 0.16)
					_tgt_sn_l = Vector3(0.52, 0.0, 0.0)
				_tgt_ua_l = Vector3(0.0, -1.05, -0.55)
				_tgt_fa_l = Vector3(0.0, -1.65, 0.0)
				_tgt_ua_r = Vector3(0.0, 0.85, 0.55)
				_tgt_fa_r = Vector3(0.0, 1.65, 0.0)
				_tw_hips = 0.84
				_tw_spine = 0.88
				_tw_head = 0.86
				_tw_leg_r = 0.96
				_tw_leg_l = 0.96
				_tw_arm_l = 0.86
				_tw_arm_r = 0.86
			elif ph == "active":
				# Full sideways lean + crisp high/mid sweeping whip of kicking leg!
				out_blend_speed = 48.0
				out_body_pos = Vector3(-0.04 * sgn, 0.10 if is_high_kick else 0.04, 0.24)
				out_body_rot = Vector3(-0.12 if is_high_kick else 0.04, 0.58 * sgn, -0.44 * sgn)
				out_body_scale = Vector3(1.04, 0.98, 1.12)
				_tgt_hips = Vector3(-0.18 if is_high_kick else -0.08, 0.26 * sgn, -0.34 * sgn)
				_tgt_spine = Vector3(-0.14 if is_high_kick else -0.04, 0.42 * sgn, -0.32 * sgn)
				_tgt_head = Vector3(0.10, -0.78 * sgn, 0.42 * sgn)
				var kick_pitch: float = -1.62 if is_high_kick else -1.32
				var sweep_y: float = lerpf(-0.12, 0.48, ease_out) * sgn
				var sweep_z: float = lerpf(-1.08, -0.46, ease_out) * sgn
				var knee_ext: float = lerpf(0.42, 0.05, clampf(p * 2.4, 0.0, 1.0))
				if use_left_kick:
					_tgt_th_l = Vector3(kick_pitch, sweep_y, sweep_z)
					_tgt_sn_l = Vector3(knee_ext, 0.0, 0.0)
					_tgt_ft_l = Vector3(0.46, 0.0, 0.0)
					_tgt_th_r = Vector3(0.18, 0.0, -0.34)
					_tgt_sn_r = Vector3(0.24, 0.0, 0.0)
				else:
					_tgt_th_r = Vector3(kick_pitch, sweep_y, sweep_z)
					_tgt_sn_r = Vector3(knee_ext, 0.0, 0.0)
					_tgt_ft_r = Vector3(0.46, 0.0, 0.0)
					_tgt_th_l = Vector3(0.18, 0.0, 0.34)
					_tgt_sn_l = Vector3(0.24, 0.0, 0.0)
				_tgt_ua_l = Vector3(0.0, -0.95, -0.52)
				_tgt_fa_l = Vector3(0.0, -1.75, 0.0)
				_tgt_ua_r = Vector3(0.0, 0.35, 0.78)
				_tgt_fa_r = Vector3(0.0, 1.58, 0.0)
				_tw_hips = 0.94
				_tw_spine = 0.92
				_tw_head = 0.94
				_tw_leg_r = 1.0
				_tw_leg_l = 1.0
				_tw_arm_l = 0.88
				_tw_arm_r = 0.88
			else:
				out_body_pos = Vector3(0.0, lerpf(0.06, 0.0, p), lerpf(0.16, 0.0, p))
				out_body_rot = Vector3(lerpf(-0.08, 0.0, p), lerpf(0.36 * sgn, 0.0, p), lerpf(-0.28 * sgn, 0.0, p))
				if use_left_kick:
					_tgt_th_l = Vector3(lerpf(-1.15, -0.15, p), 0.0, lerpf(0.45, 0.0, p))
					_tgt_sn_l = Vector3(lerpf(1.35, 0.25, p), 0.0, 0.0)
					_tw_leg_l = 0.88 * (1.0 - p * 0.7)
				else:
					_tgt_th_r = Vector3(lerpf(-1.15, -0.15, p), 0.0, lerpf(-0.45, 0.0, p))
					_tgt_sn_r = Vector3(lerpf(1.35, 0.25, p), 0.0, 0.0)
					_tw_leg_r = 0.88 * (1.0 - p * 0.7)
				_tw_hips = 0.65 * (1.0 - p * 0.7)

		"knee_strike":
			# Contract MOT-03 / P1-3: True Abdominal Muay-Thai Spear Knee Strike!
			# Upper torso leans back slightly as counterbalance while pelvis & bent thigh spear forward into abdomen (~0.84m gut height) — zero torso/head overlap!
			var use_left_knee: bool = (active_contact_limb == "left_knee" or active_contact_limb == "left_foot")
			var k_sgn: float = -1.0 if use_left_knee else 1.0
			if ph == "windup":
				out_body_pos = Vector3(0.0, -0.06, -0.08)
				out_body_rot = Vector3(-0.04, -0.18 * k_sgn, 0.0)
				_tgt_hips = Vector3(0.04, -0.16 * k_sgn, 0.0)
				_tgt_spine = Vector3(0.06, -0.18 * k_sgn, 0.0)
				_tgt_head = Vector3(-0.04, 0.22 * k_sgn, 0.0)
				if use_left_knee:
					_tgt_th_l = Vector3(0.22, 0.0, 0.14)
					_tgt_sn_l = Vector3(1.92, 0.0, 0.0)
					_tgt_th_r = Vector3(-0.34, 0.0, -0.12)
					_tgt_sn_r = Vector3(0.66, 0.0, 0.0)
					out_leg_ik_r = LEG_PLANT
				else:
					_tgt_th_r = Vector3(0.22, 0.0, -0.14)
					_tgt_sn_r = Vector3(1.92, 0.0, 0.0)
					_tgt_th_l = Vector3(-0.34, 0.0, 0.12)
					_tgt_sn_l = Vector3(0.66, 0.0, 0.0)
					out_leg_ik_l = LEG_PLANT
				out_leg_ik_w = 0.90
				# Muay Thai guard hands poised at chest height before pulling into knee drive
				_tgt_ua_l = Vector3(0.0, -0.86, -0.34)
				_tgt_fa_l = Vector3(0.0, -1.18, 0.0)
				_tgt_ua_r = Vector3(0.0, 0.86, 0.34)
				_tgt_fa_r = Vector3(0.0, 1.18, 0.0)
				_tw_hips = 0.88
				_tw_spine = 0.90
				_tw_head = 0.86
				_tw_leg_r = 0.98
				_tw_leg_l = 0.98
				_tw_arm_l = 0.88
				_tw_arm_r = 0.88
			elif ph == "active":
				out_blend_speed = 66.0
				out_body_pos = Vector3(0.0, -0.06, 0.32)
				out_body_rot = Vector3(-0.20, 0.16 * k_sgn, 0.04 * k_sgn)
				out_body_scale = Vector3(0.98, 1.02, 1.06)
				_tgt_hips_y_offset = -0.05
				_tgt_hips = Vector3(-0.10, 0.24 * k_sgn, 0.0)
				_tgt_spine = Vector3(-0.22, 0.16 * k_sgn, 0.0)
				_tgt_head = Vector3(0.14, -0.20 * k_sgn, 0.0)
				if use_left_knee:
					_tgt_th_l = Vector3(-1.28, 0.05, 0.08)
					_tgt_sn_l = Vector3(1.98, 0.0, 0.0)
					_tgt_ft_l = Vector3(0.42, 0.0, 0.0)
					_tgt_th_r = Vector3(-0.20, 0.0, -0.14)
					_tgt_sn_r = Vector3(0.38, 0.0, 0.0)
					out_leg_ik_r = LEG_PLANT
				else:
					_tgt_th_r = Vector3(-1.28, -0.05, -0.08)
					_tgt_sn_r = Vector3(1.98, 0.0, 0.0)
					_tgt_ft_r = Vector3(0.42, 0.0, 0.0)
					_tgt_th_l = Vector3(-0.20, 0.0, 0.14)
					_tgt_sn_l = Vector3(0.38, 0.0, 0.0)
					out_leg_ik_l = LEG_PLANT
				out_leg_ik_w = 1.0
				out_contact_fit = 0.96
				out_contact_fit_max = 0.56
				# Hands pull sharply downward-back beside hips in Muay Thai spear-knee counterbalance!
				_tgt_ua_l = Vector3(0.0, -0.52, -0.88)
				_tgt_fa_l = Vector3(0.0, -1.62, 0.0)
				_tgt_ua_r = Vector3(0.0, 0.52, 0.88)
				_tgt_fa_r = Vector3(0.0, 1.62, 0.0)
				_tw_hips = 0.96
				_tw_spine = 0.96
				_tw_head = 0.92
				_tw_leg_r = 1.0
				_tw_leg_l = 1.0
				_tw_arm_l = 0.92
				_tw_arm_r = 0.92
			else:
				out_body_pos = Vector3(0.0, lerpf(-0.04, 0.0, p), lerpf(0.08, 0.0, p))
				out_body_rot = Vector3(lerpf(-0.12, 0.0, p), lerpf(0.12 * k_sgn, 0.0, p), 0.0)
				_tgt_hips_y_offset = lerpf(-0.04, 0.0, p)
				_tgt_spine = Vector3(lerpf(-0.10, 0.0, p), lerpf(0.10 * k_sgn, 0.0, p), 0.0)
				_tw_spine = 0.72 * (1.0 - p * 0.65)
				if use_left_knee:
					_tgt_th_l = Vector3(lerpf(-1.20, -0.14, p), 0.0, lerpf(0.08, 0.0, p))
					_tgt_sn_l = Vector3(lerpf(1.75, 0.24, p), 0.0, 0.0)
					out_leg_ik_r = LEG_PLANT
					_tw_leg_l = 0.92 * (1.0 - p * 0.65)
				else:
					_tgt_th_r = Vector3(lerpf(-1.20, -0.14, p), 0.0, lerpf(-0.08, 0.0, p))
					_tgt_sn_r = Vector3(lerpf(1.75, 0.24, p), 0.0, 0.0)
					out_leg_ik_l = LEG_PLANT
					_tw_leg_r = 0.92 * (1.0 - p * 0.65)
				out_leg_ik_w = 1.0 - p
				_tw_hips = 0.72 * (1.0 - p * 0.65)

		"low_sweep_kick":
			# Contract MOT-02: True Crouched Ankle-Sweep Silhouette!
			# Deep pelvis drop (-0.42m total), supporting leg squatted on ball-of-foot pivot, socket foot extended FAR FORWARD skimming low (~0.095m < support ankle!)
			var use_left_sw: bool = (active_contact_limb == "left_foot" or active_contact_limb == "left_knee")
			var sw_sgn: float = -1.0 if use_left_sw else 1.0
			if ph == "windup":
				out_body_pos = Vector3(0.0, -0.24, -0.05)
				out_body_rot = Vector3(0.14, 0.30 * sw_sgn, -0.08 * sw_sgn)
				_tgt_hips_y_offset = -0.14
				_tgt_hips = Vector3(0.12, 0.24 * sw_sgn, 0.0)
				_tgt_spine = Vector3(0.26, 0.34 * sw_sgn, 0.0)
				_tgt_head = Vector3(-0.22, -0.40 * sw_sgn, 0.0)
				if use_left_sw:
					_tgt_th_l = Vector3(-0.78, -0.24, 0.32)
					_tgt_sn_l = Vector3(1.12, 0.0, 0.0)
					_tgt_th_r = Vector3(-0.62, 0.14, -0.22)
					_tgt_sn_r = Vector3(1.42, 0.0, 0.0)
					out_leg_ik_l = LEG_HEIGHT
					out_leg_ik_h_l = 0.12
					out_leg_ik_r = LEG_PLANT
					out_leg_ik_h_r = 0.04
				else:
					_tgt_th_r = Vector3(-0.78, 0.24, -0.32)
					_tgt_sn_r = Vector3(1.12, 0.0, 0.0)
					_tgt_th_l = Vector3(-0.62, -0.14, 0.22)
					_tgt_sn_l = Vector3(1.42, 0.0, 0.0)
					out_leg_ik_r = LEG_HEIGHT
					out_leg_ik_h_r = 0.12
					out_leg_ik_l = LEG_PLANT
					out_leg_ik_h_l = 0.04
				out_leg_ik_w = 0.92
				_tgt_ua_l = Vector3(0.0, -0.85, -0.72)
				_tgt_fa_l = Vector3(0.0, -1.35, 0.0)
				_tgt_ua_r = Vector3(0.0, 0.85, 0.72)
				_tgt_fa_r = Vector3(0.0, 1.35, 0.0)
				_tw_hips = 0.94
				_tw_spine = 0.92
				_tw_head = 0.88
				_tw_leg_l = 0.98
				_tw_leg_r = 0.98
				_tw_arm_l = 0.86
				_tw_arm_r = 0.86
			elif ph == "active":
				out_blend_speed = 68.0
				var sw_u: float = clampf(0.62 + ease_out * 0.38, 0.0, 1.0)
				out_body_pos = Vector3(0.0, -0.22, 0.06)
				out_body_rot = Vector3(0.10, -0.24 * sw_sgn, -0.12 * sw_sgn)
				out_body_scale = Vector3(1.04, 0.94, 1.08)
				_tgt_hips_y_offset = -0.14
				_tgt_hips = Vector3(0.08, -0.20 * sw_sgn, -0.10 * sw_sgn)
				_tgt_spine = Vector3(0.24, -0.28 * sw_sgn, -0.10 * sw_sgn)
				_tgt_head = Vector3(-0.20, 0.38 * sw_sgn, 0.10 * sw_sgn)
				# Sweeping leg extends STRAIGHT FORWARD (-1.18 rad pitch, 0.05 shin) skimming ~0.095m above floor while supporting leg squats cleanly (~0.24m knee, ~0.18m ankle)!
				var low_yaw: float = lerpf(-0.24, 0.24, sw_u) * sw_sgn
				var low_z: float = lerpf(-0.22, -0.06, sw_u) * sw_sgn
				if use_left_sw:
					_tgt_th_l = Vector3(-1.18, low_yaw, -low_z)
					_tgt_sn_l = Vector3(0.05, 0.0, 0.0)
					_tgt_ft_l = Vector3(0.28, 0.0, 0.0)
					_tgt_th_r = Vector3(-0.56, 0.14, -0.24)
					_tgt_sn_r = Vector3(1.16, 0.0, 0.0)
					_tgt_ft_r = Vector3(-0.36, 0.0, 0.0)
					out_leg_ik_l = LEG_HEIGHT
					out_leg_ik_h_l = 0.092
					out_leg_ik_r = LEG_PLANT
					out_leg_ik_h_r = 0.052
					# Right hand braces low toward ground while left arm sweeps wide for balance!
					_tgt_ua_r = Vector3(0.18, 0.32, 1.12)
					_tgt_fa_r = Vector3(0.0, 0.42, 0.0)
					_tgt_ua_l = Vector3(0.0, -0.35, -0.82)
					_tgt_fa_l = Vector3(0.0, -0.95, 0.0)
				else:
					_tgt_th_r = Vector3(-1.18, low_yaw, low_z)
					_tgt_sn_r = Vector3(0.05, 0.0, 0.0)
					_tgt_ft_r = Vector3(0.28, 0.0, 0.0)
					_tgt_th_l = Vector3(-0.56, -0.14, 0.24)
					_tgt_sn_l = Vector3(1.16, 0.0, 0.0)
					_tgt_ft_l = Vector3(-0.36, 0.0, 0.0)
					out_leg_ik_r = LEG_HEIGHT
					out_leg_ik_h_r = 0.092
					out_leg_ik_l = LEG_PLANT
					out_leg_ik_h_l = 0.052
					_tgt_ua_l = Vector3(0.18, -0.32, -1.12)
					_tgt_fa_l = Vector3(0.0, -0.42, 0.0)
					_tgt_ua_r = Vector3(0.0, 0.35, 0.82)
					_tgt_fa_r = Vector3(0.0, 0.95, 0.0)
				out_leg_ik_w = 1.0
				out_contact_fit = 0.88
				out_contact_fit_max = 0.28
				_tw_hips = 0.98
				_tw_spine = 0.96
				_tw_head = 0.92
				_tw_leg_l = 1.0
				_tw_leg_r = 1.0
				_tw_arm_l = 0.92
				_tw_arm_r = 0.92
			else:
				out_body_pos = Vector3(0.0, lerpf(-0.24, 0.0, p), lerpf(0.22, 0.0, p))
				out_body_rot = Vector3(lerpf(0.12, 0.0, p), lerpf(-0.20 * sw_sgn, 0.0, p), lerpf(-0.12 * sw_sgn, 0.0, p))
				_tgt_hips_y_offset = lerpf(-0.14, 0.0, p)
				if use_left_sw:
					_tgt_th_l = Vector3(lerpf(-0.92, -0.16, p), 0.0, lerpf(0.18, 0.0, p))
					_tgt_sn_l = Vector3(lerpf(0.68, 0.26, p), 0.0, 0.0)
					_tw_leg_l = 0.92 * (1.0 - p * 0.65)
				else:
					_tgt_th_r = Vector3(lerpf(-0.92, -0.16, p), 0.0, lerpf(-0.18, 0.0, p))
					_tgt_sn_r = Vector3(lerpf(0.68, 0.26, p), 0.0, 0.0)
					_tw_leg_r = 0.92 * (1.0 - p * 0.65)
				out_leg_ik_l = LEG_PLANT
				out_leg_ik_r = LEG_PLANT
				out_leg_ik_w = 1.0 - p
				_tw_hips = 0.84 * (1.0 - p * 0.65)

		"spin_slash_360":
			if ph == "windup":
				out_body_pos = Vector3(0.0, -0.12, -0.05)
				out_body_rot = Vector3(0.10, 0.85, 0.0)
				out_body_scale = Vector3(1.06, 0.91, 1.06)
				_tgt_spine = Vector3(0.18, 0.56, 0.0)
				_tgt_ua_r = Vector3(0.0, 1.15, 0.35)
				_tgt_fa_r = Vector3(0.0, 1.10, 0.0)
				_tgt_ua_l = Vector3(0.0, -0.75, -0.45)
				_tgt_fa_l = Vector3(0.0, -1.25, 0.0)
				_tw_spine = 0.88
				_tw_arm_r = 0.92
				_tw_arm_l = 0.84
			elif ph == "active":
				out_blend_speed = 64.0
				out_body_pos = Vector3(0.0, 0.05, 0.30)
				# Full 360 degree whirlwind revolution!
				out_body_rot = Vector3(0.14, 0.85 - TAU * p, 0.0)
				out_body_scale = Vector3(1.08, 0.96, 1.08)
				_tgt_spine = Vector3(0.24, -0.48, 0.0)
				# Right sword arm extended horizontally outward for huge 360 slash arc
				_tgt_ua_r = Vector3(0.0, 0.22, 0.04)
				_tgt_fa_r = Vector3(0.0, 0.06, 0.0)
				_tgt_hand_r = Vector3(0.0, 0.25, 0.0)
				# Left arm swept wide opposite for balance / dual sword
				_tgt_ua_l = Vector3(0.0, -0.22, -0.06)
				_tgt_fa_l = Vector3(0.0, -0.10, 0.0)
				_tgt_th_l = Vector3(-0.35, 0.0, 0.28)
				_tgt_sn_l = Vector3(0.55, 0.0, 0.0)
				_tgt_th_r = Vector3(0.25, 0.0, -0.28)
				_tgt_sn_r = Vector3(0.45, 0.0, 0.0)
				_tw_spine = 0.92
				_tw_arm_r = 0.98
				_tw_arm_l = 0.94
				_tw_leg_l = 0.78
				_tw_leg_r = 0.78
			else:
				out_body_pos = Vector3(0.0, -0.04 * (1.0 - p), lerpf(0.22, 0.0, p))
				out_body_rot = Vector3(0.08 * (1.0 - p), lerpf(0.85, 0.0, p), 0.0)
				_tgt_spine = Vector3(0.12 * (1.0 - p), lerpf(-0.35, 0.0, p), 0.0)
				_tgt_ua_r = Vector3(0.0, 0.25, lerpf(0.10, 0.75, p))
				_tw_spine = 0.68 * (1.0 - p * 0.65)
				_tw_arm_r = 0.75 * (1.0 - p * 0.65)

		"iaido_draw_slash":
			if ph == "windup":
				# Deep crouched left-hip scabbard draw pose with grounded feet
				out_body_pos = Vector3(0.0, -0.10, -0.10)
				out_body_rot = Vector3(0.20, -0.14, 0.0)
				out_body_scale = Vector3(1.06, 0.92, 1.06)
				_tgt_hips = Vector3(0.18, 0.28, 0.0)
				_tgt_spine = Vector3(0.28, 0.48, 0.0)
				_tgt_head = Vector3(-0.28, -0.58, 0.0)
				_tgt_ua_r = Vector3(0.0, 1.12, 0.86)
				_tgt_fa_r = Vector3(0.0, 1.38, 0.0)
				_tgt_ua_l = Vector3(0.0, -0.58, -0.82)
				_tgt_fa_l = Vector3(0.0, -1.25, 0.0)
				_tgt_th_l = Vector3(-0.68, 0.0, 0.14)
				_tgt_sn_l = Vector3(1.26, 0.0, 0.0)
				_tgt_th_r = Vector3(-0.55, 0.0, -0.14)
				_tgt_sn_r = Vector3(1.12, 0.0, 0.0)
				_tw_hips = 0.88
				_tw_spine = 0.95
				_tw_head = 0.90
				_tw_arm_r = 0.96
				_tw_arm_l = 0.92
				_tw_leg_l = 0.88
				_tw_leg_r = 0.88
			elif ph == "active":
				# Explosive forward flash draw & diagonal upward-right slash across +Z front (frame-1 snap-through!)
				out_blend_speed = 66.0
				var sw_u: float = clampf(0.68 + ease_out * 0.32, 0.0, 1.0)
				out_body_pos = Vector3(0.0, -0.02, 0.42)
				out_body_rot = Vector3(0.16, 0.14, 0.0)
				out_body_scale = Vector3(0.95, 1.02, 1.16)
				_tgt_hips = Vector3(0.08, -0.22, 0.0)
				_tgt_spine = Vector3(0.18, -0.38, 0.0)
				_tgt_head = Vector3(-0.16, 0.48, 0.0)
				var slash_z: float = lerpf(0.45, -0.72, sw_u)
				var slash_y: float = lerpf(2.25, 1.28, sw_u)
				_tgt_ua_r = Vector3(0.0, slash_y, slash_z)
				_tgt_fa_r = Vector3(0.0, 0.10, 0.0)
				_tgt_ua_l = Vector3(0.0, -0.15, -0.78)
				_tgt_fa_l = Vector3(0.0, -0.85, 0.0)
				_tgt_th_l = Vector3(-0.58, 0.0, 0.12)
				_tgt_sn_l = Vector3(0.84, 0.0, 0.0)
				_tgt_th_r = Vector3(0.50, 0.0, -0.12)
				_tgt_sn_r = Vector3(0.36, 0.0, 0.0)
				_tw_hips = 0.90
				_tw_spine = 0.96
				_tw_head = 0.90
				_tw_arm_r = 0.98
				_tw_arm_l = 0.88
				_tw_leg_l = 0.84
				_tw_leg_r = 0.84
			else:
				# Zanshin blade-out cool finish returning to upright
				out_body_pos = Vector3(0.0, -0.01 * (1.0 - p), lerpf(0.32, 0.0, p))
				_tgt_spine = Vector3(0.12 * (1.0 - p), lerpf(-0.28, -0.05, p), 0.0)
				_tgt_ua_r = Vector3(0.0, lerpf(1.10, 0.55, p), lerpf(-0.55, 0.72, p))
				_tgt_fa_r = Vector3(0.0, lerpf(0.12, 1.15, p), 0.0)
				_tw_spine = 0.80 * (1.0 - p * 0.6)
				_tw_arm_r = 0.85 * (1.0 - p * 0.6)

		"sword_slash_right":
			# Crisp Lost Saga diagonal right-to-left sword cleave (upper-right -> lower-left across front!)
			if ph == "windup":
				out_body_pos = Vector3(0.0, -0.04, -0.08)
				out_body_rot = Vector3(0.06, -0.44, 0.0)
				out_body_scale = Vector3(1.06, 0.95, 1.05)
				_tgt_hips = Vector3(0.08, -0.34, 0.0)
				_tgt_spine = Vector3(0.10, -0.52, 0.0)
				_tgt_head = Vector3(-0.08, 0.68, 0.0)
				_tgt_ua_r = Vector3(0.0, -0.18, -0.96)
				_tgt_fa_r = Vector3(0.0, 1.12, 0.0)
				_tgt_hand_r = Vector3(0.28, 0.0, 0.0)
				_tgt_ua_l = Vector3(0.0, -0.92, -0.32)
				_tgt_fa_l = Vector3(0.0, -1.25, 0.0)
				_tgt_th_l = Vector3(-0.34, 0.0, 0.12)
				_tgt_sn_l = Vector3(0.62, 0.0, 0.0)
				_tgt_th_r = Vector3(0.22, 0.0, -0.12)
				_tgt_sn_r = Vector3(0.42, 0.0, 0.0)
				_tw_hips = 0.86
				_tw_spine = 0.94
				_tw_head = 0.90
				_tw_arm_r = 0.98
				_tw_arm_l = 0.88
				_tw_leg_l = 0.78
				_tw_leg_r = 0.78
			elif ph == "active":
				out_blend_speed = 66.0
				var sw_u: float = clampf(0.68 + ease_out * 0.32, 0.0, 1.0)
				out_body_pos = Vector3(0.0, -0.03, 0.36)
				out_body_rot = Vector3(0.18, 0.44, 0.0)
				out_body_scale = Vector3(0.94, 1.02, 1.15)
				_tgt_hips = Vector3(0.10, 0.38, 0.0)
				_tgt_spine = Vector3(0.24, 0.66, 0.0)
				_tgt_head = Vector3(-0.16, -0.82, 0.0)
				_tgt_ua_r = Vector3(0.0, lerpf(0.25, 1.88, sw_u), lerpf(-0.62, 0.56, sw_u))
				_tgt_fa_r = Vector3(0.0, 0.10, 0.0)
				_tgt_hand_r = Vector3(lerpf(0.10, -0.45, sw_u), 0.0, 0.0)
				_tgt_ua_l = Vector3(0.0, -0.22, -0.82)
				_tgt_fa_l = Vector3(0.0, -1.15, 0.0)
				_tgt_th_l = Vector3(-0.52, 0.0, 0.10)
				_tgt_sn_l = Vector3(0.76, 0.0, 0.0)
				_tgt_th_r = Vector3(0.46, 0.0, -0.10)
				_tgt_sn_r = Vector3(0.36, 0.0, 0.0)
				_tw_hips = 0.92
				_tw_spine = 0.98
				_tw_head = 0.92
				_tw_arm_r = 1.0
				_tw_arm_l = 0.90
				_tw_leg_l = 0.82
				_tw_leg_r = 0.82
			else:
				out_body_pos = Vector3(0.0, -0.01 * (1.0 - p), lerpf(0.26, 0.0, p))
				out_body_rot.y = lerpf(0.32, 0.0, p)
				_tgt_spine = Vector3(lerpf(0.20, 0.05, p), lerpf(0.46, 0.0, p), 0.0)
				_tgt_ua_r = Vector3(0.0, lerpf(1.62, 0.52, p), lerpf(0.48, 0.72, p))
				_tgt_fa_r = Vector3(0.0, lerpf(0.20, 1.25, p), 0.0)
				_tw_spine = 0.78 * (1.0 - p * 0.65)
				_tw_arm_r = 0.86 * (1.0 - p * 0.65)

		"sword_slash_left":
			# Crisp Lost Saga reverse left-to-right sword slash (lower-left -> upper-right backhand!)
			if ph == "windup":
				out_body_pos = Vector3(0.0, -0.05, -0.06)
				out_body_rot = Vector3(0.12, 0.44, 0.0)
				out_body_scale = Vector3(1.06, 0.95, 1.05)
				_tgt_hips = Vector3(0.10, 0.34, 0.0)
				_tgt_spine = Vector3(0.18, 0.54, 0.0)
				_tgt_head = Vector3(-0.12, -0.68, 0.0)
				_tgt_ua_r = Vector3(0.0, 1.72, 0.58)
				_tgt_fa_r = Vector3(0.0, 0.78, 0.0)
				_tgt_hand_r = Vector3(0.20, 0.0, 0.0)
				_tgt_ua_l = Vector3(0.0, -0.35, -0.78)
				_tgt_fa_l = Vector3(0.0, -1.25, 0.0)
				_tgt_th_l = Vector3(-0.36, 0.0, 0.12)
				_tgt_sn_l = Vector3(0.64, 0.0, 0.0)
				_tgt_th_r = Vector3(0.24, 0.0, -0.12)
				_tgt_sn_r = Vector3(0.44, 0.0, 0.0)
				_tw_hips = 0.86
				_tw_spine = 0.94
				_tw_head = 0.90
				_tw_arm_r = 0.98
				_tw_arm_l = 0.88
				_tw_leg_l = 0.78
				_tw_leg_r = 0.78
			elif ph == "active":
				out_blend_speed = 66.0
				var sw_u: float = clampf(0.68 + ease_out * 0.32, 0.0, 1.0)
				out_body_pos = Vector3(0.0, -0.02, 0.36)
				out_body_rot = Vector3(0.12, -0.44, 0.0)
				out_body_scale = Vector3(0.94, 1.02, 1.15)
				_tgt_hips = Vector3(0.06, -0.36, 0.0)
				_tgt_spine = Vector3(0.16, -0.60, 0.0)
				_tgt_head = Vector3(-0.12, 0.78, 0.0)
				_tgt_ua_r = Vector3(0.0, lerpf(1.68, -0.22, sw_u), lerpf(0.45, -0.72, sw_u))
				_tgt_fa_r = Vector3(0.0, 0.10, 0.0)
				_tgt_hand_r = Vector3(lerpf(0.12, -0.38, sw_u), 0.0, 0.0)
				_tgt_ua_l = Vector3(0.0, -0.88, -0.45)
				_tgt_fa_l = Vector3(0.0, -1.35, 0.0)
				_tgt_th_l = Vector3(-0.50, 0.0, 0.10)
				_tgt_sn_l = Vector3(0.72, 0.0, 0.0)
				_tgt_th_r = Vector3(0.44, 0.0, -0.10)
				_tgt_sn_r = Vector3(0.36, 0.0, 0.0)
				_tw_hips = 0.92
				_tw_spine = 0.98
				_tw_head = 0.92
				_tw_arm_r = 1.0
				_tw_arm_l = 0.90
				_tw_leg_l = 0.82
				_tw_leg_r = 0.82
			else:
				out_body_pos = Vector3(0.0, -0.01 * (1.0 - p), lerpf(0.26, 0.0, p))
				out_body_rot.y = lerpf(-0.32, 0.0, p)
				_tgt_spine = Vector3(lerpf(0.14, 0.05, p), lerpf(-0.42, 0.0, p), 0.0)
				_tgt_ua_r = Vector3(0.0, lerpf(-0.10, 0.52, p), lerpf(-0.56, 0.72, p))
				_tgt_fa_r = Vector3(0.0, lerpf(0.16, 1.25, p), 0.0)
				_tw_spine = 0.78 * (1.0 - p * 0.65)
				_tw_arm_r = 0.86 * (1.0 - p * 0.65)

		"overhead_slam":
			if ph == "windup":
				# Braced upright overhead hoist (NO backward limbo lean!)
				out_body_pos = Vector3(0.0, 0.10 * clampf(p * 1.35, 0.25, 1.0), -0.06)
				out_body_rot = Vector3(-0.08, 0.0, 0.0)
				out_body_scale = Vector3(1.02, 1.04, 1.02)
				_tgt_hips = Vector3(-0.06, 0.0, 0.0)
				_tgt_spine = Vector3(-0.16, 0.0, 0.0)
				_tgt_head = Vector3(0.14, 0.0, 0.0)
				_tgt_sh_r = Vector3(0.0, 0.0, -0.34)
				_tgt_ua_r = Vector3(0.0, 0.30, -1.56)
				_tgt_fa_r = Vector3(0.0, 0.42, -0.18)
				_tgt_sh_l = Vector3(0.0, 0.0, 0.34)
				_tgt_ua_l = Vector3(0.0, -0.30, 1.56)
				_tgt_fa_l = Vector3(0.0, -0.42, 0.18)
				_tgt_th_l = Vector3(-0.46, 0.0, 0.14)
				_tgt_sn_l = Vector3(0.88, 0.0, 0.0)
				_tgt_th_r = Vector3(-0.46, 0.0, -0.14)
				_tgt_sn_r = Vector3(0.88, 0.0, 0.0)
				_tw_hips = 0.88
				_tw_spine = 0.96
				_tw_head = 0.88
				_tw_arm_r = 0.98
				_tw_arm_l = 0.98
				_tw_leg_l = 0.86
				_tw_leg_r = 0.86
			elif ph == "active":
				# Frame-1 crushing floor impact snap!
				out_blend_speed = 66.0
				var slam_t: float = clampf(0.74 + p * 1.26, 0.0, 1.0)
				var drop_y: float = lerpf(0.08, -0.01, slam_t)
				var slam_squash: float = clampf(0.66 + p * 1.34, 0.0, 1.0)
				out_body_pos = Vector3(0.0, drop_y, 0.34)
				out_body_rot = Vector3(0.24, 0.0, 0.0)
				out_body_scale = Vector3(
					lerpf(0.98, 1.16, slam_squash),
					lerpf(1.04, 0.86, slam_squash),
					lerpf(0.98, 1.16, slam_squash)
				)
				_tgt_hips = Vector3(0.18, 0.0, 0.0)
				_tgt_spine = Vector3(0.52, 0.0, 0.0)
				_tgt_head = Vector3(-0.30, 0.0, 0.0)
				var arm_pitch_r: float = lerpf(0.95, 1.28, slam_t)
				var arm_drop_r: float = lerpf(-0.12, 0.44, slam_t)
				_tgt_ua_r = Vector3(0.0, arm_pitch_r, arm_drop_r)
				_tgt_fa_r = Vector3(0.0, 0.18, 0.0)
				_tgt_ua_l = Vector3(0.0, -arm_pitch_r, -arm_drop_r)
				_tgt_fa_l = Vector3(0.0, -0.18, 0.0)
				_tgt_th_l = Vector3(-0.60, 0.0, 0.14)
				_tgt_sn_l = Vector3(1.00, 0.0, 0.0)
				_tgt_th_r = Vector3(0.42, 0.0, -0.14)
				_tgt_sn_r = Vector3(0.46, 0.0, 0.0)
				_tw_hips = 0.90
				_tw_spine = 0.98
				_tw_head = 0.88
				_tw_arm_r = 0.98
				_tw_arm_l = 0.98
				_tw_leg_l = 0.86
				_tw_leg_r = 0.86
			else:
				out_body_pos = Vector3(0.0, 0.0, lerpf(0.22, 0.0, p))
				out_body_rot.x = lerpf(0.18, 0.0, p)
				out_body_scale = Vector3.ONE.lerp(Vector3(1.08, 0.94, 1.08), 1.0 - p)
				_tgt_spine = Vector3(lerpf(0.36, 0.05, p), 0.0, 0.0)
				_tgt_ua_r = Vector3(0.0, lerpf(1.15, 0.45, p), lerpf(0.32, 0.85, p))
				_tgt_ua_l = Vector3(0.0, lerpf(-1.15, -0.45, p), lerpf(-0.32, -0.85, p))
				_tw_spine = 0.80 * (1.0 - p * 0.65)
				_tw_arm_r = 0.82 * (1.0 - p * 0.65)
				_tw_arm_l = 0.82 * (1.0 - p * 0.65)

		"rapid_flurry":
			if ph == "windup":
				out_body_pos = Vector3(0.0, -0.02, -0.06)
				out_body_rot.x = 0.12
				_tgt_spine = Vector3(0.20, 0.0, 0.0)
				_tgt_ua_l = Vector3(0.0, -0.85, -0.68)
				_tgt_fa_l = Vector3(0.0, -1.88, 0.0)
				_tgt_ua_r = Vector3(0.0, 0.85, 0.68)
				_tgt_fa_r = Vector3(0.0, 1.88, 0.0)
				_tgt_th_l = Vector3(-0.28, 0.0, 0.12)
				_tgt_sn_l = Vector3(0.54, 0.0, 0.0)
				_tgt_th_r = Vector3(0.18, 0.0, -0.12)
				_tgt_sn_r = Vector3(0.36, 0.0, 0.0)
				_tw_spine = 0.85
				_tw_arm_l = 0.90
				_tw_arm_r = 0.90
				_tw_leg_l = 0.72
				_tw_leg_r = 0.72
			elif ph == "active":
				out_blend_speed = 48.0
				var fl: float = sin(t * 54.0)
				var l_ext: float = maxf(0.0, fl)
				var r_ext: float = maxf(0.0, -fl)
				out_body_pos = Vector3(fl * 0.035, -0.01, 0.25)
				out_body_rot.x = 0.18
				out_body_scale = Vector3(0.96, 1.00, 1.12)
				_tgt_spine = Vector3(0.22, -fl * 0.56, 0.0)
				_tgt_head = Vector3(-0.16, fl * 0.45, 0.0)
				_tgt_ua_l = Vector3(0.0, lerpf(-0.55, -1.05, l_ext), lerpf(-0.72, -0.06, l_ext))
				_tgt_fa_l = Vector3(0.0, lerpf(-1.82, -0.06, l_ext), 0.0)
				_tgt_ua_r = Vector3(0.0, lerpf(0.55, 1.05, r_ext), lerpf(0.72, 0.06, r_ext))
				_tgt_fa_r = Vector3(0.0, lerpf(1.82, 0.06, r_ext), 0.0)
				_tgt_th_l = Vector3(-0.44, 0.0, 0.10)
				_tgt_sn_l = Vector3(0.68, 0.0, 0.0)
				_tgt_th_r = Vector3(0.36, 0.0, -0.10)
				_tgt_sn_r = Vector3(0.38, 0.0, 0.0)
				_tw_spine = 0.94
				_tw_head = 0.88
				_tw_arm_l = 0.98
				_tw_arm_r = 0.98
				_tw_leg_l = 0.72
				_tw_leg_r = 0.72
			else:
				out_body_pos = Vector3(0.0, -0.01 * (1.0 - p), lerpf(0.18, 0.0, p))
				_tw_spine = 0.50 * (1.0 - p)
				_tw_arm_l = 0.55 * (1.0 - p)
				_tw_arm_r = 0.55 * (1.0 - p)

		"kunai_throw":
			if ph == "windup":
				# Right shoulder cocked back (-Y) ready to whip forward!
				out_body_pos = Vector3(0.0, -0.02, -0.06)
				out_body_rot = Vector3(0.06, -0.32, 0.0)
				_tgt_spine = Vector3(-0.08, -0.32, 0.0)
				_tgt_head = Vector3(0.06, 0.54, 0.0)
				_tgt_ua_r = Vector3(0.0, -0.25, -0.92)
				_tgt_fa_r = Vector3(0.0, 1.48, 0.0)
				_tgt_ua_l = Vector3(0.0, -1.05, -0.10)
				_tgt_fa_l = Vector3(0.0, -0.25, 0.0)
				_tgt_th_l = Vector3(-0.24, 0.0, 0.12)
				_tgt_sn_l = Vector3(0.44, 0.0, 0.0)
				_tw_spine = 0.88
				_tw_head = 0.86
				_tw_arm_r = 0.94
				_tw_arm_l = 0.88
				_tw_leg_l = 0.65
			elif ph == "active":
				# Right shoulder snaps forward (+Y) throwing straight ahead at +Z!
				out_body_pos = Vector3(0.0, -0.01, 0.18)
				out_body_rot = Vector3(0.14, 0.30, 0.0)
				_tgt_spine = Vector3(0.20, 0.50, 0.0)
				_tgt_head = Vector3(-0.14, -0.66, 0.0)
				_tgt_ua_r = Vector3(0.0, 0.77, 0.28)
				_tgt_fa_r = Vector3(0.0, 0.10, 0.0)
				_tgt_ua_l = Vector3(0.0, -0.25, -0.82)
				_tgt_fa_l = Vector3(0.0, -1.25, 0.0)
				_tgt_th_l = Vector3(-0.34, 0.0, 0.12)
				_tgt_sn_l = Vector3(0.56, 0.0, 0.0)
				_tw_spine = 0.92
				_tw_head = 0.88
				_tw_arm_r = 0.96
				_tw_arm_l = 0.88
				_tw_leg_l = 0.70
			else:
				out_body_pos = Vector3(0.0, 0.0, lerpf(0.12, 0.0, p))
				out_body_rot.y = lerpf(0.20, 0.0, p)
				_tw_spine = 0.55 * (1.0 - p)
				_tw_arm_r = 0.65 * (1.0 - p)

		"rasengan_charge":
			if ph == "windup":
				# Low braced stance cupping energy sphere near right hip/chest (-Y coil)
				out_body_pos = Vector3(0.0, -0.08, -0.08)
				out_body_rot.x = 0.14
				out_body_scale = Vector3(1.06, 0.93, 1.06)
				_tgt_hips = Vector3(0.12, -0.32, 0.0)
				_tgt_spine = Vector3(0.20, -0.52, 0.0)
				_tgt_head = Vector3(-0.18, 0.58, 0.0)
				_tgt_ua_r = Vector3(0.0, 0.45, 0.82)
				_tgt_fa_r = Vector3(0.0, 1.38, 0.0)
				_tgt_ua_l = Vector3(0.0, -0.95, -0.45)
				_tgt_fa_l = Vector3(0.0, -1.18, 0.0)
				_tgt_th_l = Vector3(-0.55, 0.0, 0.12)
				_tgt_sn_l = Vector3(1.06, 0.0, 0.0)
				_tgt_th_r = Vector3(-0.45, 0.0, -0.12)
				_tgt_sn_r = Vector3(0.94, 0.0, 0.0)
				_tw_hips = 0.84
				_tw_spine = 0.92
				_tw_head = 0.88
				_tw_arm_r = 0.95
				_tw_arm_l = 0.92
				_tw_leg_l = 0.82
				_tw_leg_r = 0.82
			elif ph == "active":
				# Explosive forward lunge slamming palm/sphere straight ahead (+Y drive -> +Z palm!)
				out_body_pos = Vector3(0.0, -0.02, 0.40)
				out_body_rot.x = 0.20
				out_body_scale = Vector3(0.95, 1.02, 1.14)
				_tgt_hips = Vector3(0.08, 0.34, 0.0)
				_tgt_spine = Vector3(0.24, 0.62, 0.0)
				_tgt_head = Vector3(-0.18, -0.72, 0.0)
				_tgt_sh_r = Vector3(0.0, 0.22, 0.0)
				_tgt_ua_r = Vector3(0.0, 0.39, 0.04)
				_tgt_fa_r = Vector3(0.0, 0.06, 0.0)
				_tgt_ua_l = Vector3(0.0, -0.45, -0.82)
				_tgt_fa_l = Vector3(0.0, -0.75, 0.0)
				_tgt_th_l = Vector3(-0.58, 0.0, 0.10)
				_tgt_sn_l = Vector3(0.84, 0.0, 0.0)
				_tgt_th_r = Vector3(0.48, 0.0, -0.10)
				_tgt_sn_r = Vector3(0.36, 0.0, 0.0)
				_tw_hips = 0.88
				_tw_spine = 0.96
				_tw_head = 0.90
				_tw_arm_r = 0.98
				_tw_arm_l = 0.88
				_tw_leg_l = 0.84
				_tw_leg_r = 0.84
			else:
				out_body_pos = Vector3(0.0, -0.01 * (1.0 - p), lerpf(0.28, 0.0, p))
				_tw_spine = 0.70 * (1.0 - p * 0.7)
				_tw_arm_r = 0.78 * (1.0 - p * 0.7)

		"beam_cast":
			var is_breath: bool = (attack_id == "a_s_kaido_bolo" or attack_id == "z_bijuu_beam" or attack_id == "a_s_itachi_fireball")
			if ph == "windup":
				out_body_pos = Vector3(0.0, -0.04, -0.08)
				out_body_rot.x = -0.12
				out_body_scale = Vector3(1.05, 0.95, 1.05)
				_tgt_th_l = Vector3(-0.28, 0.0, 0.14)
				_tgt_sn_l = Vector3(0.56, 0.0, 0.0)
				_tgt_th_r = Vector3(-0.24, 0.0, -0.14)
				_tgt_sn_r = Vector3(0.50, 0.0, 0.0)
				if is_breath:
					# Deep lung intake leaning head back & flaring arms wide
					_tgt_spine = Vector3(-0.28, 0.0, 0.0)
					_tgt_head = Vector3(-0.38, 0.0, 0.0)
					_tgt_ua_r = Vector3(0.0, -0.45, 0.35)
					_tgt_fa_r = Vector3(0.0, 0.65, 0.0)
					_tgt_ua_l = Vector3(0.0, 0.45, -0.35)
					_tgt_fa_l = Vector3(0.0, -0.65, 0.0)
				else:
					# Two-hand energy gather at right hip (-Y gather)
					_tgt_spine = Vector3(0.12, -0.40, 0.0)
					_tgt_head = Vector3(-0.08, 0.36, 0.0)
					_tgt_ua_r = Vector3(0.0, 0.55, 0.72)
					_tgt_fa_r = Vector3(0.0, 1.55, 0.0)
					_tgt_ua_l = Vector3(0.0, -1.05, -0.45)
					_tgt_fa_l = Vector3(0.0, -1.45, 0.0)
				_tw_spine = 0.90
				_tw_head = 0.90
				_tw_arm_r = 0.92
				_tw_arm_l = 0.92
				_tw_leg_l = 0.72
				_tw_leg_r = 0.72
			elif ph == "active":
				out_body_pos = Vector3(0.0, -0.02, 0.18)
				out_body_rot.x = 0.14
				out_body_scale = Vector3(1.06, 0.98, 1.08)
				if is_breath:
					_tgt_spine = Vector3(0.28, 0.0, 0.0)
					_tgt_head = Vector3(0.16, 0.0, 0.0)
					_tgt_ua_r = Vector3(0.0, -0.68, 0.52)
					_tgt_fa_r = Vector3(0.0, 0.45, 0.0)
					_tgt_ua_l = Vector3(0.0, 0.68, -0.52)
					_tgt_fa_l = Vector3(0.0, -0.45, 0.0)
				else:
					_tgt_spine = Vector3(0.20, 0.0, 0.0)
					_tgt_head = Vector3(-0.14, 0.0, 0.0)
					_tgt_ua_r = Vector3(0.0, 1.48, 0.06)
					_tgt_fa_r = Vector3(0.0, 0.14, 0.0)
					_tgt_ua_l = Vector3(0.0, -1.48, -0.06)
					_tgt_fa_l = Vector3(0.0, -0.14, 0.0)
				_tgt_th_l = Vector3(-0.46, 0.0, 0.16)
				_tgt_sn_l = Vector3(0.72, 0.0, 0.0)
				_tgt_th_r = Vector3(0.42, 0.0, -0.16)
				_tgt_sn_r = Vector3(0.42, 0.0, 0.0)
				_tw_spine = 0.94
				_tw_head = 0.92
				_tw_arm_r = 0.96
				_tw_arm_l = 0.96
				_tw_leg_l = 0.80
				_tw_leg_r = 0.80
			else:
				out_body_pos = Vector3(0.0, -0.01 * (1.0 - p), lerpf(0.12, 0.0, p))
				_tw_spine = 0.65 * (1.0 - p)
				_tw_arm_r = 0.72 * (1.0 - p)
				_tw_arm_l = 0.72 * (1.0 - p)

		"air_dive_kick":
			if ph == "windup":
				# Mid-air tight coil tuck before shooting diagonally downward
				out_body_pos = Vector3(0.0, 0.24, -0.04)
				out_body_rot = Vector3(-0.34, 0.22, 0.0)
				out_body_scale = Vector3(1.06, 0.90, 1.06)
				_tgt_hips = Vector3(-0.22, 0.0, 0.0)
				_tgt_spine = Vector3(0.38, 0.0, 0.0)
				_tgt_th_r = Vector3(-1.25, 0.0, -0.14)
				_tgt_sn_r = Vector3(1.85, 0.0, 0.0)
				_tgt_th_l = Vector3(-1.10, 0.0, 0.14)
				_tgt_sn_l = Vector3(1.75, 0.0, 0.0)
				_tgt_ua_r = Vector3(0.0, 0.65, 0.72)
				_tgt_ua_l = Vector3(0.0, -0.65, -0.72)
				_tw_hips = 0.84
				_tw_spine = 0.88
				_tw_leg_r = 0.94
				_tw_leg_l = 0.92
				_tw_arm_r = 0.85
				_tw_arm_l = 0.85
			elif ph == "active":
				# Dynamic Rider-Kick diagonal dive with right leg rammed forward-down!
				out_body_pos = Vector3(0.0, 0.04, 0.24)
				out_body_rot = Vector3(0.62, 0.24, -0.14)
				out_body_scale = Vector3(0.94, 0.98, 1.15)
				_tgt_hips = Vector3(-0.18, 0.18, 0.0)
				_tgt_spine = Vector3(-0.26, 0.24, 0.0)
				_tgt_head = Vector3(-0.28, -0.22, 0.0)
				_tgt_th_r = Vector3(-1.38, 0.08, -0.14)
				_tgt_sn_r = Vector3(0.08, 0.0, 0.0)
				_tgt_ft_r = Vector3(0.45, 0.0, 0.0)
				_tgt_th_l = Vector3(-0.48, 0.0, 0.18)
				_tgt_sn_l = Vector3(1.65, 0.0, 0.0)
				_tgt_ua_r = Vector3(0.0, -0.72, 0.48)
				_tgt_fa_r = Vector3(0.0, 0.45, 0.0)
				_tgt_ua_l = Vector3(0.0, 0.72, -0.48)
				_tgt_fa_l = Vector3(0.0, -0.45, 0.0)
				_tw_hips = 0.90
				_tw_spine = 0.92
				_tw_head = 0.88
				_tw_leg_r = 0.98
				_tw_leg_l = 0.94
				_tw_arm_r = 0.90
				_tw_arm_l = 0.90
			else:
				out_body_pos = Vector3(0.0, lerpf(0.02, 0.0, p), lerpf(0.14, 0.0, p))
				out_body_rot.x = lerpf(0.28, 0.0, p)
				_tw_leg_r = 0.65 * (1.0 - p)
				_tw_spine = 0.65 * (1.0 - p)

		"dash_shoulder_ram":
			if ph == "windup":
				out_body_pos = Vector3(0.0, -0.06, -0.08)
				out_body_rot = Vector3(0.14, -0.58, 0.0)
				out_body_scale = Vector3(1.06, 0.94, 1.06)
				_tgt_spine = Vector3(0.20, -0.38, 0.0)
				_tgt_ua_r = Vector3(0.0, 0.95, 0.78)
				_tgt_fa_r = Vector3(0.0, 1.68, 0.0)
				_tgt_th_l = Vector3(-0.42, 0.0, 0.12)
				_tgt_sn_l = Vector3(0.78, 0.0, 0.0)
				_tgt_th_r = Vector3(-0.34, 0.0, -0.12)
				_tgt_sn_r = Vector3(0.68, 0.0, 0.0)
				_tw_spine = 0.88
				_tw_arm_r = 0.90
				_tw_leg_l = 0.76
				_tw_leg_r = 0.76
			elif ph == "active":
				out_body_pos = Vector3(0.0, -0.02, 0.42)
				out_body_rot = Vector3(0.24, 0.92, -0.14)
				out_body_scale = Vector3(1.08, 0.95, 1.15)
				_tgt_spine = Vector3(0.24, 0.42, -0.18)
				_tgt_head = Vector3(-0.22, -0.92, 0.0)
				_tgt_ua_r = Vector3(0.0, 1.05, 0.82)
				_tgt_fa_r = Vector3(0.0, 1.72, 0.0)
				_tgt_ua_l = Vector3(0.0, 0.75, -0.55)
				_tgt_fa_l = Vector3(0.0, -0.45, 0.0)
				_tgt_th_l = Vector3(-0.70, 0.0, 0.12)
				_tgt_sn_l = Vector3(0.95, 0.0, 0.0)
				_tgt_th_r = Vector3(0.54, 0.0, -0.12)
				_tgt_sn_r = Vector3(0.42, 0.0, 0.0)
				_tw_spine = 0.92
				_tw_head = 0.92
				_tw_arm_r = 0.95
				_tw_arm_l = 0.88
				_tw_leg_l = 0.82
				_tw_leg_r = 0.82
			else:
				out_body_pos = Vector3(0.0, -0.01 * (1.0 - p), lerpf(0.28, 0.0, p))
				out_body_rot = Vector3(0.16 * (1.0 - p), lerpf(0.65, 0.0, p), 0.0)
				_tw_spine = 0.68 * (1.0 - p)
				_tw_arm_r = 0.70 * (1.0 - p)

		"grab_throw":
			if ph == "windup":
				# Two-hand forward clinch reach
				out_body_pos = Vector3(0.0, -0.03, 0.16)
				out_body_rot.x = 0.14
				_tgt_spine = Vector3(0.24, 0.0, 0.0)
				_tgt_ua_r = Vector3(0.0, 1.25, 0.15)
				_tgt_fa_r = Vector3(0.0, 0.55, 0.0)
				_tgt_ua_l = Vector3(0.0, -1.25, -0.15)
				_tgt_fa_l = Vector3(0.0, -0.55, 0.0)
				_tgt_th_l = Vector3(-0.34, 0.0, 0.12)
				_tgt_sn_l = Vector3(0.60, 0.0, 0.0)
				_tw_spine = 0.88
				_tw_arm_r = 0.94
				_tw_arm_l = 0.94
				_tw_leg_l = 0.72
			elif ph == "active":
				# Heavy over-shoulder / forward slam heave with compensated left/right arm yaw!
				out_body_pos = Vector3(0.0, -0.02, 0.22)
				out_body_rot = Vector3(0.20, 0.48, 0.0)
				out_body_scale = Vector3(1.06, 0.96, 1.10)
				_tgt_spine = Vector3(0.32, 0.44, 0.0)
				_tgt_head = Vector3(-0.20, -0.78, 0.0)
				var heave_z: float = lerpf(-0.92, 0.60, ease_out)
				_tgt_ua_r = Vector3(0.0, 0.62, heave_z)
				_tgt_fa_r = Vector3(0.0, 0.28, 0.0)
				_tgt_ua_l = Vector3(0.0, -1.85, -heave_z)
				_tgt_fa_l = Vector3(0.0, -0.28, 0.0)
				_tgt_th_l = Vector3(-0.38, 0.0, 0.12)
				_tgt_sn_l = Vector3(0.68, 0.0, 0.0)
				_tw_spine = 0.94
				_tw_head = 0.86
				_tw_arm_r = 0.96
				_tw_arm_l = 0.96
				_tw_leg_l = 0.74
			else:
				out_body_pos = Vector3(0.0, -0.01 * (1.0 - p), lerpf(0.14, 0.0, p))
				out_body_rot.y = lerpf(0.35, 0.0, p)
				_tw_spine = 0.65 * (1.0 - p)
				_tw_arm_r = 0.65 * (1.0 - p)
				_tw_arm_l = 0.65 * (1.0 - p)

		"guard_counter":
			if ph == "windup":
				out_body_pos = Vector3(0.0, -0.04, -0.04)
				_tgt_spine = Vector3(0.16, 0.0, 0.0)
				_tgt_ua_r = Vector3(0.0, 1.12, 0.48)
				_tgt_fa_r = Vector3(0.0, 1.68, -0.35)
				_tgt_ua_l = Vector3(0.0, -1.12, -0.48)
				_tgt_fa_l = Vector3(0.0, -1.68, 0.35)
				_tw_spine = 0.78
				_tw_arm_r = 0.92
				_tw_arm_l = 0.92
			elif ph == "active":
				out_body_pos = Vector3(0.0, 0.0, 0.22)
				out_body_rot.x = 0.14
				_tgt_spine = Vector3(0.20, 0.38, 0.0)
				_tgt_ua_r = Vector3(0.0, 1.25, 0.08)
				_tgt_fa_r = Vector3(0.0, 0.16, 0.0)
				_tgt_ua_l = Vector3(0.0, -0.88, -0.62)
				_tgt_fa_l = Vector3(0.0, -1.35, 0.0)
				_tw_spine = 0.90
				_tw_arm_r = 0.96
				_tw_arm_l = 0.88
			else:
				out_body_pos = Vector3(0.0, 0.0, lerpf(0.16, 0.0, p))
				_tw_spine = 0.55 * (1.0 - p)
				_tw_arm_r = 0.65 * (1.0 - p)

func _step_bone_state(b: float) -> void:
	_cur_hips_y_offset = lerpf(_cur_hips_y_offset, _tgt_hips_y_offset, b)
	_w_hips = lerpf(_w_hips, _tw_hips, b)
	_w_spine = lerpf(_w_spine, _tw_spine, b)
	_w_head = lerpf(_w_head, _tw_head, b)
	_w_arm_l = lerpf(_w_arm_l, _tw_arm_l, b)
	_w_arm_r = lerpf(_w_arm_r, _tw_arm_r, b)
	_w_leg_l = lerpf(_w_leg_l, _tw_leg_l, b)
	_w_leg_r = lerpf(_w_leg_r, _tw_leg_r, b)

	_cur_hips = _cur_hips.lerp(_tgt_hips, b)
	_cur_spine = _cur_spine.lerp(_tgt_spine, b)
	_cur_head = _cur_head.lerp(_tgt_head, b)
	_cur_sh_l = _cur_sh_l.lerp(_tgt_sh_l, b)
	_cur_ua_l = _cur_ua_l.lerp(_tgt_ua_l, b)
	_cur_fa_l = _cur_fa_l.lerp(_tgt_fa_l, b)
	_cur_hand_l = _cur_hand_l.lerp(_tgt_hand_l, b)
	_cur_sh_r = _cur_sh_r.lerp(_tgt_sh_r, b)
	_cur_ua_r = _cur_ua_r.lerp(_tgt_ua_r, b)
	_cur_fa_r = _cur_fa_r.lerp(_tgt_fa_r, b)
	_cur_hand_r = _cur_hand_r.lerp(_tgt_hand_r, b)
	_cur_th_l = _cur_th_l.lerp(_tgt_th_l, b)
	_cur_sn_l = _cur_sn_l.lerp(_tgt_sn_l, b)
	_cur_ft_l = _cur_ft_l.lerp(_tgt_ft_l, b)
	_cur_th_r = _cur_th_r.lerp(_tgt_th_r, b)
	_cur_sn_r = _cur_sn_r.lerp(_tgt_sn_r, b)
	_cur_ft_r = _cur_ft_r.lerp(_tgt_ft_r, b)

func _apply_bones_to_skeleton() -> void:
	if _skeleton == null:
		return

	# DEF-spine.001 has no rotation track in base_fighter.glb clips; always anchor from its rest pose.
	var sp1_idx: int = _bone_idx[BoneSlot.SPINE1]
	if sp1_idx >= 0:
		_skeleton.set_bone_pose_rotation(sp1_idx, _local_rest_rot[BoneSlot.SPINE1])

	if _w_hips > 0.002:
		_apply_rest_target(BoneSlot.HIPS, _cur_hips, _w_hips)

	var hips_idx: int = _bone_idx[BoneSlot.HIPS]
	if hips_idx >= 0:
		if absf(_cur_hips_y_offset) > 0.002:
			var hips_delta: Vector3 = _parent_rest_g_inv[BoneSlot.HIPS] * Vector3(0.0, _cur_hips_y_offset, 0.0)
			_skeleton.set_bone_pose_position(hips_idx, _local_rest_pos[BoneSlot.HIPS] + hips_delta)
			_hips_pos_dirty = true
		elif _hips_pos_dirty:
			_skeleton.set_bone_pose_position(hips_idx, _local_rest_pos[BoneSlot.HIPS])
			_hips_pos_dirty = false

	if _w_spine > 0.002:
		_apply_rest_target(BoneSlot.SPINE1, _cur_spine * 0.26, _w_spine)
		_apply_rest_target(BoneSlot.SPINE2, _cur_spine * 0.36, _w_spine)
		_apply_rest_target(BoneSlot.SPINE3, _cur_spine * 0.38, _w_spine)

	if _w_head > 0.002:
		_apply_rest_target(BoneSlot.NECK, _cur_head * 0.35, _w_head)
		_apply_rest_target(BoneSlot.HEAD, _cur_head * 0.65, _w_head)

	var limb_m: float = clampf(limb_weight_mult, 0.25, 1.0)
	if _w_arm_l * limb_m > 0.002:
		var al_w: float = _w_arm_l * limb_m
		if not _cur_sh_l.is_zero_approx():
			_apply_rest_target(BoneSlot.SHOULDER_L, _cur_sh_l, al_w * 0.85)
		_apply_rest_target(BoneSlot.UARM_L, _cur_ua_l, al_w)
		_apply_rest_target(BoneSlot.FARM_L, _cur_fa_l, al_w)
		if not _cur_hand_l.is_zero_approx():
			_apply_rest_target(BoneSlot.HAND_L, _cur_hand_l, al_w * 0.85)

	if _w_arm_r * limb_m > 0.002:
		var ar_w: float = _w_arm_r * limb_m
		if not _cur_sh_r.is_zero_approx():
			_apply_rest_target(BoneSlot.SHOULDER_R, _cur_sh_r, ar_w * 0.85)
		_apply_rest_target(BoneSlot.UARM_R, _cur_ua_r, ar_w)
		_apply_rest_target(BoneSlot.FARM_R, _cur_fa_r, ar_w)
		if not _cur_hand_r.is_zero_approx():
			_apply_rest_target(BoneSlot.HAND_R, _cur_hand_r, ar_w * 0.85)

	if _w_leg_l * limb_m > 0.002:
		var ll_w: float = _w_leg_l * limb_m
		_apply_rest_target(BoneSlot.THIGH_L, _cur_th_l, ll_w)
		_apply_rest_target(BoneSlot.SHIN_L, _cur_sn_l, ll_w)
		if not _cur_ft_l.is_zero_approx():
			_apply_rest_target(BoneSlot.FOOT_L, _cur_ft_l, ll_w * 0.85)

	if _w_leg_r * limb_m > 0.002:
		var lr_w: float = _w_leg_r * limb_m
		_apply_rest_target(BoneSlot.THIGH_R, _cur_th_r, lr_w)
		_apply_rest_target(BoneSlot.SHIN_R, _cur_sn_r, lr_w)
		if not _cur_ft_r.is_zero_approx():
			_apply_rest_target(BoneSlot.FOOT_R, _cur_ft_r, lr_w * 0.85)

func _apply_rest_target(slot: int, euler_model: Vector3, weight: float) -> void:
	var bi: int = _bone_idx[slot]
	if bi < 0:
		return
	var q_model: Quaternion = Quaternion.from_euler(euler_model)
	var p_inv: Quaternion = _parent_rest_g_inv[slot]
	var p_g: Quaternion = _parent_rest_g[slot]
	var l_rest: Quaternion = _local_rest_rot[slot]
	var q_target: Quaternion = (p_inv * q_model * p_g) * l_rest
	if weight >= 0.998:
		_skeleton.set_bone_pose_rotation(bi, q_target)
	else:
		var q_cur: Quaternion = _skeleton.get_bone_pose_rotation(bi)
		_skeleton.set_bone_pose_rotation(bi, q_cur.slerp(q_target, weight))
