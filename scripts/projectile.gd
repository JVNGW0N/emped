class_name CombatProjectile
extends Node3D

enum ProjKind {
	ESPER_WAVE,
	SPY_KUNAI,
	CYBER_WAVE,
	BAT_THROWN,
	BOMB_THROWN,
}

var kind: ProjKind = ProjKind.ESPER_WAVE
var owner_fighter: Node3D
var velocity: Vector3 = Vector3.ZERO
var gravity: float = 0.0
var damage: float = 12.0
var kb_horiz: float = 12.0
var kb_vert: float = 3.0
var hitstun: float = 0.5
var hit_radius: float = 0.9
var explode_radius: float = 0.0
var is_strong_mp: bool = false
var gains_mp: bool = false
var breaks_guard: bool = false
var homing_strength: float = 0.0
var fx_color: Color = Color.WHITE
var lifetime: float = 2.5
var spin_speed: float = 0.0

var _mesh_inst: MeshInstance3D

func setup(params: Dictionary) -> void:
	kind = params.get("kind", ProjKind.ESPER_WAVE)
	owner_fighter = params.get("owner", null)
	velocity = params.get("velocity", Vector3.ZERO)
	gravity = params.get("gravity", 0.0)
	damage = params.get("damage", 12.0)
	kb_horiz = params.get("kb_horiz", 12.0)
	kb_vert = params.get("kb_vert", 3.0)
	hitstun = params.get("hitstun", 0.5)
	hit_radius = params.get("hit_radius", 0.9)
	explode_radius = params.get("explode_radius", 0.0)
	is_strong_mp = params.get("is_strong_mp", false)
	gains_mp = bool(params.get("gains_mp", false))
	breaks_guard = params.get("breaks_guard", false)
	homing_strength = params.get("homing", 0.0)
	fx_color = params.get("color", Color(0.85, 0.35, 1.0))
	lifetime = params.get("lifetime", 2.5)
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

	_mesh_inst.material_override = mat
	add_child(_mesh_inst)

	var flat := Vector3(velocity.x, 0.0, velocity.z)
	if flat.length_squared() > 0.001:
		rotation.y = atan2(flat.x, flat.z)

func _physics_process(delta: float) -> void:
	lifetime -= delta
	if lifetime <= 0.0:
		if explode_radius > 0.0:
			_trigger_explosion(global_position)
		else:
			queue_free()
		return

	if spin_speed > 0.0 and is_instance_valid(_mesh_inst):
		_mesh_inst.rotate_x(spin_speed * delta)

	var prev_pos := global_position
	if homing_strength > 0.0 and is_instance_valid(owner_fighter) and owner_fighter.has_method("_find_nearest_enemy"):
		var tgt: Node3D = owner_fighter._find_nearest_enemy(16.0)
		if is_instance_valid(tgt):
			var desired_dir := ((tgt.global_position + Vector3(0.0, 0.9, 0.0)) - global_position).normalized()
			var spd := velocity.length()
			if spd > 0.1:
				velocity = velocity.normalized().lerp(desired_dir, clampf(homing_strength * delta, 0.0, 1.0)).normalized() * spd
	velocity.y -= gravity * delta
	var next_pos := prev_pos + velocity * delta

	# Check world environment collision (floor, platforms, railings)
	var space_state := get_world_3d().direct_space_state
	if space_state != null:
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
					VfxHelper.spawn_burst(get_parent(), result.get("position", next_pos), fx_color, 0.2, 1.8, 0.18)
					queue_free()
				return

	global_position = next_pos

	if global_position.y < -12.0:
		queue_free()
		return

	# Check direct fighter impact
	for node in get_tree().get_nodes_in_group("fighters"):
		if node == owner_fighter or not is_instance_valid(node):
			continue
		if is_instance_valid(owner_fighter) and owner_fighter.has_method("is_allied_with") and owner_fighter.is_allied_with(node):
			continue
		if not node.has_method("receive_hit") or node.get("is_dead_or_respawning"):
			continue
		var target_center: Vector3 = node.global_position + Vector3(0.0, 0.9, 0.0)
		var dist := global_position.distance_to(target_center)
		if dist <= hit_radius:
			if explode_radius > 0.0:
				_trigger_explosion(global_position)
			else:
				var dir := Vector3(velocity.x, 0.0, velocity.z).normalized()
				if dir.length_squared() < 0.001:
					dir = (node.global_position - prev_pos).normalized()
				var landed: bool = node.receive_hit(owner_fighter, damage, dir, kb_horiz, kb_vert, hitstun, fx_color, breaks_guard, false, false, false, 8.0, true)
				if landed and is_instance_valid(owner_fighter) and owner_fighter.has_method("on_attack_landed"):
					owner_fighter.on_attack_landed(is_strong_mp, node, false, gains_mp, true)
				VfxHelper.spawn_burst(get_parent(), global_position, fx_color, 0.28, 2.2, 0.2)
				queue_free()
			return

func _trigger_explosion(center: Vector3) -> void:
	var fx_parent := get_parent()
	VfxHelper.spawn_burst(fx_parent, center, Color(1.0, 0.45, 0.1), 0.55, explode_radius * 1.9, 0.32)
	VfxHelper.spawn_burst(fx_parent, center, Color(1.0, 0.85, 0.25), 0.35, explode_radius * 1.3, 0.22)
	var granted_mp := false

	for node in get_tree().get_nodes_in_group("fighters"):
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
			var landed: bool = target.receive_hit(owner_fighter, damage, dir, kb_horiz, kb_vert, hitstun, Color(1.0, 0.45, 0.1), breaks_guard, true, false, false, 8.0, true)
			if landed and is_instance_valid(owner_fighter) and owner_fighter.has_method("on_attack_landed"):
				var allow_mp := gains_mp and not granted_mp
				owner_fighter.on_attack_landed(is_strong_mp, node, false, allow_mp, true)
				if allow_mp:
					granted_mp = true

	queue_free()
