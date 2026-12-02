class_name CombatProjectile
extends Node3D

enum ProjKind {
	ESPER_WAVE,
	SPY_KUNAI,
	CYBER_WAVE,
	BAT_THROWN,
	BOMB_THROWN,
	SONIC_WAVE,
	FIRE_BALL,
	SHURIKEN,
	LIGHT_BOLT,
	ICE_SPEAR,
	TORNADO_MINI,
}

var kind: ProjKind = ProjKind.ESPER_WAVE
var owner_fighter: Node3D
var locked_target: Node3D = null
var velocity: Vector3 = Vector3.ZERO
var gravity: float = 0.0
var damage: float = 5.0
var kb_horiz: float = 10.5
var kb_vert: float = 3.0
var hitstun: float = 0.48
var hit_radius: float = 0.9
var explode_radius: float = 0.0
var is_strong_mp: bool = false
var gains_mp: bool = false
var breaks_guard: bool = false
var causes_knockdown: bool = false
var opens_chase: bool = false
var sonic_mark_duration: float = 0.0
var hit_reaction_kind: String = ""
var vfx_style: String = ""
var homing_strength: float = 0.0
var fx_color: Color = Color.WHITE
var lifetime: float = 2.5
var spin_speed: float = 0.0
var _spin_axis: String = "x"
var _done: bool = false

var _mesh_inst: MeshInstance3D

func setup(params: Dictionary) -> void:
	kind = params.get("kind", ProjKind.ESPER_WAVE)
	owner_fighter = params.get("owner", null)
	locked_target = params.get("locked_target", null)
	velocity = params.get("velocity", Vector3.ZERO)
	if not velocity.is_finite():
		velocity = Vector3.ZERO
	gravity = float(params.get("gravity", 0.0))
	if not is_finite(gravity):
		gravity = 0.0
	damage = float(params.get("damage", 5.0))
	kb_horiz = float(params.get("kb_horiz", 10.5))
	kb_vert = float(params.get("kb_vert", 3.0))
	hitstun = float(params.get("hitstun", 0.48))
	hit_radius = maxf(0.15, float(params.get("hit_radius", 0.9)))
	explode_radius = maxf(0.0, float(params.get("explode_radius", 0.0)))
	is_strong_mp = bool(params.get("is_strong_mp", false))
	gains_mp = bool(params.get("gains_mp", false))
	breaks_guard = bool(params.get("breaks_guard", false))
	causes_knockdown = bool(params.get("causes_knockdown", false))
	opens_chase = bool(params.get("opens_chase", false))
	sonic_mark_duration = maxf(0.0, float(params.get("sonic_mark_duration", 0.0)))
	hit_reaction_kind = str(params.get("hit_reaction_kind", ""))
	vfx_style = str(params.get("vfx_style", ""))
	homing_strength = maxf(0.0, float(params.get("homing", 0.0)))
	fx_color = params.get("color", Color(0.85, 0.35, 1.0))
	lifetime = clampf(float(params.get("lifetime", 2.5)), 0.05, 10.0)
	_done = false
	_build_visual()

func _build_visual() -> void:
	_mesh_inst = MeshInstance3D.new()
	_mesh_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.albedo_color = fx_color

	match kind:
		ProjKind.ESPER_WAVE:
			var s := SphereMesh.new()
			s.radius = 0.42
			s.height = 0.84
			_mesh_inst.mesh = s
			mat.emission_enabled = true
			mat.emission = fx_color
			mat.emission_energy_multiplier = 2.2
		ProjKind.SPY_KUNAI:
			var b := BoxMesh.new()
			b.size = Vector3(0.14, 0.12, 0.65)
			_mesh_inst.mesh = b
			mat.emission_enabled = true
			mat.emission = fx_color
			mat.emission_energy_multiplier = 1.6
		ProjKind.CYBER_WAVE:
			var b := BoxMesh.new()
			b.size = Vector3(2.8, 0.32, 0.72)
			_mesh_inst.mesh = b
			mat.emission_enabled = true
			mat.emission = fx_color
			mat.emission_energy_multiplier = 2.6
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.albedo_color = Color(fx_color.r, fx_color.g, fx_color.b, 0.85)
		ProjKind.BAT_THROWN:
			var c := CylinderMesh.new()
			c.top_radius = 0.09
			c.bottom_radius = 0.06
			c.height = 1.15
			_mesh_inst.mesh = c
			_mesh_inst.rotation_degrees.x = 90.0
			spin_speed = 16.0
		ProjKind.BOMB_THROWN:
			var s := SphereMesh.new()
			s.radius = 0.34
			s.height = 0.68
			_mesh_inst.mesh = s
			var fuse := MeshInstance3D.new()
			fuse.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var fb := SphereMesh.new()
			fb.radius = 0.10
			fb.height = 0.20
			fuse.mesh = fb
			fuse.position = Vector3(0.0, 0.36, 0.0)
			var fmat := StandardMaterial3D.new()
			fmat.albedo_color = Color(1.0, 0.3, 0.1)
			fmat.emission_enabled = true
			fmat.emission = Color(1.0, 0.4, 0.1)
			fmat.emission_energy_multiplier = 3.0
			fuse.material_override = fmat
			_mesh_inst.add_child(fuse)
			spin_speed = 8.0
		ProjKind.SONIC_WAVE:
			var s := SphereMesh.new()
			s.radius = 0.28
			s.height = 0.56
			_mesh_inst.mesh = s
			_mesh_inst.scale = Vector3(1.1, 0.9, 1.8)
			mat.albedo_color = Color(0.88, 0.98, 1.0)
			mat.emission_enabled = true
			mat.emission = fx_color
			mat.emission_energy_multiplier = 3.2
			var halo := MeshInstance3D.new()
			halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var tm := TorusMesh.new()
			tm.inner_radius = 0.34
			tm.outer_radius = 0.48
			halo.mesh = tm
			halo.rotation_degrees.x = 90.0
			var hmat := StandardMaterial3D.new()
			hmat.albedo_color = Color(fx_color.r, fx_color.g, fx_color.b, 0.85)
			hmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			hmat.emission_enabled = true
			hmat.emission = Color(0.65, 0.96, 1.0)
			hmat.emission_energy_multiplier = 2.8
			halo.material_override = hmat
			_mesh_inst.add_child(halo)
			spin_speed = 14.0
			_spin_axis = "z"
		ProjKind.FIRE_BALL:
			var s := SphereMesh.new()
			s.radius = 0.44
			s.height = 0.88
			_mesh_inst.mesh = s
			mat.albedo_color = fx_color.lightened(0.25)
			mat.emission_enabled = true
			mat.emission = fx_color
			mat.emission_energy_multiplier = 3.0
			var tail := MeshInstance3D.new()
			tail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var cm := CylinderMesh.new()
			cm.top_radius = 0.05
			cm.bottom_radius = 0.34
			cm.height = 0.95
			tail.mesh = cm
			tail.rotation_degrees.x = 90.0
			tail.position = Vector3(0.0, 0.0, -0.45)
			var tmat := StandardMaterial3D.new()
			tmat.albedo_color = Color(fx_color.r, fx_color.g, fx_color.b, 0.72)
			tmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			tmat.emission_enabled = true
			tmat.emission = fx_color
			tmat.emission_energy_multiplier = 2.4
			tail.material_override = tmat
			_mesh_inst.add_child(tail)
		ProjKind.SHURIKEN:
			var b1 := BoxMesh.new()
			b1.size = Vector3(0.88, 0.07, 0.22)
			_mesh_inst.mesh = b1
			mat.emission_enabled = true
			mat.emission = fx_color
			mat.emission_energy_multiplier = 2.2
			var b2 := MeshInstance3D.new()
			b2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var bm2 := BoxMesh.new()
			bm2.size = Vector3(0.22, 0.07, 0.88)
			b2.mesh = bm2
			b2.material_override = mat
			_mesh_inst.add_child(b2)
			spin_speed = 24.0
			_spin_axis = "y"
		ProjKind.LIGHT_BOLT:
			var cm := CylinderMesh.new()
			cm.top_radius = 0.14
			cm.bottom_radius = 0.14
			cm.height = 1.45
			_mesh_inst.mesh = cm
			_mesh_inst.rotation_degrees.x = 90.0
			mat.albedo_color = Color(1.0, 1.0, 0.92)
			mat.emission_enabled = true
			mat.emission = fx_color
			mat.emission_energy_multiplier = 3.4
		ProjKind.ICE_SPEAR:
			var cm := CylinderMesh.new()
			cm.top_radius = 0.02
			cm.bottom_radius = 0.24
			cm.height = 1.35
			_mesh_inst.mesh = cm
			_mesh_inst.rotation_degrees.x = 90.0
			mat.albedo_color = Color(0.82, 0.98, 1.0, 0.92)
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.emission_enabled = true
			mat.emission = fx_color
			mat.emission_energy_multiplier = 2.4
		ProjKind.TORNADO_MINI:
			var tm := TorusMesh.new()
			tm.inner_radius = 0.30
			tm.outer_radius = 0.62
			_mesh_inst.mesh = tm
			mat.albedo_color = Color(fx_color.r, fx_color.g, fx_color.b, 0.86)
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.emission_enabled = true
			mat.emission = fx_color
			mat.emission_energy_multiplier = 2.6
			spin_speed = 20.0
			_spin_axis = "y"

	if vfx_style == "amaterasu":
		mat.albedo_color = Color(0.06, 0.01, 0.03)
		mat.emission_enabled = true
		mat.emission = Color(0.95, 0.14, 0.24)
		mat.emission_energy_multiplier = 2.8
		_mesh_inst.scale = Vector3(1.35, 1.35, 1.35)
	elif vfx_style == "lux_singularity":
		mat.albedo_color = Color(1.0, 0.98, 0.88)
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.90, 0.36)
		mat.emission_energy_multiplier = 3.0
		_mesh_inst.scale = Vector3(1.35, 1.35, 1.35)
		var halo_l := MeshInstance3D.new()
		halo_l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var tm_l := TorusMesh.new()
		tm_l.inner_radius = 0.46
		tm_l.outer_radius = 0.62
		halo_l.mesh = tm_l
		halo_l.rotation_degrees.x = 75.0
		var hmat_l := StandardMaterial3D.new()
		hmat_l.albedo_color = Color(1.0, 0.95, 0.55, 0.88)
		hmat_l.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		hmat_l.emission_enabled = true
		hmat_l.emission = fx_color
		hmat_l.emission_energy_multiplier = 2.6
		halo_l.material_override = hmat_l
		_mesh_inst.add_child(halo_l)
		spin_speed = 12.0
		_spin_axis = "y"
	elif vfx_style == "kaido_gust":
		_mesh_inst.scale = Vector3(1.55, 1.35, 1.55)
	elif vfx_style == "magma_eruption":
		_mesh_inst.scale = Vector3(1.48, 1.48, 1.48)
		mat.emission_energy_multiplier = 3.2

	_mesh_inst.material_override = mat
	add_child(_mesh_inst)

	var flat := Vector3(velocity.x, 0.0, velocity.z)
	if flat.length_squared() > 0.001:
		rotation.y = atan2(flat.x, flat.z)

func _segment_point_distance(a: Vector3, b: Vector3, p: Vector3) -> float:
	var ab := b - a
	var ab_len_sq := ab.length_squared()
	if ab_len_sq <= 0.00001:
		return a.distance_to(p)
	var t := clampf((p - a).dot(ab) / ab_len_sq, 0.0, 1.0)
	return (a + ab * t).distance_to(p)

func _physics_process(delta: float) -> void:
	if _done or not is_inside_tree():
		return
	if not is_finite(delta) or delta <= 0.0:
		return
	lifetime -= delta
	if lifetime <= 0.0:
		if explode_radius > 0.0:
			_trigger_explosion(global_position)
		else:
			_done = true
			queue_free()
		return

	if spin_speed > 0.0 and is_instance_valid(_mesh_inst):
		if _spin_axis == "y":
			_mesh_inst.rotate_y(spin_speed * delta)
		elif _spin_axis == "z":
			_mesh_inst.rotate_z(spin_speed * delta)
		else:
			_mesh_inst.rotate_x(spin_speed * delta)

	if not velocity.is_finite() or not global_position.is_finite():
		_done = true
		queue_free()
		return

	var prev_pos := global_position
	# Only home toward an explicitly Z-locked target (never auto-seek nearest enemy!)
	if homing_strength > 0.0 and is_instance_valid(locked_target) and not locked_target.get("is_dead_or_respawning"):
		var delta_vec := (locked_target.global_position + Vector3(0.0, 0.9, 0.0)) - global_position
		if delta_vec.length_squared() > 0.0025:
			var desired_dir := delta_vec.normalized()
			var spd := velocity.length()
			if spd > 0.1:
				velocity = velocity.normalized().lerp(desired_dir, clampf(homing_strength * delta, 0.0, 1.0)).normalized() * spd
	velocity.y -= gravity * delta
	var next_pos := prev_pos + velocity * delta
	if not next_pos.is_finite():
		_done = true
		queue_free()
		return

	# Check world environment collision (floor, platforms, railings)
	var world_ref := get_world_3d()
	var space_state := world_ref.direct_space_state if world_ref != null else null
	if space_state != null and prev_pos.distance_squared_to(next_pos) > 0.00001:
		var query := PhysicsRayQueryParameters3D.create(prev_pos, next_pos)
		query.collision_mask = 1
		if is_instance_valid(owner_fighter):
			query.exclude = [owner_fighter.get_rid()]
		var result := space_state.intersect_ray(query)
		if not result.is_empty():
			var hit_col = result.get("collider")
			if hit_col is StaticBody3D:
				if explode_radius > 0.0:
					_trigger_explosion(result.get("position", next_pos))
				else:
					_done = true
					VfxHelper.spawn_burst(get_parent(), result.get("position", next_pos), fx_color, 0.2, 1.8, 0.18)
					queue_free()
				return

	global_position = next_pos

	if global_position.y < -12.0:
		_done = true
		queue_free()
		return

	# Check direct fighter impact (swept segment prev_pos -> next_pos prevents high-speed tunneling)
	var tree := get_tree()
	if tree == null:
		return
	var fighter_nodes := tree.get_nodes_in_group("fighters").duplicate()
	for node in fighter_nodes:
		if node == owner_fighter or not is_instance_valid(node):
			continue
		if is_instance_valid(owner_fighter) and owner_fighter.has_method("is_allied_with") and owner_fighter.is_allied_with(node):
			continue
		if not node.has_method("receive_hit") or node.get("is_dead_or_respawning"):
			continue
		var target_center: Vector3 = node.global_position + Vector3(0.0, 0.9, 0.0)
		var dist := _segment_point_distance(prev_pos, next_pos, target_center)
		if dist <= hit_radius:
			if explode_radius > 0.0:
				_trigger_explosion(global_position)
			else:
				_done = true
				var target_node := node as Node3D
				var flat_vel := Vector3(velocity.x, 0.0, velocity.z)
				var dir: Vector3 = flat_vel.normalized() if flat_vel.length_squared() > 0.001 else ((target_node.global_position - prev_pos) if target_node != null else Vector3.FORWARD)
				dir.y = 0.0
				dir = dir.normalized() if dir.length_squared() > 0.001 else Vector3.FORWARD
				var landed: bool = node.receive_hit(owner_fighter, damage, dir, kb_horiz, kb_vert, hitstun, fx_color, breaks_guard, causes_knockdown, opens_chase, false, 8.0, true, hit_reaction_kind)
				if landed and is_instance_valid(owner_fighter):
					var was_blocked := (node is FighterBase and (node as FighterBase).state == FighterBase.State.GUARD)
					if sonic_mark_duration > 0.0 and not was_blocked and owner_fighter.has_method("apply_sonic_mark"):
						owner_fighter.apply_sonic_mark(node, sonic_mark_duration)
					if owner_fighter.has_method("on_attack_landed"):
						owner_fighter.on_attack_landed(is_strong_mp, node, opens_chase, gains_mp, true, was_blocked)
				VfxHelper.spawn_burst(get_parent(), global_position, fx_color, 0.28, 2.2, 0.2)
				queue_free()
			return

func _trigger_explosion(center: Vector3) -> void:
	if _done:
		return
	_done = true
	var fx_parent := get_parent()
	var ground_p := Vector3(center.x, maxf(0.0, center.y - 0.90), center.z)
	if is_instance_valid(owner_fighter) and absf(center.y - owner_fighter.global_position.y) <= 1.8:
		ground_p.y = owner_fighter.global_position.y
	match vfx_style:
		"amaterasu":
			VfxHelper.spawn_black_flames(fx_parent, ground_p, explode_radius, 1.05)
			VfxHelper.spawn_amaterasu_flames(fx_parent, ground_p, explode_radius * 0.92, 1.0)
			VfxHelper.spawn_shockwave_ring_exact(fx_parent, ground_p + Vector3(0.0, 0.16, 0.0), fx_color, explode_radius, 0.28)
		"lux_singularity":
			VfxHelper.spawn_double_shell_orb(fx_parent, center, explode_radius, Color(1.0, 1.0, 0.92), fx_color, 0.48)
			VfxHelper.spawn_floor_decal(fx_parent, ground_p, explode_radius, "light", 2.4)
			VfxHelper.spawn_shockwave_ring_exact(fx_parent, ground_p + Vector3(0.0, 0.16, 0.0), fx_color, explode_radius, 0.32)
		"kaido_gust":
			VfxHelper.spawn_dragon_twister(fx_parent, ground_p, explode_radius * 0.62, 5.2, Color(0.52, 0.30, 1.0), 0.56)
			VfxHelper.spawn_haki_lightning(fx_parent, ground_p + Vector3(0.0, 1.0, 0.0), explode_radius, 8, 0.38)
			VfxHelper.spawn_shockwave_ring_exact(fx_parent, ground_p + Vector3(0.0, 0.16, 0.0), Color(0.68, 0.24, 1.0), explode_radius, 0.32)
		"magma_eruption":
			VfxHelper.spawn_flame_pillar(fx_parent, ground_p, 5.4, explode_radius, fx_color, 0.46)
			VfxHelper.spawn_floor_decal(fx_parent, ground_p, explode_radius, "magma", 2.4)
			VfxHelper.spawn_shockwave_ring_exact(fx_parent, ground_p + Vector3(0.0, 0.16, 0.0), fx_color, explode_radius, 0.30)
		_:
			VfxHelper.spawn_burst(fx_parent, center, Color(1.0, 0.45, 0.1), 0.55, explode_radius * 1.9, 0.32)
			VfxHelper.spawn_burst(fx_parent, center, Color(1.0, 0.85, 0.25), 0.35, explode_radius * 1.3, 0.22)
	var granted_mp := false
	var tree := get_tree()
	if tree == null:
		queue_free()
		return
	var hit_col := fx_color if vfx_style != "" else Color(1.0, 0.45, 0.1)
	var kd_flag := causes_knockdown if vfx_style != "" else true
	var fighter_nodes := tree.get_nodes_in_group("fighters").duplicate()
	for node in fighter_nodes:
		if not is_instance_valid(node) or not node.has_method("receive_hit"):
			continue
		if node == owner_fighter:
			continue
		if is_instance_valid(owner_fighter) and owner_fighter.has_method("is_allied_with") and owner_fighter.is_allied_with(node):
			continue
		var target := node as Node3D
		if target == null:
			continue
		var target_center: Vector3 = target.global_position + Vector3(0.0, 0.85, 0.0)
		if center.distance_to(target_center) <= explode_radius:
			var dir: Vector3 = target.global_position - center
			dir.y = 0.0
			if dir.length_squared() < 0.01:
				dir = Vector3.FORWARD
			dir = dir.normalized()
			var landed: bool = target.receive_hit(owner_fighter, damage, dir, kb_horiz, kb_vert, hitstun, hit_col, breaks_guard, kd_flag, opens_chase, false, 8.0, true, hit_reaction_kind)
			if landed and is_instance_valid(owner_fighter) and owner_fighter.has_method("on_attack_landed"):
				var was_blocked := (target is FighterBase and (target as FighterBase).state == FighterBase.State.GUARD)
				var allow_mp := gains_mp and not granted_mp
				owner_fighter.on_attack_landed(is_strong_mp, node, opens_chase, allow_mp, true, was_blocked)
				if allow_mp:
					granted_mp = true

	queue_free()
