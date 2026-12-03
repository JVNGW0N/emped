class_name ModularAvatarAssembler
extends Node3D

## HeroCraft (BioForge Studio) — Runtime Modular 3D Avatar Assembler (1812 P0 Standard)
## Shared Mannequin (Skeleton3D) + 2-Stage Lego Head & Crown Wig Socket + Bone-Shared Garment Layering
## with Body Sub-Mesh Occlusion Masking (0% skin-through-cloth clipping under extreme joint bends).

enum BodyRegionMask {
	NONE = 0,
	UPPER_ARMS = 1,
	FOREARMS = 2,
	TORSO_INNER = 4,
	THIGHS = 8,
	CALVES = 16,
	FEET = 32,
}

enum GarmentSlot {
	TOP,
	BOTTOM,
	COAT,
	GLOVES,
	SHOES,
	BACK_PROP,
}

enum BodyPreset {
	AGILE,
	BALANCED,
	HEAVY,
}

const MAX_ASSEMBLED_TRIS: int = 14500
const TARGET_MIN_TRIS: int = 8500
const MANNEQUIN_MIN_TRIS: int = 4000
const MANNEQUIN_MAX_TRIS: int = 4900
const UPPER_ARMS_MIN_TRIS: int = 450
const FOREARMS_MIN_TRIS: int = 350
const NECK_SEAM_STANDARD_Y: float = 1.38
const HEAD_WIG_SOCKET_LOCAL_OFFSET := Vector3(0.0, 0.165, 0.0)
const HEAD_WIG_SOCKET_NAME := "Head_Wig_Socket"

const MODULAR_FEMALE_MANNEQUIN_GLB := "res://assets/models/modular/mannequin_female_base.glb"
const MODULAR_FEMALE_HEAD_01_GLB := "res://assets/models/modular/head_female_01_anime.glb"
const MODULAR_WIG_02_BOB_GLB := "res://assets/models/modular/wig_02_twist_bob.glb"
const MODULAR_FEMALE_OUTFIT_01_GLB := "res://assets/models/modular/outfit_female_01_athletic_set.glb"
const MIXAMO_CORE_COMBAT_GLB := "res://assets/models/animations/mixamo/mixamo_core_combat.glb"

const TOON_SHADER := preload("res://shaders/toon_character.gdshader")
const OUTLINE_SHADER := preload("res://shaders/toon_outline.gdshader")
const HERO_COLOR_SCRIPT := preload("res://scripts/rig/hero_color_script.gd")
const CLOTH_PAINTERLY_AO_PATH := "res://assets/textures/char/cloth_painterly_ao.png"

# 52-bone 1:1 mapping from HeroCraft DEF-* / SkeletonProfileHumanoid -> VRoid J_Bip_*
const DEF_TO_JBIP_MAP := {
	"DEF-hips": "J_Bip_C_Hips",
	"DEF-spine.001": "J_Bip_C_Spine",
	"DEF-spine.002": "J_Bip_C_Chest",
	"DEF-spine.003": "J_Bip_C_UpperChest",
	"DEF-neck": "J_Bip_C_Neck",
	"DEF-head": "J_Bip_C_Head",
	"DEF-shoulder.L": "J_Bip_L_Shoulder",
	"DEF-upper_arm.L": "J_Bip_L_UpperArm",
	"DEF-forearm.L": "J_Bip_L_LowerArm",
	"DEF-hand.L": "J_Bip_L_Hand",
	"DEF-thumb.01.L": "J_Bip_L_Thumb1",
	"DEF-thumb.02.L": "J_Bip_L_Thumb2",
	"DEF-thumb.03.L": "J_Bip_L_Thumb3",
	"DEF-f_index.01.L": "J_Bip_L_Index1",
	"DEF-f_index.02.L": "J_Bip_L_Index2",
	"DEF-f_index.03.L": "J_Bip_L_Index3",
	"DEF-f_middle.01.L": "J_Bip_L_Middle1",
	"DEF-f_middle.02.L": "J_Bip_L_Middle2",
	"DEF-f_middle.03.L": "J_Bip_L_Middle3",
	"DEF-f_ring.01.L": "J_Bip_L_Ring1",
	"DEF-f_ring.02.L": "J_Bip_L_Ring2",
	"DEF-f_ring.03.L": "J_Bip_L_Ring3",
	"DEF-f_pinky.01.L": "J_Bip_L_Little1",
	"DEF-f_pinky.02.L": "J_Bip_L_Little2",
	"DEF-f_pinky.03.L": "J_Bip_L_Little3",
	"DEF-shoulder.R": "J_Bip_R_Shoulder",
	"DEF-upper_arm.R": "J_Bip_R_UpperArm",
	"DEF-forearm.R": "J_Bip_R_LowerArm",
	"DEF-hand.R": "J_Bip_R_Hand",
	"DEF-thumb.01.R": "J_Bip_R_Thumb1",
	"DEF-thumb.02.R": "J_Bip_R_Thumb2",
	"DEF-thumb.03.R": "J_Bip_R_Thumb3",
	"DEF-f_index.01.R": "J_Bip_R_Index1",
	"DEF-f_index.02.R": "J_Bip_R_Index2",
	"DEF-f_index.03.R": "J_Bip_R_Index3",
	"DEF-f_middle.01.R": "J_Bip_R_Middle1",
	"DEF-f_middle.02.R": "J_Bip_R_Middle2",
	"DEF-f_middle.03.R": "J_Bip_R_Middle3",
	"DEF-f_ring.01.R": "J_Bip_R_Ring1",
	"DEF-f_ring.02.R": "J_Bip_R_Ring2",
	"DEF-f_ring.03.R": "J_Bip_R_Ring3",
	"DEF-f_pinky.01.R": "J_Bip_R_Little1",
	"DEF-f_pinky.02.R": "J_Bip_R_Little2",
	"DEF-f_pinky.03.R": "J_Bip_R_Little3",
	"DEF-thigh.L": "J_Bip_L_UpperLeg",
	"DEF-shin.L": "J_Bip_L_LowerLeg",
	"DEF-foot.L": "J_Bip_L_Foot",
	"DEF-toe.L": "J_Bip_L_ToeBase",
	"DEF-thigh.R": "J_Bip_R_UpperLeg",
	"DEF-shin.R": "J_Bip_R_LowerLeg",
	"DEF-foot.R": "J_Bip_R_Foot",
	"DEF-toe.R": "J_Bip_R_ToeBase",
}

const HEAD_BONE_CANDIDATES: PackedStringArray = [
	"J_Bip_C_Head",
	"Head",
	"DEF-spine.006",
	"DEF-head",
	"mixamorig:Head",
	"head",
]

const NECK_BONE_CANDIDATES: PackedStringArray = [
	"J_Bip_C_Neck",
	"Neck",
	"DEF-spine.005",
	"DEF-neck",
	"mixamorig:Neck",
	"neck",
]

const HIPS_BONE_CANDIDATES: PackedStringArray = [
	"J_Bip_C_Hips",
	"Hips",
	"DEF-spine",
	"DEF-hips",
	"mixamorig:Hips",
]

const UPPER_CHEST_CANDIDATES: PackedStringArray = [
	"J_Bip_C_UpperChest",
	"UpperChest",
	"J_Bip_C_Chest",
	"Chest",
	"DEF-spine.003",
	"DEF-spine.002",
]

const LEFT_UPPER_ARM_CANDIDATES: PackedStringArray = ["J_Bip_L_UpperArm", "LeftUpperArm", "DEF-upper_arm.L", "mixamorig:LeftArm"]
const RIGHT_UPPER_ARM_CANDIDATES: PackedStringArray = ["J_Bip_R_UpperArm", "RightUpperArm", "DEF-upper_arm.R", "mixamorig:RightArm"]
const LEFT_LOWER_ARM_CANDIDATES: PackedStringArray = ["J_Bip_L_LowerArm", "LeftLowerArm", "DEF-forearm.L", "mixamorig:LeftForeArm"]
const RIGHT_LOWER_ARM_CANDIDATES: PackedStringArray = ["J_Bip_R_LowerArm", "RightLowerArm", "DEF-forearm.R", "mixamorig:RightForeArm"]
const LEFT_UPPER_LEG_CANDIDATES: PackedStringArray = ["J_Bip_L_UpperLeg", "LeftUpperLeg", "DEF-thigh.L", "mixamorig:LeftUpLeg"]
const RIGHT_UPPER_LEG_CANDIDATES: PackedStringArray = ["J_Bip_R_UpperLeg", "RightUpperLeg", "DEF-thigh.R", "mixamorig:RightUpLeg"]
const LEFT_LOWER_LEG_CANDIDATES: PackedStringArray = ["J_Bip_L_LowerLeg", "LeftLowerLeg", "DEF-shin.L", "mixamorig:LeftLeg"]
const RIGHT_LOWER_LEG_CANDIDATES: PackedStringArray = ["J_Bip_R_LowerLeg", "RightLowerLeg", "DEF-shin.R", "mixamorig:RightLeg"]

const REGION_KEYWORDS := {
	BodyRegionMask.UPPER_ARMS: ["mannequin_upper_arm", "mannequin_upper_arms", "body_upper_arm", "upper_arms", "upperarm"],
	BodyRegionMask.FOREARMS: ["mannequin_forearm", "mannequin_forearms", "body_forearm", "forearms", "lowerarm"],
	BodyRegionMask.TORSO_INNER: ["mannequin_torso", "body_torso", "torso_inner", "mannequin_chest"],
	BodyRegionMask.THIGHS: ["mannequin_thigh", "mannequin_thighs", "body_thigh", "thighs", "upperleg"],
	BodyRegionMask.CALVES: ["mannequin_calf", "mannequin_calves", "body_calf", "calves", "shin", "lowerleg"],
	BodyRegionMask.FEET: ["mannequin_foot", "mannequin_feet", "body_feet", "feet"],
}

var _mannequin_root: Node3D = null
var _skeleton: Skeleton3D = null
var _head_bone_idx: int = -1
var _neck_bone_idx: int = -1
var _head_wig_socket: BoneAttachment3D = null
var _wig_mount_pivot: Node3D = null
var _rigid_head_mount: Node3D = null

var _calibrated_neck_seam_y: float = NECK_SEAM_STANDARD_Y
var _avatar_scale_ratio: float = 1.0
var _active_body_preset: BodyPreset = BodyPreset.BALANCED
var _active_body_mask: int = BodyRegionMask.NONE

# BodyRegionMask bit -> Array[MeshInstance3D]
var _body_region_meshes: Dictionary = {}
# Array[MeshInstance3D] for always-visible mannequin parts (neck collar, 5-finger hands)
var _always_visible_mannequin_meshes: Array[MeshInstance3D] = []
# Active swapped head nodes (either skinned children of _skeleton or rigid children of _rigid_head_mount)
var _active_head_nodes: Array[Node3D] = []
var _active_head_mode: String = ""
# Active wig node inside _wig_mount_pivot
var _active_wig_node: Node3D = null
# GarmentSlot -> { "meshes": Array[MeshInstance3D], "props": Array[Node3D], "mask": int }
var _equipped_garments: Dictionary = {}

# Cached rest transforms for clean pose / preset resets
var _base_bone_rests: Dictionary = {}
var _anim_player: AnimationPlayer = null


func get_skeleton() -> Skeleton3D:
	return _skeleton


func get_animation_player() -> AnimationPlayer:
	return _anim_player


func get_head_wig_socket() -> BoneAttachment3D:
	return _head_wig_socket


func get_wig_mount_pivot() -> Node3D:
	return _wig_mount_pivot


func get_calibrated_neck_seam_y() -> float:
	return _calibrated_neck_seam_y


func get_active_body_preset() -> BodyPreset:
	return _active_body_preset


func load_mannequin_from_glb(glb_path: String) -> bool:
	var loaded_root := _instantiate_from_glb_or_scene(glb_path)
	if loaded_root == null:
		push_error("ModularAvatarAssembler: Failed to load mannequin GLB at '%s'" % glb_path)
		return false
	return setup_mannequin_from_node(loaded_root)


func setup_mannequin_from_node(root_node: Node3D) -> bool:
	if root_node == null:
		return false

	_clear_all_state()
	_mannequin_root = root_node
	if _mannequin_root.get_parent() != self:
		add_child(_mannequin_root)

	_skeleton = _find_first_skeleton(_mannequin_root)
	if _skeleton == null:
		push_error("ModularAvatarAssembler: No Skeleton3D found inside mannequin root.")
		return false

	_cache_skeleton_rest_poses()
	_head_bone_idx = _find_bone_by_candidates(_skeleton, HEAD_BONE_CANDIDATES)
	_neck_bone_idx = _find_bone_by_candidates(_skeleton, NECK_BONE_CANDIDATES)
	_calibrate_neck_and_scale()
	_register_mannequin_region_meshes()
	_ensure_head_and_wig_sockets()
	_recompute_body_mask()
	return true


func apply_body_preset(preset: BodyPreset) -> Dictionary:
	_active_body_preset = preset
	if _skeleton == null:
		return {"ok": false, "error": "NO_SKELETON"}

	# Reset bone pose scales first so presets never compound drift
	for b_idx in range(_skeleton.get_bone_count()):
		_skeleton.set_bone_pose_scale(b_idx, Vector3.ONE)

	var root_scale := Vector3.ONE
	var chest_scale := Vector3.ONE
	var arm_scale := Vector3.ONE
	var leg_scale := Vector3.ONE
	var slim_weight := 0.0
	var bulk_weight := 0.0

	match preset:
		BodyPreset.AGILE:
			root_scale = Vector3(0.94, 1.03, 0.94)
			chest_scale = Vector3(0.95, 1.0, 0.94)
			arm_scale = Vector3(0.94, 1.02, 0.94)
			leg_scale = Vector3(0.95, 1.02, 0.95)
			slim_weight = 1.0
		BodyPreset.BALANCED:
			root_scale = Vector3.ONE
			chest_scale = Vector3.ONE
			arm_scale = Vector3.ONE
			leg_scale = Vector3.ONE
		BodyPreset.HEAVY:
			root_scale = Vector3(1.14, 1.04, 1.14)
			chest_scale = Vector3(1.12, 1.02, 1.14)
			arm_scale = Vector3(1.12, 1.0, 1.12)
			leg_scale = Vector3(1.10, 1.0, 1.10)
			bulk_weight = 1.0

	if _mannequin_root != null:
		_mannequin_root.scale = root_scale

	_set_candidate_bone_scale(UPPER_CHEST_CANDIDATES, chest_scale)
	_set_candidate_bone_scale(LEFT_UPPER_ARM_CANDIDATES, arm_scale)
	_set_candidate_bone_scale(RIGHT_UPPER_ARM_CANDIDATES, arm_scale)
	_set_candidate_bone_scale(LEFT_UPPER_LEG_CANDIDATES, leg_scale)
	_set_candidate_bone_scale(RIGHT_UPPER_LEG_CANDIDATES, leg_scale)

	# Keep head bone crisp & un-pancaked under heavy torso scaling
	if _head_bone_idx >= 0:
		var inv_chest := Vector3(
			1.0 / maxf(chest_scale.x, 0.001),
			1.0 / maxf(chest_scale.y, 0.001),
			1.0 / maxf(chest_scale.z, 0.001)
		)
		_skeleton.set_bone_pose_scale(_head_bone_idx, inv_chest.lerp(Vector3.ONE, 0.55))

	# Optional BlendShape / ShapeKey synchronization across all shared meshes
	for mi in _collect_all_avatar_meshes():
		_apply_optional_blend_shape(mi, "body_slim", slim_weight)
		_apply_optional_blend_shape(mi, "body_bulk", bulk_weight)

	_refresh_wig_socket_alignment()
	return {
		"ok": true,
		"preset": preset,
		"root_scale": root_scale,
		"chest_scale": chest_scale,
		"head_wig_socket_valid": is_instance_valid(_head_wig_socket),
	}


func swap_head(head_source: Variant, skin_mode: String = "skinned", neck_seam_y: float = -1.0) -> bool:
	if _skeleton == null:
		return false
	_ensure_head_and_wig_sockets()

	var incoming := _resolve_source_node(head_source)
	if incoming == null:
		return false

	# Clear swap_head owner warning as well
	for old_node in _active_head_nodes:
		if is_instance_valid(old_node):
			old_node.free()
	_active_head_nodes.clear()

	var target_seam_y := _calibrated_neck_seam_y if neck_seam_y < 0.0 else neck_seam_y
	var mode_lower := skin_mode.strip_edges().to_lower()

	if mode_lower == "skinned":
		var src_skel := _find_first_skeleton(incoming)
		var meshes := _collect_mesh_instances(incoming)
		if meshes.is_empty():
			if incoming.get_parent() == null:
				incoming.free()
			return false
		var min_y := INF
		for m in meshes:
			var aabb := m.get_aabb()
			if aabb.size.length_squared() > 0.000001:
				min_y = minf(min_y, aabb.position.y)
		var seam_delta_y := 0.0
		if neck_seam_y >= 0.0 and is_finite(min_y):
			seam_delta_y = target_seam_y - min_y

		for m in meshes:
			var rebound := _rebind_mesh_to_mannequin_skeleton(m, src_skel)
			if seam_delta_y != 0.0 and rebound.skin == null:
				rebound.position.y += seam_delta_y
			_active_head_nodes.append(rebound)
		_active_head_mode = "skinned"
		if incoming.get_parent() == null and not _active_head_nodes.has(incoming):
			incoming.free()
	else:
		# Rigid helmet / robot head / animal mask mounted onto Head BoneAttachment3D
		if incoming.get_parent() != null:
			incoming.get_parent().remove_child(incoming)
		_rigid_head_mount.add_child(incoming)
		if neck_seam_y >= 0.0 and _head_bone_idx >= 0:
			var head_y := _skeleton.get_bone_global_rest(_head_bone_idx).origin.y
			incoming.position.y += (target_seam_y - head_y)
		_active_head_nodes.append(incoming)
		_active_head_mode = "rigid"

	_refresh_wig_socket_alignment()
	return not _active_head_nodes.is_empty()


func swap_wig(wig_source: Variant, local_offset: Vector3 = Vector3.ZERO) -> bool:
	if _skeleton == null:
		return false
	_ensure_head_and_wig_sockets()

	if is_instance_valid(_active_wig_node):
		if _active_wig_node.get_parent() != null:
			_active_wig_node.get_parent().remove_child(_active_wig_node)
		_active_wig_node.queue_free()
		_active_wig_node = null

	if wig_source == null or (wig_source is String and String(wig_source).is_empty()):
		return true

	var incoming := _resolve_source_node(wig_source)
	if incoming == null:
		return false

	# Strip any Skins from magnetic socket wigs so they ride cleanly on Head_Wig_Socket
	for mi in _collect_mesh_instances(incoming):
		mi.skin = null
		mi.skeleton = NodePath("")

	if incoming.get_parent() != null:
		incoming.get_parent().remove_child(incoming)
	_wig_mount_pivot.add_child(incoming)
	incoming.position = local_offset
	incoming.rotation = Vector3.ZERO
	_active_wig_node = incoming
	return true


func equip_garment(slot: GarmentSlot, garment_source: Variant, occluded_regions: int = 0) -> Dictionary:
	if _skeleton == null:
		return {"ok": false, "error": "NO_SKELETON"}

	var incoming := _resolve_source_node(garment_source)
	if incoming == null:
		return {"ok": false, "error": "INVALID_GARMENT_SOURCE"}

	unequip_garment(slot)

	var src_skel := _find_first_skeleton(incoming)
	var raw_meshes := _collect_mesh_instances(incoming)
	if raw_meshes.is_empty():
		if incoming.get_parent() == null:
			incoming.free()
		return {"ok": false, "error": "NO_MESH_IN_GARMENT"}

	var compatibility := _check_bone_compatibility(src_skel, raw_meshes)
	var attached_meshes: Array[MeshInstance3D] = []
	var attached_props: Array[Node3D] = []

	if slot == GarmentSlot.BACK_PROP and src_skel == null and not _has_skinned_mesh(raw_meshes):
		var back_bone := _find_bone_by_candidates(_skeleton, UPPER_CHEST_CANDIDATES)
		var back_attach := BoneAttachment3D.new()
		back_attach.name = "BackPropSocket"
		if back_bone >= 0:
			back_attach.bone_name = _skeleton.get_bone_name(back_bone)
		_skeleton.add_child(back_attach)
		if incoming.get_parent() != null:
			incoming.get_parent().remove_child(incoming)
		back_attach.add_child(incoming)
		attached_props.append(back_attach)
		for m in _collect_mesh_instances(incoming):
			attached_meshes.append(m)
	else:
		for m in raw_meshes:
			var rebound := _rebind_mesh_to_mannequin_skeleton(m, src_skel)
			attached_meshes.append(rebound)
		if incoming.get_parent() == null and not (incoming is MeshInstance3D and attached_meshes.has(incoming as MeshInstance3D)):
			incoming.free()

	_equipped_garments[slot] = {
		"meshes": attached_meshes,
		"props": attached_props,
		"mask": occluded_regions,
		"compatible_bones": compatibility.get("matched_bones", 0),
	}
	_recompute_body_mask()

	return {
		"ok": true,
		"slot": slot,
		"mesh_count": attached_meshes.size(),
		"occluded_regions": occluded_regions,
		"active_body_mask": _active_body_mask,
		"matched_bones": compatibility.get("matched_bones", 0),
	}


func unequip_garment(slot: GarmentSlot) -> void:
	if not _equipped_garments.has(slot):
		return
	var entry: Dictionary = _equipped_garments[slot]
	var meshes: Array = entry.get("meshes", [])
	for m in meshes:
		if is_instance_valid(m):
			if m.get_parent() != null:
				m.get_parent().remove_child(m)
			m.free()
	var props: Array = entry.get("props", [])
	for p in props:
		if is_instance_valid(p):
			if p.get_parent() != null:
				p.get_parent().remove_child(p)
			p.free()
	_equipped_garments.erase(slot)
	_recompute_body_mask()


func get_active_body_mask() -> int:
	return _active_body_mask


func is_body_region_visible(region: int) -> bool:
	if not _body_region_meshes.has(region):
		return (_active_body_mask & region) == 0
	var list: Array = _body_region_meshes[region]
	if list.is_empty():
		return (_active_body_mask & region) == 0
	for m in list:
		if is_instance_valid(m) and m.visible:
			return true
	return false


func get_registered_body_region_count() -> int:
	var count := 0
	for region_bit in [
		BodyRegionMask.UPPER_ARMS,
		BodyRegionMask.FOREARMS,
		BodyRegionMask.TORSO_INNER,
		BodyRegionMask.THIGHS,
		BodyRegionMask.CALVES,
		BodyRegionMask.FEET,
	]:
		if _body_region_meshes.has(region_bit) and (_body_region_meshes[region_bit] as Array).size() > 0:
			count += 1
	return count


func get_visible_triangle_count() -> int:
	var total := 0
	for mi in _collect_all_avatar_meshes():
		if is_instance_valid(mi) and mi.is_visible_in_tree():
			total += _count_mesh_triangles(mi.mesh)
		elif is_instance_valid(mi) and not is_inside_tree() and _is_node_chain_visible(mi):
			total += _count_mesh_triangles(mi.mesh)
	return total


func get_total_loaded_triangle_count() -> int:
	var total := 0
	for mi in _collect_all_avatar_meshes():
		if is_instance_valid(mi):
			total += _count_mesh_triangles(mi.mesh)
	return total


func validate_assembly() -> Dictionary:
	var errors: Array[String] = []
	var all_garments_shared := true
	var garment_mesh_total := 0

	if _skeleton == null:
		errors.append("MISSING_SKELETON")
	if not is_instance_valid(_head_wig_socket) or _head_wig_socket.get_parent() != _skeleton:
		errors.append("MISSING_HEAD_WIG_SOCKET")

	for slot in _equipped_garments.keys():
		var entry: Dictionary = _equipped_garments[slot]
		if int(slot) == GarmentSlot.BACK_PROP and (entry.get("props", []) as Array).size() > 0:
			continue
		for m in entry.get("meshes", []):
			var mi := m as MeshInstance3D
			if not is_instance_valid(mi):
				all_garments_shared = false
				errors.append("INVALID_GARMENT_MESH")
				continue
			garment_mesh_total += 1
			if mi.get_parent() != _skeleton or mi.skeleton != NodePath(".."):
				all_garments_shared = false
				errors.append("GARMENT_SKELETON_MISMATCH:%s" % mi.name)

	var mask_ocult_ok := true
	for region_bit in _body_region_meshes.keys():
		var should_hide := (_active_body_mask & int(region_bit)) != 0
		for m in _body_region_meshes[region_bit]:
			var mi := m as MeshInstance3D
			if is_instance_valid(mi) and mi.visible == should_hide:
				mask_ocult_ok = false
				errors.append("MASK_VISIBILITY_MISMATCH:%d" % int(region_bit))

	var vis_tris := get_visible_triangle_count()
	var budget_ok := vis_tris <= MAX_ASSEMBLED_TRIS
	if not budget_ok:
		errors.append("TRIANGLE_BUDGET_EXCEEDED:%d>%d" % [vis_tris, MAX_ASSEMBLED_TRIS])

	return {
		"ok": errors.is_empty(),
		"errors": errors,
		"skeleton_valid": _skeleton != null,
		"head_wig_socket_valid": is_instance_valid(_head_wig_socket),
		"all_garments_shared_skeleton": all_garments_shared,
		"garment_mesh_count": garment_mesh_total,
		"mask_occlusion_consistent": mask_ocult_ok,
		"active_body_mask": _active_body_mask,
		"registered_regions": get_registered_body_region_count(),
		"visible_triangles": vis_tris,
		"total_loaded_triangles": get_total_loaded_triangle_count(),
		"within_max_budget": budget_ok,
		"within_target_band": vis_tris >= TARGET_MIN_TRIS and vis_tris <= MAX_ASSEMBLED_TRIS,
	}


func apply_test_bend_pose(elbow_deg: float = 115.0, knee_deg: float = 95.0) -> void:
	if _skeleton == null:
		return
	reset_pose()

	var fwd_z := _detect_character_forward_z()
	# Lower upper arms DOWNWARD (-Y) 36 deg from T-pose + bring slightly forward so both elbows sit beside the chest,
	# then bend forearms 115 deg FORWARD & UPWARD into a clean separated martial high-guard (0% hand overlap, 5 fingers clear!).
	_rotate_bone_model_space(LEFT_UPPER_ARM_CANDIDATES, Vector3(0.0, 0.0, -fwd_z), 36.0)
	_rotate_bone_model_space(RIGHT_UPPER_ARM_CANDIDATES, Vector3(0.0, 0.0, fwd_z), 36.0)
	_rotate_bone_model_space(LEFT_UPPER_ARM_CANDIDATES, Vector3(0.0, -1.0, 0.0), 16.0)
	_rotate_bone_model_space(RIGHT_UPPER_ARM_CANDIDATES, Vector3(0.0, 1.0, 0.0), 16.0)
	_rotate_bone_model_space(LEFT_UPPER_ARM_CANDIDATES, Vector3(-fwd_z, 0.0, 0.0), 38.0)
	_rotate_bone_model_space(RIGHT_UPPER_ARM_CANDIDATES, Vector3(fwd_z, 0.0, 0.0), 38.0)

	# Forward-chest 115-deg elbow flexion keeping Left & Right hands cleanly separated (~34cm apart) in front of chest!
	_rotate_bone_model_space(LEFT_LOWER_ARM_CANDIDATES, Vector3(0.0, -0.92, -0.38 * fwd_z).normalized(), elbow_deg)
	_rotate_bone_model_space(RIGHT_LOWER_ARM_CANDIDATES, Vector3(0.0, 0.92, -0.38 * fwd_z).normalized(), elbow_deg)

	# Fan all 5 fingers naturally & supinate wrists so open 5-finger palms face the camera clearly!
	if _skeleton.find_bone("J_Bip_L_Thumb1") >= 0 and fwd_z < 0.0:
		_rotate_bone_local_euler("J_Bip_L_LowerArm", Vector3(-34.0, -elbow_deg * 0.88, 22.0))
		_rotate_bone_local_euler("J_Bip_R_LowerArm", Vector3(-34.0, elbow_deg * 0.88, -22.0))
		_apply_open_five_finger_fan()
		_rotate_bone_local_euler("J_Bip_L_Hand", Vector3(-24.0, 28.0, -20.0))
		_rotate_bone_local_euler("J_Bip_R_Hand", Vector3(-24.0, -28.0, 20.0))

	# Fighting stance hip + knee bend (95 deg)
	_rotate_bone_model_space(LEFT_UPPER_LEG_CANDIDATES, Vector3(fwd_z, 0.0, 0.0), 32.0)
	_rotate_bone_model_space(RIGHT_UPPER_LEG_CANDIDATES, Vector3(fwd_z, 0.0, 0.0), 20.0)
	_rotate_bone_model_space(LEFT_LOWER_LEG_CANDIDATES, Vector3(-fwd_z, 0.0, 0.0), knee_deg)
	_rotate_bone_model_space(RIGHT_LOWER_LEG_CANDIDATES, Vector3(-fwd_z, 0.0, 0.0), knee_deg * 0.65)


func apply_relaxed_apose() -> void:
	if _skeleton == null:
		return
	reset_pose()
	var fwd_z := _detect_character_forward_z()
	# Lower arms DOWNWARD (-Y) 40 deg from horizontal T-pose + slight supination so all 10 spread fingers read cleanly!
	_rotate_bone_model_space(LEFT_UPPER_ARM_CANDIDATES, Vector3(0.0, 0.0, -fwd_z), 40.0)
	_rotate_bone_model_space(RIGHT_UPPER_ARM_CANDIDATES, Vector3(0.0, 0.0, fwd_z), 40.0)
	_rotate_bone_model_space(LEFT_UPPER_ARM_CANDIDATES, Vector3(0.0, -1.0, 0.0), 10.0)
	_rotate_bone_model_space(RIGHT_UPPER_ARM_CANDIDATES, Vector3(0.0, 1.0, 0.0), 10.0)
	_rotate_bone_model_space(LEFT_LOWER_ARM_CANDIDATES, Vector3(-fwd_z, 0.0, 0.0), 24.0)
	_rotate_bone_model_space(RIGHT_LOWER_ARM_CANDIDATES, Vector3(fwd_z, 0.0, 0.0), 24.0)
	_rotate_bone_model_space(LEFT_LOWER_ARM_CANDIDATES, Vector3(0.0, -1.0, 0.0), 12.0)
	_rotate_bone_model_space(RIGHT_LOWER_ARM_CANDIDATES, Vector3(0.0, 1.0, 0.0), 12.0)
	if fwd_z < 0.0:
		_apply_open_five_finger_fan()


func _detect_character_forward_z() -> float:
	# Returns -1.0 when character nose/left-arm follows glTF -Z forward (left arm at -X), +1.0 when +Z forward.
	var l_idx := _find_bone_by_candidates(_skeleton, LEFT_UPPER_ARM_CANDIDATES)
	if l_idx >= 0:
		var lx := _skeleton.get_bone_global_rest(l_idx).origin.x
		if lx < -0.01:
			return -1.0
		if lx > 0.01:
			return 1.0
	return -1.0


func _rotate_bone_local_euler(bone_name: String, euler_deg: Vector3) -> void:
	if _skeleton == null:
		return
	var idx := _skeleton.find_bone(bone_name)
	if idx < 0:
		return
	var base_rot := _skeleton.get_bone_rest(idx).basis.get_rotation_quaternion()
	var dq := Quaternion.from_euler(Vector3(
		deg_to_rad(euler_deg.x),
		deg_to_rad(euler_deg.y),
		deg_to_rad(euler_deg.z)
	))
	_skeleton.set_bone_pose_rotation(idx, base_rot * dq)


func _apply_open_five_finger_fan() -> void:
	if _skeleton == null:
		return
	_rotate_bone_local_euler("J_Bip_L_Hand", Vector3(-16.0, 0.0, 0.0))
	_rotate_bone_local_euler("J_Bip_R_Hand", Vector3(-16.0, 0.0, 0.0))
	_rotate_bone_local_euler("J_Bip_L_Thumb1", Vector3(14.0, -16.0, -14.0))
	_rotate_bone_local_euler("J_Bip_R_Thumb1", Vector3(14.0, 16.0, 14.0))
	_rotate_bone_local_euler("J_Bip_L_Index1", Vector3(0.0, -7.0, 0.0))
	_rotate_bone_local_euler("J_Bip_L_Ring1", Vector3(0.0, 6.0, 0.0))
	_rotate_bone_local_euler("J_Bip_L_Little1", Vector3(0.0, 12.0, 0.0))
	_rotate_bone_local_euler("J_Bip_R_Index1", Vector3(0.0, 7.0, 0.0))
	_rotate_bone_local_euler("J_Bip_R_Ring1", Vector3(0.0, -6.0, 0.0))
	_rotate_bone_local_euler("J_Bip_R_Little1", Vector3(0.0, -12.0, 0.0))


func reset_pose() -> void:
	if _skeleton == null:
		return
	for b_idx in range(_skeleton.get_bone_count()):
		var rest_t: Transform3D = _base_bone_rests.get(b_idx, _skeleton.get_bone_rest(b_idx))
		_skeleton.set_bone_pose_position(b_idx, rest_t.origin)
		_skeleton.set_bone_pose_rotation(b_idx, rest_t.basis.get_rotation_quaternion())


# -----------------------------------------------------------------------------
# Internal Implementation
# -----------------------------------------------------------------------------

func _clear_all_state() -> void:
	_equipped_garments.clear()
	_active_head_nodes.clear()
	_active_wig_node = null
	_body_region_meshes.clear()
	_always_visible_mannequin_meshes.clear()
	_base_bone_rests.clear()
	_active_body_mask = BodyRegionMask.NONE
	_active_body_preset = BodyPreset.BALANCED
	_head_bone_idx = -1
	_neck_bone_idx = -1
	_head_wig_socket = null
	_wig_mount_pivot = null
	_rigid_head_mount = null
	_anim_player = null
	_skeleton = null

	if is_instance_valid(_mannequin_root):
		if _mannequin_root.get_parent() != null:
			_mannequin_root.get_parent().remove_child(_mannequin_root)
		_mannequin_root.free()
		_mannequin_root = null


func _cache_skeleton_rest_poses() -> void:
	_base_bone_rests.clear()
	if _skeleton == null:
		return
	for b_idx in range(_skeleton.get_bone_count()):
		_base_bone_rests[b_idx] = _skeleton.get_bone_rest(b_idx)


func _calibrate_neck_and_scale() -> void:
	_calibrated_neck_seam_y = NECK_SEAM_STANDARD_Y
	_avatar_scale_ratio = 1.0
	if _skeleton == null:
		return
	if _head_bone_idx >= 0:
		var head_origin := _skeleton.get_bone_global_rest(_head_bone_idx).origin
		if head_origin.y > 0.25:
			_calibrated_neck_seam_y = head_origin.y
			_avatar_scale_ratio = clampf(head_origin.y / NECK_SEAM_STANDARD_Y, 0.5, 2.0)
	elif _neck_bone_idx >= 0:
		var neck_origin := _skeleton.get_bone_global_rest(_neck_bone_idx).origin
		if neck_origin.y > 0.25:
			_calibrated_neck_seam_y = neck_origin.y
			_avatar_scale_ratio = clampf(neck_origin.y / NECK_SEAM_STANDARD_Y, 0.5, 2.0)


func _register_mannequin_region_meshes() -> void:
	_body_region_meshes.clear()
	_always_visible_mannequin_meshes.clear()
	for region_bit in REGION_KEYWORDS.keys():
		_body_region_meshes[region_bit] = []

	for mi in _collect_mesh_instances(_mannequin_root):
		var lower_name := mi.name.to_lower()
		var matched_region := BodyRegionMask.NONE
		for region_bit in REGION_KEYWORDS.keys():
			var keywords: Array = REGION_KEYWORDS[region_bit]
			for kw in keywords:
				if lower_name.contains(String(kw)):
					matched_region = int(region_bit)
					break
			if matched_region != BodyRegionMask.NONE:
				break
		if matched_region != BodyRegionMask.NONE:
			(_body_region_meshes[matched_region] as Array).append(mi)
		else:
			_always_visible_mannequin_meshes.append(mi)


func _ensure_head_and_wig_sockets() -> void:
	if _skeleton == null:
		return
	if is_instance_valid(_head_wig_socket) and _head_wig_socket.get_parent() == _skeleton:
		_refresh_wig_socket_alignment()
		return

	_head_wig_socket = BoneAttachment3D.new()
	_head_wig_socket.name = HEAD_WIG_SOCKET_NAME
	if _head_bone_idx >= 0:
		_head_wig_socket.bone_name = _skeleton.get_bone_name(_head_bone_idx)
		_head_wig_socket.bone_idx = _head_bone_idx
	_skeleton.add_child(_head_wig_socket)

	_rigid_head_mount = Node3D.new()
	_rigid_head_mount.name = "RigidHeadMount"
	_head_wig_socket.add_child(_rigid_head_mount)

	_wig_mount_pivot = Node3D.new()
	_wig_mount_pivot.name = "WigCrownPivot"
	_head_wig_socket.add_child(_wig_mount_pivot)

	_refresh_wig_socket_alignment()


func _refresh_wig_socket_alignment() -> void:
	if _skeleton == null or not is_instance_valid(_wig_mount_pivot) or not is_instance_valid(_rigid_head_mount):
		return
	var inv_head_basis := Basis.IDENTITY
	if _head_bone_idx >= 0:
		inv_head_basis = _skeleton.get_bone_global_rest(_head_bone_idx).basis.orthonormalized().inverse()
	_rigid_head_mount.transform = Transform3D(inv_head_basis, Vector3.ZERO)
	var crown_offset := HEAD_WIG_SOCKET_LOCAL_OFFSET
	_wig_mount_pivot.transform = Transform3D(inv_head_basis, inv_head_basis * crown_offset)


func _rebind_mesh_to_mannequin_skeleton(mesh_inst: MeshInstance3D, src_skel: Skeleton3D) -> MeshInstance3D:
	var old_skin := mesh_inst.skin
	if old_skin != null and _skeleton != null:
		var remapped := Skin.new()
		for b_i in range(old_skin.get_bind_count()):
			var b_name := String(old_skin.get_bind_name(b_i))
			if b_name.is_empty() and src_skel != null:
				var sb := old_skin.get_bind_bone(b_i)
				if sb >= 0 and sb < src_skel.get_bone_count():
					b_name = src_skel.get_bone_name(sb)
			var b_pose := old_skin.get_bind_pose(b_i)
			if not b_name.is_empty():
				remapped.add_named_bind(b_name, b_pose)
			else:
				remapped.add_bind(old_skin.get_bind_bone(b_i), b_pose)
		mesh_inst.skin = remapped

	var keep_local := mesh_inst.transform
	mesh_inst.owner = null
	if mesh_inst.get_parent() != null:
		mesh_inst.get_parent().remove_child(mesh_inst)
	_skeleton.add_child(mesh_inst)
	mesh_inst.transform = Transform3D.IDENTITY if mesh_inst.skin != null else keep_local
	mesh_inst.skeleton = NodePath("..")
	return mesh_inst


func _recompute_body_mask() -> void:
	var combined: int = BodyRegionMask.NONE
	for slot in _equipped_garments.keys():
		var entry: Dictionary = _equipped_garments[slot]
		combined |= int(entry.get("mask", 0))
	_active_body_mask = combined

	for region_bit in _body_region_meshes.keys():
		var hide_region := (_active_body_mask & int(region_bit)) != 0
		for m in _body_region_meshes[region_bit]:
			var mi := m as MeshInstance3D
			if is_instance_valid(mi):
				mi.visible = not hide_region


func _check_bone_compatibility(src_skel: Skeleton3D, meshes: Array[MeshInstance3D]) -> Dictionary:
	var matched := 0
	var checked := 0
	if _skeleton == null:
		return {"matched_bones": 0, "checked_bones": 0}
	if src_skel != null:
		for i in range(src_skel.get_bone_count()):
			checked += 1
			if _skeleton.find_bone(src_skel.get_bone_name(i)) >= 0:
				matched += 1
	else:
		for m in meshes:
			if m.skin == null:
				continue
			for i in range(m.skin.get_bind_count()):
				var bn := String(m.skin.get_bind_name(i))
				if not bn.is_empty():
					checked += 1
					if _skeleton.find_bone(bn) >= 0:
						matched += 1
	return {"matched_bones": matched, "checked_bones": checked}


func _resolve_source_node(source: Variant) -> Node3D:
	if source is String:
		return _instantiate_from_glb_or_scene(String(source))
	if source is PackedScene:
		var inst := (source as PackedScene).instantiate()
		return inst as Node3D
	if source is Node3D:
		return source as Node3D
	return null


func _instantiate_from_glb_or_scene(path: String) -> Node3D:
	if path.is_empty():
		return null
	if path.begins_with("res://") and ResourceLoader.exists(path):
		var res := ResourceLoader.load(path)
		if res is PackedScene:
			return (res as PackedScene).instantiate() as Node3D

	var abs_path := ProjectSettings.globalize_path(path) if path.begins_with("res://") else path
	if not FileAccess.file_exists(abs_path):
		return null

	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var err := doc.append_from_file(abs_path, state)
	if err != OK:
		push_error("ModularAvatarAssembler: GLTFDocument failed (%d) for '%s'" % [err, abs_path])
		return null
	var scene_root := doc.generate_scene(state)
	return scene_root as Node3D


func _find_first_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node as Skeleton3D
	for ch in node.get_children():
		var found := _find_first_skeleton(ch)
		if found != null:
			return found
	return null


func _collect_mesh_instances(node: Node) -> Array[MeshInstance3D]:
	var result: Array[MeshInstance3D] = []
	if node == null:
		return result
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		result.append(node as MeshInstance3D)
	for ch in node.get_children():
		result.append_array(_collect_mesh_instances(ch))
	return result


func _collect_all_avatar_meshes() -> Array[MeshInstance3D]:
	if _mannequin_root == null:
		return []
	return _collect_mesh_instances(_mannequin_root)


func _has_skinned_mesh(meshes: Array[MeshInstance3D]) -> bool:
	for m in meshes:
		if m.skin != null:
			return true
	return false


func _find_bone_by_candidates(skel: Skeleton3D, candidates: PackedStringArray) -> int:
	if skel == null:
		return -1
	for c in candidates:
		var idx := skel.find_bone(c)
		if idx >= 0:
			return idx
	return -1


func _set_candidate_bone_scale(candidates: PackedStringArray, s: Vector3) -> void:
	var idx := _find_bone_by_candidates(_skeleton, candidates)
	if idx >= 0:
		_skeleton.set_bone_pose_scale(idx, s)


func _rotate_bone_model_space(candidates: PackedStringArray, model_axis: Vector3, deg: float) -> void:
	var idx := _find_bone_by_candidates(_skeleton, candidates)
	if idx < 0:
		return
	var g_rest := _skeleton.get_bone_global_rest(idx).basis.orthonormalized()
	var local_axis := (g_rest.inverse() * model_axis).normalized()
	if local_axis.length_squared() < 0.0001:
		return
	var cur_rot := _skeleton.get_bone_pose_rotation(idx)
	var delta_q := Quaternion(local_axis, deg_to_rad(deg))
	_skeleton.set_bone_pose_rotation(idx, cur_rot * delta_q)


func _apply_optional_blend_shape(mi: MeshInstance3D, shape_name: String, weight: float) -> void:
	if mi == null or mi.mesh == null:
		return
	var idx := mi.find_blend_shape_by_name(shape_name)
	if idx >= 0:
		mi.set_blend_shape_value(idx, weight)


func _is_node_chain_visible(n: Node) -> bool:
	var cur := n
	while cur != null and cur != self:
		if cur is Node3D and not (cur as Node3D).visible:
			return false
		cur = cur.get_parent()
	return true


func _count_mesh_triangles(mesh: Mesh) -> int:
	if mesh == null:
		return 0
	var tris := 0
	for s_idx in range(mesh.get_surface_count()):
		var arrays := mesh.surface_get_arrays(s_idx)
		if arrays.is_empty():
			continue
		var indices = arrays[Mesh.ARRAY_INDEX]
		if indices != null and indices.size() >= 3:
			tris += int(indices.size() / 3)
		else:
			var verts = arrays[Mesh.ARRAY_VERTEX]
			if verts != null and verts.size() >= 3:
				tris += int(verts.size() / 3)
	return tris


func _count_mesh_vertices(mesh: Mesh) -> int:
	if mesh == null:
		return 0
	var v_total := 0
	for s_idx in range(mesh.get_surface_count()):
		var arrays := mesh.surface_get_arrays(s_idx)
		if arrays.is_empty():
			continue
		var verts = arrays[Mesh.ARRAY_VERTEX]
		if verts != null:
			v_total += verts.size()
	return v_total


# -----------------------------------------------------------------------------
# Modular v3 Production Assembly, Look-Dev, Metrics & Mixamo Retargeting API
# -----------------------------------------------------------------------------

func assemble_female_v3(with_athletic_outfit: bool = false) -> Dictionary:
	if not load_mannequin_from_glb(MODULAR_FEMALE_MANNEQUIN_GLB):
		return {"ok": false, "error": "FAILED_FEMALE_MANNEQUIN_LOAD"}
	if not swap_head(MODULAR_FEMALE_HEAD_01_GLB, "skinned"):
		return {"ok": false, "error": "FAILED_FEMALE_HEAD_SWAP"}
	if not swap_wig(MODULAR_WIG_02_BOB_GLB):
		return {"ok": false, "error": "FAILED_FEMALE_WIG_SWAP"}

	if with_athletic_outfit:
		var athletic_mask: int = (
			BodyRegionMask.UPPER_ARMS
			| BodyRegionMask.TORSO_INNER
			| BodyRegionMask.THIGHS
			| BodyRegionMask.FEET
		)
		var eq := equip_garment(GarmentSlot.TOP, MODULAR_FEMALE_OUTFIT_01_GLB, athletic_mask)
		if not bool(eq.get("ok", false)):
			return eq

	return validate_assembly()


func apply_toon_lookdev_materials() -> int:
	var applied := 0
	var cloth_ao_tex: Texture2D = null
	if ResourceLoader.exists(CLOTH_PAINTERLY_AO_PATH):
		cloth_ao_tex = ResourceLoader.load(CLOTH_PAINTERLY_AO_PATH) as Texture2D

	for mi in _collect_all_avatar_meshes():
		if not is_instance_valid(mi) or mi.mesh == null:
			continue
		for s_idx in range(mi.mesh.get_surface_count()):
			var surf_name: String = (mi.mesh as ArrayMesh).surface_get_name(s_idx) if mi.mesh is ArrayMesh else ""
			var base_mat: Material = mi.mesh.surface_get_material(s_idx)
			var mat_name: String = base_mat.resource_name if base_mat != null else ""
			var key_l: String = (mi.name + " " + surf_name + " " + mat_name).to_lower()
			var is_cutout: bool = (
				key_l.contains("eyecut")
				or key_l.contains("eyelash")
				or key_l.contains("eyebrow")
				or key_l.contains("eyeline")
				or key_l.contains("iris")
				or key_l.contains("highlight")
			)
			if base_mat is BaseMaterial3D:
				var bm := base_mat as BaseMaterial3D
				if bm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or is_cutout:
					mi.set_surface_override_material(s_idx, bm)
					continue
				var toon := ShaderMaterial.new()
				toon.shader = TOON_SHADER
				toon.set_shader_parameter("use_region_palette", 0.0)
				var clean_col: Color = HERO_COLOR_SCRIPT.sanitize_painterly_color(bm.albedo_color)
				toon.set_shader_parameter("albedo_color", clean_col)
				toon.set_shader_parameter("rim_color", clean_col.lightened(0.28))
				var is_skin: bool = key_l.contains("skin") or key_l.contains("face")
				var is_hair: bool = key_l.contains("hair") or key_l.contains("wig") or key_l.contains("bob")
				if is_skin:
					toon.set_shader_parameter("material_surface_type", HERO_COLOR_SCRIPT.SURFACE_SKIN)
					toon.set_shader_parameter("specular_strength", 0.0)
					toon.set_shader_parameter("rim_strength", 0.08)
					toon.set_shader_parameter("sss_strength", 0.22)
				elif is_hair:
					toon.set_shader_parameter("material_surface_type", HERO_COLOR_SCRIPT.SURFACE_HAIR)
					toon.set_shader_parameter("specular_strength", 0.0)
					toon.set_shader_parameter("hair_angel_ring_strength", 0.50)
					toon.set_shader_parameter("rim_strength", 0.14)
				else:
					toon.set_shader_parameter("material_surface_type", HERO_COLOR_SCRIPT.SURFACE_CLOTH)
					toon.set_shader_parameter("specular_strength", 0.04)
					toon.set_shader_parameter("rim_strength", 0.12)
					if cloth_ao_tex != null:
						toon.set_shader_parameter("cloth_ao_tex", cloth_ao_tex)
						toon.set_shader_parameter("use_cloth_ao", 1.0)
				if bm.albedo_texture != null:
					toon.set_shader_parameter("albedo_tex", bm.albedo_texture)
					toon.set_shader_parameter("use_albedo_tex", 1.0)
				if not key_l.contains("face"):
					var stype := HERO_COLOR_SCRIPT.SURFACE_HAIR if is_hair else (HERO_COLOR_SCRIPT.SURFACE_SKIN if is_skin else HERO_COLOR_SCRIPT.SURFACE_CLOTH)
					var ink := HERO_COLOR_SCRIPT.pick_outline_ink_for_color(clean_col, stype)
					var out_mat := ShaderMaterial.new()
					out_mat.shader = OUTLINE_SHADER
					out_mat.set_shader_parameter("outline_color", ink)
					out_mat.set_shader_parameter("outline_width", 0.012)
					out_mat.set_shader_parameter("use_region_palette", 0.0)
					toon.next_pass = out_mat
				mi.set_surface_override_material(s_idx, toon)
				applied += 1
	return applied


func get_mannequin_submesh_triangle_counts() -> Dictionary:
	var out := {}
	for m in _always_visible_mannequin_meshes:
		if is_instance_valid(m):
			out[m.name] = _count_mesh_triangles(m.mesh)
	for region_bit in _body_region_meshes.keys():
		for m in _body_region_meshes[region_bit]:
			var mi := m as MeshInstance3D
			if is_instance_valid(mi):
				out[mi.name] = _count_mesh_triangles(mi.mesh)
	return out


func get_mannequin_vertex_count() -> int:
	var total := 0
	for m in _always_visible_mannequin_meshes:
		if is_instance_valid(m):
			total += _count_mesh_vertices(m.mesh)
	for region_bit in _body_region_meshes.keys():
		for m in _body_region_meshes[region_bit]:
			var mi := m as MeshInstance3D
			if is_instance_valid(mi):
				total += _count_mesh_vertices(mi.mesh)
	return total


func get_finger_bone_counts() -> Dictionary:
	if _skeleton == null:
		return {"left": 0, "right": 0, "total_bones": 0}
	var left_c := 0
	var right_c := 0
	var finger_tokens := ["thumb", "index", "middle", "ring", "little", "pinky"]
	for i in range(_skeleton.get_bone_count()):
		var bn := _skeleton.get_bone_name(i).to_lower()
		var is_f := false
		for tok in finger_tokens:
			if bn.contains(tok):
				is_f = true
				break
		if not is_f:
			continue
		if bn.contains("_l_") or bn.ends_with(".l") or bn.begins_with("left"):
			left_c += 1
		elif bn.contains("_r_") or bn.ends_with(".r") or bn.begins_with("right"):
			right_c += 1
	return {
		"left": left_c,
		"right": right_c,
		"total_bones": _skeleton.get_bone_count(),
	}


func compute_posed_silhouette_metrics() -> Dictionary:
	if _skeleton == null:
		return {"ok": false}
	var l_sh := _find_bone_by_candidates(_skeleton, LEFT_UPPER_ARM_CANDIDATES)
	var shoulder_joint_abs_x := absf(_skeleton.get_bone_global_pose(l_sh).origin.x) if l_sh >= 0 else 0.11

	var torso_max_abs_x := 0.0
	var min_foot_y := INF
	var max_crown_y := -INF
	for mi in _collect_all_avatar_meshes():
		if not is_instance_valid(mi) or mi.mesh == null or not _is_node_chain_visible(mi):
			continue
		var is_torso := mi.name.to_lower().contains("torso")
		for s_idx in range(mi.mesh.get_surface_count()):
			var arr := mi.mesh.surface_get_arrays(s_idx)
			if arr.is_empty():
				continue
			var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			for v in verts:
				min_foot_y = minf(min_foot_y, v.y)
				max_crown_y = maxf(max_crown_y, v.y)
				if is_torso and v.y > 1.02 and v.y < 1.28:
					torso_max_abs_x = maxf(torso_max_abs_x, absf(v.x))

	var l_hand := _skeleton.find_bone("J_Bip_L_Hand")
	var r_hand := _skeleton.find_bone("J_Bip_R_Hand")
	var l_foot := _skeleton.find_bone("J_Bip_L_Foot")
	var r_foot := _skeleton.find_bone("J_Bip_R_Foot")
	var hips := _find_bone_by_candidates(_skeleton, HIPS_BONE_CANDIDATES)

	return {
		"ok": true,
		"forward_z_sign": _detect_character_forward_z(),
		"shoulder_joint_abs_x": shoulder_joint_abs_x,
		"torso_max_abs_x": torso_max_abs_x,
		"shoulder_overhang_m": maxf(0.0, torso_max_abs_x - shoulder_joint_abs_x),
		"rest_min_y": min_foot_y,
		"rest_max_y": max_crown_y,
		"hips_pose": _skeleton.get_bone_global_pose(hips).origin if hips >= 0 else Vector3.ZERO,
		"left_hand_pose": _skeleton.get_bone_global_pose(l_hand).origin if l_hand >= 0 else Vector3.ZERO,
		"right_hand_pose": _skeleton.get_bone_global_pose(r_hand).origin if r_hand >= 0 else Vector3.ZERO,
		"left_foot_pose": _skeleton.get_bone_global_pose(l_foot).origin if l_foot >= 0 else Vector3.ZERO,
		"right_foot_pose": _skeleton.get_bone_global_pose(r_foot).origin if r_foot >= 0 else Vector3.ZERO,
	}


func mount_mixamo_animation_library(glb_path: String = MIXAMO_CORE_COMBAT_GLB, lib_name: String = "mixamo") -> int:
	if _skeleton == null or _mannequin_root == null:
		return 0

	var src_root := _instantiate_from_glb_or_scene(glb_path)
	if src_root == null:
		return 0
	src_root.visible = false
	add_child(src_root)
	var src_skel := _find_first_skeleton(src_root)
	var src_ap := _find_first_anim_player(src_root)
	if src_skel == null or src_ap == null:
		remove_child(src_root)
		src_root.free()
		return 0

	src_ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	src_skel.reset_bone_poses()

	if not is_instance_valid(_anim_player) or _anim_player.get_parent() != _mannequin_root:
		_anim_player = AnimationPlayer.new()
		_anim_player.name = "ModularAnimPlayer"
		_mannequin_root.add_child(_anim_player)
		_anim_player.root_node = NodePath("..")
		_anim_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL

	var skel_rel_path := String(_mannequin_root.get_path_to(_skeleton))

	# Build topological parent->child target bone list & rest rotations
	var tgt_to_src: Dictionary = {}
	for def_b in DEF_TO_JBIP_MAP.keys():
		var jbip_b: String = DEF_TO_JBIP_MAP[def_b]
		var s_idx := src_skel.find_bone(def_b)
		var t_idx := _skeleton.find_bone(jbip_b)
		if s_idx >= 0 and t_idx >= 0:
			tgt_to_src[t_idx] = s_idx

	var topo_tgt_indices: Array[int] = []
	for bi in range(_skeleton.get_bone_count()):
		topo_tgt_indices.append(bi)
	# Ensure parents strictly precede children
	topo_tgt_indices.sort_custom(func(a: int, b: int) -> bool:
		return _get_bone_depth(_skeleton, a) < _get_bone_depth(_skeleton, b)
	)

	var src_global_rest_q: Dictionary = {}
	for t_idx in tgt_to_src.keys():
		var s_idx: int = tgt_to_src[t_idx]
		src_global_rest_q[s_idx] = src_skel.get_bone_global_rest(s_idx).basis.get_rotation_quaternion()

	var tgt_global_rest_q: Dictionary = {}
	for bi in range(_skeleton.get_bone_count()):
		tgt_global_rest_q[bi] = _skeleton.get_bone_global_rest(bi).basis.get_rotation_quaternion()

	var s_hips := src_skel.find_bone("DEF-hips")
	var t_hips := _find_bone_by_candidates(_skeleton, HIPS_BONE_CANDIDATES)
	var s_hips_rest_y := src_skel.get_bone_global_rest(s_hips).origin.y if s_hips >= 0 else 0.917
	var t_hips_rest := _skeleton.get_bone_rest(t_hips) if t_hips >= 0 else Transform3D.IDENTITY
	var t_hips_global_y := _skeleton.get_bone_global_rest(t_hips).origin.y if t_hips >= 0 else 0.908
	var hips_scale_y := t_hips_global_y / maxf(s_hips_rest_y, 0.25)

	var fwd_z := _detect_character_forward_z()
	var flip_q := Quaternion(Vector3.UP, PI) if fwd_z < 0.0 else Quaternion.IDENTITY
	var flip_q_inv := flip_q.inverse()

	var out_lib := AnimationLibrary.new()
	var added_count := 0

	for aname in src_ap.get_animation_list():
		if aname == "RESET":
			continue
		var s_anim := src_ap.get_animation(aname)
		if s_anim == null or s_anim.length <= 0.01:
			continue

		var new_anim := Animation.new()
		new_anim.length = s_anim.length
		new_anim.loop_mode = s_anim.loop_mode
		new_anim.step = 1.0 / 30.0

		var track_map_rot: Dictionary = {}
		for t_idx in topo_tgt_indices:
			if not tgt_to_src.has(t_idx):
				continue
			var tr := new_anim.add_track(Animation.TYPE_ROTATION_3D)
			new_anim.track_set_path(tr, NodePath("%s:%s" % [skel_rel_path, _skeleton.get_bone_name(t_idx)]))
			track_map_rot[t_idx] = tr

		var hips_pos_track := -1
		if t_hips >= 0 and s_hips >= 0:
			hips_pos_track = new_anim.add_track(Animation.TYPE_POSITION_3D)
			new_anim.track_set_path(hips_pos_track, NodePath("%s:%s" % [skel_rel_path, _skeleton.get_bone_name(t_hips)]))

		var n_steps := maxi(2, int(round(s_anim.length * 30.0)) + 1)
		src_skel.reset_bone_poses()
		src_ap.play(aname, 0.0, 1.0)

		var prev_q_by_bone: Dictionary = {}
		for si in range(n_steps):
			var t_sec := minf(float(si) / 30.0, s_anim.length)
			src_ap.seek(t_sec, true)
			src_ap.advance(0.0)

			var posed_global_q: Dictionary = {}
			for t_idx in topo_tgt_indices:
				var p_idx := _skeleton.get_bone_parent(t_idx)
				var p_global_q: Quaternion = posed_global_q.get(p_idx, Quaternion.IDENTITY) if p_idx >= 0 else Quaternion.IDENTITY

				if tgt_to_src.has(t_idx):
					var s_idx: int = tgt_to_src[t_idx]
					var s_cur_q := src_skel.get_bone_global_pose(s_idx).basis.get_rotation_quaternion()
					var delta_q: Quaternion = s_cur_q * (src_global_rest_q[s_idx] as Quaternion).inverse()
					if fwd_z < 0.0:
						delta_q = flip_q * delta_q * flip_q_inv
					var desired_g_q: Quaternion = (delta_q * (tgt_global_rest_q[t_idx] as Quaternion)).normalized()
					var local_pose_q: Quaternion = (p_global_q.inverse() * desired_g_q).normalized()
					if prev_q_by_bone.has(t_idx) and (prev_q_by_bone[t_idx] as Quaternion).dot(local_pose_q) < 0.0:
						local_pose_q = -local_pose_q
					prev_q_by_bone[t_idx] = local_pose_q
					new_anim.rotation_track_insert_key(track_map_rot[t_idx], t_sec, local_pose_q)
					posed_global_q[t_idx] = desired_g_q
				else:
					var l_rest_q := _skeleton.get_bone_rest(t_idx).basis.get_rotation_quaternion()
					posed_global_q[t_idx] = (p_global_q * l_rest_q).normalized()

			if hips_pos_track >= 0:
				var s_hy := src_skel.get_bone_global_pose(s_hips).origin.y
				var dy := (s_hy - s_hips_rest_y) * hips_scale_y
				var target_pos := Vector3(
					t_hips_rest.origin.x,
					maxf(0.12, t_hips_rest.origin.y + dy),
					t_hips_rest.origin.z
				)
				new_anim.position_track_insert_key(hips_pos_track, t_sec, target_pos)

		out_lib.add_animation(aname, new_anim)
		added_count += 1

	if _anim_player.has_animation_library(lib_name):
		_anim_player.remove_animation_library(lib_name)
	_anim_player.add_animation_library(lib_name, out_lib)
	remove_child(src_root)
	src_root.free()
	return added_count


func play_animation(anim_name: String, seek_sec: float = -1.0) -> bool:
	if not is_instance_valid(_anim_player) or not _anim_player.has_animation(anim_name):
		return false
	reset_pose()
	_anim_player.play(anim_name, 0.0, 1.0)
	var eval_t := 0.0 if seek_sec < 0.0 else seek_sec
	_anim_player.seek(eval_t, true)
	_anim_player.advance(0.0)
	_apply_animation_tracks_direct(_anim_player.get_animation(anim_name), eval_t)
	return true


func seek_animation(time_sec: float) -> void:
	if is_instance_valid(_anim_player):
		_anim_player.seek(time_sec, true)
		_anim_player.advance(0.0)
		if _anim_player.current_animation != "" and _anim_player.has_animation(_anim_player.current_animation):
			_apply_animation_tracks_direct(_anim_player.get_animation(_anim_player.current_animation), time_sec)


func _apply_animation_tracks_direct(anim: Animation, time_sec: float) -> void:
	if anim == null or _skeleton == null:
		return
	var clamped_t := clampf(time_sec, 0.0, anim.length)
	for ti in range(anim.get_track_count()):
		var tp_str := String(anim.track_get_path(ti))
		var c_pos := tp_str.find(":")
		if c_pos < 0:
			continue
		var b_name := tp_str.substr(c_pos + 1)
		var b_idx := _skeleton.find_bone(b_name)
		if b_idx < 0:
			continue
		var t_type := anim.track_get_type(ti)
		if t_type == Animation.TYPE_ROTATION_3D:
			_skeleton.set_bone_pose_rotation(b_idx, anim.rotation_track_interpolate(ti, clamped_t))
		elif t_type == Animation.TYPE_POSITION_3D:
			_skeleton.set_bone_pose_position(b_idx, anim.position_track_interpolate(ti, clamped_t))
	_skeleton.force_update_all_bone_transforms()


func _find_first_anim_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for ch in node.get_children():
		var f := _find_first_anim_player(ch)
		if f != null:
			return f
	return null


func _get_bone_depth(skel: Skeleton3D, b_idx: int) -> int:
	var d := 0
	var cur := skel.get_bone_parent(b_idx)
	while cur >= 0:
		d += 1
		cur = skel.get_bone_parent(cur)
	return d
