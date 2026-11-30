class_name FighterBase
extends CharacterBody3D

signal stats_changed
signal ko_or_ringout(fighter: FighterBase, reason: String)
signal combo_updated(count: int, tag: String)
signal guard_crushed(fighter: FighterBase)

enum State {
	IDLE,
	MOVE,
	DASH,
	BRAKE,
	ATTACK,
	CHASE_DASH,
	THROW_WINDUP,
	THROW_RECOVERY,
	GUARD,
	STUNNED,
	DOWNED,
	CHARGING,
	GRAB_HOLD,
	DEAD,
	WAKEUP_ROLL,
}

const BASE_SPEED := 7.2
const DASH_SPEED_MULT := 1.62
const BRAKE_DURATION := 0.14
const BASE_JUMP := 11.2
const GRAVITY := 22.0
const SOFT_LOCK_RADIUS := 5.0
const THROW_LOCK_RADIUS := 12.0
const CHASE_STOP_DIST := 1.2
const ITEM_PICKUP_RADIUS := 1.5
const GRAB_RADIUS := 2.15
const GRAB_HOLD_TIME := 0.28
const THROW_BRAKE_TIME := 0.15
const THROW_RECOVERY_TIME := 0.15
const INVINCIBLE_DURATION := 2.0
const WAKEUP_INVINCIBLE_DURATION := 0.6
const AIRBORNE_CHASE_GRACE := 0.35
const WAKEUP_ROLL_DURATION := 0.28
const WAKEUP_ROLL_SPEED := 12.5
const MAX_GUARD_HP := 100.0
const GUARD_DRAIN_PER_SEC := 15.0
const GUARD_REGEN_PER_SEC := 20.0
const GUARD_CRUSH_STUN := 1.5
const GUARD_COUNTER_WINDOW := 0.26
const GUARD_COUNTER_MP_COST := 15.0
const CHARGE_BREAK_TIME := 0.30
const CHARGE_MAX_TIME := 0.85
const DOWNED_DURATION := 1.05
const UKEMI_WINDOW := 0.28
const TAG_CANCEL_WINDOW := 0.45
const TAG_COOLDOWN := 1.2
const HITSTOP_LIGHT := 0.04
const HITSTOP_HEAVY := 0.075

var fighter_name: String = "Fighter"
var team_id: int = -1 # -1 = FFA/solo, 0 = Blue Team, 1 = Red Team
var training_infinite_mp: bool = false
var net_peer_id: int = 0
var net_client_puppet: bool = false
var _net_target_pos: Vector3 = Vector3.ZERO
var _net_target_facing: Vector3 = Vector3.FORWARD
var _net_has_snap: bool = false
var style_id: CharacterStyleData.StyleId = CharacterStyleData.StyleId.BRAWLER
var style_cfg: Dictionary = {}
var accessory_id: CharacterStyleData.AccessoryId = CharacterStyleData.AccessoryId.FLAME_GAUNTLET
var accessory_cfg: Dictionary = {}

var max_hp: float = 100.0
var hp: float = 100.0
var max_mp: float = 100.0
var mp: float = 50.0
var max_guard_hp: float = MAX_GUARD_HP
var guard_hp: float = MAX_GUARD_HP
var stocks: int = 3

var state: State = State.IDLE
var facing_dir: Vector3 = Vector3.FORWARD
var opponent: FighterBase = null
var projectiles_parent: Node = null
var vfx_parent: Node = null
var camera_rig: CameraRig = null

var is_dead_or_respawning: bool = false
var invincible_timer: float = 0.0
var wakeup_invincible_timer: float = 0.0
var _is_guard_crushed: bool = false
var _airborne_chase_grace_timer: float = 0.0
var _wakeup_roll_timer: float = 0.0
var _wakeup_roll_dir: Vector3 = Vector3.ZERO

# Held field item
var held_item_type: int = -1 # -1 none, else FieldItem.ItemType
var held_item_durability: int = 0
var _throw_target: FighterBase = null

# Movement, Dash, Grab, Charge, Downed & Knockback
var knockback_vel: Vector3 = Vector3.ZERO
var _state_timer: float = 0.0
var _hitstun_timer: float = 0.0
var _hitstop_timer: float = 0.0
var _dash_dust_timer: float = 0.0
var _dash_afterimage_timer: float = 0.0
var _guard_counter_timer: float = 0.0
var _air_dash_momentum: float = 1.0

var _charge_elapsed: float = 0.0
var _charge_ready_pinged: bool = false
var _grabbed_target: FighterBase = null
var _pending_knockdown: bool = false
var _ukemi_timer: float = 0.0
var _down_otg_used: bool = false
var _wall_bounce_cd: float = 0.0
var _tag_cancel_timer: float = 0.0
var _tag_cooldown: float = 0.0

# Attack / Combo tracking
var _active_move: Dictionary = {}
var _attack_elapsed: float = 0.0
var _attack_phase: String = "" # "windup", "active", "recovery"
var _attack_hit_done: bool = false
var _multi_hit_stage: int = 0
var _special_mode: String = "" # "", "flame_rush", "flame_eruption", "flame_meteor", "cyber_slash", "cyber_phantom", "cyber_rain", "bat_swing", "air_dive", "esper_air_drop", "dash_attack", "guard_counter", "charge_break"
var _combo_step: int = 0
var _combo_kind: String = "" # "c", "x"
var _combo_reset_timer: float = 0.0
var _buffered_input: String = "" # "", "c", "x"

# Live hit-combo counter (for HUD)
var _hit_combo_count: int = 0
var _hit_combo_timer: float = 0.0

# Chase combo tracking
var _chase_target: FighterBase = null
var _locked_proj_target: FighterBase = null
var _chase_window_timer: float = 0.0
var _chase_kind: String = "" # "c", "x"
var _chase_step: int = 0
var _chase_elapsed: float = 0.0
var _chase_afterimage_timer: float = 0.0

# Visual hierarchy
var collision_shape: CollisionShape3D
var visual_root: Node3D
var sd_rig: SDCharacterRig
var left_hand_attach: Node3D
var right_hand_attach: Node3D
var guard_shield: MeshInstance3D
var guard_shield_material: StandardMaterial3D
var held_item_visual: Node3D
var aim_ring: MeshInstance3D
var aim_crosshair: Node3D
var aim_beam: MeshInstance3D
var _aim_beam_mat: StandardMaterial3D

func is_allied_with(other: Node) -> bool:
	if other == null or other == self:
		return true
	if team_id < 0:
		return false
	if other is FighterBase:
		return (other as FighterBase).team_id == team_id
	return false

func get_effective_stats() -> Dictionary:
	return CharacterStyleData.get_effective_stats(style_id, accessory_id)

func get_str_mult() -> float:
	var st: int = int(get_effective_stats()["str"])
	return 0.65 + 0.07 * float(st)

func get_def_mult() -> float:
	var df: int = int(get_effective_stats()["def"])
	return 1.25 - 0.05 * float(df)

func get_aim_range() -> float:
	var tc: int = int(get_effective_stats()["tec"])
	return 7.5 + 0.9 * float(tc)

func _ready() -> void:
	add_to_group("fighters")
	collision_layer = 2
	collision_mask = 1
	_ensure_hierarchy()
	apply_style(style_id, true)
	equip_accessory(accessory_id)

func _ensure_hierarchy() -> void:
	collision_shape = CollisionShape3D.new()
	var cap_shape := CapsuleShape3D.new()
	cap_shape.radius = 0.42
	cap_shape.height = 1.75
	collision_shape.shape = cap_shape
	collision_shape.position = Vector3(0.0, 0.875, 0.0)
	add_child(collision_shape)

	visual_root = Node3D.new()
	visual_root.name = "VisualRoot"
	add_child(visual_root)

	sd_rig = SDCharacterRig.new()
	sd_rig.build()
	visual_root.add_child(sd_rig)

	left_hand_attach = sd_rig.left_hand_attach
	right_hand_attach = sd_rig.right_hand_attach

	held_item_visual = Node3D.new()
	held_item_visual.name = "HeldItemVisual"
	right_hand_attach.add_child(held_item_visual)

	guard_shield = MeshInstance3D.new()
	guard_shield.name = "GuardShield"
	var shield_sphere := SphereMesh.new()
	shield_sphere.radius = 1.05
	shield_sphere.height = 2.1
	guard_shield.mesh = shield_sphere
	guard_shield.position = Vector3(0.0, 0.9, 0.0)
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.25, 0.78, 1.0, 0.30)
	smat.emission_enabled = true
	smat.emission = Color(0.2, 0.7, 1.0)
	smat.emission_energy_multiplier = 1.3
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.cull_mode = BaseMaterial3D.CULL_DISABLED
	guard_shield_material = smat
	guard_shield.material_override = smat
	guard_shield.visible = false
	visual_root.add_child(guard_shield)

	aim_ring = MeshInstance3D.new()
	aim_ring.name = "AimRing"
	var atorus := TorusMesh.new()
	atorus.inner_radius = 0.65
	atorus.outer_radius = 0.80
	aim_ring.mesh = atorus
	var amat := StandardMaterial3D.new()
	amat.albedo_color = Color(1.0, 0.85, 0.18, 0.9)
	amat.emission_enabled = true
	amat.emission = Color(1.0, 0.82, 0.12)
	amat.emission_energy_multiplier = 2.4
	amat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	amat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	aim_ring.material_override = amat
	aim_ring.visible = false
	aim_ring.top_level = true
	add_child(aim_ring)

	# 3D Floating Lock-On Crosshair (4 neon bars + center dot, always visible through geometry!)
	aim_crosshair = Node3D.new()
	aim_crosshair.name = "AimCrosshair"
	aim_crosshair.top_level = true
	aim_crosshair.visible = false
	var ch_mat := StandardMaterial3D.new()
	ch_mat.albedo_color = Color(1.0, 0.28, 0.20, 0.95)
	ch_mat.emission_enabled = true
	ch_mat.emission = Color(1.0, 0.35, 0.18)
	ch_mat.emission_energy_multiplier = 3.0
	ch_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ch_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ch_mat.no_depth_test = true
	for offset in [Vector3(0.42, 0.0, 0.0), Vector3(-0.42, 0.0, 0.0), Vector3(0.0, 0.42, 0.0), Vector3(0.0, -0.42, 0.0)]:
		var bar := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.28, 0.07, 0.07) if absf(offset.x) > 0.1 else Vector3(0.07, 0.28, 0.07)
		bar.mesh = bm
		bar.position = offset
		bar.material_override = ch_mat
		aim_crosshair.add_child(bar)
	var dot := MeshInstance3D.new()
	var dm := SphereMesh.new()
	dm.radius = 0.09
	dm.height = 0.18
	dot.mesh = dm
	dot.material_override = ch_mat
	aim_crosshair.add_child(dot)
	add_child(aim_crosshair)

	# Translucent laser sightline from fighter chest to locked target or forward aim point
	aim_beam = MeshInstance3D.new()
	aim_beam.name = "AimBeam"
	aim_beam.top_level = true
	aim_beam.visible = false
	var beam_box := BoxMesh.new()
	beam_box.size = Vector3(0.06, 0.06, 1.0)
	aim_beam.mesh = beam_box
	_aim_beam_mat = StandardMaterial3D.new()
	_aim_beam_mat.albedo_color = Color(1.0, 0.85, 0.22, 0.45)
	_aim_beam_mat.emission_enabled = true
	_aim_beam_mat.emission = Color(1.0, 0.82, 0.22)
	_aim_beam_mat.emission_energy_multiplier = 2.2
	_aim_beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_aim_beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	aim_beam.material_override = _aim_beam_mat
	add_child(aim_beam)

func can_swap_loadout() -> bool:
	return not is_dead_or_respawning and (state in [State.IDLE, State.MOVE, State.DASH, State.BRAKE])

func try_tag_style(new_style: CharacterStyleData.StyleId) -> bool:
	if is_dead_or_respawning or new_style == style_id:
		return false
	# Standard neutral swap
	if can_swap_loadout():
		apply_style(new_style, false)
		return true
	# Lost Saga hybrid: Hit-Cancel Tag Combo!
	if state == State.ATTACK and _tag_cancel_timer > 0.0 and _tag_cooldown <= 0.0:
		_tag_cancel_timer = 0.0
		_tag_cooldown = TAG_COOLDOWN
		_active_move = {}
		_special_mode = ""
		state = State.IDLE
		apply_style(new_style, false)
		VfxHelper.spawn_shockwave_ring(vfx_parent, global_position + Vector3(0.0, 0.9, 0.0), style_cfg["color"], 0.35, 3.8, 0.24)
		VfxHelper.spawn_damage_popup(vfx_parent, global_position, "TAG!", style_cfg["color"].lightened(0.3))
		SfxHelper.play(vfx_parent, "tag", -6.0)
		if camera_rig:
			camera_rig.add_fov_punch(2.5)
		return true
	return false

func apply_style(new_style: CharacterStyleData.StyleId, reset_resources: bool = false) -> void:
	var hp_ratio := 1.0
	if max_hp > 0.0:
		hp_ratio = clampf(hp / max_hp, 0.0, 1.0)

	style_id = new_style
	style_cfg = CharacterStyleData.get_style_config(style_id)
	fighter_name = style_cfg["name"]
	max_hp = style_cfg["max_hp"]
	max_mp = style_cfg["max_mp"]

	if reset_resources:
		hp = max_hp
		mp = max_mp * 0.5
	else:
		hp = maxf(1.0, round(hp_ratio * max_hp)) if hp > 0.0 else 0.0
		mp = minf(mp, max_mp)

	var radius: float = style_cfg["capsule_radius"]
	var height: float = style_cfg["capsule_height"]
	if collision_shape and collision_shape.shape is CapsuleShape3D:
		var cs := collision_shape.shape as CapsuleShape3D
		cs.radius = radius
		cs.height = height
		collision_shape.position.y = height * 0.5

	if sd_rig:
		sd_rig.apply_style_visuals(style_id, style_cfg)

	stats_changed.emit()

func equip_accessory(new_acc: CharacterStyleData.AccessoryId) -> void:
	accessory_id = new_acc
	accessory_cfg = CharacterStyleData.get_accessory_config(accessory_id)
	_rebuild_accessory_visuals()
	stats_changed.emit()

func _rebuild_accessory_visuals() -> void:
	for child in left_hand_attach.get_children():
		if child != held_item_visual:
			child.queue_free()
	for child in right_hand_attach.get_children():
		if child != held_item_visual:
			child.queue_free()
	if sd_rig and sd_rig.accessory_head_attach:
		for child in sd_rig.accessory_head_attach.get_children():
			child.queue_free()
	if sd_rig and sd_rig.accessory_back_attach:
		for child in sd_rig.accessory_back_attach.get_children():
			child.queue_free()

	var head_root: Node3D = sd_rig.accessory_head_attach if sd_rig else null
	var back_root: Node3D = sd_rig.accessory_back_attach if sd_rig else null

	var color: Color = accessory_cfg.get("color", Color.RED)
	if accessory_id == CharacterStyleData.AccessoryId.FLAME_GAUNTLET:
		# One Piece Flame-Flame Fruit style: fiery gauntlets + orange cowboy hat + flame halo!
		for hand in [left_hand_attach, right_hand_attach]:
			var orb := MeshInstance3D.new()
			var sp := SphereMesh.new()
			sp.radius = 0.22
			sp.height = 0.44
			orb.mesh = sp
			var mat := StandardMaterial3D.new()
			mat.albedo_color = color
			mat.emission_enabled = true
			mat.emission = color
			mat.emission_energy_multiplier = 2.0
			orb.material_override = mat
			hand.add_child(orb)
		if head_root:
			_add_acc_cylinder(head_root, 0.56, 0.58, 0.05, Vector3(0.0, 0.56, 0.0), Color(0.95, 0.44, 0.10))
			_add_acc_cylinder(head_root, 0.30, 0.34, 0.24, Vector3(0.0, 0.68, 0.0), Color(0.92, 0.38, 0.08))
			_add_acc_torus(head_root, 0.31, 0.36, Vector3(0.0, 0.60, 0.0), Color(0.95, 0.14, 0.12), true)
		if back_root:
			var ring := _add_acc_torus(back_root, 0.34, 0.40, Vector3(0.0, 0.05, -0.10), color, true)
			ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	elif accessory_id == CharacterStyleData.AccessoryId.CYBER_BLADE:
		var blade_root := Node3D.new()
		var blade := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.08, 0.12, 1.38)
		blade.mesh = box
		blade.position = Vector3(0.0, 0.0, 0.68)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = 2.2
		blade.material_override = mat
		blade_root.add_child(blade)

		var hilt := MeshInstance3D.new()
		var hbox := BoxMesh.new()
		hbox.size = Vector3(0.24, 0.14, 0.14)
		hilt.mesh = hbox
		hilt.position = Vector3(0.0, 0.0, 0.04)
		var hmat := StandardMaterial3D.new()
		hmat.albedo_color = Color(0.15, 0.2, 0.28)
		hilt.material_override = hmat
		blade_root.add_child(hilt)
		right_hand_attach.add_child(blade_root)
		if back_root:
			# Twin cyber energy wings!
			for side in [-1.0, 1.0]:
				var wing := MeshInstance3D.new()
				var wm := BoxMesh.new()
				wm.size = Vector3(0.55, 0.14, 0.06)
				wing.mesh = wm
				wing.position = Vector3(side * 0.36, 0.12, -0.06)
				wing.rotation_degrees = Vector3(0.0, -side * 18.0, side * 24.0)
				wing.material_override = mat
				back_root.add_child(wing)
	elif accessory_id == CharacterStyleData.AccessoryId.GRAVITY_HAMMER:
		var hammer_root := Node3D.new()
		var shaft := MeshInstance3D.new()
		var scyl := CylinderMesh.new()
		scyl.top_radius = 0.055
		scyl.bottom_radius = 0.055
		scyl.height = 1.25
		shaft.mesh = scyl
		shaft.rotation_degrees = Vector3(85.0, 0.0, 0.0)
		shaft.position = Vector3(0.0, 0.0, 0.56)
		var sm := StandardMaterial3D.new()
		sm.albedo_color = Color(0.22, 0.18, 0.28)
		sm.metallic = 0.6
		shaft.material_override = sm
		hammer_root.add_child(shaft)

		var head := MeshInstance3D.new()
		var hbox := BoxMesh.new()
		hbox.size = Vector3(0.56, 0.42, 0.42)
		head.mesh = hbox
		head.position = Vector3(0.0, 0.05, 1.12)
		var hm := StandardMaterial3D.new()
		hm.albedo_color = color
		hm.emission_enabled = true
		hm.emission = color
		hm.emission_energy_multiplier = 1.9
		head.material_override = hm
		hammer_root.add_child(head)
		right_hand_attach.add_child(hammer_root)
		if head_root:
			# Emperor twin curved horns!
			for side in [-1.0, 1.0]:
				var horn := _add_acc_cylinder(head_root, 0.02, 0.075, 0.36, Vector3(side * 0.26, 0.62, 0.04), Color(0.92, 0.86, 0.72))
				horn.rotation_degrees = Vector3(12.0, 0.0, -side * 32.0)
		if back_root:
			var gring := _add_acc_torus(back_root, 0.42, 0.48, Vector3(0.0, 0.08, -0.10), color, true)
			gring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	elif accessory_id == CharacterStyleData.AccessoryId.LIGHTNING_CLAW:
		# Naruto Shinobi Lightning style: Chidori orbs + Konoha forehead protector + giant ninja scroll!
		for hand in [left_hand_attach, right_hand_attach]:
			var orb := MeshInstance3D.new()
			var sp := SphereMesh.new()
			sp.radius = 0.22
			sp.height = 0.44
			orb.mesh = sp
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(0.35, 0.82, 1.0, 0.90)
			mat.emission_enabled = true
			mat.emission = color
			mat.emission_energy_multiplier = 3.0
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			orb.material_override = mat
			hand.add_child(orb)
		if head_root:
			# Ninja headband + shiny silver forehead plate!
			var hb := MeshInstance3D.new()
			var hbm := BoxMesh.new()
			hbm.size = Vector3(0.62, 0.11, 0.58)
			hb.mesh = hbm
			hb.position = Vector3(0.0, 0.42, 0.0)
			var hbmat := StandardMaterial3D.new()
			hbmat.albedo_color = Color(0.10, 0.14, 0.28)
			hb.material_override = hbmat
			head_root.add_child(hb)
			var plate := MeshInstance3D.new()
			var pm := BoxMesh.new()
			pm.size = Vector3(0.28, 0.10, 0.05)
			plate.mesh = pm
			plate.position = Vector3(0.0, 0.42, 0.29)
			var pmat := StandardMaterial3D.new()
			pmat.albedo_color = Color(0.84, 0.90, 0.96)
			pmat.metallic = 0.9
			pmat.roughness = 0.18
			plate.material_override = pmat
			head_root.add_child(plate)
		if back_root:
			# Ninja battle scroll strapped across back + electric aura ring!
			var scr := _add_acc_cylinder(back_root, 0.11, 0.11, 0.82, Vector3(0.0, 0.05, -0.04), Color(0.88, 0.22, 0.22))
			scr.rotation_degrees = Vector3(0.0, 0.0, 48.0)
			var lring := _add_acc_torus(back_root, 0.36, 0.41, Vector3(0.0, 0.06, -0.14), color, true)
			lring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	elif accessory_id == CharacterStyleData.AccessoryId.WIND_KATANA:
		# LoL Wind Swordsman style: sleek katana + scabbard + glowing wind vortex halo!
		var kat_root := Node3D.new()
		var blade := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.05, 0.09, 1.72)
		blade.mesh = bm
		blade.position = Vector3(0.0, 0.02, 0.88)
		var bmat := StandardMaterial3D.new()
		bmat.albedo_color = Color(0.85, 0.98, 1.0)
		bmat.metallic = 0.85
		bmat.roughness = 0.18
		bmat.emission_enabled = true
		bmat.emission = color
		bmat.emission_energy_multiplier = 1.6
		blade.material_override = bmat
		kat_root.add_child(blade)
		var tsuba := MeshInstance3D.new()
		var tm := CylinderMesh.new()
		tm.top_radius = 0.16
		tm.bottom_radius = 0.16
		tm.height = 0.05
		tsuba.mesh = tm
		tsuba.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		tsuba.position = Vector3(0.0, 0.02, 0.06)
		var tmat := StandardMaterial3D.new()
		tmat.albedo_color = Color(0.95, 0.80, 0.22)
		tmat.metallic = 0.7
		tsuba.material_override = tmat
		kat_root.add_child(tsuba)
		right_hand_attach.add_child(kat_root)
		if back_root:
			var scabbard := _add_acc_cylinder(back_root, 0.045, 0.045, 1.15, Vector3(-0.12, 0.05, -0.02), Color(0.14, 0.24, 0.34))
			scabbard.rotation_degrees = Vector3(0.0, 0.0, -35.0)
			var wring := _add_acc_torus(back_root, 0.38, 0.43, Vector3(0.0, 0.06, -0.10), color, true)
			wring.rotation_degrees = Vector3(78.0, 0.0, 0.0)
	elif accessory_id == CharacterStyleData.AccessoryId.RUBBER_FIST:
		# One Piece Straw-Hat Pirate style: Iconic Straw Hat with red band + Haki crimson-black fists + Gear steam halo!
		for hand in [left_hand_attach, right_hand_attach]:
			var fist := MeshInstance3D.new()
			var sp := SphereMesh.new()
			sp.radius = 0.28
			sp.height = 0.56
			fist.mesh = sp
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(0.14, 0.06, 0.08)
			mat.metallic = 0.45
			mat.roughness = 0.22
			mat.emission_enabled = true
			mat.emission = color
			mat.emission_energy_multiplier = 1.9
			fist.material_override = mat
			hand.add_child(fist)
		if head_root:
			# Straw Hat brim + golden dome + crimson ribbon band!
			_add_acc_cylinder(head_root, 0.62, 0.64, 0.045, Vector3(0.0, 0.55, 0.0), Color(0.96, 0.82, 0.32))
			var dome := MeshInstance3D.new()
			var dmesh := SphereMesh.new()
			dmesh.radius = 0.34
			dmesh.height = 0.46
			dome.mesh = dmesh
			dome.position = Vector3(0.0, 0.62, 0.0)
			var dmat := StandardMaterial3D.new()
			dmat.albedo_color = Color(0.95, 0.80, 0.28)
			dmat.roughness = 0.65
			dome.material_override = dmat
			head_root.add_child(dome)
			_add_acc_torus(head_root, 0.30, 0.36, Vector3(0.0, 0.58, 0.0), Color(0.92, 0.12, 0.16), false)
		if back_root:
			# Gear 2 / Gear 4 floating crimson-white Haki ring!
			var hring := _add_acc_torus(back_root, 0.38, 0.44, Vector3(0.0, 0.08, -0.10), Color(1.0, 0.32, 0.28), true)
			hring.rotation_degrees = Vector3(90.0, 0.0, 0.0)

func _add_acc_cylinder(parent: Node3D, top_r: float, bot_r: float, h: float, pos: Vector3, col: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = top_r
	cm.bottom_radius = bot_r
	cm.height = h
	mi.mesh = cm
	mi.position = pos
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.55
	mi.material_override = m
	parent.add_child(mi)
	return mi

func _add_acc_torus(parent: Node3D, inner_r: float, outer_r: float, pos: Vector3, col: Color, emissive: bool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = inner_r
	tm.outer_radius = outer_r
	mi.mesh = tm
	mi.position = pos
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	if emissive:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = 2.2
	mi.material_override = m
	parent.add_child(mi)
	return mi

func _rebuild_held_item_visual() -> void:
	for c in held_item_visual.get_children():
		c.queue_free()
	if held_item_type == -1:
		return

	if held_item_type == FieldItem.ItemType.POWER_BAT:
		var bat := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.095
		cyl.bottom_radius = 0.055
		cyl.height = 1.15
		bat.mesh = cyl
		bat.rotation_degrees = Vector3(68.0, 0.0, 0.0)
		bat.position = Vector3(0.04, 0.0, 0.48)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.56, 0.30, 0.12)
		bat.material_override = mat
		held_item_visual.add_child(bat)
	elif held_item_type == FieldItem.ItemType.BOMB:
		var bomb := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 0.26
		sp.height = 0.52
		bomb.mesh = sp
		bomb.position = Vector3(0.0, 0.0, 0.28)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.09, 0.09, 0.11)
		bomb.material_override = mat
		held_item_visual.add_child(bomb)

func reset_for_match(spawn_pos: Vector3, face_dir: Vector3) -> void:
	stocks = 3
	hp = max_hp
	mp = max_mp * 0.5
	guard_hp = max_guard_hp
	held_item_type = -1
	held_item_durability = 0
	_rebuild_held_item_visual()
	_clear_combat_timers()
	is_dead_or_respawning = false
	invincible_timer = 0.0
	wakeup_invincible_timer = 0.0
	global_position = spawn_pos
	velocity = Vector3.ZERO
	knockback_vel = Vector3.ZERO
	facing_dir = face_dir.normalized()
	_update_visual_facing()
	state = State.IDLE
	_set_invincible_visual(false)
	guard_shield.visible = false
	_update_guard_shield_visual()
	_hit_combo_count = 0
	_hit_combo_timer = 0.0
	combo_updated.emit(0, "")
	stats_changed.emit()

func respawn_at_center(spawn_pos: Vector3) -> void:
	hp = max_hp
	mp = maxf(mp, max_mp * 0.35)
	guard_hp = max_guard_hp
	held_item_type = -1
	held_item_durability = 0
	_rebuild_held_item_visual()
	_clear_combat_timers()
	is_dead_or_respawning = false
	invincible_timer = INVINCIBLE_DURATION
	wakeup_invincible_timer = 0.0
	global_position = spawn_pos
	velocity = Vector3.ZERO
	knockback_vel = Vector3.ZERO
	state = State.IDLE
	_set_invincible_visual(true)
	guard_shield.visible = false
	_update_guard_shield_visual()
	stats_changed.emit()

func _clear_combat_timers() -> void:
	_state_timer = 0.0
	_hitstun_timer = 0.0
	_hitstop_timer = 0.0
	_is_guard_crushed = false
	_airborne_chase_grace_timer = 0.0
	_wakeup_roll_timer = 0.0
	_wakeup_roll_dir = Vector3.ZERO
	_guard_counter_timer = 0.0
	_air_dash_momentum = 1.0
	_charge_elapsed = 0.0
	_charge_ready_pinged = false
	_grabbed_target = null
	_pending_knockdown = false
	_ukemi_timer = 0.0
	_down_otg_used = false
	_wall_bounce_cd = 0.0
	_tag_cancel_timer = 0.0
	_tag_cooldown = 0.0
	_active_move = {}
	_attack_elapsed = 0.0
	_attack_phase = ""
	_attack_hit_done = false
	_special_mode = ""
	_combo_step = 0
	_combo_kind = ""
	_combo_reset_timer = 0.0
	_buffered_input = ""
	_chase_target = null
	_locked_proj_target = null
	_chase_window_timer = 0.0
	_chase_kind = ""
	_chase_step = 0

func apply_hitstop(duration: float) -> void:
	_hitstop_timer = maxf(_hitstop_timer, duration)

func to_net_snapshot() -> Dictionary:
	return {
		"p": [snappedf(global_position.x, 0.01), snappedf(global_position.y, 0.01), snappedf(global_position.z, 0.01)],
		"f": [snappedf(facing_dir.x, 0.01), snappedf(facing_dir.z, 0.01)],
		"st": int(state),
		"hp": snappedf(hp, 0.5),
		"mhp": snappedf(max_hp, 0.5),
		"mp": snappedf(mp, 0.5),
		"mmp": snappedf(max_mp, 0.5),
		"gd": snappedf(guard_hp, 0.5),
		"sk": stocks,
		"sy": int(style_id),
		"ac": int(accessory_id),
		"it": held_item_type,
		"id": held_item_durability,
		"ap": _attack_phase,
		"am": str(_active_move.get("id", "")),
		"dd": is_dead_or_respawning,
		"iv": snappedf(invincible_timer, 0.05),
	}

func apply_net_snapshot(d: Dictionary) -> void:
	var prev_hp := hp
	var p_arr: Array = d.get("p", [0.0, 0.0, 0.0])
	if p_arr.size() >= 3:
		_net_target_pos = Vector3(float(p_arr[0]), float(p_arr[1]), float(p_arr[2]))
		if not _net_has_snap or global_position.distance_to(_net_target_pos) > 4.5:
			global_position = _net_target_pos
		_net_has_snap = true
	var f_arr: Array = d.get("f", [0.0, 1.0])
	if f_arr.size() >= 2:
		var fv := Vector3(float(f_arr[0]), 0.0, float(f_arr[1]))
		if fv.length_squared() > 0.001:
			_net_target_facing = fv.normalized()

	var new_sy := int(d.get("sy", int(style_id)))
	if new_sy != int(style_id):
		apply_style(new_sy as CharacterStyleData.StyleId, false)
	var new_ac := int(d.get("ac", int(accessory_id)))
	if new_ac != int(accessory_id):
		equip_accessory(new_ac as CharacterStyleData.AccessoryId)

	var new_it := int(d.get("it", -1))
	var new_id := int(d.get("id", 0))
	if new_it != held_item_type or new_id != held_item_durability:
		held_item_type = new_it
		held_item_durability = new_id
		_rebuild_held_item_visual()

	state = int(d.get("st", int(State.IDLE))) as State
	hp = float(d.get("hp", hp))
	max_hp = float(d.get("mhp", max_hp))
	mp = float(d.get("mp", mp))
	max_mp = float(d.get("mmp", max_mp))
	guard_hp = float(d.get("gd", guard_hp))
	_update_guard_shield_visual()
	stocks = int(d.get("sk", stocks))
	_attack_phase = str(d.get("ap", ""))
	_active_move = {"id": str(d.get("am", ""))}
	is_dead_or_respawning = bool(d.get("dd", false))
	invincible_timer = float(d.get("iv", 0.0))

	if hp < prev_hp - 0.5:
		var dmg := prev_hp - hp
		if sd_rig:
			sd_rig.trigger_hit_flash(0.08)
		VfxHelper.spawn_hit_sparks(vfx_parent, global_position + Vector3(0.0, 1.0, 0.0), Color(1.0, 0.78, 0.2), 9, 2.2)
		VfxHelper.spawn_damage_popup(vfx_parent, global_position, "-%d" % int(round(dmg)), Color(1.0, 0.9, 0.25))
		SfxHelper.play(vfx_parent, "hit_heavy" if dmg >= 13.0 else "hit_light", -7.0)
		if camera_rig:
			camera_rig.add_shake(0.35 if dmg >= 13.0 else 0.14)

	stats_changed.emit()

func _physics_process(delta: float) -> void:
	if net_client_puppet:
		if _net_has_snap:
			global_position = global_position.lerp(_net_target_pos, clampf(delta * 20.0, 0.0, 1.0))
			facing_dir = facing_dir.lerp(_net_target_facing, clampf(delta * 20.0, 0.0, 1.0)).normalized()
		visible = not is_dead_or_respawning
		guard_shield.visible = (state == State.GUARD)
		_set_invincible_visual(invincible_timer > 0.0)
		_update_visual_facing()
		if sd_rig:
			sd_rig.update_pose(delta, int(state), global_position.y <= 0.35, 1.0 if state == State.MOVE else 0.0, _attack_phase, str(_active_move.get("id", "")), 0.5)
		return

	if is_dead_or_respawning or state == State.DEAD:
		return

	# Hitstop freeze frames for punchy arcade impact feel!
	if _hitstop_timer > 0.0:
		_hitstop_timer -= delta
		if sd_rig:
			sd_rig.update_pose(delta * 0.1, int(state), is_on_floor(), 0.0, _attack_phase, _active_move.get("id", ""), 0.0)
		return

	# Ring-Out detection
	if global_position.y < ArenaBuilder.RING_OUT_Y:
		_trigger_death("RING OUT!")
		return

	# Invincibility blink
	if training_infinite_mp and mp < max_mp:
		mp = minf(max_mp, mp + 45.0 * delta)
		stats_changed.emit()

	if invincible_timer > 0.0:
		invincible_timer = maxf(0.0, invincible_timer - delta)
	if wakeup_invincible_timer > 0.0:
		wakeup_invincible_timer = maxf(0.0, wakeup_invincible_timer - delta)
	_set_invincible_visual(is_invincible())

	# Decay combat windows
	if _guard_counter_timer > 0.0:
		_guard_counter_timer = maxf(0.0, _guard_counter_timer - delta)
	if _airborne_chase_grace_timer > 0.0:
		_airborne_chase_grace_timer = maxf(0.0, _airborne_chase_grace_timer - delta)
	if _ukemi_timer > 0.0:
		_ukemi_timer = maxf(0.0, _ukemi_timer - delta)
	if _wall_bounce_cd > 0.0:
		_wall_bounce_cd = maxf(0.0, _wall_bounce_cd - delta)
	if _tag_cancel_timer > 0.0:
		_tag_cancel_timer = maxf(0.0, _tag_cancel_timer - delta)
	if _tag_cooldown > 0.0:
		_tag_cooldown = maxf(0.0, _tag_cooldown - delta)

	# Guard gauge drain (15/s while guarding) & auto-recovery (20/s when guard released)
	if state == State.GUARD:
		guard_hp = maxf(0.0, guard_hp - GUARD_DRAIN_PER_SEC * delta)
		_update_guard_shield_visual()
		stats_changed.emit()
		if guard_hp <= 0.0:
			_trigger_guard_crush(Vector3.ZERO, 0.0)
	elif not _is_guard_crushed and guard_hp < max_guard_hp:
		guard_hp = minf(max_guard_hp, guard_hp + GUARD_REGEN_PER_SEC * delta)
		_update_guard_shield_visual()
		stats_changed.emit()

	# Live HUD hit-combo decay
	if _hit_combo_timer > 0.0:
		_hit_combo_timer -= delta
		if _hit_combo_timer <= 0.0:
			_hit_combo_count = 0
			combo_updated.emit(0, "")

	# Combo & chase windows decay
	if _combo_reset_timer > 0.0:
		_combo_reset_timer -= delta
		if _combo_reset_timer <= 0.0:
			_combo_step = 0
			_combo_kind = ""

	if _chase_window_timer > 0.0:
		_chase_window_timer -= delta
		if _chase_window_timer <= 0.0:
			_chase_target = null
			_chase_kind = ""
			_chase_step = 0

	# Knockback horizontal friction
	var kb_fric: float = CharacterStyleData.KNOCKBACK_FRICTION if is_on_floor() else 5.0
	knockback_vel.x = move_toward(knockback_vel.x, 0.0, kb_fric * delta)
	knockback_vel.z = move_toward(knockback_vel.z, 0.0, kb_fric * delta)

	# Gravity (suspended during chase dash or hover; softened during airborne chase grace)
	if state == State.CHASE_DASH:
		pass
	elif state == State.ATTACK and (_special_mode == "esper_air_c" or _special_mode == "cyber_rain"):
		velocity.y = maxf(velocity.y - GRAVITY * 0.2 * delta, -1.5)
	elif state == State.STUNNED and _airborne_chase_grace_timer > 0.0 and not is_on_floor():
		velocity.y -= GRAVITY * 0.45 * delta
	elif not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		if velocity.y < 0.0:
			velocity.y = 0.0
		_air_dash_momentum = 1.0

	_process_state(delta)
	_apply_soft_body_separation(delta)
	_update_visual_facing()

	if sd_rig:
		var flat_spd := Vector2(velocity.x, velocity.z).length()
		var spd_ratio := flat_spd / maxf(BASE_SPEED, 0.01)
		var atk_prog := 0.0
		if state == State.ATTACK and not _active_move.is_empty():
			var spd_m: float = style_cfg["atk_speed_mult"]
			var total_t: float = (float(_active_move["windup"]) + float(_active_move["active"]) + float(_active_move["recovery"])) / spd_m
			atk_prog = clampf(_attack_elapsed / maxf(total_t, 0.01), 0.0, 1.0)
		sd_rig.update_pose(delta, int(state), is_on_floor(), spd_ratio, _attack_phase, _active_move.get("id", ""), atk_prog)

func _apply_soft_body_separation(delta: float) -> void:
	# Tactile solid fighter spacing (skipped during chase/grab/dash-through specials)
	if state in [State.CHASE_DASH, State.GRAB_HOLD, State.DOWNED, State.DEAD]:
		return
	if state == State.ATTACK and _special_mode in ["flame_rush", "cyber_phantom"]:
		return
	for node in get_tree().get_nodes_in_group("fighters"):
		if node == self or not is_instance_valid(node):
			continue
		var other := node as FighterBase
		if other == null or other.is_dead_or_respawning or other.state in [State.GRAB_HOLD, State.DOWNED, State.DEAD]:
			continue
		if absf(global_position.y - other.global_position.y) > 1.2:
			continue
		var diff := global_position - other.global_position
		diff.y = 0.0
		var dist := diff.length()
		var min_dist := 0.86
		if dist < min_dist and dist > 0.001:
			var push_dir := diff / dist
			var push_amt := (min_dist - dist) * 6.5 * delta
			global_position.x += push_dir.x * push_amt
			global_position.z += push_dir.z * push_amt

func _process_state(delta: float) -> void:
	guard_shield.visible = (state == State.GUARD)

	match state:
		State.IDLE, State.MOVE:
			# Authentic GetAmped Z-Aim: holding Z locks your feet in place; direction keys aim-rotate only!
			if _is_aiming() and is_on_floor():
				velocity.x = move_toward(velocity.x, knockback_vel.x, 48.0 * delta)
				velocity.z = move_toward(velocity.z, knockback_vel.z, 48.0 * delta)
				state = State.IDLE
				move_and_slide()
				return
			var move_vec := _get_desired_move_vector()
			if _is_dash_held() and is_on_floor() and move_vec.length_squared() > 0.01:
				start_dash()
				return
			var move_speed: float = BASE_SPEED * style_cfg["speed_mult"] * (_air_dash_momentum if not is_on_floor() else 1.0)
			velocity.x = move_vec.x * move_speed + knockback_vel.x
			velocity.z = move_vec.z * move_speed + knockback_vel.z
			if move_vec.length_squared() > 0.01:
				facing_dir = move_vec.normalized()
				state = State.MOVE
			else:
				state = State.IDLE
			move_and_slide()

		State.DASH:
			if _is_aiming() and is_on_floor():
				state = State.BRAKE
				_state_timer = BRAKE_DURATION
				VfxHelper.spawn_dust(vfx_parent, global_position, 3)
				return
			var move_vec := _get_desired_move_vector()
			if move_vec.length_squared() <= 0.01 or not _is_dash_held():
				state = State.BRAKE
				_state_timer = BRAKE_DURATION
				VfxHelper.spawn_dust(vfx_parent, global_position, 3)
				return
			facing_dir = facing_dir.lerp(move_vec.normalized(), clampf(delta * 14.0, 0.0, 1.0)).normalized()
			var dash_speed: float = BASE_SPEED * style_cfg["speed_mult"] * DASH_SPEED_MULT
			velocity.x = facing_dir.x * dash_speed + knockback_vel.x
			velocity.z = facing_dir.z * dash_speed + knockback_vel.z
			move_and_slide()

			_dash_dust_timer -= delta
			if _dash_dust_timer <= 0.0 and is_on_floor():
				_dash_dust_timer = 0.075
				VfxHelper.spawn_foot_dust(vfx_parent, global_position + Vector3(0.0, 0.14, 0.0), style_cfg.get("visor_color", Color(0.88, 0.92, 1.0)))
			_dash_afterimage_timer -= delta
			if _dash_afterimage_timer <= 0.0:
				_dash_afterimage_timer = 0.085
				var yaw := atan2(facing_dir.x, facing_dir.z)
				VfxHelper.spawn_afterimage(vfx_parent, global_position + Vector3(0.0, style_cfg["capsule_height"] * 0.48, 0.0), style_cfg["capsule_radius"] * 0.78, style_cfg["capsule_height"] * 0.85, style_cfg["color"], yaw, 0.45)

		State.BRAKE:
			_state_timer -= delta
			velocity.x = move_toward(velocity.x, knockback_vel.x, 42.0 * delta)
			velocity.z = move_toward(velocity.z, knockback_vel.z, 42.0 * delta)
			move_and_slide()
			if _state_timer <= 0.0:
				state = State.IDLE

		State.CHARGING:
			_charge_elapsed += delta
			velocity.x = knockback_vel.x
			velocity.z = knockback_vel.z
			var mv := _get_desired_move_vector()
			if mv.length_squared() > 0.01:
				facing_dir = facing_dir.lerp(mv.normalized(), clampf(delta * 10.0, 0.0, 1.0)).normalized()
			move_and_slide()
			if not _charge_ready_pinged and _charge_elapsed >= CHARGE_BREAK_TIME:
				_charge_ready_pinged = true
				VfxHelper.spawn_shockwave_ring(vfx_parent, global_position + Vector3(0.0, 0.85, 0.0), Color(1.0, 0.85, 0.2), 0.35, 2.8, 0.22)
				SfxHelper.play(vfx_parent, "charge", -7.0)
			if _charge_elapsed >= CHARGE_MAX_TIME:
				release_charge_strong()

		State.GRAB_HOLD:
			_state_timer -= delta
			velocity.x = knockback_vel.x
			velocity.z = knockback_vel.z
			var mv := _get_desired_move_vector()
			if mv.length_squared() > 0.01:
				facing_dir = mv.normalized()
			move_and_slide()
			if is_instance_valid(_grabbed_target) and not _grabbed_target.is_dead_or_respawning:
				_grabbed_target.global_position = global_position + Vector3(0.0, 1.55, 0.0) + facing_dir * 0.25
				_grabbed_target.velocity = Vector3.ZERO
				_grabbed_target.knockback_vel = Vector3.ZERO
			if _state_timer <= 0.0:
				_release_grab_throw()

		State.GUARD:
			velocity.x = knockback_vel.x
			velocity.z = knockback_vel.z
			move_and_slide()
			if not _is_guard_held():
				state = State.IDLE

		State.STUNNED:
			_hitstun_timer -= delta
			var pre_kb := knockback_vel
			velocity.x = knockback_vel.x
			velocity.z = knockback_vel.z
			move_and_slide()
			_check_wall_bounce(pre_kb)

			# Transition to DOWNED when slammed into floor after heavy launch/throw
			if _pending_knockdown and is_on_floor() and velocity.y <= 0.5:
				_pending_knockdown = false
				state = State.DOWNED
				_hitstun_timer = DOWNED_DURATION
				_ukemi_timer = UKEMI_WINDOW
				_down_otg_used = false
				VfxHelper.spawn_dust(vfx_parent, global_position, 5)
				VfxHelper.spawn_shockwave_ring(vfx_parent, global_position + Vector3(0.0, 0.1, 0.0), Color(0.95, 0.88, 0.72), 0.35, 2.6, 0.22)
				if camera_rig:
					camera_rig.add_shake(0.24)
				SfxHelper.play(vfx_parent, "hit_light", -9.0, 0.72)
				return

			if _hitstun_timer <= 0.0:
				_pending_knockdown = false
				_is_guard_crushed = false
				state = State.IDLE

		State.DOWNED:
			_hitstun_timer -= delta
			velocity.x = knockback_vel.x
			velocity.z = knockback_vel.z
			move_and_slide()
			if _hitstun_timer <= 0.0:
				_begin_wakeup()

		State.WAKEUP_ROLL:
			_wakeup_roll_timer -= delta
			var roll_ratio := clampf(_wakeup_roll_timer / WAKEUP_ROLL_DURATION, 0.0, 1.0)
			var roll_spd := WAKEUP_ROLL_SPEED * (0.35 + 0.65 * roll_ratio)
			velocity.x = _wakeup_roll_dir.x * roll_spd
			velocity.z = _wakeup_roll_dir.z * roll_spd
			move_and_slide()
			_dash_dust_timer -= delta
			if _dash_dust_timer <= 0.0:
				_dash_dust_timer = 0.06
				VfxHelper.spawn_foot_dust(vfx_parent, global_position + Vector3(0.0, 0.14, 0.0), Color(0.75, 0.90, 1.0))
			if _wakeup_roll_timer <= 0.0:
				state = State.IDLE

		State.THROW_WINDUP:
			_state_timer -= delta
			velocity.x = move_toward(velocity.x, 0.0, 55.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 55.0 * delta)
			_throw_target = _find_nearest_enemy(THROW_LOCK_RADIUS)
			if is_instance_valid(_throw_target):
				var to_t := _throw_target.global_position - global_position
				to_t.y = 0.0
				if to_t.length_squared() > 0.001:
					facing_dir = to_t.normalized()
			move_and_slide()
			if _state_timer <= 0.0:
				_release_held_item_throw()
				state = State.THROW_RECOVERY
				_state_timer = THROW_RECOVERY_TIME

		State.THROW_RECOVERY:
			_state_timer -= delta
			velocity.x = knockback_vel.x
			velocity.z = knockback_vel.z
			move_and_slide()
			if _state_timer <= 0.0:
				state = State.IDLE

		State.CHASE_DASH:
			_process_chase_dash(delta)

		State.ATTACK:
			_process_attack(delta)

func _check_wall_bounce(pre_kb: Vector3) -> void:
	if _wall_bounce_cd > 0.0:
		return
	var flat_spd := Vector2(pre_kb.x, pre_kb.z).length()
	if flat_spd < 9.5:
		return
	for i in get_slide_collision_count():
		var col := get_slide_collision(i)
		var n := col.get_normal()
		if absf(n.y) < 0.35:
			_wall_bounce_cd = 0.65
			var bounce_dir := Vector3(n.x, 0.0, n.z).normalized()
			knockback_vel = bounce_dir * 9.5
			velocity.y = 7.2
			_hitstun_timer = maxf(_hitstun_timer, 0.72)
			_pending_knockdown = true
			hp = maxf(1.0, hp - 5.0)
			var hit_p := global_position + Vector3(0.0, 0.95, 0.0)
			VfxHelper.spawn_hit_sparks(vfx_parent, hit_p, Color(1.0, 0.55, 0.15), 10, 2.5)
			VfxHelper.spawn_shockwave_ring(vfx_parent, hit_p, Color(1.0, 0.65, 0.2), 0.4, 3.6, 0.24)
			VfxHelper.spawn_damage_popup(vfx_parent, global_position, "WALL BOUNCE! -5", Color(1.0, 0.6, 0.15))
			SfxHelper.play(vfx_parent, "wall_bounce", -5.0)
			if camera_rig:
				camera_rig.add_shake(0.45)
				camera_rig.add_fov_punch(4.0)
			stats_changed.emit()
			return

func _get_desired_move_vector() -> Vector3:
	return Vector3.ZERO

func _is_aiming() -> bool:
	return false

func _get_aim_input_vector() -> Vector3:
	return _get_desired_move_vector()

func _is_dash_held() -> bool:
	return false

func _is_guard_held() -> bool:
	return false

func start_dash() -> void:
	if is_dead_or_respawning or not is_on_floor() or _is_aiming():
		return
	if not (state in [State.IDLE, State.MOVE, State.BRAKE]):
		return
	var mv := _get_desired_move_vector()
	if mv.length_squared() > 0.01:
		facing_dir = mv.normalized()
	state = State.DASH
	_dash_dust_timer = 0.0
	_dash_afterimage_timer = 0.02
	VfxHelper.spawn_dust(vfx_parent, global_position, 4)
	VfxHelper.spawn_shockwave_ring(vfx_parent, global_position + Vector3(0.0, 0.15, 0.0), style_cfg["color"], 0.3, 2.2, 0.2)
	SfxHelper.play(vfx_parent, "dash", -9.0, randf_range(0.95, 1.08))

func try_jump() -> void:
	# Ukemi (낙법) tech-roll out of knockdown or right before ground slam!
	if (state == State.DOWNED and _ukemi_timer > 0.0) or (state == State.STUNNED and _pending_knockdown and global_position.y < 1.2 and velocity.y < 0.0):
		state = State.MOVE
		_pending_knockdown = false
		_ukemi_timer = 0.0
		_hitstun_timer = 0.0
		invincible_timer = maxf(invincible_timer, 0.45)
		velocity.y = 8.6
		knockback_vel *= 0.35
		VfxHelper.spawn_shockwave_ring(vfx_parent, global_position + Vector3(0.0, 0.2, 0.0), Color(0.35, 0.95, 1.0), 0.35, 3.0, 0.22)
		VfxHelper.spawn_damage_popup(vfx_parent, global_position, "UKEMI!", Color(0.35, 0.95, 1.0))
		SfxHelper.play(vfx_parent, "ukemi", -6.0)
		return

	if state in [State.IDLE, State.MOVE, State.DASH, State.BRAKE, State.GUARD] and is_on_floor():
		_air_dash_momentum = 1.32 if state == State.DASH else 1.0
		state = State.MOVE
		velocity.y = BASE_JUMP * style_cfg["jump_mult"]
		VfxHelper.spawn_dust(vfx_parent, global_position, 3)
		SfxHelper.play(vfx_parent, "jump", -11.0, randf_range(0.96, 1.06))

func try_guard(pressed: bool) -> void:
	if pressed and is_on_floor() and state in [State.IDLE, State.MOVE, State.DASH, State.BRAKE] and guard_hp > 0.0 and not _is_guard_crushed:
		state = State.GUARD
		_update_guard_shield_visual()
		guard_shield.visible = true
	elif not pressed and state == State.GUARD:
		state = State.IDLE
		guard_shield.visible = false

func try_grab() -> bool:
	if is_dead_or_respawning or not is_on_floor():
		return false
	if not (state in [State.IDLE, State.MOVE, State.DASH, State.BRAKE, State.GUARD]):
		return false
	var target := _find_nearest_enemy(GRAB_RADIUS)
	if target == null or target.is_invincible() or target.state in [State.DOWNED, State.DEAD]:
		return false
	if absf(target.global_position.y - global_position.y) > 1.5:
		return false

	var to_t := target.global_position - global_position
	to_t.y = 0.0
	if to_t.length_squared() > 0.001:
		facing_dir = to_t.normalized()
	_grabbed_target = target
	state = State.GRAB_HOLD
	_state_timer = GRAB_HOLD_TIME
	guard_shield.visible = false
	target.state = State.STUNNED
	target._hitstun_timer = 0.70
	target._active_move = {}
	target._special_mode = ""
	target.guard_shield.visible = false
	VfxHelper.spawn_burst(vfx_parent, target.global_position + Vector3(0.0, 1.0, 0.0), Color(1.0, 0.78, 0.25), 0.3, 2.2, 0.18)
	VfxHelper.spawn_damage_popup(vfx_parent, target.global_position, "GRAB!", Color(1.0, 0.85, 0.25))
	SfxHelper.play(vfx_parent, "grab", -6.0)
	return true

func _release_grab_throw() -> void:
	var target := _grabbed_target
	_grabbed_target = null
	state = State.THROW_RECOVERY
	_state_timer = 0.18
	if is_instance_valid(target) and not target.is_dead_or_respawning:
		target.global_position = global_position + facing_dir * 0.95 + Vector3(0.0, 0.65, 0.0)
		target.receive_hit(self, 12.0, facing_dir, 17.5, 6.8, 0.82, Color(1.0, 0.65, 0.15), true, true)
		VfxHelper.spawn_damage_popup(vfx_parent, target.global_position, "THROW!", Color(1.0, 0.75, 0.2))
		on_attack_landed(true, target, false)
		if camera_rig:
			camera_rig.add_fov_punch(4.5)

func can_start_charge_strong() -> bool:
	return not is_dead_or_respawning and is_on_floor() and held_item_type == -1 and (state in [State.IDLE, State.MOVE])

func start_charge_strong() -> void:
	state = State.CHARGING
	_charge_elapsed = 0.0
	_charge_ready_pinged = false
	_soft_lock_on()

func release_charge_strong() -> void:
	if state != State.CHARGING:
		return
	var charged := _charge_elapsed >= CHARGE_BREAK_TIME
	state = State.IDLE
	if not charged:
		try_strong_attack()
		return
	_soft_lock_on(6.0)
	_special_mode = "charge_break"
	var base_x: Dictionary = style_cfg["x_combo"][0]
	_active_move = {
		"id": "charge_break",
		"label": "가드 브레이크 강타!",
		"damage": float(base_x["damage"]) * 1.55,
		"windup": 0.08,
		"active": 0.22,
		"recovery": 0.34,
		"kb_horiz": maxf(16.5, float(base_x["kb_horiz"]) * 1.35),
		"kb_vert": maxf(6.5, float(base_x["kb_vert"]) * 1.15),
		"hitstun": 0.92,
		"radius": float(base_x["radius"]) * 1.25,
		"is_strong_mp": true,
		"opens_chase": true,
		"spawns_projectile": false,
		"breaks_guard": true,
		"causes_knockdown": true,
		"fx_color": Color(1.0, 0.78, 0.12),
	}
	VfxHelper.spawn_shockwave_ring(vfx_parent, global_position + Vector3(0.0, 0.9, 0.0), Color(1.0, 0.8, 0.18), 0.4, 3.8, 0.24)
	SfxHelper.play(vfx_parent, "special", -6.0, 1.15)
	_begin_attack_state()

func try_weak_attack() -> void:
	if is_dead_or_respawning:
		return
	if state == State.ATTACK:
		_buffered_input = "c"
		return
	if not (state in [State.IDLE, State.MOVE, State.DASH, State.BRAKE, State.GUARD]):
		return

	# 0) Guard Counter if blocked an attack within GUARD_COUNTER_WINDOW!
	# Works both while holding guard (V) OR right after releasing X+C guard!
	if _guard_counter_timer > 0.0 and mp >= GUARD_COUNTER_MP_COST and state in [State.GUARD, State.IDLE, State.MOVE]:
		_start_guard_counter()
		return

	# 1) Pickup nearby field item (within 1.5m) if hands empty
	if held_item_type == -1:
		var item := _find_nearest_field_item(ITEM_PICKUP_RADIUS)
		if item != null:
			_pickup_item(item)
			return

	# 2) Held Bomb throws on C or X
	if held_item_type == FieldItem.ItemType.BOMB:
		_start_throw_windup()
		return

	# 3) Held Power Bat swings on C
	if held_item_type == FieldItem.ItemType.POWER_BAT:
		_soft_lock_on()
		_start_bat_swing()
		return

	# 4) Chase follow-up if chase window is active!
	if _chase_window_timer > 0.0 and is_instance_valid(_chase_target) and not _chase_target.is_dead_or_respawning:
		_execute_chase_followup()
		return

	# 5) Dash Weak Attack (D+C)
	if state in [State.DASH, State.BRAKE] and is_on_floor() and style_cfg.has("d_c"):
		_soft_lock_on()
		_start_move(style_cfg["d_c"], "dash_c")
		return

	# 6) Normal Air or Ground C combo
	_soft_lock_on()
	if not is_on_floor():
		_start_move(style_cfg["air_c"], "air_c")
		return

	var c_list: Array = style_cfg["c_combo"]
	if _combo_kind != "c" or _combo_reset_timer <= 0.0:
		_combo_step = 0
	_combo_kind = "c"
	var move: Dictionary = c_list[_combo_step]
	_combo_step = (_combo_step + 1) % c_list.size()
	_combo_reset_timer = 0.72
	_start_move(move, "ground_c")

func try_strong_attack() -> void:
	if is_dead_or_respawning:
		return
	if state == State.ATTACK:
		_buffered_input = "x"
		return
	if not (state in [State.IDLE, State.MOVE, State.DASH, State.BRAKE, State.GUARD]):
		return

	# 0) Guard Counter on X as well (works while holding V or right after releasing X+C guard)!
	if _guard_counter_timer > 0.0 and mp >= GUARD_COUNTER_MP_COST and state in [State.GUARD, State.IDLE, State.MOVE]:
		_start_guard_counter()
		return

	# Held item throws on X (both Power Bat & Bomb)
	if held_item_type != -1:
		_start_throw_windup()
		return

	# Dash Strong Attack (D+X)
	if state in [State.DASH, State.BRAKE] and is_on_floor() and style_cfg.has("d_x"):
		_soft_lock_on()
		_start_move(style_cfg["d_x"], "dash_x")
		return

	_soft_lock_on()
	if not is_on_floor():
		_start_move(style_cfg["air_x"], "air_x")
		return

	var x_list: Array = style_cfg["x_combo"]
	if _combo_kind != "x" or _combo_reset_timer <= 0.0:
		_combo_step = 0
	_combo_kind = "x"
	var move: Dictionary = x_list[_combo_step]
	_combo_step = (_combo_step + 1) % x_list.size()
	_combo_reset_timer = 0.78
	_start_move(move, "ground_x")

func _start_guard_counter() -> void:
	mp -= GUARD_COUNTER_MP_COST
	_guard_counter_timer = 0.0
	invincible_timer = maxf(invincible_timer, 0.36)
	_soft_lock_on(4.0)
	_special_mode = "guard_counter"
	_active_move = {
		"id": "guard_counter",
		"label": "가드 반격!",
		"damage": 14.0,
		"windup": 0.05,
		"active": 0.18,
		"recovery": 0.24,
		"kb_horiz": 15.5,
		"kb_vert": 5.2,
		"hitstun": 0.72,
		"radius": 2.75,
		"is_strong_mp": false,
		"opens_chase": false,
		"spawns_projectile": false,
		"causes_knockdown": true,
		"fx_color": Color(1.0, 0.88, 0.22),
	}
	VfxHelper.spawn_shockwave_ring(vfx_parent, global_position + Vector3(0.0, 0.9, 0.0), Color(1.0, 0.88, 0.22), 0.4, 4.4, 0.26)
	VfxHelper.spawn_damage_popup(vfx_parent, global_position, "COUNTER!", Color(1.0, 0.9, 0.25))
	SfxHelper.play(vfx_parent, "hit_counter", -5.0)
	if camera_rig:
		camera_rig.add_fov_punch(4.5)
	stats_changed.emit()
	_begin_attack_state()

func _find_aim_target(max_dist: float, aim_input: Vector3) -> FighterBase:
	if aim_input.length_squared() <= 0.01:
		return _find_nearest_enemy(max_dist)
	var dir := aim_input.normalized()
	var best: FighterBase = null
	var best_score := -999.0
	for node in get_tree().get_nodes_in_group("fighters"):
		if node == self or not is_instance_valid(node) or is_allied_with(node):
			continue
		var f := node as FighterBase
		if f == null or f.is_dead_or_respawning:
			continue
		var to_f := f.global_position - global_position
		var dist := to_f.length()
		if dist > max_dist or dist < 0.01:
			continue
		var flat := Vector3(to_f.x, 0.0, to_f.z).normalized()
		var d := dir.dot(flat)
		if d >= 0.45:
			var score := d * 10.0 - dist * 0.25
			if score > best_score:
				best_score = score
				best = f
	return best

func update_aim_lock_on() -> void:
	var aim_in := _get_aim_input_vector()
	var tgt := _find_aim_target(get_aim_range(), aim_in)
	var origin := global_position + Vector3(0.0, 1.0, 0.0)
	var cam := get_viewport().get_camera_3d() if get_viewport() else null

	if is_instance_valid(tgt):
		var to_t := tgt.global_position - global_position
		to_t.y = 0.0
		if to_t.length_squared() > 0.001 and state in [State.IDLE, State.MOVE, State.GUARD, State.CHARGING]:
			facing_dir = to_t.normalized()
	elif aim_in.length_squared() > 0.01 and state in [State.IDLE, State.MOVE, State.GUARD, State.CHARGING]:
		# Manual stationary aim rotation with direction keys!
		facing_dir = aim_in.normalized()

	if is_instance_valid(tgt):
		var target_chest := tgt.global_position + Vector3(0.0, 1.0, 0.0)
		if aim_ring:
			aim_ring.visible = true
			aim_ring.global_position = tgt.global_position + Vector3(0.0, 0.14, 0.0)
			aim_ring.rotate_y(0.10)
		if aim_crosshair:
			aim_crosshair.visible = true
			aim_crosshair.global_position = target_chest
			if is_instance_valid(cam):
				aim_crosshair.look_at(cam.global_position, Vector3.UP)
			aim_crosshair.rotate_object_local(Vector3.FORWARD, 0.09)
		if aim_beam:
			var dist := maxf(0.1, origin.distance_to(target_chest))
			aim_beam.visible = true
			aim_beam.global_position = (origin + target_chest) * 0.5
			aim_beam.look_at(target_chest, Vector3.UP)
			aim_beam.scale = Vector3(1.0, 1.0, dist)
			if _aim_beam_mat:
				_aim_beam_mat.albedo_color = Color(1.0, 0.35, 0.20, 0.50)
				_aim_beam_mat.emission = Color(1.0, 0.38, 0.18)
	else:
		# Free-aim reticle forward along facing_dir so you always see your exact firing point!
		if aim_ring:
			aim_ring.visible = false
		var free_end := origin + facing_dir * 6.0
		if aim_crosshair:
			aim_crosshair.visible = true
			aim_crosshair.global_position = free_end
			if is_instance_valid(cam):
				aim_crosshair.look_at(cam.global_position, Vector3.UP)
		if aim_beam:
			aim_beam.visible = true
			aim_beam.global_position = (origin + free_end) * 0.5
			aim_beam.look_at(free_end, Vector3.UP)
			aim_beam.scale = Vector3(1.0, 1.0, 6.0)
			if _aim_beam_mat:
				_aim_beam_mat.albedo_color = Color(0.35, 0.90, 1.0, 0.38)
				_aim_beam_mat.emission = Color(0.35, 0.90, 1.0)

func set_aim_visual(show_ring: bool) -> void:
	if not show_ring:
		if aim_ring: aim_ring.visible = false
		if aim_crosshair: aim_crosshair.visible = false
		if aim_beam: aim_beam.visible = false

func try_aim_weak() -> void:
	if is_dead_or_respawning or not (state in [State.IDLE, State.MOVE, State.DASH, State.BRAKE, State.GUARD]):
		return
	var cost := 12.0
	if mp < cost:
		try_weak_attack()
		return
	mp -= cost
	stats_changed.emit()
	var aim_t := _find_aim_target(get_aim_range(), _get_aim_input_vector())
	if is_instance_valid(aim_t):
		var to_at := aim_t.global_position - global_position
		to_at.y = 0.0
		if to_at.length_squared() > 0.001:
			facing_dir = to_at.normalized()
			_update_visual_facing()
	SfxHelper.play(vfx_parent, "special", -9.0, 1.25)

	if accessory_id == CharacterStyleData.AccessoryId.FLAME_GAUNTLET:
		_special_mode = "aim_fireball"
		_active_move = {"id": "a_s_fireball", "label": "조준 화염탄!", "damage": 13.0, "windup": 0.10, "active": 0.16, "recovery": 0.24, "kb_horiz": 11.5, "kb_vert": 3.0, "hitstun": 0.52, "radius": 2.0, "is_strong_mp": false, "opens_chase": false, "spawns_projectile": false, "fx_color": Color(1.0, 0.4, 0.1)}
	elif accessory_id == CharacterStyleData.AccessoryId.CYBER_BLADE:
		_special_mode = "aim_cyber_twin"
		_active_move = {"id": "a_s_twin", "label": "사이버 대거 2연사!", "damage": 8.0, "windup": 0.08, "active": 0.22, "recovery": 0.22, "kb_horiz": 9.5, "kb_vert": 2.4, "hitstun": 0.45, "radius": 2.0, "is_strong_mp": false, "opens_chase": false, "spawns_projectile": false, "fx_color": Color(0.2, 0.92, 1.0)}
	elif accessory_id == CharacterStyleData.AccessoryId.LIGHTNING_CLAW:
		_special_mode = "aim_lightning_shuriken"
		_active_move = {"id": "a_s_shuriken", "label": "뇌전 수리검!", "damage": 12.0, "windup": 0.08, "active": 0.16, "recovery": 0.22, "kb_horiz": 9.0, "kb_vert": 2.5, "hitstun": 0.55, "radius": 2.0, "is_strong_mp": false, "opens_chase": false, "spawns_projectile": false, "fx_color": Color(0.30, 0.78, 1.0)}
	elif accessory_id == CharacterStyleData.AccessoryId.WIND_KATANA:
		_special_mode = "aim_wind_tornado"
		_active_move = {"id": "a_s_tornado", "label": "회오리 바람!", "damage": 12.0, "windup": 0.11, "active": 0.18, "recovery": 0.24, "kb_horiz": 6.0, "kb_vert": 11.8, "hitstun": 0.85, "radius": 2.2, "is_strong_mp": false, "opens_chase": true, "spawns_projectile": false, "fx_color": Color(0.45, 0.96, 0.92)}
	elif accessory_id == CharacterStyleData.AccessoryId.RUBBER_FIST:
		_special_mode = "aim_rubber_pistol"
		_active_move = {"id": "a_s_pistol", "label": "고무 피스톨!", "damage": 14.0, "windup": 0.10, "active": 0.16, "recovery": 0.22, "kb_horiz": 14.0, "kb_vert": 3.4, "hitstun": 0.62, "radius": 2.4, "is_strong_mp": false, "opens_chase": false, "spawns_projectile": false, "fx_color": Color(0.95, 0.18, 0.24)}
	else:
		_special_mode = "aim_gravity_pull"
		_active_move = {"id": "a_s_pull", "label": "중력장 끌어당기기!", "damage": 10.0, "windup": 0.12, "active": 0.18, "recovery": 0.26, "kb_horiz": 11.0, "kb_vert": 3.2, "hitstun": 0.62, "radius": 6.5, "is_strong_mp": false, "opens_chase": false, "spawns_projectile": false, "fx_color": Color(0.75, 0.3, 1.0)}
	_begin_attack_state()

func try_aim_strong() -> void:
	if is_dead_or_respawning or not (state in [State.IDLE, State.MOVE, State.DASH, State.BRAKE, State.GUARD]):
		return
	var cost := 16.0
	if mp < cost:
		try_strong_attack()
		return
	mp -= cost
	stats_changed.emit()
	var aim_t := _find_aim_target(get_aim_range(), _get_aim_input_vector())
	if is_instance_valid(aim_t):
		var to_at := aim_t.global_position - global_position
		to_at.y = 0.0
		if to_at.length_squared() > 0.001:
			facing_dir = to_at.normalized()
			_update_visual_facing()
	SfxHelper.play(vfx_parent, "special", -7.0, 0.95)

	if accessory_id == CharacterStyleData.AccessoryId.FLAME_GAUNTLET:
		_special_mode = "aim_flame_storm"
		_active_move = {"id": "a_b_storm", "label": "화염 폭풍!", "damage": 18.0, "windup": 0.14, "active": 0.20, "recovery": 0.30, "kb_horiz": 14.5, "kb_vert": 6.8, "hitstun": 0.78, "radius": 2.8, "is_strong_mp": false, "opens_chase": true, "spawns_projectile": false, "causes_knockdown": true, "fx_color": Color(1.0, 0.32, 0.08)}
	elif accessory_id == CharacterStyleData.AccessoryId.CYBER_BLADE:
		_special_mode = "aim_cyber_laser"
		_active_move = {"id": "a_b_laser", "label": "크로스 레이저!", "damage": 18.0, "windup": 0.15, "active": 0.18, "recovery": 0.30, "kb_horiz": 15.5, "kb_vert": 3.6, "hitstun": 0.72, "radius": 2.2, "is_strong_mp": false, "opens_chase": false, "spawns_projectile": false, "breaks_guard": true, "fx_color": Color(0.15, 0.98, 1.0)}
	elif accessory_id == CharacterStyleData.AccessoryId.LIGHTNING_CLAW:
		_special_mode = "cyber_phantom"
		_active_move = {"id": "a_b_chidori", "label": "뇌절 관통 돌진!", "damage": 19.0, "windup": 0.10, "active": 0.20, "recovery": 0.28, "kb_horiz": 15.5, "kb_vert": 4.5, "hitstun": 0.85, "radius": 2.8, "is_strong_mp": false, "opens_chase": false, "spawns_projectile": false, "causes_knockdown": true, "fx_color": Color(0.28, 0.76, 1.0)}
	elif accessory_id == CharacterStyleData.AccessoryId.WIND_KATANA:
		_special_mode = "aim_wind_crescent"
		_active_move = {"id": "a_b_crescent", "label": "바람 장막 초승달참!", "damage": 17.0, "windup": 0.12, "active": 0.20, "recovery": 0.28, "kb_horiz": 16.5, "kb_vert": 5.2, "hitstun": 0.76, "radius": 3.6, "is_strong_mp": false, "opens_chase": true, "spawns_projectile": false, "causes_knockdown": true, "fx_color": Color(0.45, 0.98, 0.92)}
	elif accessory_id == CharacterStyleData.AccessoryId.RUBBER_FIST:
		_special_mode = "aim_gravity_smash"
		_active_move = {"id": "a_b_bazooka", "label": "패기 고무 바주카!", "damage": 21.0, "windup": 0.16, "active": 0.20, "recovery": 0.32, "kb_horiz": 21.5, "kb_vert": 6.0, "hitstun": 0.90, "radius": 3.6, "is_strong_mp": false, "opens_chase": false, "spawns_projectile": false, "breaks_guard": true, "causes_knockdown": true, "fx_color": Color(0.95, 0.18, 0.24)}
	else:
		_special_mode = "aim_gravity_smash"
		_active_move = {"id": "a_b_smash", "label": "그라비티 스매시!", "damage": 22.0, "windup": 0.18, "active": 0.20, "recovery": 0.34, "kb_horiz": 17.5, "kb_vert": 6.2, "hitstun": 0.88, "radius": 3.8, "is_strong_mp": false, "opens_chase": false, "spawns_projectile": false, "breaks_guard": true, "causes_knockdown": true, "fx_color": Color(0.8, 0.25, 1.0)}
	_begin_attack_state()

func try_special_skill() -> void:
	if is_dead_or_respawning:
		return
	if not (state in [State.IDLE, State.MOVE, State.DASH, State.BRAKE, State.GUARD]):
		return
	var cost: float = accessory_cfg.get("mp_cost", 25.0)
	if mp < cost:
		return
	var was_dashing := (state in [State.DASH, State.BRAKE]) and is_on_floor()
	var is_air := not is_on_floor()

	mp -= cost
	stats_changed.emit()
	_soft_lock_on(7.5)
	SfxHelper.play(vfx_parent, "special", -7.0)

	if accessory_id == CharacterStyleData.AccessoryId.FLAME_GAUNTLET:
		if is_air:
			# Air Z: Meteor Crash dive AoE on landing!
			_special_mode = "flame_meteor"
			_active_move = {
				"id": "j_z_meteor",
				"label": "메테오 크래시!",
				"damage": 24.0,
				"windup": 0.10,
				"active": 0.65,
				"recovery": 0.34,
				"kb_horiz": 18.5,
				"kb_vert": 7.2,
				"hitstun": 0.88,
				"radius": 4.2,
				"is_strong_mp": false,
				"opens_chase": false,
				"spawns_projectile": false,
				"causes_knockdown": true,
				"fx_color": Color(1.0, 0.28, 0.06),
			}
		elif was_dashing:
			# Dash Z: Eruption 3-pillar volcanic line!
			_special_mode = "flame_eruption"
			_active_move = {
				"id": "d_z_eruption",
				"label": "이럽션 브레이크!",
				"damage": 10.0,
				"windup": 0.08,
				"active": 0.36,
				"recovery": 0.28,
				"kb_horiz": 17.0,
				"kb_vert": 6.4,
				"hitstun": 0.82,
				"radius": 2.4,
				"is_strong_mp": false,
				"opens_chase": false,
				"spawns_projectile": false,
				"causes_knockdown": true,
				"fx_color": Color(1.0, 0.42, 0.08),
			}
		else:
			# Ground Z: 4-hit Flame Rush
			_special_mode = "flame_rush"
			_active_move = {
				"id": "z_flame",
				"label": "화염 돌진 연타",
				"damage": 6.5,
				"windup": 0.10,
				"active": 0.36,
				"recovery": 0.25,
				"kb_horiz": 17.5,
				"kb_vert": 5.5,
				"hitstun": 0.75,
				"radius": 2.1,
				"is_strong_mp": false,
				"opens_chase": false,
				"spawns_projectile": false,
				"causes_knockdown": true,
				"fx_color": Color(1.0, 0.35, 0.08),
			}
		_begin_attack_state()
	elif accessory_id == CharacterStyleData.AccessoryId.CYBER_BLADE:
		if is_air:
			# Air Z: Cyber Rain 3-way fan wave!
			_special_mode = "cyber_rain"
			_active_move = {
				"id": "j_z_rain",
				"label": "사이버 레인!",
				"damage": 12.0,
				"windup": 0.10,
				"active": 0.22,
				"recovery": 0.26,
				"kb_horiz": 14.0,
				"kb_vert": 3.5,
				"hitstun": 0.62,
				"radius": 2.2,
				"is_strong_mp": false,
				"opens_chase": false,
				"spawns_projectile": false,
				"causes_knockdown": false,
				"fx_color": Color(0.20, 0.92, 1.0),
			}
		elif was_dashing:
			# Dash Z: Flash Phantom Blink Slash!
			_special_mode = "cyber_phantom"
			_active_move = {
				"id": "d_z_phantom",
				"label": "플래시 팬텀 일섬!",
				"damage": 20.0,
				"windup": 0.08,
				"active": 0.18,
				"recovery": 0.30,
				"kb_horiz": 17.5,
				"kb_vert": 5.4,
				"hitstun": 0.85,
				"radius": 3.2,
				"is_strong_mp": false,
				"opens_chase": false,
				"spawns_projectile": false,
				"causes_knockdown": true,
				"fx_color": Color(0.15, 0.95, 1.0),
			}
		else:
			# Ground Z: Cyber Slash + Wave
			_special_mode = "cyber_slash"
			_active_move = {
				"id": "z_cyber",
				"label": "사이버 검기 참격",
				"damage": 14.0,
				"windup": 0.14,
				"active": 0.20,
				"recovery": 0.28,
				"kb_horiz": 16.5,
				"kb_vert": 4.2,
				"hitstun": 0.70,
				"radius": 2.9,
				"is_strong_mp": false,
				"opens_chase": false,
				"spawns_projectile": true,
				"causes_knockdown": true,
				"fx_color": Color(0.20, 0.88, 1.0),
			}
		_begin_attack_state()
	elif accessory_id == CharacterStyleData.AccessoryId.LIGHTNING_CLAW:
		if is_air:
			_special_mode = "flame_meteor"
			_active_move = {"id": "j_z_thunder", "label": "천뢰 강하!", "damage": 24.0, "windup": 0.10, "active": 0.65, "recovery": 0.32, "kb_horiz": 18.0, "kb_vert": 6.5, "hitstun": 0.90, "radius": 4.2, "is_strong_mp": false, "opens_chase": false, "spawns_projectile": false, "causes_knockdown": true, "fx_color": Color(0.28, 0.78, 1.0)}
		elif was_dashing:
			_special_mode = "cyber_phantom"
			_active_move = {"id": "d_z_lightning", "label": "뇌전 섬광 돌진!", "damage": 22.0, "windup": 0.07, "active": 0.18, "recovery": 0.28, "kb_horiz": 17.5, "kb_vert": 5.5, "hitstun": 0.88, "radius": 3.2, "is_strong_mp": false, "opens_chase": false, "spawns_projectile": false, "causes_knockdown": true, "fx_color": Color(0.28, 0.78, 1.0)}
		else:
			_special_mode = "lightning_kirin"
			_active_move = {"id": "z_kirin", "label": "기린 낙뢰!", "damage": 26.0, "windup": 0.16, "active": 0.22, "recovery": 0.34, "kb_horiz": 17.0, "kb_vert": 8.0, "hitstun": 0.95, "radius": 3.6, "is_strong_mp": false, "opens_chase": false, "spawns_projectile": false, "breaks_guard": true, "causes_knockdown": true, "fx_color": Color(0.35, 0.82, 1.0)}
		_begin_attack_state()
	elif accessory_id == CharacterStyleData.AccessoryId.WIND_KATANA:
		if is_air:
			_special_mode = "flame_meteor"
			_active_move = {"id": "j_z_wind", "label": "공중 회전 낙하참!", "damage": 22.0, "windup": 0.10, "active": 0.65, "recovery": 0.30, "kb_horiz": 17.5, "kb_vert": 6.2, "hitstun": 0.86, "radius": 4.0, "is_strong_mp": false, "opens_chase": false, "spawns_projectile": false, "causes_knockdown": true, "fx_color": Color(0.45, 0.98, 0.92)}
		elif was_dashing:
			_special_mode = "cyber_phantom"
			_active_move = {"id": "d_z_wind", "label": "발도 질풍 일섬!", "damage": 21.0, "windup": 0.07, "active": 0.18, "recovery": 0.28, "kb_horiz": 18.0, "kb_vert": 5.8, "hitstun": 0.86, "radius": 3.4, "is_strong_mp": false, "opens_chase": false, "spawns_projectile": false, "causes_knockdown": true, "fx_color": Color(0.45, 0.98, 0.92)}
		else:
			_special_mode = "hammer_cyclone"
			_active_move = {"id": "z_wind_flurry", "label": "질풍 난무!", "damage": 8.0, "windup": 0.08, "active": 0.42, "recovery": 0.28, "kb_horiz": 18.0, "kb_vert": 6.8, "hitstun": 0.86, "radius": 3.2, "is_strong_mp": false, "opens_chase": false, "spawns_projectile": false, "causes_knockdown": true, "fx_color": Color(0.45, 0.98, 0.92)}
		_begin_attack_state()
	elif accessory_id == CharacterStyleData.AccessoryId.RUBBER_FIST:
		if is_air:
			_special_mode = "flame_meteor"
			_active_move = {"id": "j_z_axe", "label": "거인 해적 도끼!", "damage": 25.0, "windup": 0.10, "active": 0.65, "recovery": 0.34, "kb_horiz": 19.5, "kb_vert": 7.0, "hitstun": 0.92, "radius": 4.4, "is_strong_mp": false, "opens_chase": false, "spawns_projectile": false, "causes_knockdown": true, "fx_color": Color(0.95, 0.18, 0.24)}
		elif was_dashing:
			_special_mode = "cyber_phantom"
			_active_move = {"id": "d_z_jet", "label": "기어 제트 돌진!", "damage": 21.0, "windup": 0.06, "active": 0.18, "recovery": 0.28, "kb_horiz": 18.5, "kb_vert": 5.6, "hitstun": 0.88, "radius": 3.2, "is_strong_mp": false, "opens_chase": false, "spawns_projectile": false, "causes_knockdown": true, "fx_color": Color(0.95, 0.18, 0.24)}
		else:
			_special_mode = "flame_rush"
			_active_move = {"id": "z_gatling", "label": "고무 개틀링 난타!", "damage": 7.0, "windup": 0.09, "active": 0.38, "recovery": 0.26, "kb_horiz": 19.0, "kb_vert": 6.0, "hitstun": 0.82, "radius": 2.4, "is_strong_mp": false, "opens_chase": false, "spawns_projectile": false, "causes_knockdown": true, "fx_color": Color(0.95, 0.18, 0.24)}
		_begin_attack_state()
	else:
		# Gravity Hammer 3 Specials!
		if is_air:
			_special_mode = "flame_meteor"
			_active_move = {"id": "j_z_hammer", "label": "메테오 해머!", "damage": 26.0, "windup": 0.12, "active": 0.65, "recovery": 0.36, "kb_horiz": 19.5, "kb_vert": 7.5, "hitstun": 0.92, "radius": 4.5, "is_strong_mp": false, "opens_chase": false, "spawns_projectile": false, "causes_knockdown": true, "fx_color": Color(0.75, 0.25, 1.0)}
		elif was_dashing:
			_special_mode = "hammer_cyclone"
			_active_move = {"id": "d_z_cyclone", "label": "해머 사이클론!", "damage": 8.0, "windup": 0.08, "active": 0.42, "recovery": 0.28, "kb_horiz": 18.0, "kb_vert": 6.0, "hitstun": 0.82, "radius": 3.0, "is_strong_mp": false, "opens_chase": false, "spawns_projectile": false, "causes_knockdown": true, "fx_color": Color(0.78, 0.32, 1.0)}
		else:
			_special_mode = "aim_gravity_smash"
			_active_move = {"id": "z_hammer", "label": "그라비티 크러시!", "damage": 25.0, "windup": 0.16, "active": 0.22, "recovery": 0.34, "kb_horiz": 19.0, "kb_vert": 7.2, "hitstun": 0.92, "radius": 4.2, "is_strong_mp": false, "opens_chase": false, "spawns_projectile": false, "breaks_guard": true, "causes_knockdown": true, "fx_color": Color(0.82, 0.28, 1.0)}
		_begin_attack_state()

func _start_bat_swing() -> void:
	_special_mode = "bat_swing"
	_active_move = {
		"id": "bat_swing",
		"label": "파워 배트 강타",
		"damage": 20.0,
		"windup": 0.14,
		"active": 0.20,
		"recovery": 0.28,
		"kb_horiz": 15.5,
		"kb_vert": 4.2,
		"hitstun": 0.72,
		"radius": 2.5,
		"is_strong_mp": true,
		"opens_chase": false,
		"spawns_projectile": false,
		"causes_knockdown": true,
		"fx_color": Color(0.85, 0.58, 0.24),
	}
	_begin_attack_state()

func _start_move(move: Dictionary, kind_tag: String) -> void:
	_active_move = move
	_special_mode = ""
	if kind_tag == "dash_c" or kind_tag == "dash_x":
		_special_mode = "dash_attack"
		VfxHelper.spawn_dust(vfx_parent, global_position, 4)
		SfxHelper.play(vfx_parent, "dash", -8.0, 1.15)
	elif kind_tag == "air_x" and (style_id == CharacterStyleData.StyleId.BRAWLER or style_id == CharacterStyleData.StyleId.SPY or style_id == CharacterStyleData.StyleId.AI_ENEMY):
		_special_mode = "air_dive"
	elif kind_tag == "air_x" and style_id == CharacterStyleData.StyleId.ESPER:
		_special_mode = "esper_air_drop"
	elif kind_tag == "air_c" and style_id == CharacterStyleData.StyleId.ESPER:
		_special_mode = "esper_air_c"
	elif kind_tag == "air_c" and style_id == CharacterStyleData.StyleId.BRAWLER:
		_special_mode = "brawler_air_c"
	_begin_attack_state()

func _begin_attack_state() -> void:
	state = State.ATTACK
	_attack_elapsed = 0.0
	_attack_phase = "windup"
	_attack_hit_done = false
	_multi_hit_stage = 0
	_buffered_input = ""
	guard_shield.visible = false

func _execute_chase_followup() -> void:
	var target := _chase_target
	var c_kind := _chase_kind
	var c_step := _chase_step
	_chase_window_timer = 0.0
	_chase_target = null

	if style_id == CharacterStyleData.StyleId.ESPER and c_kind == "c":
		var to_t := target.global_position - global_position
		to_t.y = 0.0
		if to_t.length_squared() > 0.001:
			facing_dir = to_t.normalized()
		_locked_proj_target = target
		_start_move(style_cfg["c_chase"], "c_chase")
		return

	state = State.CHASE_DASH
	_chase_elapsed = 0.0
	_chase_afterimage_timer = 0.0
	_chase_target = target
	_chase_kind = c_kind
	_chase_step = c_step
	_combo_reset_timer = 0.0
	SfxHelper.play(vfx_parent, "dash", -7.0, 1.3)

func _process_chase_dash(delta: float) -> void:
	_chase_elapsed += delta
	_chase_afterimage_timer -= delta

	if not is_instance_valid(_chase_target) or _chase_target.is_dead_or_respawning or _chase_elapsed > 0.40:
		_chase_target = null
		state = State.IDLE
		return

	var target_pos := _chase_target.global_position
	var away_dir := global_position - target_pos
	var flat_away := Vector3(away_dir.x, 0.0, away_dir.z)
	if flat_away.length_squared() < 0.001:
		flat_away = -facing_dir
	flat_away = flat_away.normalized()

	var dest := target_pos + flat_away * CHASE_STOP_DIST
	var to_dest := dest - global_position
	var dist_to_dest := to_dest.length()
	var chase_spd: float = style_cfg.get("chase_speed", 30.0)

	var to_enemy := target_pos - global_position
	to_enemy.y = 0.0
	if to_enemy.length_squared() > 0.001:
		facing_dir = to_enemy.normalized()

	if _chase_afterimage_timer <= 0.0:
		_chase_afterimage_timer = 0.035
		var yaw := atan2(facing_dir.x, facing_dir.z)
		VfxHelper.spawn_afterimage(vfx_parent, global_position + Vector3(0.0, style_cfg["capsule_height"] * 0.5, 0.0), style_cfg["capsule_radius"], style_cfg["capsule_height"], style_cfg["color"], yaw, 0.55)

	if dist_to_dest <= 0.55 or _chase_elapsed >= 0.36:
		_chase_target = null
		velocity = Vector3(0.0, 2.2 if not is_on_floor() else 0.0, 0.0)
		knockback_vel = Vector3.ZERO
		if _chase_kind == "c":
			_start_move(style_cfg["c_chase"], "c_chase")
		else:
			var x_chases: Array = style_cfg["x_chase"]
			if _chase_step < x_chases.size():
				var mv: Dictionary = x_chases[_chase_step]
				_chase_step += 1
				_start_move(mv, "x_chase")
			else:
				state = State.IDLE
		return

	velocity = to_dest.normalized() * chase_spd
	move_and_slide()

func _process_attack(delta: float) -> void:
	var spd_mult: float = style_cfg["atk_speed_mult"]
	var windup: float = _active_move["windup"] / spd_mult
	var active: float = _active_move["active"] / spd_mult
	var recovery: float = _active_move["recovery"] / spd_mult

	_attack_elapsed += delta

	# Movement during special attack types
	if _special_mode == "flame_rush":
		if _attack_elapsed >= windup and _attack_elapsed < windup + active:
			var rush_spd := 12.0
			if is_instance_valid(opponent) and not opponent.is_dead_or_respawning:
				var to_opp := opponent.global_position - global_position
				to_opp.y = 0.0
				if to_opp.length() < 1.35 and facing_dir.dot(to_opp.normalized()) > 0.2:
					rush_spd = 4.5
			velocity.x = facing_dir.x * rush_spd
			velocity.z = facing_dir.z * rush_spd
		else:
			velocity.x = knockback_vel.x
			velocity.z = knockback_vel.z
	elif _special_mode == "cyber_phantom":
		if _attack_elapsed >= windup and _attack_elapsed < windup + active:
			velocity.x = facing_dir.x * 26.0
			velocity.z = facing_dir.z * 26.0
		else:
			velocity.x = move_toward(velocity.x, knockback_vel.x, 55.0 * delta)
			velocity.z = move_toward(velocity.z, knockback_vel.z, 55.0 * delta)
	elif _special_mode == "flame_meteor":
		if _attack_elapsed >= windup:
			velocity.x = facing_dir.x * 4.5
			velocity.z = facing_dir.z * 4.5
			velocity.y = -24.0
	elif _special_mode == "dash_attack":
		if _attack_elapsed < windup + active:
			var burst := 14.5 if _active_move.get("id", "") == "d_x" else 12.2
			velocity.x = facing_dir.x * burst + knockback_vel.x
			velocity.z = facing_dir.z * burst + knockback_vel.z
		else:
			velocity.x = move_toward(velocity.x, knockback_vel.x, 38.0 * delta)
			velocity.z = move_toward(velocity.z, knockback_vel.z, 38.0 * delta)
	elif _special_mode == "air_dive":
		if _attack_elapsed >= windup:
			var horiz_dive := 12.5 if style_id == CharacterStyleData.StyleId.SPY else 3.5
			velocity.x = facing_dir.x * horiz_dive
			velocity.z = facing_dir.z * horiz_dive
			velocity.y = -18.5
	elif _special_mode == "charge_break":
		if _attack_phase == "active":
			velocity.x = facing_dir.x * 8.5 + knockback_vel.x
			velocity.z = facing_dir.z * 8.5 + knockback_vel.z
		else:
			velocity.x = knockback_vel.x
			velocity.z = knockback_vel.z
	else:
		velocity.x = facing_dir.x * 1.6 + knockback_vel.x if _attack_phase == "active" else knockback_vel.x
		velocity.z = facing_dir.z * 1.6 + knockback_vel.z if _attack_phase == "active" else knockback_vel.z

	move_and_slide()

	# Phase transitions
	if _attack_elapsed < windup:
		_attack_phase = "windup"
	elif _attack_elapsed < windup + active:
		_attack_phase = "active"
		_handle_active_frames(windup, active)
	elif _attack_elapsed < windup + active + recovery:
		_attack_phase = "recovery"
		if _buffered_input != "" and _attack_elapsed >= windup + active + recovery * 0.45:
			var next_in := _buffered_input
			_buffered_input = ""
			state = State.IDLE
			if next_in == "c":
				try_weak_attack()
			elif next_in == "x":
				try_strong_attack()
			return
	else:
		state = State.IDLE
		if _buffered_input != "":
			var next_in := _buffered_input
			_buffered_input = ""
			if next_in == "c":
				try_weak_attack()
			elif next_in == "x":
				try_strong_attack()

func _handle_active_frames(windup: float, active: float) -> void:
	var active_progress := (_attack_elapsed - windup) / maxf(active, 0.01)

	if _special_mode == "flame_rush":
		while _multi_hit_stage < 4 and active_progress >= float(_multi_hit_stage) / 4.0:
			var is_finisher := (_multi_hit_stage == 3)
			_multi_hit_stage += 1
			var hit_pos := global_position + Vector3(0.0, 0.9, 0.0) + facing_dir * 1.15
			VfxHelper.spawn_burst(vfx_parent, hit_pos, Color(1.0, 0.35, 0.08), 0.32, 3.2 if is_finisher else 1.8, 0.22)
			if is_finisher:
				VfxHelper.spawn_shockwave_ring(vfx_parent, hit_pos, Color(1.0, 0.45, 0.1), 0.45, 4.5, 0.28)
			var dmg := 10.0 if is_finisher else 6.0
			var kbh := 17.5 if is_finisher else 5.2
			var kbv := 5.5 if is_finisher else 1.2
			_perform_melee_check(2.45, dmg, kbh, kbv, 0.65 if is_finisher else 0.34, is_finisher, false, Color(1.0, 0.35, 0.08), false, is_finisher)
		return

	if _special_mode == "flame_eruption":
		# 3 sequential volcanic pillars erupting along facing_dir!
		while _multi_hit_stage < 3 and active_progress >= float(_multi_hit_stage) / 3.0:
			var idx := _multi_hit_stage
			_multi_hit_stage += 1
			var p_pos := global_position + facing_dir * (1.6 + float(idx) * 1.85)
			VfxHelper.spawn_burst(vfx_parent, p_pos + Vector3(0.0, 0.8, 0.0), Color(1.0, 0.36, 0.06), 0.55, 3.8, 0.30)
			VfxHelper.spawn_shockwave_ring(vfx_parent, p_pos + Vector3(0.0, 0.15, 0.0), Color(1.0, 0.55, 0.12), 0.45, 4.2, 0.26)
			SfxHelper.play(vfx_parent, "hit_heavy", -8.0, 0.85 + float(idx) * 0.12)
			_perform_aoe_at(p_pos, 2.35, 10.0, 14.5 if idx == 2 else 6.5, 6.2, 0.72, false, Color(1.0, 0.4, 0.08), false, idx == 2)
		return

	if _special_mode == "flame_meteor":
		if not _attack_hit_done and is_on_floor():
			_attack_hit_done = true
			var center := global_position
			VfxHelper.spawn_burst(vfx_parent, center + Vector3(0.0, 0.7, 0.0), Color(1.0, 0.28, 0.05), 0.85, 5.2, 0.38)
			VfxHelper.spawn_shockwave_ring(vfx_parent, center + Vector3(0.0, 0.15, 0.0), Color(1.0, 0.55, 0.12), 0.65, 6.4, 0.34)
			VfxHelper.spawn_dust(vfx_parent, center, 6)
			if camera_rig:
				camera_rig.add_shake(0.75)
				camera_rig.add_fov_punch(5.5)
			SfxHelper.play(vfx_parent, "ko", -5.0, 1.15)
			_perform_aoe_at(center, _active_move["radius"], _active_move["damage"], _active_move["kb_horiz"], _active_move["kb_vert"], _active_move["hitstun"], false, _active_move["fx_color"], true, true)
			_attack_elapsed = windup + active
		return

	if _special_mode == "cyber_phantom":
		var yaw := atan2(facing_dir.x, facing_dir.z)
		if _multi_hit_stage < 4 and active_progress >= float(_multi_hit_stage) / 4.0:
			_multi_hit_stage += 1
			VfxHelper.spawn_afterimage(vfx_parent, global_position + Vector3(0.0, 0.85, 0.0), 0.38, 1.65, Color(0.15, 0.95, 1.0), yaw, 0.55)
		if not _attack_hit_done:
			var landed := _perform_melee_check(2.8, _active_move["damage"], _active_move["kb_horiz"], _active_move["kb_vert"], _active_move["hitstun"], false, false, _active_move["fx_color"], false, true)
			if landed:
				_attack_hit_done = true
				VfxHelper.spawn_slash_arc(vfx_parent, global_position + Vector3(0.0, 1.0, 0.0), facing_dir, Color(0.2, 0.95, 1.0), Vector3(3.4, 0.22, 1.1), 0.24)
				if camera_rig:
					camera_rig.add_fov_punch(5.0)
		return

	if _special_mode == "brawler_air_c":
		if _multi_hit_stage == 0:
			_multi_hit_stage = 1
			_spawn_attack_vfx()
			_perform_melee_check(_active_move["radius"], 7.0, 2.5, 2.2, 0.35, false, false, _active_move["fx_color"])
		elif _multi_hit_stage == 1 and active_progress >= 0.5:
			_multi_hit_stage = 2
			_spawn_attack_vfx()
			_perform_melee_check(_active_move["radius"], 9.0, 11.0, 3.0, 0.48, false, false, _active_move["fx_color"])
		return

	if _special_mode == "air_dive":
		if not _attack_hit_done:
			var hit_landed := _perform_melee_check(_active_move["radius"], _active_move["damage"], _active_move["kb_horiz"], _active_move["kb_vert"], _active_move["hitstun"], _active_move["is_strong_mp"], false, _active_move["fx_color"], false, true)
			if hit_landed or is_on_floor():
				_attack_hit_done = true
				_spawn_attack_vfx()
				VfxHelper.spawn_shockwave_ring(vfx_parent, global_position + Vector3(0.0, 0.15, 0.0), _active_move["fx_color"], 0.4, 3.6, 0.24)
				if is_on_floor() and not hit_landed:
					_perform_melee_check(_active_move["radius"], _active_move["damage"], _active_move["kb_horiz"], _active_move["kb_vert"], _active_move["hitstun"], _active_move["is_strong_mp"], false, _active_move["fx_color"], false, true)
				_attack_elapsed = windup + active
		return

	if _special_mode == "hammer_cyclone":
		facing_dir = facing_dir.rotated(Vector3.UP, 0.55)
		while _multi_hit_stage < 4 and active_progress >= float(_multi_hit_stage) / 4.0:
			var is_fin := (_multi_hit_stage == 3)
			_multi_hit_stage += 1
			VfxHelper.spawn_shockwave_ring(vfx_parent, global_position + Vector3(0.0, 0.85, 0.0), Color(0.78, 0.32, 1.0), 0.5, 4.2 if is_fin else 3.2, 0.22)
			_perform_aoe_at(global_position + Vector3(0.0, 0.8, 0.0), 3.1, 11.0 if is_fin else 6.0, 18.0 if is_fin else 4.0, 6.2 if is_fin else 1.5, 0.8 if is_fin else 0.35, false, Color(0.8, 0.3, 1.0), false, is_fin)
		return

	if _special_mode == "aim_cyber_twin":
		if _multi_hit_stage == 0:
			_multi_hit_stage = 1
			_spawn_custom_projectile(CombatProjectile.ProjKind.CYBER_WAVE, facing_dir, 28.0, 1.1, 8.0, 8.0, 2.0, 0.42, false, 4.0)
		elif _multi_hit_stage == 1 and active_progress >= 0.48:
			_multi_hit_stage = 2
			_spawn_custom_projectile(CombatProjectile.ProjKind.CYBER_WAVE, facing_dir, 28.0, 1.1, 9.0, 11.5, 3.0, 0.50, false, 4.0)
		return

	if _attack_hit_done:
		return
	_attack_hit_done = true

	if _special_mode == "aim_fireball":
		_spawn_custom_projectile(CombatProjectile.ProjKind.ESPER_WAVE, facing_dir, 22.0, 1.15, 13.0, 11.5, 3.0, 0.52, false, 5.5)
		return

	if _special_mode == "aim_rubber_pistol":
		# Long-range stretching punch beam + fast impact projectile!
		VfxHelper.spawn_slash_arc(vfx_parent, global_position + Vector3(0.0, 1.0, 0.0) + facing_dir * 2.6, facing_dir, Color(0.95, 0.18, 0.24), Vector3(0.45, 0.45, 5.2), 0.20)
		_spawn_custom_projectile(CombatProjectile.ProjKind.ESPER_WAVE, facing_dir, 32.0, 1.25, 14.0, 14.5, 3.6, 0.65, false, 3.0)
		return

	if _special_mode == "aim_lightning_shuriken":
		_spawn_custom_projectile(CombatProjectile.ProjKind.SPY_KUNAI, facing_dir, 30.0, 1.05, 12.0, 9.5, 2.6, 0.58, false, 7.5)
		return

	if _special_mode == "aim_wind_tornado":
		# Launches target high into the air for Yasuo-inspired follow-up!
		_spawn_custom_projectile(CombatProjectile.ProjKind.ESPER_WAVE, facing_dir, 20.0, 1.45, 12.0, 5.0, 12.2, 0.92, false, 3.5)
		VfxHelper.spawn_shockwave_ring(vfx_parent, global_position + Vector3(0.0, 0.6, 0.0) + facing_dir * 1.2, Color(0.45, 0.98, 0.92), 0.5, 3.5, 0.24)
		return

	if _special_mode == "aim_wind_crescent":
		var pos := global_position + facing_dir * 2.2
		VfxHelper.spawn_slash_arc(vfx_parent, pos + Vector3(0.0, 1.0, 0.0), facing_dir, Color(0.45, 0.98, 0.92), Vector3(4.2, 0.28, 1.4), 0.24)
		VfxHelper.spawn_shockwave_ring(vfx_parent, pos + Vector3(0.0, 0.2, 0.0), Color(0.45, 0.98, 0.92), 0.6, 4.4, 0.26)
		_perform_aoe_at(pos, 3.6, 17.0, 16.5, 5.2, 0.76, false, Color(0.45, 0.98, 0.92), false, true)
		return

	if _special_mode == "lightning_kirin":
		# Call down massive sky lightning bolt onto locked enemy or 4m ahead!
		var tgt := _find_nearest_enemy(get_aim_range())
		var strike_pos := tgt.global_position if is_instance_valid(tgt) else (global_position + facing_dir * 4.2)
		VfxHelper.spawn_slash_arc(vfx_parent, strike_pos + Vector3(0.0, 4.5, 0.0), Vector3.FORWARD, Color(0.35, 0.85, 1.0), Vector3(0.9, 9.0, 0.9), 0.32)
		VfxHelper.spawn_burst(vfx_parent, strike_pos + Vector3(0.0, 1.0, 0.0), Color(0.45, 0.90, 1.0), 0.85, 5.0, 0.36)
		VfxHelper.spawn_shockwave_ring(vfx_parent, strike_pos + Vector3(0.0, 0.16, 0.0), Color(0.35, 0.85, 1.0), 0.6, 5.8, 0.32)
		if camera_rig:
			camera_rig.add_shake(0.75)
			camera_rig.add_fov_punch(5.5)
		SfxHelper.play(vfx_parent, "guard_break", -4.0, 1.25)
		_perform_aoe_at(strike_pos, 3.6, 26.0, 17.0, 8.0, 0.95, false, Color(0.35, 0.85, 1.0), true, true)
		return

	if _special_mode == "aim_flame_storm":
		var p_pos := global_position + facing_dir * 2.8
		VfxHelper.spawn_burst(vfx_parent, p_pos + Vector3(0.0, 1.0, 0.0), Color(1.0, 0.32, 0.08), 0.7, 4.4, 0.32)
		VfxHelper.spawn_shockwave_ring(vfx_parent, p_pos + Vector3(0.0, 0.15, 0.0), Color(1.0, 0.55, 0.12), 0.5, 4.6, 0.28)
		_perform_aoe_at(p_pos, 2.8, 18.0, 14.5, 6.8, 0.78, false, Color(1.0, 0.35, 0.08), false, true)
		return

	if _special_mode == "aim_cyber_laser":
		_spawn_custom_projectile(CombatProjectile.ProjKind.CYBER_WAVE, facing_dir, 34.0, 1.55, 18.0, 15.5, 3.6, 0.72, true, 0.0)
		VfxHelper.spawn_slash_arc(vfx_parent, global_position + Vector3(0.0, 1.0, 0.0) + facing_dir * 2.2, facing_dir, Color(0.15, 0.98, 1.0), Vector3(0.55, 0.32, 4.4), 0.24)
		return

	if _special_mode == "aim_gravity_pull":
		var center := global_position + facing_dir * 3.8
		VfxHelper.spawn_shockwave_ring(vfx_parent, center + Vector3(0.0, 0.6, 0.0), Color(0.75, 0.3, 1.0), 2.4, 0.25, 0.26)
		for node in get_tree().get_nodes_in_group("fighters"):
			if node == self or not is_instance_valid(node) or is_allied_with(node):
				continue
			var target := node as FighterBase
			if target == null or target.is_dead_or_respawning:
				continue
			if center.distance_to(target.global_position) <= 4.6:
				var pull_dir := (global_position - target.global_position)
				pull_dir.y = 0.0
				if pull_dir.length_squared() > 0.01:
					target.receive_hit(self, 10.0, pull_dir.normalized(), 11.5, 3.4, 0.62, Color(0.75, 0.3, 1.0))
					on_attack_landed(false, target, false)
		return

	if _special_mode == "aim_gravity_smash":
		var slam_pos := global_position + facing_dir * 1.8
		VfxHelper.spawn_burst(vfx_parent, slam_pos + Vector3(0.0, 0.6, 0.0), Color(0.78, 0.25, 1.0), 0.75, 4.8, 0.34)
		VfxHelper.spawn_shockwave_ring(vfx_parent, slam_pos + Vector3(0.0, 0.14, 0.0), Color(0.85, 0.4, 1.0), 0.6, 5.6, 0.30)
		if camera_rig:
			camera_rig.add_shake(0.65)
			camera_rig.add_fov_punch(5.0)
		SfxHelper.play(vfx_parent, "guard_break", -5.0, 0.88)
		_perform_aoe_at(slam_pos, float(_active_move["radius"]), float(_active_move["damage"]), float(_active_move["kb_horiz"]), float(_active_move["kb_vert"]), float(_active_move["hitstun"]), false, _active_move["fx_color"], true, true)
		return

	if _special_mode == "cyber_rain":
		# 3-way fan of downward Cyber Waves!
		for deg in [-24.0, 0.0, 24.0]:
			var dir := facing_dir.rotated(Vector3.UP, deg_to_rad(deg))
			dir = (dir + Vector3(0.0, -0.35, 0.0)).normalized()
			_spawn_custom_projectile(CombatProjectile.ProjKind.CYBER_WAVE, dir, 22.0, 1.35, 11.0, 12.0, 3.0, 0.55)
		return

	if _special_mode == "guard_counter":
		_perform_aoe_at(global_position + Vector3(0.0, 0.9, 0.0), _active_move["radius"], _active_move["damage"], _active_move["kb_horiz"], _active_move["kb_vert"], _active_move["hitstun"], false, _active_move["fx_color"], true, true)
		return

	if _special_mode == "esper_air_drop":
		var drop_pos := global_position + facing_dir * 1.4
		var space_state := get_world_3d().direct_space_state
		if space_state:
			var q := PhysicsRayQueryParameters3D.create(drop_pos + Vector3(0.0, 0.5, 0.0), drop_pos + Vector3(0.0, -18.0, 0.0))
			q.collision_mask = 1
			var res := space_state.intersect_ray(q)
			if not res.is_empty():
				drop_pos = res["position"]
		VfxHelper.spawn_burst(vfx_parent, drop_pos + Vector3(0.0, 0.3, 0.0), _active_move["fx_color"], 0.65, 4.2, 0.32)
		VfxHelper.spawn_shockwave_ring(vfx_parent, drop_pos + Vector3(0.0, 0.12, 0.0), _active_move["fx_color"], 0.55, 4.8, 0.30)
		_perform_aoe_at(drop_pos, _active_move["radius"], _active_move["damage"], _active_move["kb_horiz"], _active_move["kb_vert"], _active_move["hitstun"], _active_move["is_strong_mp"], _active_move["fx_color"], false, true)
		return

	_spawn_attack_vfx()

	if _active_move.get("spawns_projectile", false):
		_spawn_move_projectile()
		if _special_mode == "cyber_slash":
			_perform_melee_check(_active_move["radius"], _active_move["damage"], _active_move["kb_horiz"], _active_move["kb_vert"], _active_move["hitstun"], false, false, _active_move["fx_color"], false, true)
		return

	# Standard melee hit
	var reach_mult: float = style_cfg["reach_mult"]
	var rad: float = _active_move["radius"] * (reach_mult if _special_mode != "bat_swing" else 1.0)
	var breaks_g: bool = _active_move.get("breaks_guard", false)
	var kd: bool = _active_move.get("causes_knockdown", false) or float(_active_move["kb_horiz"]) >= 15.5
	var landed := _perform_melee_check(
		rad,
		_active_move["damage"],
		_active_move["kb_horiz"],
		_active_move["kb_vert"],
		_active_move["hitstun"],
		_active_move["is_strong_mp"],
		_active_move["opens_chase"],
		_active_move["fx_color"],
		breaks_g,
		kd
	)

	if _special_mode == "bat_swing" and landed:
		held_item_durability -= 1
		if held_item_durability <= 0:
			held_item_type = -1
			_rebuild_held_item_visual()
		stats_changed.emit()

func _spawn_attack_vfx() -> void:
	var reach_mult: float = style_cfg["reach_mult"]
	var vfx_pos := global_position + Vector3(0.0, 0.95, 0.0) + facing_dir * (1.05 * reach_mult)
	VfxHelper.spawn_slash_arc(vfx_parent, vfx_pos, facing_dir, _active_move["fx_color"], Vector3(1.6 * reach_mult, 0.25, 0.85), 0.16)

func _perform_melee_check(
	radius: float,
	damage: float,
	kb_horiz: float,
	kb_vert: float,
	hitstun: float,
	is_strong_mp: bool,
	opens_chase: bool,
	fx_color: Color,
	breaks_guard: bool = false,
	causes_knockdown: bool = false
) -> bool:
	var hit_origin := global_position + Vector3(0.0, 0.9, 0.0) + facing_dir * (radius * 0.55)
	var hit_any := false

	for node in get_tree().get_nodes_in_group("fighters"):
		if node == self or not is_instance_valid(node) or is_allied_with(node):
			continue
		var target := node as FighterBase
		if target == null or target.is_dead_or_respawning:
			continue
		var target_center := target.global_position + Vector3(0.0, 0.9, 0.0)
		if hit_origin.distance_to(target_center) <= radius * 0.72 + 0.5:
			var kb_dir := (target.global_position - global_position)
			kb_dir.y = 0.0
			if kb_dir.length_squared() < 0.001:
				kb_dir = facing_dir
			kb_dir = kb_dir.normalized()
			var landed := target.receive_hit(self, damage, kb_dir, kb_horiz, kb_vert, hitstun, fx_color, breaks_guard, causes_knockdown, opens_chase)
			if landed:
				hit_any = true
				on_attack_landed(is_strong_mp, target, opens_chase)
	return hit_any

func _perform_aoe_at(
	center: Vector3,
	radius: float,
	damage: float,
	kb_horiz: float,
	kb_vert: float,
	hitstun: float,
	is_strong_mp: bool,
	fx_color: Color,
	breaks_guard: bool = false,
	causes_knockdown: bool = false
) -> void:
	for node in get_tree().get_nodes_in_group("fighters"):
		if node == self or not is_instance_valid(node) or is_allied_with(node):
			continue
		var target := node as FighterBase
		if target == null or target.is_dead_or_respawning:
			continue
		if center.distance_to(target.global_position + Vector3(0.0, 0.8, 0.0)) <= radius:
			var kb_dir := target.global_position - center
			kb_dir.y = 0.0
			if kb_dir.length_squared() < 0.001:
				kb_dir = facing_dir
			var landed := target.receive_hit(self, damage, kb_dir.normalized(), kb_horiz, kb_vert, hitstun, fx_color, breaks_guard, causes_knockdown)
			if landed:
				on_attack_landed(is_strong_mp, target, false)

func _spawn_custom_projectile(kind: CombatProjectile.ProjKind, dir: Vector3, speed: float, hit_rad: float, dmg: float, kbh: float, kbv: float, stun: float, breaks_g: bool = false, homing: float = 0.0) -> void:
	if projectiles_parent == null:
		return
	var proj := CombatProjectile.new()
	var spawn_pos := global_position + Vector3(0.0, 1.0, 0.0) + facing_dir * 0.9
	projectiles_parent.add_child(proj)
	proj.global_position = spawn_pos
	proj.setup({
		"kind": kind,
		"owner": self,
		"velocity": dir * speed,
		"gravity": 0.0,
		"damage": dmg,
		"kb_horiz": kbh,
		"kb_vert": kbv,
		"hitstun": stun,
		"hit_radius": hit_rad,
		"is_strong_mp": false,
		"breaks_guard": breaks_g,
		"homing": homing,
		"color": _active_move["fx_color"],
		"lifetime": 1.4,
	})

func _spawn_move_projectile() -> void:
	if projectiles_parent == null:
		return
	var proj := CombatProjectile.new()
	var spawn_pos := global_position + Vector3(0.0, 1.0, 0.0) + facing_dir * 0.95
	var dir := facing_dir

	var lock_t := _locked_proj_target
	_locked_proj_target = null
	if is_instance_valid(lock_t) and not lock_t.is_dead_or_respawning:
		dir = ((lock_t.global_position + Vector3(0.0, 0.9, 0.0)) - spawn_pos).normalized()
	elif is_instance_valid(opponent) and not opponent.is_dead_or_respawning and global_position.distance_to(opponent.global_position) <= 12.0:
		var flat_dot := facing_dir.dot((opponent.global_position - global_position).normalized())
		if flat_dot > 0.45:
			dir = ((opponent.global_position + Vector3(0.0, 0.9, 0.0)) - spawn_pos).normalized()

	var kind := CombatProjectile.ProjKind.ESPER_WAVE
	var speed := 24.0
	var hit_rad := 1.05
	if _special_mode == "cyber_slash":
		kind = CombatProjectile.ProjKind.CYBER_WAVE
		speed = 22.0
		hit_rad = 1.65
		dir = Vector3(facing_dir.x, 0.0, facing_dir.z).normalized()
	elif style_id == CharacterStyleData.StyleId.SPY:
		kind = CombatProjectile.ProjKind.SPY_KUNAI
		speed = 26.0
		hit_rad = 0.85

	projectiles_parent.add_child(proj)
	proj.global_position = spawn_pos
	proj.setup({
		"kind": kind,
		"owner": self,
		"velocity": dir * speed,
		"gravity": 0.0,
		"damage": _active_move["damage"],
		"kb_horiz": _active_move["kb_horiz"],
		"kb_vert": _active_move["kb_vert"],
		"hitstun": _active_move["hitstun"],
		"hit_radius": hit_rad,
		"is_strong_mp": _active_move["is_strong_mp"],
		"color": _active_move["fx_color"],
		"lifetime": 1.4,
	})

func on_attack_landed(is_strong_mp: bool, target: FighterBase, opens_chase: bool) -> void:
	var gain := 6.0 if is_strong_mp else 3.0
	mp = minf(max_mp, mp + gain)

	# Open Lost Saga-style Hit-Cancel Tag window!
	_tag_cancel_timer = TAG_CANCEL_WINDOW

	# Increment live combo counter
	_hit_combo_count += 1
	_hit_combo_timer = 1.7
	combo_updated.emit(_hit_combo_count, _active_move.get("label", ""))

	if opens_chase and is_instance_valid(target) and not target.is_dead_or_respawning:
		_chase_target = target
		_chase_window_timer = 0.90
		if _active_move.get("id", "").begins_with("x") or _active_move.get("id", "") == "charge_break":
			_chase_kind = "x"
			if _active_move.get("id", "") == "x_chase_1":
				_chase_step = 1
			else:
				_chase_step = 0
		else:
			_chase_kind = "c"
			_chase_step = 0

	stats_changed.emit()

func receive_hit(
	attacker: FighterBase,
	damage: float,
	kb_dir: Vector3,
	kb_horiz: float,
	kb_vert: float,
	hitstun: float,
	fx_color: Color,
	breaks_guard: bool = false,
	causes_knockdown: bool = false,
	opens_chase: bool = false
) -> bool:
	if is_dead_or_respawning or is_invincible():
		return false

	# Lost Saga Down Hit (땅긁): allow 1 OTG bounce hit while DOWNED, then wake-up invincibility!
	var is_down_hit := false
	if state == State.DOWNED:
		if _down_otg_used:
			return false
		_down_otg_used = true
		is_down_hit = true

	var flat_dir := Vector3(kb_dir.x, 0.0, kb_dir.z).normalized()
	if flat_dir.length_squared() < 0.001:
		flat_dir = Vector3.FORWARD

	# Directional front-180 guard check (back attacks & Guard Break shatter guard!)
	var was_guard_state := (state == State.GUARD)
	var is_guarding := false
	var is_back_hit := false
	var is_guard_broken := false
	if was_guard_state:
		if breaks_guard:
			is_guard_broken = true
		elif is_instance_valid(attacker):
			var to_atk := attacker.global_position - global_position
			to_atk.y = 0.0
			if to_atk.length_squared() < 0.001 or facing_dir.dot(to_atk.normalized()) >= -0.05:
				is_guarding = true
			else:
				is_back_hit = true
		else:
			is_guarding = true

	# Guard Gauge depletion while blocking (triggers GUARD CRUSH at 0!)
	if is_guarding:
		guard_hp = maxf(0.0, guard_hp - damage)
		_update_guard_shield_visual()
		if guard_hp <= 0.0:
			hp = maxf(0.0, hp - damage * 0.25)
			_trigger_guard_crush(flat_dir, kb_horiz * 0.25, attacker)
			if hp <= 0.0:
				_trigger_death("K.O.!")
			return true

	var dmg_mult := 0.2 if is_guarding else (1.15 if is_back_hit else (0.75 if is_down_hit else 1.0))
	var stat_scale := (attacker.get_str_mult() if is_instance_valid(attacker) else 1.0) * get_def_mult()
	var final_dmg := damage * dmg_mult * (1.0 if is_guarding else stat_scale)
	var final_kbh := kb_horiz * (0.15 if is_guarding else (0.65 if is_down_hit else 1.0))
	var final_kbv := kb_vert * (0.1 if is_guarding else 1.0)
	if is_down_hit:
		final_kbv = maxf(final_kbv, 5.8)

	if is_guarding:
		hp = maxf(1.0, hp - final_dmg)
		_guard_counter_timer = GUARD_COUNTER_WINDOW
	else:
		hp = maxf(0.0, hp - final_dmg)

	knockback_vel = flat_dir * final_kbh
	if final_kbv > 0.0:
		velocity.y = final_kbv
	elif final_kbv < 0.0 and not is_on_floor():
		velocity.y = final_kbv

	var hit_pos := global_position + Vector3(0.0, 1.0, 0.0)
	var is_heavy := is_guard_broken or causes_knockdown or (damage >= 13.0 or kb_horiz >= 11.0 or kb_vert >= 5.0)

	VfxHelper.spawn_burst(
		vfx_parent,
		hit_pos,
		Color(0.3, 0.85, 1.0) if is_guarding else (Color(1.0, 0.82, 0.15) if is_guard_broken else fx_color),
		0.25,
		1.8 if is_guarding else (3.4 if is_guard_broken else (2.8 if is_heavy else 2.0)),
		0.20
	)
	VfxHelper.spawn_hit_sparks(
		vfx_parent,
		hit_pos,
		Color(0.35, 0.9, 1.0) if is_guarding else (Color(1.0, 0.85, 0.2) if is_guard_broken else fx_color),
		6 if is_guarding else (16 if is_guard_broken else (12 if is_heavy else 7)),
		1.6 if is_guarding else (3.4 if is_guard_broken else (2.8 if is_heavy else 1.8))
	)

	if is_guarding:
		apply_hitstop(0.032)
		if is_instance_valid(attacker):
			attacker.apply_hitstop(0.032)
		if camera_rig:
			camera_rig.add_shake(0.16)
		VfxHelper.spawn_damage_popup(vfx_parent, global_position, "GUARD!", Color(0.35, 0.88, 1.0))
		SfxHelper.play(vfx_parent, "guard", -7.0, randf_range(0.95, 1.08))
	else:
		state = State.STUNNED
		_hitstun_timer = maxf(hitstun * (1.35 if is_guard_broken else 1.0), GUARD_CRUSH_STUN if is_guard_broken else 0.0)
		_pending_knockdown = causes_knockdown or is_guard_broken or is_down_hit or kb_horiz >= 15.5
		_airborne_chase_grace_timer = AIRBORNE_CHASE_GRACE if opens_chase else 0.0
		if is_guard_broken:
			guard_hp = 0.0
			_is_guard_crushed = true
			_update_guard_shield_visual()
			VfxHelper.spawn_floating_text(vfx_parent, global_position + Vector3(0.0, 2.3, 0.0), "GUARD CRUSH!", Color(1.0, 0.32, 0.18), 1.45)
			guard_crushed.emit(self)
		_active_move = {}
		_special_mode = ""
		_chase_window_timer = 0.0
		_chase_target = null
		_guard_counter_timer = 0.0
		_grabbed_target = null
		if sd_rig:
			sd_rig.trigger_hit_flash(0.11 if is_guard_broken else (0.09 if is_heavy else 0.065))
		var stop_t := 0.10 if is_guard_broken else (HITSTOP_HEAVY if is_heavy else HITSTOP_LIGHT)
		apply_hitstop(stop_t)
		if is_instance_valid(attacker):
			attacker.apply_hitstop(stop_t)
		if camera_rig:
			camera_rig.add_shake(0.68 if is_guard_broken else (0.46 if is_heavy else 0.18))
			if is_guard_broken:
				camera_rig.add_fov_punch(6.0)
				camera_rig.trigger_slowmo(0.28, 0.15)
			elif is_heavy:
				camera_rig.add_fov_punch(3.2)
		if is_heavy:
			VfxHelper.spawn_shockwave_ring(vfx_parent, hit_pos, Color(1.0, 0.85, 0.2) if is_guard_broken else fx_color, 0.35, 4.4 if is_guard_broken else 3.6, 0.24)
		var pop_txt := "-%d" % int(round(final_dmg))
		var pop_col := Color(1.0, 0.98, 0.92)
		if is_guard_broken:
			pop_txt = "GUARD BREAK! -%d" % int(round(final_dmg))
			pop_col = Color(1.0, 0.85, 0.12)
		elif is_back_hit:
			pop_txt = "BACK! -%d" % int(round(final_dmg))
			pop_col = Color(1.0, 0.48, 0.12)
		elif is_down_hit:
			pop_txt = "DOWN HIT! -%d" % int(round(final_dmg))
			pop_col = Color(1.0, 0.42, 0.85)
		elif is_heavy:
			pop_col = Color(1.0, 0.88, 0.22)
		VfxHelper.spawn_damage_popup(vfx_parent, global_position, pop_txt, pop_col)
		if is_guard_broken:
			SfxHelper.play(vfx_parent, "guard_break", -4.0)
		else:
			SfxHelper.play(vfx_parent, "hit_heavy" if is_heavy else "hit_light", -5.5 if is_heavy else -9.0, randf_range(0.92, 1.08))

		if is_instance_valid(attacker):
			var to_atk := attacker.global_position - global_position
			to_atk.y = 0.0
			if to_atk.length_squared() > 0.001:
				facing_dir = to_atk.normalized()

	stats_changed.emit()

	if hp <= 0.0:
		_trigger_death("K.O.!")

	return true

func _trigger_death(reason: String) -> void:
	if is_dead_or_respawning:
		return
	is_dead_or_respawning = true
	state = State.DEAD
	stocks = maxi(0, stocks - 1)
	guard_shield.visible = false
	_grabbed_target = null
	VfxHelper.spawn_burst(vfx_parent, global_position + Vector3(0.0, 0.8, 0.0), Color(1.0, 0.75, 0.25), 0.5, 4.4, 0.45)
	VfxHelper.spawn_shockwave_ring(vfx_parent, global_position + Vector3(0.0, 0.8, 0.0), Color(1.0, 0.55, 0.15), 0.6, 5.5, 0.4)
	SfxHelper.play(vfx_parent, "ko", -4.0)
	stats_changed.emit()
	ko_or_ringout.emit(self, reason)

func _soft_lock_on(radius: float = SOFT_LOCK_RADIUS) -> void:
	var target := _find_nearest_enemy(radius)
	if is_instance_valid(target):
		var to_t := target.global_position - global_position
		to_t.y = 0.0
		if to_t.length_squared() > 0.001:
			facing_dir = to_t.normalized()
			_update_visual_facing()

func _find_nearest_enemy(max_dist: float) -> FighterBase:
	var best: FighterBase = null
	var best_d := max_dist
	for node in get_tree().get_nodes_in_group("fighters"):
		if node == self or not is_instance_valid(node) or is_allied_with(node):
			continue
		var f := node as FighterBase
		if f == null or f.is_dead_or_respawning:
			continue
		var d := global_position.distance_to(f.global_position)
		if d <= best_d:
			best_d = d
			best = f
	return best

func _find_nearest_field_item(max_dist: float) -> FieldItem:
	var best: FieldItem = null
	var best_d := max_dist
	for node in get_tree().get_nodes_in_group("field_items"):
		if not is_instance_valid(node):
			continue
		var item := node as FieldItem
		if item == null:
			continue
		var d := Vector2(global_position.x - item.global_position.x, global_position.z - item.global_position.z).length()
		if d <= best_d and absf(global_position.y - item.global_position.y) <= 1.8:
			best_d = d
			best = item
	return best

func _pickup_item(item: FieldItem) -> void:
	held_item_type = item.item_type
	held_item_durability = item.durability
	item.queue_free()
	_rebuild_held_item_visual()
	VfxHelper.spawn_burst(vfx_parent, global_position + Vector3(0.0, 0.9, 0.0), Color(1.0, 0.92, 0.4), 0.25, 1.6, 0.16)
	stats_changed.emit()

func _start_throw_windup() -> void:
	state = State.THROW_WINDUP
	_state_timer = THROW_BRAKE_TIME
	_throw_target = _find_nearest_enemy(THROW_LOCK_RADIUS)
	if is_instance_valid(_throw_target):
		var to_t := _throw_target.global_position - global_position
		to_t.y = 0.0
		if to_t.length_squared() > 0.001:
			facing_dir = to_t.normalized()
	VfxHelper.spawn_burst(vfx_parent, global_position + Vector3(0.0, 0.2, 0.0), Color(0.9, 0.9, 0.9), 0.2, 1.5, 0.14)

func _release_held_item_throw() -> void:
	if held_item_type == -1 or projectiles_parent == null:
		return

	var item_type_copy := held_item_type
	held_item_type = -1
	held_item_durability = 0
	_rebuild_held_item_visual()
	stats_changed.emit()

	var spawn_pos := global_position + Vector3(0.0, 1.1, 0.0) + facing_dir * 0.75
	var target_node := _throw_target if is_instance_valid(_throw_target) and not _throw_target.is_dead_or_respawning else _find_nearest_enemy(THROW_LOCK_RADIUS)

	var proj := CombatProjectile.new()
	projectiles_parent.add_child(proj)
	proj.global_position = spawn_pos

	if item_type_copy == FieldItem.ItemType.POWER_BAT:
		var dir := facing_dir
		if is_instance_valid(target_node):
			dir = ((target_node.global_position + Vector3(0.0, 0.9, 0.0)) - spawn_pos).normalized()
		proj.setup({
			"kind": CombatProjectile.ProjKind.BAT_THROWN,
			"owner": self,
			"velocity": dir * 24.0,
			"gravity": 0.0,
			"damage": 22.0,
			"kb_horiz": 15.5,
			"kb_vert": 4.2,
			"hitstun": 0.75,
			"hit_radius": 0.95,
			"is_strong_mp": true,
			"color": Color(0.6, 0.35, 0.15),
			"lifetime": 1.6,
		})
	else:
		var land_pos := global_position + facing_dir * 7.0
		if is_instance_valid(target_node):
			land_pos = target_node.global_position + Vector3(0.0, 0.25, 0.0)
		var g := 22.0
		var horiz_dist := Vector2(land_pos.x - spawn_pos.x, land_pos.z - spawn_pos.z).length()
		var flight_t := clampf(horiz_dist / 13.5, 0.42, 0.85)
		var v_xz := Vector3(land_pos.x - spawn_pos.x, 0.0, land_pos.z - spawn_pos.z) / flight_t
		var v_y := (land_pos.y - spawn_pos.y + 0.5 * g * flight_t * flight_t) / flight_t
		proj.setup({
			"kind": CombatProjectile.ProjKind.BOMB_THROWN,
			"owner": self,
			"velocity": Vector3(v_xz.x, v_y, v_xz.z),
			"gravity": g,
			"damage": 26.0,
			"kb_horiz": 17.5,
			"kb_vert": 6.2,
			"hitstun": 0.85,
			"hit_radius": 0.75,
			"explode_radius": 3.8,
			"is_strong_mp": true,
			"color": Color(1.0, 0.4, 0.1),
			"lifetime": 2.2,
		})

func is_invincible() -> bool:
	return invincible_timer > 0.0 or wakeup_invincible_timer > 0.0

func _begin_wakeup() -> void:
	_is_guard_crushed = false
	wakeup_invincible_timer = WAKEUP_INVINCIBLE_DURATION
	_set_invincible_visual(true)
	var roll_vec := _get_desired_move_vector()
	if roll_vec.length_squared() > 0.01:
		state = State.WAKEUP_ROLL
		_wakeup_roll_dir = roll_vec.normalized()
		facing_dir = _wakeup_roll_dir
		_wakeup_roll_timer = WAKEUP_ROLL_DURATION
		_dash_dust_timer = 0.0
		VfxHelper.spawn_foot_dust(vfx_parent, global_position + Vector3(0.0, 0.14, 0.0), Color(0.75, 0.90, 1.0))
	else:
		state = State.IDLE
		VfxHelper.spawn_dust(vfx_parent, global_position, 2)

func _trigger_guard_crush(kb_dir: Vector3, kb_horiz: float, attacker: FighterBase = null) -> void:
	guard_hp = 0.0
	_is_guard_crushed = true
	guard_shield.visible = false
	state = State.STUNNED
	_hitstun_timer = GUARD_CRUSH_STUN
	_active_move = {}
	_special_mode = ""
	_chase_window_timer = 0.0
	_chase_target = null
	_guard_counter_timer = 0.0
	knockback_vel = kb_dir * kb_horiz
	if is_instance_valid(attacker):
		var to_atk := attacker.global_position - global_position
		to_atk.y = 0.0
		if to_atk.length_squared() > 0.001:
			facing_dir = to_atk.normalized()
	_update_guard_shield_visual()
	VfxHelper.spawn_burst(vfx_parent, global_position + Vector3(0.0, 1.0, 0.0), Color(1.0, 0.25, 0.15), 0.65, 3.6, 0.35)
	VfxHelper.spawn_burst(vfx_parent, global_position + Vector3(0.0, 1.0, 0.0), Color(0.5, 0.9, 1.0), 0.45, 2.8, 0.24)
	VfxHelper.spawn_floating_text(vfx_parent, global_position + Vector3(0.0, 2.3, 0.0), "GUARD CRUSH!", Color(1.0, 0.32, 0.18), 1.45)
	SfxHelper.play(vfx_parent, "guard_break", -4.0)
	if camera_rig:
		camera_rig.add_shake(0.55)
	guard_crushed.emit(self)
	stats_changed.emit()

func _update_guard_shield_visual() -> void:
	if guard_shield_material == null:
		return
	var ratio := clampf(guard_hp / maxf(max_guard_hp, 1.0), 0.0, 1.0)
	var col: Color
	if ratio >= 0.70:
		col = Color(0.25, 0.78, 1.0, 0.36)
	elif ratio >= 0.30:
		col = Color(1.0, 0.85, 0.15, 0.42)
	else:
		col = Color(1.0, 0.22, 0.18, 0.48)
	guard_shield_material.albedo_color = col
	guard_shield_material.emission = Color(col.r, col.g, col.b)

func _update_visual_facing() -> void:
	if visual_root and facing_dir.length_squared() > 0.001:
		visual_root.rotation.y = atan2(facing_dir.x, facing_dir.z)

func _set_invincible_visual(active: bool) -> void:
	if sd_rig == null:
		return
	if active:
		var t_val := maxf(invincible_timer, wakeup_invincible_timer)
		var pulse := 0.35 + 0.30 * absf(sin(t_val * 18.0))
		sd_rig.set_invincible_alpha(pulse)
	else:
		sd_rig.set_invincible_alpha(1.0)
