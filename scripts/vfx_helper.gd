class_name VfxHelper
extends RefCounted

static func spawn_burst(
	parent: Node,
	world_pos: Vector3,
	color: Color,
	start_radius: float = 0.25,
	end_scale: float = 2.4,
	duration: float = 0.22
) -> void:
	if parent == null:
		return
	var mesh_inst := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = start_radius
	sphere.height = start_radius * 2.0
	sphere.radial_segments = 12
	sphere.rings = 6
	mesh_inst.mesh = sphere

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color.r, color.g, color.b, 0.85)
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 2.2
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh_inst.material_override = mat

	parent.add_child(mesh_inst)
	mesh_inst.global_position = world_pos

	var tween := mesh_inst.create_tween()
	tween.set_parallel(true)
	tween.tween_property(mesh_inst, "scale", Vector3.ONE * end_scale, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(mat, "albedo_color:a", 0.0, duration)
	tween.chain().tween_callback(mesh_inst.queue_free)

static func spawn_hit_sparks(
	parent: Node,
	world_pos: Vector3,
	color: Color,
	count: int = 8,
	spread: float = 2.2,
	duration: float = 0.22
) -> void:
	if parent == null:
		return
	for i in count:
		var spark := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.09, 0.09, 0.42)
		spark.mesh = box

		var mat := StandardMaterial3D.new()
		var c := color.lightened(0.35) if i % 2 == 0 else Color(1.0, 0.98, 0.82)
		mat.albedo_color = Color(c.r, c.g, c.b, 0.95)
		mat.emission_enabled = true
		mat.emission = c
		mat.emission_energy_multiplier = 3.0
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		spark.material_override = mat

		parent.add_child(spark)
		spark.global_position = world_pos

		var angle := (TAU * float(i) / float(maxi(1, count))) + randf_range(-0.25, 0.25)
		var elev := randf_range(-0.35, 0.65)
		var dir := Vector3(cos(angle), elev, sin(angle)).normalized()
		spark.look_at(world_pos + dir, Vector3.UP)

		var target_pos := world_pos + dir * randf_range(spread * 0.6, spread)
		var tw := spark.create_tween()
		tw.set_parallel(true)
		tw.tween_property(spark, "global_position", target_pos, duration).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw.tween_property(spark, "scale", Vector3(0.15, 0.15, 0.05), duration)
		tw.tween_property(mat, "albedo_color:a", 0.0, duration)
		tw.chain().tween_callback(spark.queue_free)

static func spawn_shockwave_ring(
	parent: Node,
	world_pos: Vector3,
	color: Color,
	start_radius: float = 0.45,
	end_scale: float = 4.2,
	duration: float = 0.26
) -> void:
	if parent == null:
		return
	var mi := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = start_radius * 0.72
	torus.outer_radius = start_radius
	mi.mesh = torus

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color.r, color.g, color.b, 0.85)
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 2.4
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = mat

	parent.add_child(mi)
	mi.global_position = world_pos
	mi.scale = Vector3(1.0, 0.35, 1.0)

	var tw := mi.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(end_scale, 0.12, end_scale), duration).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, duration)
	tw.chain().tween_callback(mi.queue_free)

static func spawn_dust(parent: Node, world_pos: Vector3, count: int = 3) -> void:
	if parent == null:
		return
	for i in count:
		var puff := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = randf_range(0.14, 0.24)
		sp.height = sp.radius * 2.0
		sp.radial_segments = 8
		sp.rings = 4
		puff.mesh = sp

		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.92, 0.92, 0.95, 0.55)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		puff.material_override = mat

		parent.add_child(puff)
		var off := Vector3(randf_range(-0.35, 0.35), randf_range(0.05, 0.2), randf_range(-0.35, 0.35))
		puff.global_position = world_pos + off

		var tw := puff.create_tween()
		tw.set_parallel(true)
		tw.tween_property(puff, "global_position", puff.global_position + Vector3(off.x * 0.8, 0.45, off.z * 0.8), 0.28)
		tw.tween_property(puff, "scale", Vector3.ONE * 1.9, 0.28)
		tw.tween_property(mat, "albedo_color:a", 0.0, 0.28)
		tw.chain().tween_callback(puff.queue_free)

static func spawn_damage_popup(parent: Node, world_pos: Vector3, text: String, color: Color = Color(1.0, 0.92, 0.25)) -> void:
	if parent == null:
		return
	var lbl := Label3D.new()
	lbl.text = text
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.font_size = 44
	lbl.outline_size = 12
	lbl.modulate = color
	lbl.outline_modulate = Color(0.05, 0.06, 0.1, 0.95)
	parent.add_child(lbl)
	lbl.global_position = world_pos + Vector3(randf_range(-0.3, 0.3), 1.65, 0.0)
	lbl.scale = Vector3.ONE * 0.55

	var tw := lbl.create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "global_position:y", lbl.global_position.y + 1.05, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "scale", Vector3.ONE * 1.05, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.30).set_delay(0.28)
	tw.chain().tween_callback(lbl.queue_free)

static func spawn_slash_arc(
	parent: Node,
	world_pos: Vector3,
	facing_dir: Vector3,
	color: Color,
	size: Vector3 = Vector3(1.8, 0.22, 0.8),
	duration: float = 0.18
) -> void:
	if parent == null:
		return
	var mesh_inst := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh_inst.mesh = box

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color.r, color.g, color.b, 0.9)
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 2.5
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh_inst.material_override = mat

	parent.add_child(mesh_inst)
	mesh_inst.global_position = world_pos
	var flat_dir := Vector3(facing_dir.x, 0.0, facing_dir.z)
	if flat_dir.length_squared() > 0.001:
		mesh_inst.rotation.y = atan2(flat_dir.x, flat_dir.z)

	var tween := mesh_inst.create_tween()
	tween.set_parallel(true)
	tween.tween_property(mesh_inst, "scale", Vector3(1.35, 1.0, 1.35), duration)
	tween.tween_property(mat, "albedo_color:a", 0.0, duration)
	tween.chain().tween_callback(mesh_inst.queue_free)

static func spawn_afterimage(parent: Node, world_pos: Vector3, radius: float, height: float, color: Color, yaw: float = 0.0, tilt_x: float = 0.35) -> void:
	if parent == null:
		return
	var mesh_inst := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = radius * 0.85
	cap.height = height * 0.92
	mesh_inst.mesh = cap

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color.r, color.g, color.b, 0.42)
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 1.5
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh_inst.material_override = mat

	parent.add_child(mesh_inst)
	mesh_inst.global_position = world_pos
	mesh_inst.rotation = Vector3(tilt_x, yaw, 0.0)

	var tween := mesh_inst.create_tween()
	tween.tween_property(mat, "albedo_color:a", 0.0, 0.20)
	tween.tween_callback(mesh_inst.queue_free)
