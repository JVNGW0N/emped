class_name VfxHelper
extends RefCounted

# Upgraded Arcade VFX Helper with real GPUParticles3D, additive glow cores,
# layered crescent slashes, vertical lightning strikes, and spiral vortexes!

static func _make_add_mat(color: Color, alpha: float = 0.9, energy: float = 2.8) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color.r, color.g, color.b, alpha)
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = energy
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat

static func spawn_burst(
	parent: Node,
	world_pos: Vector3,
	color: Color,
	start_radius: float = 0.25,
	end_scale: float = 2.4,
	duration: float = 0.24
) -> void:
	if parent == null:
		return
	# Outer additive shock-glow sphere
	var outer := MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = start_radius
	sp.height = start_radius * 2.0
	sp.radial_segments = 14
	sp.rings = 8
	outer.mesh = sp
	var mat := _make_add_mat(color, 0.85, 2.6)
	outer.material_override = mat
	parent.add_child(outer)
	outer.global_position = world_pos

	# Hot white inner flash core
	var core := MeshInstance3D.new()
	var csp := SphereMesh.new()
	csp.radius = start_radius * 0.58
	csp.height = start_radius * 1.16
	core.mesh = csp
	var cmat := _make_add_mat(Color(1.0, 0.98, 0.92), 0.95, 3.8)
	core.material_override = cmat
	outer.add_child(core)

	var tw := outer.create_tween()
	tw.set_parallel(true)
	tw.tween_property(outer, "scale", Vector3.ONE * end_scale, duration).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, duration)
	tw.tween_property(cmat, "albedo_color:a", 0.0, duration * 0.65)
	tw.chain().tween_callback(outer.queue_free)

	# Accompanying GPU particle burst when not headless!
	if DisplayServer.get_name() != "headless":
		spawn_gpu_particles(parent, world_pos, color, 14 if end_scale >= 2.8 else 8, 5.5, duration + 0.18)

static func spawn_gpu_particles(
	parent: Node,
	world_pos: Vector3,
	color: Color,
	amount: int = 16,
	speed: float = 6.0,
	lifetime: float = 0.35
) -> void:
	if parent == null or DisplayServer.get_name() == "headless":
		return
	var p := GPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.92
	p.amount = amount
	p.lifetime = lifetime

	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0.0, 0.5, 0.0)
	pm.spread = 180.0
	pm.initial_velocity_min = speed * 0.55
	pm.initial_velocity_max = speed * 1.25
	pm.gravity = Vector3(0.0, -9.8, 0.0)
	pm.damping_min = 3.0
	pm.damping_max = 6.0
	pm.scale_min = 0.55
	pm.scale_max = 1.25
	pm.color = color
	p.process_material = pm

	var draw_mesh := BoxMesh.new()
	draw_mesh.size = Vector3(0.11, 0.11, 0.24)
	draw_mesh.material = _make_add_mat(color.lightened(0.25), 0.95, 3.2)
	p.draw_pass_1 = draw_mesh

	parent.add_child(p)
	p.global_position = world_pos
	p.emitting = true

	var tw := p.create_tween()
	tw.tween_interval(lifetime + 0.15)
	tw.tween_callback(p.queue_free)

static func spawn_hit_sparks(
	parent: Node,
	world_pos: Vector3,
	color: Color,
	count: int = 10,
	spread: float = 2.4,
	duration: float = 0.22
) -> void:
	if parent == null:
		return
	# Crisp impact cross-star flash
	var star := MeshInstance3D.new()
	var sb := BoxMesh.new()
	sb.size = Vector3(0.95, 0.14, 0.14)
	star.mesh = sb
	var smat := _make_add_mat(Color(1.0, 0.98, 0.85), 0.95, 4.0)
	star.material_override = smat
	parent.add_child(star)
	star.global_position = world_pos
	star.rotation = Vector3(randf() * TAU, randf() * TAU, randf() * TAU)
	var stw := star.create_tween()
	stw.set_parallel(true)
	stw.tween_property(star, "scale", Vector3(2.2, 0.15, 0.15), 0.14).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	stw.tween_property(smat, "albedo_color:a", 0.0, 0.14)
	stw.chain().tween_callback(star.queue_free)

	# Radial flying spark needles
	for i in count:
		var spark := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.07, 0.07, 0.52)
		spark.mesh = box
		var c := color.lightened(0.35) if i % 2 == 0 else Color(1.0, 0.96, 0.72)
		var mat := _make_add_mat(c, 0.95, 3.4)
		spark.material_override = mat

		parent.add_child(spark)
		spark.global_position = world_pos

		var angle := (TAU * float(i) / float(maxi(1, count))) + randf_range(-0.22, 0.22)
		var elev := randf_range(-0.35, 0.65)
		var dir := Vector3(cos(angle), elev, sin(angle)).normalized()
		spark.look_at(world_pos + dir, Vector3.UP)

		var target_pos := world_pos + dir * randf_range(spread * 0.65, spread * 1.15)
		var tw := spark.create_tween()
		tw.set_parallel(true)
		tw.tween_property(spark, "global_position", target_pos, duration).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw.tween_property(spark, "scale", Vector3(0.12, 0.12, 0.05), duration)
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
	torus.rings = 18
	mi.mesh = torus

	var mat := _make_add_mat(color, 0.9, 2.8)
	mi.material_override = mat

	parent.add_child(mi)
	mi.global_position = world_pos
	mi.scale = Vector3(1.0, 0.30, 1.0)

	var tw := mi.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(end_scale, 0.10, end_scale), duration).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, duration)
	tw.chain().tween_callback(mi.queue_free)

static func spawn_dust(parent: Node, world_pos: Vector3, count: int = 3) -> void:
	if parent == null:
		return
	for i in count:
		var puff := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = randf_range(0.14, 0.25)
		sp.height = sp.radius * 2.0
		sp.radial_segments = 8
		sp.rings = 4
		puff.mesh = sp

		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.94, 0.94, 0.97, 0.52)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		puff.material_override = mat

		parent.add_child(puff)
		var off := Vector3(randf_range(-0.35, 0.35), randf_range(0.05, 0.2), randf_range(-0.35, 0.35))
		puff.global_position = world_pos + off

		var tw := puff.create_tween()
		tw.set_parallel(true)
		tw.tween_property(puff, "global_position", puff.global_position + Vector3(off.x * 0.9, 0.50, off.z * 0.9), 0.30)
		tw.tween_property(puff, "scale", Vector3.ONE * 2.1, 0.30)
		tw.tween_property(mat, "albedo_color:a", 0.0, 0.30)
		tw.chain().tween_callback(puff.queue_free)

static func spawn_damage_popup(parent: Node, world_pos: Vector3, text: String, color: Color = Color(1.0, 0.92, 0.25)) -> void:
	if parent == null:
		return
	var lbl := Label3D.new()
	lbl.text = text
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.font_size = 46
	lbl.outline_size = 12
	lbl.modulate = color
	lbl.outline_modulate = Color(0.05, 0.06, 0.1, 0.95)
	parent.add_child(lbl)
	lbl.global_position = world_pos + Vector3(randf_range(-0.3, 0.3), 1.65, 0.0)
	lbl.scale = Vector3.ONE * 0.55

	var tw := lbl.create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "global_position:y", lbl.global_position.y + 1.1, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "scale", Vector3.ONE * 1.08, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.30).set_delay(0.28)
	tw.chain().tween_callback(lbl.queue_free)

static func spawn_slash_arc(
	parent: Node,
	world_pos: Vector3,
	facing_dir: Vector3,
	color: Color,
	size: Vector3 = Vector3(1.8, 0.22, 0.8),
	duration: float = 0.20
) -> void:
	if parent == null:
		return
	# Sweeping additive crescent-arc slash with bright white core!
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = world_pos
	var flat_dir := Vector3(facing_dir.x, 0.0, facing_dir.z)
	if flat_dir.length_squared() > 0.001:
		root.rotation.y = atan2(flat_dir.x, flat_dir.z)

	var arc := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = maxf(0.35, size.x * 0.42)
	torus.outer_radius = maxf(0.55, size.x * 0.62)
	torus.rings = 16
	arc.mesh = torus
	arc.scale = Vector3(1.0, 0.18, 0.72)
	arc.rotation_degrees = Vector3(randf_range(-18.0, 18.0), 0.0, randf_range(-24.0, 24.0))
	var mat := _make_add_mat(color, 0.92, 3.2)
	arc.material_override = mat
	root.add_child(arc)

	# White hot inner slash streak
	var streak := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(size.x * 1.15, maxf(0.10, size.y * 0.6), maxf(0.18, size.z * 0.45))
	streak.mesh = box
	var wmat := _make_add_mat(Color(1.0, 0.98, 0.95), 0.95, 3.8)
	streak.material_override = wmat
	root.add_child(streak)

	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(root, "scale", Vector3(1.45, 1.0, 1.45), duration).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(arc, "rotation_degrees:y", 75.0, duration)
	tw.tween_property(mat, "albedo_color:a", 0.0, duration)
	tw.tween_property(wmat, "albedo_color:a", 0.0, duration * 0.7)
	tw.chain().tween_callback(root.queue_free)

static func spawn_afterimage(parent: Node, world_pos: Vector3, radius: float, height: float, color: Color, yaw: float = 0.0, tilt_x: float = 0.35) -> void:
	if parent == null:
		return
	var mesh_inst := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = radius * 0.85
	cap.height = height * 0.92
	mesh_inst.mesh = cap

	var mat := _make_add_mat(color, 0.48, 1.8)
	mesh_inst.material_override = mat

	parent.add_child(mesh_inst)
	mesh_inst.global_position = world_pos
	mesh_inst.rotation = Vector3(tilt_x, yaw, 0.0)

	var tween := mesh_inst.create_tween()
	tween.tween_property(mat, "albedo_color:a", 0.0, 0.22)
	tween.tween_callback(mesh_inst.queue_free)

static func spawn_foot_dust(parent: Node, world_pos: Vector3, color: Color = Color(0.88, 0.92, 1.0)) -> void:
	if parent == null:
		return
	var mesh_inst := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.20
	sphere.height = 0.26
	sphere.radial_segments = 10
	sphere.rings = 5
	mesh_inst.mesh = sphere

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color.r, color.g, color.b, 0.55)
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 0.7
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh_inst.material_override = mat

	parent.add_child(mesh_inst)
	mesh_inst.global_position = world_pos

	var tween := mesh_inst.create_tween()
	tween.set_parallel(true)
	tween.tween_property(mesh_inst, "scale", Vector3(1.65, 0.7, 1.65), 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(mat, "albedo_color:a", 0.0, 0.22)
	tween.chain().tween_callback(mesh_inst.queue_free)

static func spawn_floating_text(parent: Node, world_pos: Vector3, text: String, color: Color = Color(1.0, 0.3, 0.2), duration: float = 1.35) -> void:
	if parent == null:
		return
	var lbl := Label3D.new()
	lbl.text = text
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.font_size = 56
	lbl.outline_size = 10
	lbl.modulate = color
	lbl.outline_modulate = Color(0.08, 0.04, 0.04, 1.0)
	parent.add_child(lbl)
	lbl.global_position = world_pos

	var tween := lbl.create_tween()
	tween.set_parallel(true)
	tween.tween_property(lbl, "global_position:y", world_pos.y + 0.9, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(lbl, "modulate:a", 0.0, duration * 0.45).set_delay(duration * 0.55)
	tween.chain().tween_callback(lbl.queue_free)

# --- Dedicated One Piece & Naruto 3D Signature VFX ---

static func spawn_rubber_arm(parent: Node, origin: Vector3, dir: Vector3, max_len: float = 8.0, fist_radius: float = 0.42, duration: float = 0.28) -> void:
	if parent == null:
		return
	var flat_d := Vector3(dir.x, 0.0, dir.z)
	if flat_d.length_squared() < 0.001:
		flat_d = Vector3.FORWARD
	flat_d = flat_d.normalized()

	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = origin
	root.look_at(origin + flat_d, Vector3.UP)

	# Elastic rubber arm cylinder extending along -Z (Node3D forward)
	var arm := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.11
	cyl.bottom_radius = 0.12
	cyl.height = 1.0
	arm.mesh = cyl
	arm.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	arm.position = Vector3(0.0, 0.0, -0.5)
	var amat := StandardMaterial3D.new()
	amat.albedo_color = Color(0.95, 0.72, 0.58)
	amat.roughness = 0.45
	arm.material_override = amat

	var arm_pivot := Node3D.new()
	arm_pivot.add_child(arm)
	root.add_child(arm_pivot)

	# Oversized Haki crimson-black fist at tip!
	var fist := MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = fist_radius
	sp.height = fist_radius * 2.0
	fist.mesh = sp
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(0.14, 0.05, 0.07)
	fmat.metallic = 0.55
	fmat.roughness = 0.2
	fmat.emission_enabled = true
	fmat.emission = Color(1.0, 0.18, 0.22)
	fmat.emission_energy_multiplier = 2.2
	fist.material_override = fmat
	fist.position = Vector3(0.0, 0.0, -0.8)
	root.add_child(fist)

	var out_t := duration * 0.42
	var back_t := duration * 0.58
	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(arm_pivot, "scale:z", max_len, out_t).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(fist, "position:z", -max_len, out_t).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.chain().set_parallel(true)
	tw.tween_property(arm_pivot, "scale:z", 0.3, back_t).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_property(fist, "position:z", -0.3, back_t).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(root.queue_free)

static func spawn_gatling_fists(parent: Node, origin: Vector3, dir: Vector3, count: int = 8, reach: float = 4.6) -> void:
	if parent == null:
		return
	var flat_d := Vector3(dir.x, 0.0, dir.z).normalized()
	if flat_d.length_squared() < 0.001:
		flat_d = Vector3.FORWARD
	var right_v := flat_d.cross(Vector3.UP).normalized()
	for i in count:
		var side := randf_range(-1.1, 1.1)
		var vert := randf_range(-0.45, 0.65)
		var start_p := origin + right_v * side + Vector3(0.0, vert, 0.0)
		var end_p := start_p + flat_d * randf_range(reach * 0.65, reach)
		var fist := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = randf_range(0.22, 0.34)
		sp.height = sp.radius * 2.0
		fist.mesh = sp
		var mat := _make_add_mat(Color(1.0, 0.24, 0.26) if i % 2 == 0 else Color(1.0, 0.85, 0.72), 0.92, 2.8)
		fist.material_override = mat
		parent.add_child(fist)
		fist.global_position = start_p
		var tw := fist.create_tween()
		tw.set_parallel(true)
		tw.tween_property(fist, "global_position", end_p, 0.14).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw.tween_property(fist, "scale", Vector3(1.25, 1.25, 2.2), 0.14)
		tw.tween_property(mat, "albedo_color:a", 0.0, 0.15)
		tw.chain().tween_callback(fist.queue_free)

static func spawn_lightning_bolt(parent: Node, start_pos: Vector3, end_pos: Vector3, color: Color = Color(0.35, 0.88, 1.0), segments: int = 7, duration: float = 0.28) -> void:
	if parent == null:
		return
	var root := Node3D.new()
	parent.add_child(root)
	var pts: Array[Vector3] = [start_pos]
	var span := end_pos - start_pos
	for i in range(1, segments):
		var t := float(i) / float(segments)
		var jitter := Vector3(randf_range(-0.55, 0.55), randf_range(-0.35, 0.35), randf_range(-0.55, 0.55))
		pts.append(start_pos + span * t + jitter)
	pts.append(end_pos)

	var mat := _make_add_mat(color, 0.95, 4.5)
	var core_mat := _make_add_mat(Color(0.95, 0.98, 1.0), 1.0, 5.5)
	for i in pts.size() - 1:
		var a := pts[i]
		var b := pts[i + 1]
		var d := a.distance_to(b)
		if d < 0.02:
			continue
		var seg := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.14, 0.14, d + 0.08)
		seg.mesh = bm
		seg.material_override = mat
		root.add_child(seg)
		seg.global_position = (a + b) * 0.5
		seg.look_at(b, Vector3.UP if absf((b - a).normalized().y) < 0.95 else Vector3.RIGHT)

		var core := MeshInstance3D.new()
		var cbm := BoxMesh.new()
		cbm.size = Vector3(0.055, 0.055, d + 0.06)
		core.mesh = cbm
		core.material_override = core_mat
		seg.add_child(core)

	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mat, "albedo_color:a", 0.0, duration)
	tw.tween_property(core_mat, "albedo_color:a", 0.0, duration * 0.75)
	tw.chain().tween_callback(root.queue_free)

static func spawn_shadow_clone_rush(parent: Node, start_pos: Vector3, target_pos: Vector3, body_color: Color = Color(1.0, 0.48, 0.12)) -> void:
	if parent == null:
		return
	# White ninja poof smoke at spawn!
	spawn_dust(parent, start_pos + Vector3(0.0, 0.6, 0.0), 6)
	var clone := Node3D.new()
	parent.add_child(clone)
	clone.global_position = start_pos
	var flat_t := Vector3(target_pos.x, start_pos.y, target_pos.z)
	if start_pos.distance_to(flat_t) > 0.05:
		clone.look_at(flat_t, Vector3.UP)

	var body := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.34
	cap.height = 1.45
	body.mesh = cap
	body.position = Vector3(0.0, 0.82, 0.0)
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(body_color.r, body_color.g, body_color.b, 0.85)
	bmat.emission_enabled = true
	bmat.emission = body_color
	bmat.emission_energy_multiplier = 1.3
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	body.material_override = bmat
	clone.add_child(body)

	var head := MeshInstance3D.new()
	var hm := SphereMesh.new()
	hm.radius = 0.28
	hm.height = 0.56
	head.mesh = hm
	head.position = Vector3(0.0, 1.52, 0.0)
	head.material_override = bmat
	clone.add_child(head)

	var tw := clone.create_tween()
	tw.tween_property(clone, "global_position", target_pos, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void:
		spawn_dust(parent, target_pos + Vector3(0.0, 0.7, 0.0), 5)
		spawn_hit_sparks(parent, target_pos + Vector3(0.0, 0.9, 0.0), Color(0.45, 0.88, 1.0), 8, 2.2)
	)
	tw.tween_property(bmat, "albedo_color:a", 0.0, 0.12)
	tw.tween_callback(clone.queue_free)

static func spawn_flame_pillar(parent: Node, base_pos: Vector3, height: float = 5.5, radius: float = 1.6, color: Color = Color(1.0, 0.36, 0.08), duration: float = 0.45) -> void:
	if parent == null:
		return
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = base_pos

	var cyl := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius * 1.15
	cm.bottom_radius = radius * 0.55
	cm.height = height
	cyl.mesh = cm
	cyl.position = Vector3(0.0, height * 0.5, 0.0)
	var mat := _make_add_mat(color, 0.78, 3.2)
	cyl.material_override = mat
	root.add_child(cyl)

	# 3 rising spiral rings around the pillar!
	for i in 3:
		var r := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = radius * (0.7 + i * 0.22)
		tm.outer_radius = tm.inner_radius + 0.18
		r.mesh = tm
		r.position = Vector3(0.0, 0.6 + float(i) * (height * 0.3), 0.0)
		r.material_override = mat
		root.add_child(r)

	root.scale = Vector3(0.3, 0.1, 0.3)
	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(root, "scale", Vector3(1.15, 1.05, 1.15), duration * 0.35).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(root, "rotation_degrees:y", 360.0, duration)
	tw.tween_property(mat, "albedo_color:a", 0.0, duration * 0.65).set_delay(duration * 0.35)
	tw.chain().tween_callback(root.queue_free)

static func spawn_energy_dome(parent: Node, center_pos: Vector3, max_radius: float = 3.8, color: Color = Color(0.40, 0.90, 1.0), duration: float = 0.55) -> void:
	if parent == null:
		return
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = center_pos

	var outer := MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = 1.0
	sp.height = 2.0
	outer.mesh = sp
	var mat := _make_add_mat(color, 0.65, 3.6)
	outer.material_override = mat
	root.add_child(outer)

	var ring1 := MeshInstance3D.new()
	var t1 := TorusMesh.new()
	t1.inner_radius = 1.05
	t1.outer_radius = 1.28
	ring1.mesh = t1
	var rmat := _make_add_mat(Color(1.0, 0.98, 0.92), 0.88, 4.2)
	ring1.material_override = rmat
	root.add_child(ring1)

	var ring2 := ring1.duplicate()
	ring2.rotation_degrees = Vector3(65.0, 0.0, 45.0)
	root.add_child(ring2)

	root.scale = Vector3.ONE * 0.25
	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(root, "scale", Vector3.ONE * max_radius, duration * 0.45).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(root, "rotation_degrees:y", 540.0, duration)
	tw.tween_property(mat, "albedo_color:a", 0.0, duration * 0.55).set_delay(duration * 0.45)
	tw.tween_property(rmat, "albedo_color:a", 0.0, duration * 0.50).set_delay(duration * 0.40)
	tw.chain().tween_callback(root.queue_free)
