class_name VfxHelper
extends RefCounted

const SLASH_SHADER := preload("res://shaders/vfx_slash.gdshader")
const ELEMENT_SHADER := preload("res://shaders/vfx_element.gdshader")
const HAKI_SHADER := preload("res://shaders/vfx_haki_lightning.gdshader")
const GROUND_DECAL_SHADER := preload("res://shaders/vfx_ground_decal.gdshader")
const CEL_SMOKE_SHADER := preload("res://shaders/vfx_cel_smoke.gdshader")
const STARBURST_SHADER := preload("res://shaders/vfx_starburst.gdshader")

const MAX_ACTIVE_VFX := 65

static var _slash_ribbon_cache: ArrayMesh = null
static var _headless_cached: int = -1
static var _unit_sphere_cache: SphereMesh = null
static var _unit_cyl_cache: CylinderMesh = null
static var _unit_cone_cache: CylinderMesh = null
static var _unit_torus_cache: TorusMesh = null
static var _unit_box_cache: BoxMesh = null
static var _unit_quad_cache: QuadMesh = null
static var _unit_plane_cache: PlaneMesh = null
static var _haki_bolt_caches: Array[ArrayMesh] = []

static func _is_headless() -> bool:
	if _headless_cached == -1:
		_headless_cached = 1 if DisplayServer.get_name() == "headless" else 0
	return _headless_cached == 1

static func _can_spawn_vfx(parent: Node) -> bool:
	if parent == null or not is_instance_valid(parent):
		return false
	if parent.get_child_count() >= MAX_ACTIVE_VFX:
		return false
	return true

static func _make_vfx_mesh(mesh: Mesh = null, mat: Material = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if mesh != null:
		mi.mesh = mesh
	if mat != null:
		mi.material_override = mat
	return mi

static func _get_unit_sphere() -> SphereMesh:
	if _unit_sphere_cache == null:
		var sp := SphereMesh.new()
		sp.radius = 1.0
		sp.height = 2.0
		sp.radial_segments = 12
		sp.rings = 6
		_unit_sphere_cache = sp
	return _unit_sphere_cache

static func _get_unit_cyl() -> CylinderMesh:
	if _unit_cyl_cache == null:
		var cm := CylinderMesh.new()
		cm.top_radius = 1.0
		cm.bottom_radius = 1.0
		cm.height = 1.0
		cm.radial_segments = 12
		_unit_cyl_cache = cm
	return _unit_cyl_cache

static func _get_unit_cone() -> CylinderMesh:
	if _unit_cone_cache == null:
		var cm := CylinderMesh.new()
		cm.top_radius = 0.006
		cm.bottom_radius = 0.052
		cm.height = 1.0
		cm.radial_segments = 5
		_unit_cone_cache = cm
	return _unit_cone_cache

static func _get_unit_torus() -> TorusMesh:
	if _unit_torus_cache == null:
		var tm := TorusMesh.new()
		tm.inner_radius = 0.72
		tm.outer_radius = 1.0
		tm.rings = 16
		tm.ring_segments = 8
		_unit_torus_cache = tm
	return _unit_torus_cache

static func _get_unit_box() -> BoxMesh:
	if _unit_box_cache == null:
		var bm := BoxMesh.new()
		bm.size = Vector3.ONE
		_unit_box_cache = bm
	return _unit_box_cache

static func _get_unit_quad() -> QuadMesh:
	if _unit_quad_cache == null:
		var qm := QuadMesh.new()
		qm.size = Vector2.ONE
		_unit_quad_cache = qm
	return _unit_quad_cache

static func _get_unit_plane() -> PlaneMesh:
	if _unit_plane_cache == null:
		var pm := PlaneMesh.new()
		pm.size = Vector2.ONE
		_unit_plane_cache = pm
	return _unit_plane_cache

static func _get_haki_bolt_mesh(variant_idx: int) -> ArrayMesh:
	if _haki_bolt_caches.is_empty():
		var rng := RandomNumberGenerator.new()
		rng.seed = 424242
		for v in 6:
			var pts: Array[Vector3] = []
			var segs := 8
			for s in segs + 1:
				var t := float(s) / float(segs)
				var arc_y := sin(t * PI) * (1.0 + rng.randf_range(-0.20, 0.25))
				var zig := (1.0 if s % 2 == 0 else -1.0) * rng.randf_range(0.08, 0.22) * sin(t * PI)
				pts.append(Vector3(t, arc_y, zig))
			_haki_bolt_caches.append(_build_crossed_ribbon_mesh(pts, rng.randf_range(0.07, 0.11)))
	return _haki_bolt_caches[posmod(variant_idx, _haki_bolt_caches.size())]

static func _get_slash_ribbon_mesh() -> ArrayMesh:
	if _slash_ribbon_cache != null:
		return _slash_ribbon_cache
	# Build a sleek 175-degree curved crescent blade ribbon with clean UVs for our noise-dissolve shader!
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 18
	var inner_r := 0.36
	var outer_r := 1.32
	for i in segs:
		var t0 := float(i) / float(segs)
		var t1 := float(i + 1) / float(segs)
		var a0 := lerpf(-PI * 0.52, PI * 0.52, t0)
		var a1 := lerpf(-PI * 0.52, PI * 0.52, t1)
		var pinch0 := sin(t0 * PI)
		var pinch1 := sin(t1 * PI)
		var r_in0 := lerpf(outer_r, inner_r, pinch0)
		var r_in1 := lerpf(outer_r, inner_r, pinch1)

		var p0_in := Vector3(sin(a0) * r_in0, 0.0, -cos(a0) * r_in0)
		var p0_out := Vector3(sin(a0) * outer_r, 0.0, -cos(a0) * outer_r)
		var p1_in := Vector3(sin(a1) * r_in1, 0.0, -cos(a1) * r_in1)
		var p1_out := Vector3(sin(a1) * outer_r, 0.0, -cos(a1) * outer_r)

		st.set_uv(Vector2(t0, 0.0)); st.add_vertex(p0_in)
		st.set_uv(Vector2(t0, 1.0)); st.add_vertex(p0_out)
		st.set_uv(Vector2(t1, 1.0)); st.add_vertex(p1_out)

		st.set_uv(Vector2(t0, 0.0)); st.add_vertex(p0_in)
		st.set_uv(Vector2(t1, 1.0)); st.add_vertex(p1_out)
		st.set_uv(Vector2(t1, 0.0)); st.add_vertex(p1_in)
	st.generate_normals()
	_slash_ribbon_cache = st.commit()
	return _slash_ribbon_cache

static func _make_element_mat(primary: Color, secondary: Color, intensity: float = 3.2, wobble: float = 0.07, speed: float = 3.5, base_alpha: float = 0.92) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = ELEMENT_SHADER
	m.set_shader_parameter("primary_color", primary)
	m.set_shader_parameter("secondary_color", secondary)
	m.set_shader_parameter("intensity", intensity)
	m.set_shader_parameter("wobble", wobble)
	m.set_shader_parameter("speed", speed)
	m.set_shader_parameter("dissolve", 0.0)
	m.set_shader_parameter("base_alpha", base_alpha)
	return m

static func _make_cel_smoke_mat(
	lit_col: Color = Color(0.96, 0.97, 1.0),
	shadow_col: Color = Color(0.60, 0.66, 0.78),
	rim_col: Color = Color(1.0, 1.0, 1.0),
	wobble: float = 0.065
) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = CEL_SMOKE_SHADER
	m.set_shader_parameter("lit_color", lit_col)
	m.set_shader_parameter("shadow_color", shadow_col)
	m.set_shader_parameter("rim_color", rim_col)
	m.set_shader_parameter("dissolve", 0.0)
	m.set_shader_parameter("wobble", wobble)
	m.set_shader_parameter("seed", randf_range(0.0, 99.0))
	return m

static func _make_starburst_mat(primary: Color, intensity: float = 3.2, spin_angle: float = 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = STARBURST_SHADER
	m.set_shader_parameter("primary_color", primary)
	m.set_shader_parameter("intensity", intensity)
	m.set_shader_parameter("progress", 0.0)
	m.set_shader_parameter("spin_angle", spin_angle)
	return m

static func _make_haki_mat(
	core_col: Color = Color(0.02, 0.0, 0.03),
	rim_col: Color = Color(1.0, 0.20, 0.32),
	rim_intensity: float = 4.2,
	crackle_fps: float = 22.0
) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = HAKI_SHADER
	m.set_shader_parameter("core_color", core_col)
	m.set_shader_parameter("rim_color", rim_col)
	m.set_shader_parameter("rim_intensity", rim_intensity)
	m.set_shader_parameter("progress", 0.0)
	m.set_shader_parameter("seed", randf_range(0.0, 99.0))
	m.set_shader_parameter("crackle_fps", crackle_fps)
	return m

static func _make_ground_decal_mat(mode: int, primary: Color, secondary: Color, intensity: float = 2.6) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = GROUND_DECAL_SHADER
	m.set_shader_parameter("decal_mode", mode)
	m.set_shader_parameter("primary_color", primary)
	m.set_shader_parameter("secondary_color", secondary)
	m.set_shader_parameter("progress", 0.0)
	m.set_shader_parameter("fade", 1.0)
	m.set_shader_parameter("intensity", intensity)
	return m

static func _build_crossed_ribbon_mesh(points: Array[Vector3], half_width: float) -> ArrayMesh:
	# Builds two orthogonal 3D ribbon strips along `points` so Haki bolts & black flames read crisp from every camera angle!
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := points.size()
	if count < 2:
		return st.commit()

	var side_a: Array[Vector3] = []
	var side_b: Array[Vector3] = []
	for i in count:
		var tangent := Vector3.UP
		if i == 0:
			tangent = (points[1] - points[0])
		elif i == count - 1:
			tangent = (points[count - 1] - points[count - 2])
		else:
			tangent = (points[i + 1] - points[i - 1])
		if tangent.length_squared() < 0.0001:
			tangent = Vector3.FORWARD
		else:
			tangent = tangent.normalized()
		var ref_up := Vector3.UP if absf(tangent.y) < 0.92 else Vector3.RIGHT
		var a := tangent.cross(ref_up).normalized()
		var b := tangent.cross(a).normalized()
		side_a.append(a)
		side_b.append(b)

	for pass_idx in 2:
		var dirs := side_a if pass_idx == 0 else side_b
		for i in count - 1:
			var u0 := float(i) / float(count - 1)
			var u1 := float(i + 1) / float(count - 1)
			var p0 := points[i]
			var p1 := points[i + 1]
			var d0 := dirs[i] * half_width
			var d1 := dirs[i + 1] * half_width

			var v00 := p0 - d0
			var v01 := p0 + d0
			var v10 := p1 - d1
			var v11 := p1 + d1

			st.set_uv(Vector2(u0, 0.0)); st.add_vertex(v00)
			st.set_uv(Vector2(u0, 1.0)); st.add_vertex(v01)
			st.set_uv(Vector2(u1, 1.0)); st.add_vertex(v11)

			st.set_uv(Vector2(u0, 0.0)); st.add_vertex(v00)
			st.set_uv(Vector2(u1, 1.0)); st.add_vertex(v11)
			st.set_uv(Vector2(u1, 0.0)); st.add_vertex(v10)

	st.generate_normals()
	return st.commit()

# Upgraded Arcade VFX Helper with real GPUParticles3D, additive glow cores,
# layered crescent slashes, vertical lightning strikes, and spiral vortexes!

static func _make_add_mat(color: Color, alpha: float = 0.78, energy: float = 1.65) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color.r, color.g, color.b, clampf(alpha, 0.0, 0.88))
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = minf(energy, 2.05)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat

static func _make_mix_glow_mat(color: Color, alpha: float = 0.84, energy: float = 1.55) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color.r, color.g, color.b, clampf(alpha, 0.0, 0.96))
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = clampf(energy, 0.4, 2.15)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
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
	if not _can_spawn_vfx(parent):
		return
	# Outer blend_mix vivid shock-glow sphere (preserves distinct hue even under overlapping bursts!)
	var mat := _make_mix_glow_mat(color, 0.74, 1.55)
	var outer := _make_vfx_mesh(_get_unit_sphere(), mat)
	parent.add_child(outer)
	outer.global_position = world_pos
	outer.scale = Vector3.ONE * start_radius

	# Tinted inner flash core (smaller & color-matched so whiteout never swallows the element hue)
	var cmat := _make_add_mat(color.lightened(0.45), 0.72, 1.75)
	var core := _make_vfx_mesh(_get_unit_sphere(), cmat)
	core.scale = Vector3.ONE * 0.40
	outer.add_child(core)

	var tw := outer.create_tween()
	tw.set_parallel(true)
	tw.tween_property(outer, "scale", Vector3.ONE * (start_radius * end_scale * 0.86), duration).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, duration)
	tw.tween_property(cmat, "albedo_color:a", 0.0, duration * 0.58)
	tw.chain().tween_callback(outer.queue_free)

	# Accompanying GPU particle burst when not headless!
	if not _is_headless():
		spawn_gpu_particles(parent, world_pos, color, 5 if end_scale >= 2.8 else 3, 5.0, duration + 0.14, 0.075)

static func spawn_gpu_particles(
	parent: Node,
	world_pos: Vector3,
	color: Color,
	amount: int = 10,
	speed: float = 6.0,
	lifetime: float = 0.30,
	particle_size: float = 0.075
) -> void:
	if _is_headless() or not _can_spawn_vfx(parent):
		return
	var p := GPUParticles3D.new()
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.one_shot = true
	p.explosiveness = 0.92
	p.amount = clampi(amount, 1, 8)
	p.lifetime = minf(lifetime, 0.45)

	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0.0, 0.5, 0.0)
	pm.spread = 180.0
	pm.initial_velocity_min = speed * 0.55
	pm.initial_velocity_max = speed * 1.15
	pm.gravity = Vector3(0.0, -9.8, 0.0)
	pm.damping_min = 3.2
	pm.damping_max = 6.0
	pm.scale_min = particle_size * 0.48
	pm.scale_max = particle_size * 0.95
	pm.color = color
	p.process_material = pm

	p.material_override = _make_mix_glow_mat(color.lightened(0.18), 0.88, 1.65)
	p.draw_pass_1 = _get_unit_box()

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
	# GetAmped camera-billboard 8-point Starburst Hit Flare (tinted core + vivid spikes + black ink edge!)
	var flare_size := clampf(spread * 0.48, 0.85, 1.75)
	var flare_dur := maxf(0.14, duration * 0.82)
	var spin0 := randf_range(-PI, PI)

	var smat := _make_starburst_mat(color, 1.85, spin0)
	var star := _make_vfx_mesh(_get_unit_quad(), smat)
	parent.add_child(star)
	star.global_position = world_pos
	star.scale = Vector3.ONE * (0.35 * flare_size)

	var stw := star.create_tween()
	stw.set_parallel(true)
	stw.tween_property(star, "scale", Vector3.ONE * (1.28 * flare_size), flare_dur * 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	stw.tween_method(func(v: float) -> void: smat.set_shader_parameter("progress", v), 0.0, 1.0, flare_dur)
	stw.tween_method(func(v: float) -> void: smat.set_shader_parameter("spin_angle", v), spin0, spin0 + 0.55, flare_dur)
	stw.chain().tween_callback(star.queue_free)

	# Secondary crisp counter-rotated starburst on heavier hits for unmistakable GetAmped impact pop!
	if count >= 9:
		var smat2 := _make_starburst_mat(color.lightened(0.24), 1.95, spin0 + PI * 0.125)
		var star2 := _make_vfx_mesh(_get_unit_quad(), smat2)
		parent.add_child(star2)
		star2.global_position = world_pos
		star2.scale = Vector3.ONE * (0.28 * flare_size * 0.72)
		var stw2 := star2.create_tween()
		stw2.set_parallel(true)
		stw2.tween_property(star2, "scale", Vector3.ONE * (1.12 * flare_size * 0.72), flare_dur * 0.45).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		stw2.tween_method(func(v: float) -> void: smat2.set_shader_parameter("progress", v), 0.0, 1.0, flare_dur * 0.80)
		stw2.chain().tween_callback(star2.queue_free)

	# Radial flying tapered spark streaks (preserves caller hue cleanly instead of forcing yellow/orange!)
	var spark_count := mini(count, 7)
	if parent.get_child_count() >= MAX_ACTIVE_VFX:
		spark_count = mini(spark_count, 3)
	for i in spark_count:
		var pivot := Node3D.new()
		var c := color.lightened(0.28) if i % 2 == 0 else color
		var mat := _make_mix_glow_mat(c, 0.90, 1.75)
		var spark := _make_vfx_mesh(_get_unit_cone(), mat)
		spark.scale = Vector3(1.0, randf_range(0.46, 0.74), 1.0)
		spark.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		pivot.add_child(spark)

		parent.add_child(pivot)
		pivot.global_position = world_pos

		var angle := (TAU * float(i) / float(maxi(1, spark_count))) + randf_range(-0.22, 0.22)
		var elev := randf_range(-0.35, 0.65)
		var dir := Vector3(cos(angle), elev, sin(angle)).normalized()
		var up := Vector3.UP if absf(dir.y) < 0.92 else Vector3.RIGHT
		pivot.look_at(world_pos + dir, up)

		var target_pos := world_pos + dir * randf_range(spread * 0.65, spread * 1.18)
		var tw := pivot.create_tween()
		tw.set_parallel(true)
		tw.tween_property(pivot, "global_position", target_pos, duration).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw.tween_property(pivot, "scale", Vector3(0.18, 0.18, 0.08), duration)
		tw.tween_property(mat, "albedo_color:a", 0.0, duration)
		tw.chain().tween_callback(pivot.queue_free)

static func spawn_shockwave_ring(
	parent: Node,
	world_pos: Vector3,
	color: Color,
	start_radius: float = 0.45,
	end_scale: float = 4.2,
	duration: float = 0.26
) -> void:
	if not _can_spawn_vfx(parent):
		return
	var mat := _make_mix_glow_mat(color, 0.80, 1.65)
	var mi := _make_vfx_mesh(_get_unit_torus(), mat)

	parent.add_child(mi)
	mi.global_position = world_pos
	mi.scale = Vector3(start_radius, start_radius * 0.30, start_radius)

	var tw := mi.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(start_radius * end_scale, start_radius * 0.10, start_radius * end_scale), duration).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, duration)
	tw.chain().tween_callback(mi.queue_free)

static func spawn_dust(parent: Node, world_pos: Vector3, count: int = 3) -> void:
	if parent == null:
		return
	for i in count:
		var puff := _make_vfx_mesh()
		var sp := SphereMesh.new()
		sp.radius = randf_range(0.18, 0.30)
		sp.height = sp.radius * 2.0
		sp.radial_segments = 12
		sp.rings = 6
		puff.mesh = sp

		# Naruto Storm hard-edged 2-tone cel smoke puff with procedural noise erosion dissolve!
		var mat := _make_cel_smoke_mat(Color(0.96, 0.96, 0.98), Color(0.58, 0.63, 0.74), Color(1.0, 1.0, 1.0), 0.07)
		puff.material_override = mat

		parent.add_child(puff)
		var off := Vector3(randf_range(-0.38, 0.38), randf_range(0.06, 0.24), randf_range(-0.38, 0.38))
		puff.global_position = world_pos + off
		puff.rotation = Vector3(randf() * TAU, randf() * TAU, randf() * TAU)
		puff.scale = Vector3.ONE * 0.55

		var dur := randf_range(0.32, 0.44)
		var tw := puff.create_tween()
		tw.set_parallel(true)
		tw.tween_property(puff, "global_position", puff.global_position + Vector3(off.x * 1.15, randf_range(0.45, 0.72), off.z * 1.15), dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(puff, "scale", Vector3.ONE * randf_range(1.85, 2.35), dur).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("dissolve", v), 0.0, 1.0, dur)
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
	duration: float = 0.20,
	tilt_deg: float = 14.0
) -> void:
	if parent == null:
		return
	# Custom GDShader noise-dissolve crescent ribbon slash (replaces flat torus!)
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = world_pos
	var flat_dir := Vector3(facing_dir.x, 0.0, facing_dir.z)
	if flat_dir.length_squared() > 0.001:
		root.look_at(world_pos + flat_dir.normalized(), Vector3.UP)
	root.rotate_object_local(Vector3.FORWARD, deg_to_rad(tilt_deg))

	var smat := ShaderMaterial.new()
	smat.shader = SLASH_SHADER
	smat.set_shader_parameter("core_color", color.lightened(0.42))
	smat.set_shader_parameter("edge_color", Color(color.r, color.g, color.b, 1.0))
	smat.set_shader_parameter("progress", 0.0)
	smat.set_shader_parameter("intensity", 1.58)
	smat.set_shader_parameter("scroll_speed", 7.0)
	var arc := _make_vfx_mesh(_get_slash_ribbon_mesh(), smat)
	root.add_child(arc)

	var base_rad := maxf(1.05, size.x * 0.78)
	arc.scale = Vector3(base_rad * 0.52, 1.0, base_rad * 0.52)
	arc.rotation_degrees.y = -52.0

	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(arc, "scale", Vector3(base_rad * 1.32, 1.0, base_rad * 1.32), duration).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(arc, "rotation_degrees:y", 66.0, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(v: float) -> void: smat.set_shader_parameter("progress", v), 0.0, 1.0, duration)
	tw.chain().tween_callback(root.queue_free)

static func spawn_afterimage(parent: Node, world_pos: Vector3, radius: float, height: float, color: Color, yaw: float = 0.0, tilt_x: float = 0.35) -> void:
	if parent == null:
		return
	var mesh_inst := _make_vfx_mesh()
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
	var lit_c := color.lightened(0.22)
	var shad_c := color.darkened(0.32)
	for i in 2:
		var mesh_inst := _make_vfx_mesh()
		var sphere := SphereMesh.new()
		sphere.radius = 0.22 if i == 0 else 0.14
		sphere.height = sphere.radius * 1.5
		sphere.radial_segments = 12
		sphere.rings = 6
		mesh_inst.mesh = sphere

		var mat := _make_cel_smoke_mat(lit_c, shad_c, Color.WHITE, 0.06)
		mesh_inst.material_override = mat

		parent.add_child(mesh_inst)
		var off := Vector3.ZERO if i == 0 else Vector3(randf_range(-0.24, 0.24), 0.06, randf_range(-0.24, 0.24))
		mesh_inst.global_position = world_pos + off
		mesh_inst.rotation = Vector3(randf() * TAU, randf() * TAU, randf() * TAU)
		mesh_inst.scale = Vector3(0.65, 0.55, 0.65)

		var dur := 0.26 if i == 0 else 0.22
		var tween := mesh_inst.create_tween()
		tween.set_parallel(true)
		tween.tween_property(mesh_inst, "global_position", mesh_inst.global_position + Vector3(off.x * 1.1, 0.22, off.z * 1.1), dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(mesh_inst, "scale", Vector3(1.85, 0.95, 1.85), dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_method(func(v: float) -> void: mat.set_shader_parameter("dissolve", v), 0.0, 1.0, dur)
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
	var arm := _make_vfx_mesh()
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
	var fist := _make_vfx_mesh()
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
		var fist := _make_vfx_mesh()
		var sp := SphereMesh.new()
		sp.radius = randf_range(0.22, 0.34)
		sp.height = sp.radius * 2.0
		fist.mesh = sp
		var mat := _make_mix_glow_mat(Color(1.0, 0.24, 0.26) if i % 2 == 0 else Color(0.95, 0.72, 0.56), 0.85, 1.65)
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

	var mat := _make_mix_glow_mat(color, 0.86, 1.85)
	var core_mat := _make_add_mat(color.lightened(0.55), 0.85, 1.90)
	for i in pts.size() - 1:
		var a := pts[i]
		var b := pts[i + 1]
		var d := a.distance_to(b)
		if d < 0.02:
			continue
		var seg := _make_vfx_mesh()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.14, 0.14, d + 0.08)
		seg.mesh = bm
		seg.material_override = mat
		root.add_child(seg)
		seg.global_position = (a + b) * 0.5
		seg.look_at(b, Vector3.UP if absf((b - a).normalized().y) < 0.95 else Vector3.RIGHT)

		var core := _make_vfx_mesh()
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

static func spawn_shadow_clone_rush(parent: Node, start_pos: Vector3, target_pos: Vector3, body_color: Color = Color(0.28, 0.80, 1.0)) -> void:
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

	var body := _make_vfx_mesh()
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

	var head := _make_vfx_mesh()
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

	var cyl := _make_vfx_mesh()
	var cm := CylinderMesh.new()
	cm.top_radius = radius * 1.15
	cm.bottom_radius = radius * 0.55
	cm.height = height
	cyl.mesh = cm
	cyl.position = Vector3(0.0, height * 0.5, 0.0)
	var mat := _make_mix_glow_mat(color, 0.70, 1.65)
	cyl.material_override = mat
	root.add_child(cyl)

	# 3 rising spiral rings around the pillar!
	for i in 3:
		var r := _make_vfx_mesh()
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

	var outer := _make_vfx_mesh()
	var sp := SphereMesh.new()
	sp.radius = 1.0
	sp.height = 2.0
	outer.mesh = sp
	var mat := _make_mix_glow_mat(color, 0.42, 1.55)
	outer.material_override = mat
	root.add_child(outer)

	var ring1 := _make_vfx_mesh()
	var t1 := TorusMesh.new()
	t1.inner_radius = 1.05
	t1.outer_radius = 1.24
	ring1.mesh = t1
	var rmat := _make_mix_glow_mat(color.lightened(0.32), 0.78, 1.75)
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

# --- One Piece 3 Admirals (Akainu Magma / Aokiji Ice / Kizaru Light) Custom Shader VFX! ---

static func spawn_magma_fist(parent: Node, origin: Vector3, dir: Vector3, length: float = 7.5, radius: float = 0.72, duration: float = 0.44) -> void:
	if parent == null:
		return
	var flat_d := Vector3(dir.x, 0.0, dir.z).normalized()
	if flat_d.length_squared() < 0.001:
		flat_d = Vector3.FORWARD
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = origin
	root.look_at(origin + flat_d, Vector3.UP)

	var mat := _make_element_mat(Color(0.96, 0.24, 0.03), Color(0.08, 0.02, 0.02), 1.85, 0.10, 4.5, 0.88)
	var fist := _make_vfx_mesh()
	var sp := SphereMesh.new()
	sp.radius = radius
	sp.height = radius * 2.1
	fist.mesh = sp
	fist.material_override = mat
	fist.position = Vector3(0.0, 0.0, -0.8)
	root.add_child(fist)

	var trail := _make_vfx_mesh()
	var cm := CylinderMesh.new()
	cm.top_radius = radius * 0.55
	cm.bottom_radius = radius * 0.35
	cm.height = 1.0
	trail.mesh = cm
	trail.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	trail.position = Vector3(0.0, 0.0, -0.5)
	trail.material_override = mat
	var trail_piv := Node3D.new()
	trail_piv.add_child(trail)
	root.add_child(trail_piv)

	spawn_gpu_particles(parent, origin + flat_d * 2.0, Color(0.96, 0.30, 0.04), 8, 8.0, 0.38, 0.09)
	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(fist, "position:z", -length, duration * 0.55).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(trail_piv, "scale:z", length, duration * 0.55).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("dissolve", v), 0.0, 1.0, duration * 0.45).set_delay(duration * 0.55)
	tw.chain().tween_callback(root.queue_free)

static func spawn_magma_meteor(parent: Node, target_pos: Vector3) -> void:
	if parent == null:
		return
	var mat := _make_element_mat(Color(0.96, 0.22, 0.02), Color(0.08, 0.02, 0.02), 1.95, 0.12, 5.5, 0.92)
	var orb := _make_vfx_mesh()
	var sp := SphereMesh.new()
	sp.radius = 0.85
	sp.height = 1.7
	orb.mesh = sp
	orb.material_override = mat
	parent.add_child(orb)
	orb.global_position = target_pos + Vector3(randf_range(-1.8, 1.8), 11.5, randf_range(-1.8, 1.8))

	var tw := orb.create_tween()
	tw.tween_property(orb, "global_position", target_pos + Vector3(0.0, 0.4, 0.0), 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		spawn_burst(parent, target_pos + Vector3(0.0, 0.5, 0.0), Color(1.0, 0.25, 0.04), 0.7, 4.2, 0.34)
		spawn_shockwave_ring(parent, target_pos + Vector3(0.0, 0.14, 0.0), Color(1.0, 0.35, 0.06), 0.4, 4.4, 0.28)
		spawn_floor_decal(parent, target_pos, 3.0, "magma", 2.4)
	)
	tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("dissolve", v), 0.0, 1.0, 0.26)
	tw.tween_callback(orb.queue_free)

static func spawn_ice_prison(parent: Node, target_pos: Vector3, duration: float = 1.8) -> void:
	if parent == null:
		return
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = target_pos

	var mat := _make_element_mat(Color(0.48, 0.90, 1.0), Color(0.08, 0.34, 0.66), 1.58, 0.02, 1.2, 0.68)
	# Faceted jagged crystal prism encasing the frozen target!
	var main_c := _make_vfx_mesh()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.45
	cm.bottom_radius = 0.85
	cm.height = 2.35
	cm.radial_segments = 6
	main_c.mesh = cm
	main_c.position = Vector3(0.0, 1.1, 0.0)
	main_c.material_override = mat
	root.add_child(main_c)

	for i in 4:
		var ang := float(i) * PI * 0.5 + 0.4
		var shard := _make_vfx_mesh()
		var sm := CylinderMesh.new()
		sm.top_radius = 0.02
		sm.bottom_radius = 0.34
		sm.height = 1.55
		sm.radial_segments = 5
		shard.mesh = sm
		shard.position = Vector3(cos(ang) * 0.52, 0.65, sin(ang) * 0.52)
		shard.rotation_degrees = Vector3(sin(ang) * 26.0, 0.0, -cos(ang) * 26.0)
		shard.material_override = mat
		root.add_child(shard)

	spawn_gpu_particles(parent, target_pos + Vector3(0.0, 1.0, 0.0), Color(0.65, 0.96, 1.0), 22, 6.5, 0.5, 0.11)
	root.scale = Vector3(0.2, 0.1, 0.2)
	var tw := root.create_tween()
	tw.tween_property(root, "scale", Vector3.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(maxf(0.2, duration - 0.36))
	tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("dissolve", v), 0.0, 1.0, 0.22)
	tw.tween_callback(func() -> void:
		spawn_gpu_particles(parent, target_pos + Vector3(0.0, 1.0, 0.0), Color(0.75, 0.98, 1.0), 18, 8.0, 0.35, 0.10)
		root.queue_free()
	)

static func spawn_ice_spikes(parent: Node, center: Vector3, count: int = 12, radius: float = 4.2, duration: float = 0.65) -> void:
	if parent == null:
		return
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = center
	var mat := _make_element_mat(Color(0.36, 0.84, 1.0), Color(0.05, 0.24, 0.52), 1.62, 0.015, 1.4, 0.78)
	for i in count:
		var ang := (TAU / float(count)) * float(i) + randf_range(-0.12, 0.12)
		var r := randf_range(1.0, radius)
		var spike := _make_vfx_mesh()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.02
		cm.bottom_radius = randf_range(0.30, 0.48)
		cm.height = randf_range(2.1, 3.6)
		cm.radial_segments = 5
		spike.mesh = cm
		spike.position = Vector3(cos(ang) * r, cm.height * 0.42, sin(ang) * r)
		spike.rotation_degrees = Vector3(sin(ang) * 22.0, rad_to_deg(ang), -cos(ang) * 22.0)
		spike.material_override = mat
		root.add_child(spike)
	spawn_shockwave_ring(parent, center + Vector3(0.0, 0.14, 0.0), Color(0.28, 0.82, 1.0), 0.55, radius * 1.15, 0.32)
	spawn_floor_decal(parent, center, radius, "ice", 2.4)
	spawn_gpu_particles(parent, center + Vector3(0.0, 0.6, 0.0), Color(0.36, 0.88, 1.0), 8, 7.5, 0.40, 0.08)
	root.scale = Vector3(0.3, 0.05, 0.3)
	var tw := root.create_tween()
	tw.tween_property(root, "scale", Vector3.ONE, 0.16).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_interval(duration * 0.45)
	tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("dissolve", v), 0.0, 1.0, duration * 0.38)
	tw.tween_callback(root.queue_free)

static func spawn_light_beam(parent: Node, start_pos: Vector3, end_pos: Vector3, radius: float = 0.24, duration: float = 0.28) -> void:
	if parent == null:
		return
	var d := start_pos.distance_to(end_pos)
	if d < 0.05:
		return
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = (start_pos + end_pos) * 0.5
	var up := Vector3.UP if absf((end_pos - start_pos).normalized().y) < 0.95 else Vector3.RIGHT
	root.look_at(end_pos, up)

	var mat := _make_mix_glow_mat(Color(1.0, 0.88, 0.24), 0.84, 1.85)
	var core_mat := _make_add_mat(Color(1.0, 0.96, 0.78), 0.88, 1.95)

	var outer := _make_vfx_mesh()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = d
	outer.mesh = cm
	outer.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	outer.material_override = mat
	root.add_child(outer)

	var core := _make_vfx_mesh()
	var ccm := CylinderMesh.new()
	ccm.top_radius = radius * 0.42
	ccm.bottom_radius = radius * 0.42
	ccm.height = d
	core.mesh = ccm
	core.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	core.material_override = core_mat
	root.add_child(core)

	spawn_burst(parent, end_pos, Color(1.0, 0.90, 0.22), 0.45, 3.0, 0.24)
	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(root, "scale:x", 0.05, duration)
	tw.tween_property(root, "scale:y", 0.05, duration)
	tw.tween_property(mat, "albedo_color:a", 0.0, duration)
	tw.tween_property(core_mat, "albedo_color:a", 0.0, duration * 0.8)
	tw.chain().tween_callback(root.queue_free)

# --- Track B Signature Anime & MOBA Shader VFX (100% WebGL2 gl_compatibility safe) ---

static func spawn_haki_lightning(parent: Node, origin: Vector3, radius: float = 3.2, bolts: int = 6, duration: float = 0.34) -> void:
	if not _can_spawn_vfx(parent):
		return
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = origin

	var bolt_count := clampi(bolts, 1, 8)
	var mats: Array[ShaderMaterial] = []

	for i in bolt_count:
		var ang := (TAU * float(i) / float(bolt_count)) + randf_range(-0.35, 0.35)
		var reach := randf_range(radius * 0.68, radius * 1.18)
		var peak_y := randf_range(0.55, maxf(1.2, radius * 0.72))
		var mat := _make_haki_mat(Color(0.02, 0.0, 0.03), Color(1.0, 0.20, 0.32), 2.05, 22.0)
		var bolt := _make_vfx_mesh(_get_haki_bolt_mesh(i), mat)
		bolt.rotation.y = -ang
		bolt.scale = Vector3(reach, peak_y, reach)
		root.add_child(bolt)
		mats.append(mat)

	# Crimson-black starburst center snap for One Piece Conqueror's clash readability
	var star_sz := clampf(radius * 0.48, 1.0, 2.2)
	var smat := _make_starburst_mat(Color(1.0, 0.14, 0.34), 1.85, randf_range(-PI, PI))
	var core_star := _make_vfx_mesh(_get_unit_quad(), smat)
	core_star.scale = Vector3.ONE * star_sz
	root.add_child(core_star)

	# Expanding crimson shock ring
	spawn_shockwave_ring(parent, origin + Vector3(0.0, 0.15, 0.0), Color(1.0, 0.12, 0.32), 0.45, maxf(2.6, radius * 1.2), duration * 0.85)

	root.scale = Vector3.ONE * 0.35
	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(root, "scale", Vector3.ONE * 1.12, minf(0.09, duration * 0.28)).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(v: float) -> void:
		for m in mats:
			m.set_shader_parameter("progress", v)
		smat.set_shader_parameter("progress", clampf(v * 1.35, 0.0, 1.0))
	, 0.0, 1.0, duration)
	tw.chain().tween_callback(root.queue_free)

static func spawn_ground_telegraph(parent: Node, world_pos: Vector3, radius: float = 3.5, color: Color = Color(1.0, 0.25, 0.15), duration: float = 0.25) -> void:
	if parent == null:
		return
	var mesh_inst := _make_vfx_mesh()
	var pm := PlaneMesh.new()
	var diam := maxf(0.5, radius * 2.0)
	pm.size = Vector2(diam, diam)
	mesh_inst.mesh = pm

	var mat := _make_ground_decal_mat(0, color, Color(0.10, 0.03, 0.03), 1.65)
	mat.render_priority = 3
	mesh_inst.material_override = mat

	parent.add_child(mesh_inst)
	mesh_inst.global_position = Vector3(world_pos.x, maxf(world_pos.y, 0.0) + 0.075, world_pos.z)
	mesh_inst.scale = Vector3(0.92, 1.0, 0.92)

	var fill_dur := maxf(0.06, duration)
	var tw := mesh_inst.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mesh_inst, "scale", Vector3.ONE, minf(0.06, fill_dur * 0.35)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("progress", v), 0.0, 1.0, fill_dur)
	tw.chain().tween_method(func(v: float) -> void: mat.set_shader_parameter("fade", v), 1.0, 0.0, 0.08)
	tw.tween_callback(mesh_inst.queue_free)

static func spawn_floor_decal(parent: Node, world_pos: Vector3, radius: float = 3.5, kind: String = "magma", duration: float = 2.4, custom_color: Color = Color(-1.0, 0.0, 0.0)) -> void:
	if parent == null:
		return
	var k := kind.to_lower()
	var mode := 5
	var primary := Color(0.46, 0.54, 0.66)
	var secondary := Color(0.07, 0.07, 0.09)
	var intensity := 1.45
	var rand_rot := true

	if k == "magma" or k == "lava":
		mode = 1
		primary = Color(0.96, 0.28, 0.04)
		secondary = Color(0.06, 0.03, 0.03)
		intensity = 1.85
	elif k == "ice" or k == "frost":
		mode = 2
		primary = Color(0.38, 0.88, 1.0)
		secondary = Color(0.06, 0.30, 0.60)
		intensity = 1.55
	elif k == "amaterasu" or k == "black_flames" or k == "black_flame" or k == "shadow":
		mode = 3
		primary = Color(0.88, 0.08, 0.38)
		secondary = Color(0.015, 0.005, 0.025)
		intensity = 1.85
	elif k == "room":
		mode = 4
		primary = Color(0.20, 0.86, 1.0)
		secondary = Color(0.04, 0.18, 0.30)
		intensity = 1.65
		rand_rot = false
	elif k == "telegraph":
		mode = 0
		primary = Color(0.96, 0.24, 0.16)
		secondary = Color(0.10, 0.03, 0.03)
		intensity = 1.65
		rand_rot = false
	elif k == "light" or k == "prism":
		mode = 5
		primary = Color(0.88, 0.74, 1.0) if custom_color.r < 0.0 else custom_color
		secondary = Color(0.14, 0.08, 0.24)
		intensity = 1.55
	elif custom_color.r >= 0.0:
		mode = 5
		primary = custom_color
		secondary = custom_color.darkened(0.75)
		intensity = 1.45

	var mesh_inst := _make_vfx_mesh()
	mesh_inst.name = "FloorDecal"
	var pm := PlaneMesh.new()
	var diam := maxf(0.5, radius * 2.0)
	pm.size = Vector2(diam, diam)
	mesh_inst.mesh = pm

	var mat := _make_ground_decal_mat(mode, primary, secondary, intensity)
	mat.render_priority = 2
	mesh_inst.material_override = mat

	parent.add_child(mesh_inst)
	mesh_inst.global_position = Vector3(world_pos.x, maxf(world_pos.y, 0.0) + 0.065, world_pos.z)
	if rand_rot:
		mesh_inst.rotation.y = randf() * TAU
	mesh_inst.scale = Vector3(0.62, 1.0, 0.62)

	var total_dur := maxf(0.25, duration)
	var hold_dur := total_dur * 0.45
	var erode_dur := total_dur * 0.55

	var tw := mesh_inst.create_tween()
	tw.tween_property(mesh_inst, "scale", Vector3.ONE, minf(0.12, total_dur * 0.18)).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_interval(hold_dur)
	tw.tween_method(func(v: float) -> void:
		mat.set_shader_parameter("progress", v)
		mat.set_shader_parameter("fade", 1.0 - smoothstep(0.70, 1.0, v))
	, 0.0, 1.0, erode_dur)
	tw.tween_callback(mesh_inst.queue_free)

static func spawn_double_shell_orb(
	parent: Node,
	center_pos: Vector3,
	max_radius: float = 3.6,
	core_col: Color = Color(0.95, 0.99, 1.0),
	shell_col: Color = Color(0.28, 0.86, 1.0),
	duration: float = 0.55
) -> void:
	if parent == null:
		return
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = center_pos

	# 1) Vivid inner plasma core sphere (keeps color hue intact!)
	var core := _make_vfx_mesh()
	var csp := SphereMesh.new()
	csp.radius = 0.40
	csp.height = 0.80
	csp.radial_segments = 16
	csp.rings = 10
	core.mesh = csp
	var core_mat := _make_add_mat(core_col.lerp(shell_col, 0.35), 0.78, 1.75)
	core.material_override = core_mat
	root.add_child(core)

	# 2) Outer swirling anime energy shell (ELEMENT_SHADER with saturated Fresnel contrast)
	var shell := _make_vfx_mesh()
	var ssp := SphereMesh.new()
	ssp.radius = 1.0
	ssp.height = 2.0
	ssp.radial_segments = 24
	ssp.rings = 14
	shell.mesh = ssp
	var shell_mat := _make_element_mat(shell_col, shell_col.darkened(0.45), 1.65, 0.065, 5.8, 0.66)
	shell.material_override = shell_mat
	root.add_child(shell)

	# 3) Two counter-rotating orbital chakra rings (blend_mix glow so they stay crisp over bright backgrounds)
	var ring1 := _make_vfx_mesh()
	var t1 := TorusMesh.new()
	t1.inner_radius = 1.06
	t1.outer_radius = 1.20
	t1.rings = 24
	ring1.mesh = t1
	var rmat := _make_mix_glow_mat(core_col.lerp(shell_col, 0.55), 0.84, 1.75)
	ring1.material_override = rmat
	root.add_child(ring1)

	var ring2 := _make_vfx_mesh()
	ring2.mesh = t1
	ring2.rotation_degrees = Vector3(68.0, 0.0, 42.0)
	ring2.material_override = rmat
	root.add_child(ring2)

	spawn_gpu_particles(parent, center_pos, shell_col, 8, 7.5, duration * 0.85, 0.08)

	root.scale = Vector3.ONE * 0.22
	var dur := maxf(0.15, duration)
	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(root, "scale", Vector3.ONE * max_radius, dur * 0.42).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(shell, "rotation_degrees:y", 620.0, dur)
	tw.tween_property(ring1, "rotation_degrees:y", -720.0, dur)
	tw.tween_property(ring2, "rotation_degrees:x", 600.0, dur)
	tw.tween_method(func(v: float) -> void: shell_mat.set_shader_parameter("dissolve", v), 0.0, 1.0, dur * 0.52).set_delay(dur * 0.48)
	tw.tween_property(core_mat, "albedo_color:a", 0.0, dur * 0.48).set_delay(dur * 0.45)
	tw.tween_property(rmat, "albedo_color:a", 0.0, dur * 0.45).set_delay(dur * 0.42)
	tw.chain().tween_callback(root.queue_free)

static func spawn_final_spark_beam(
	parent: Node,
	origin: Vector3,
	dir: Vector3,
	length: float = 14.0,
	radius: float = 0.55,
	color: Color = Color(1.0, 0.92, 0.35),
	duration: float = 0.42
) -> void:
	if parent == null:
		return
	var beam_dir := dir.normalized() if dir.length_squared() > 0.0001 else Vector3.FORWARD
	var beam_len := maxf(1.0, length)
	var beam_rad := maxf(0.12, radius)

	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = origin
	var up := Vector3.UP if absf(beam_dir.y) < 0.92 else Vector3.RIGHT
	root.look_at(origin + beam_dir, up)

	# 1) Focused tinted inner plasma beam (thin, retains color hue under ACES!)
	var core := _make_vfx_mesh()
	var ccm := CylinderMesh.new()
	ccm.top_radius = beam_rad * 0.28
	ccm.bottom_radius = beam_rad * 0.28
	ccm.height = beam_len
	ccm.radial_segments = 14
	core.mesh = ccm
	core.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	core.position = Vector3(0.0, 0.0, -beam_len * 0.5)
	var core_mat := _make_mix_glow_mat(color.lightened(0.55), 0.90, 1.95)
	core.material_override = core_mat
	root.add_child(core)

	# 2) Outer swirling plasma energy sleeve (ELEMENT_SHADER with rich dark-to-vivid hue contrast!)
	var outer := _make_vfx_mesh()
	var ocm := CylinderMesh.new()
	ocm.top_radius = beam_rad * 0.86
	ocm.bottom_radius = beam_rad * 0.86
	ocm.height = beam_len
	ocm.radial_segments = 18
	outer.mesh = ocm
	outer.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	outer.position = Vector3(0.0, 0.0, -beam_len * 0.5)
	var outer_mat := _make_element_mat(color, color.darkened(0.42), 1.65, 0.03, 7.5, 0.68)
	outer.material_override = outer_mat
	root.add_child(outer)

	# 3) 4 concentric shockwave rings spaced along the Final Spark beam barrel!
	var ring_mat := _make_mix_glow_mat(color.lightened(0.18), 0.78, 1.75)
	var ring_nodes: Array[MeshInstance3D] = []
	for i in 4:
		var t_pos := lerpf(0.08, 0.90, float(i) / 3.0)
		var ring := _make_vfx_mesh()
		var tm := TorusMesh.new()
		tm.inner_radius = beam_rad * 1.10
		tm.outer_radius = beam_rad * 1.38
		tm.rings = 20
		ring.mesh = tm
		ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		ring.position = Vector3(0.0, 0.0, -beam_len * t_pos)
		ring.material_override = ring_mat
		root.add_child(ring)
		ring_nodes.append(ring)

	# 4) Muzzle starburst flare + endpoint explosion burst
	var muzzle := _make_vfx_mesh()
	var mq := QuadMesh.new()
	mq.size = Vector2(beam_rad * 3.2, beam_rad * 3.2)
	muzzle.mesh = mq
	var mmat := _make_starburst_mat(color, 1.78, randf_range(-PI, PI))
	muzzle.material_override = mmat
	root.add_child(muzzle)

	spawn_burst(parent, origin + beam_dir * beam_len, color, beam_rad * 0.68, 2.4, duration * 0.72)
	spawn_gpu_particles(parent, origin + beam_dir * (beam_len * 0.5), color, 8, 7.5, duration, 0.075)

	root.scale = Vector3(0.18, 0.18, 1.0)
	var dur := maxf(0.16, duration)
	var pop_t := minf(0.07, dur * 0.22)
	var fade_t := maxf(0.08, dur - pop_t)

	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(root, "scale", Vector3(1.24, 1.24, 1.0), pop_t).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	for rn in ring_nodes:
		tw.tween_property(rn, "scale", Vector3(2.35, 1.0, 2.35), dur * 0.85).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(v: float) -> void: mmat.set_shader_parameter("progress", v), 0.0, 1.0, dur * 0.65)
	tw.chain().set_parallel(true)
	tw.tween_property(root, "scale:x", 0.04, fade_t).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(root, "scale:y", 0.04, fade_t).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_method(func(v: float) -> void: outer_mat.set_shader_parameter("dissolve", v), 0.0, 1.0, fade_t)
	tw.tween_property(core_mat, "albedo_color:a", 0.0, fade_t * 0.9)
	tw.tween_property(ring_mat, "albedo_color:a", 0.0, fade_t * 0.85)
	tw.chain().tween_callback(root.queue_free)

static func spawn_room_dome(parent: Node, center_pos: Vector3, max_radius: float = 5.4, duration: float = 0.72) -> void:
	if parent == null:
		return
	var dur := maxf(0.24, duration)
	# Surgical coordinate ring on ground!
	spawn_floor_decal(parent, center_pos, max_radius, "room", dur + 0.30)

	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = center_pos

	# Translucent cyan Fresnel surgical dome sphere
	var dome := _make_vfx_mesh()
	var sp := SphereMesh.new()
	sp.radius = 1.0
	sp.height = 2.0
	sp.radial_segments = 28
	sp.rings = 16
	dome.mesh = sp
	var dmat := _make_element_mat(Color(0.20, 0.88, 1.0), Color(0.03, 0.14, 0.24), 1.55, 0.012, 1.8, 0.34)
	dmat.set_shader_parameter("fresnel_power", 2.8)
	dome.material_override = dmat
	root.add_child(dome)

	# Crisp equatorial + meridian surgical rings
	var ring_mat := _make_mix_glow_mat(Color(0.32, 0.92, 1.0), 0.82, 1.75)
	var eq_ring := _make_vfx_mesh()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.97
	tm.outer_radius = 1.02
	tm.rings = 32
	eq_ring.mesh = tm
	eq_ring.material_override = ring_mat
	root.add_child(eq_ring)

	var mer_ring := _make_vfx_mesh()
	mer_ring.mesh = tm
	mer_ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	mer_ring.material_override = ring_mat
	root.add_child(mer_ring)

	root.scale = Vector3.ONE * 0.14
	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(root, "scale", Vector3.ONE * max_radius, dur * 0.42).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(mer_ring, "rotation_degrees:y", 180.0, dur)
	tw.tween_method(func(v: float) -> void: dmat.set_shader_parameter("dissolve", v), 0.0, 1.0, dur * 0.46).set_delay(dur * 0.54)
	tw.tween_property(ring_mat, "albedo_color:a", 0.0, dur * 0.44).set_delay(dur * 0.52)
	tw.chain().tween_callback(root.queue_free)

static func spawn_black_flames(parent: Node, center_pos: Vector3, radius: float = 3.0, duration: float = 1.6) -> void:
	if parent == null:
		return
	var dur := maxf(0.35, duration)
	# Itachi Amaterasu ground flame ring decal!
	spawn_floor_decal(parent, center_pos, radius, "amaterasu", dur)

	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = center_pos

	var mats: Array[ShaderMaterial] = []
	var flame_count := 8
	for i in flame_count:
		var ang := (TAU * float(i) / float(flame_count)) + randf_range(-0.25, 0.25)
		var dist := randf_range(radius * 0.18, radius * 0.78)
		var base_p := Vector3(cos(ang) * dist, 0.02, sin(ang) * dist)
		var flame_h := randf_range(1.6, 3.1)

		var pts: Array[Vector3] = []
		var segs := 6
		for s in segs + 1:
			var t := float(s) / float(segs)
			var sway := Vector3(sin(t * PI * 2.0 + float(i)) * 0.24, flame_h * t, cos(t * PI * 1.5 + float(i)) * 0.24)
			pts.append(base_p + sway)

		var spire := _make_vfx_mesh()
		spire.mesh = _build_crossed_ribbon_mesh(pts, randf_range(0.26, 0.42))
		# Pure black ink flame core + rich crimson-violet rim!
		var fmat := _make_haki_mat(Color(0.015, 0.005, 0.025), Color(0.88, 0.14, 0.58), 2.05, 15.0)
		spire.material_override = fmat
		root.add_child(spire)
		mats.append(fmat)

	# Rising dark obsidian-violet cel smoke puffs over the Amaterasu blaze!
	var smoke_mats: Array[ShaderMaterial] = []
	for j in 3:
		var puff := _make_vfx_mesh()
		var sp := SphereMesh.new()
		sp.radius = randf_range(0.42, 0.62)
		sp.height = sp.radius * 2.0
		sp.radial_segments = 12
		sp.rings = 6
		puff.mesh = sp
		var smat := _make_cel_smoke_mat(Color(0.08, 0.02, 0.12), Color(0.015, 0.005, 0.025), Color(0.95, 0.12, 0.42), 0.09)
		puff.material_override = smat
		var off := Vector3(randf_range(-radius * 0.35, radius * 0.35), 0.35 + float(j) * 0.35, randf_range(-radius * 0.35, radius * 0.35))
		puff.position = off
		root.add_child(puff)
		smoke_mats.append(smat)
		var ptw := puff.create_tween()
		ptw.set_parallel(true)
		ptw.tween_property(puff, "position:y", off.y + randf_range(1.4, 2.3), dur)
		ptw.tween_property(puff, "scale", Vector3.ONE * 1.7, dur)

	root.scale = Vector3(0.45, 0.12, 0.45)
	var tw := root.create_tween()
	tw.tween_property(root, "scale", Vector3.ONE, minf(0.16, dur * 0.20)).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_interval(dur * 0.36)
	tw.tween_method(func(v: float) -> void:
		for m in mats:
			m.set_shader_parameter("progress", v)
		for sm in smoke_mats:
			sm.set_shader_parameter("dissolve", v)
	, 0.0, 1.0, dur * 0.44)
	tw.tween_callback(root.queue_free)

static func spawn_tornado_vortex(
	parent: Node,
	origin: Vector3,
	dir: Vector3,
	distance: float = 9.0,
	color: Color = Color(0.35, 0.94, 1.0),
	duration: float = 0.55
) -> void:
	if parent == null:
		return
	var flat_d := Vector3(dir.x, 0.0, dir.z)
	if flat_d.length_squared() < 0.0001:
		flat_d = Vector3.FORWARD
	else:
		flat_d = flat_d.normalized()

	var dur := maxf(0.20, duration)
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = origin

	var spin_pivot := Node3D.new()
	root.add_child(spin_pivot)

	# 1) Swirling tapered cyclone funnel (saturated primary-to-deep-shade hue instead of whiteout!)
	var funnel := _make_vfx_mesh()
	var cm := CylinderMesh.new()
	cm.bottom_radius = 0.42
	cm.top_radius = 1.65
	cm.height = 3.8
	cm.radial_segments = 20
	cm.cap_top = false
	cm.cap_bottom = false
	funnel.mesh = cm
	funnel.position = Vector3(0.0, 1.9, 0.0)
	var fmat := _make_element_mat(color, color.darkened(0.46), 1.55, 0.08, 7.0, 0.54)
	funnel.material_override = fmat
	spin_pivot.add_child(funnel)

	# 2) 4 stacked helical wind slash ribbons spiraling up the vortex!
	var slash_mats: Array[ShaderMaterial] = []
	for i in 4:
		var t := float(i) / 3.0
		var ribbon := _make_vfx_mesh()
		ribbon.mesh = _get_slash_ribbon_mesh()
		var smat := ShaderMaterial.new()
		smat.shader = SLASH_SHADER
		smat.set_shader_parameter("core_color", color.lightened(0.44))
		smat.set_shader_parameter("edge_color", Color(color.r, color.g, color.b, 1.0))
		smat.set_shader_parameter("progress", 0.0)
		smat.set_shader_parameter("intensity", 1.58)
		smat.set_shader_parameter("scroll_speed", 8.5)
		ribbon.material_override = smat
		var rad := lerpf(0.65, 1.75, t)
		ribbon.position = Vector3(0.0, 0.45 + t * 2.85, 0.0)
		ribbon.rotation_degrees = Vector3(12.0, float(i) * 95.0, 16.0)
		ribbon.scale = Vector3(rad, 1.0, rad)
		spin_pivot.add_child(ribbon)
		slash_mats.append(smat)

	# 3) Orbiting cel-smoke base clouds kicked up at the tornado's foot!
	var smoke_mats: Array[ShaderMaterial] = []
	for j in 3:
		var ang := (TAU / 3.0) * float(j)
		var puff := _make_vfx_mesh()
		var sp := SphereMesh.new()
		sp.radius = 0.38
		sp.height = 0.58
		sp.radial_segments = 12
		sp.rings = 6
		puff.mesh = sp
		var cmat := _make_cel_smoke_mat(color.lightened(0.42), color.darkened(0.24), Color.WHITE, 0.07)
		puff.material_override = cmat
		puff.position = Vector3(cos(ang) * 0.85, 0.30, sin(ang) * 0.85)
		spin_pivot.add_child(puff)
		smoke_mats.append(cmat)

	spawn_gpu_particles(parent, origin + Vector3(0.0, 1.1, 0.0), color, 8, 7.5, dur * 0.9, 0.07)

	root.scale = Vector3(0.35, 0.18, 0.35)
	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(root, "scale", Vector3.ONE, minf(0.14, dur * 0.28)).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(root, "global_position", origin + flat_d * distance, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(spin_pivot, "rotation_degrees:y", 1080.0, dur)
	tw.tween_method(func(v: float) -> void:
		fmat.set_shader_parameter("dissolve", v)
		for sm in slash_mats:
			sm.set_shader_parameter("progress", v)
		for cm2 in smoke_mats:
			cm2.set_shader_parameter("dissolve", v)
	, 0.0, 1.0, dur * 0.45).set_delay(dur * 0.55)
	tw.chain().tween_callback(root.queue_free)

static func spawn_punch_thrust(
	parent: Node,
	origin: Vector3,
	dir: Vector3,
	color: Color,
	scale_mult: float = 1.0,
	duration: float = 0.16
) -> void:
	if parent == null:
		return
	var d_n := dir.normalized()
	if d_n.length_squared() < 0.001:
		d_n = Vector3.FORWARD
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = origin
	var up := Vector3.UP if absf(d_n.y) < 0.95 else Vector3.RIGHT
	root.look_at(origin + d_n, up)

	# 1) Outer air-thrust shock cone pointing forward along -Z (blend_mix + vibrant emission so clearly visible on sunlit sky arena!)
	var cone := _make_vfx_mesh()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.05 * scale_mult
	cm.bottom_radius = 0.64 * scale_mult
	cm.height = 1.85 * scale_mult
	cm.radial_segments = 16
	cm.cap_top = false
	cm.cap_bottom = false
	cone.mesh = cm
	cone.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	cone.position = Vector3(0.0, 0.0, -0.55 * scale_mult)
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color(color.r, color.g, color.b, 0.80)
	cmat.emission_enabled = true
	cmat.emission = color
	cmat.emission_energy_multiplier = 1.65
	cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	cone.material_override = cmat
	root.add_child(cone)

	# 2) Tinted bright inner speed core cone
	var core := _make_vfx_mesh()
	var ccm := CylinderMesh.new()
	ccm.top_radius = 0.03 * scale_mult
	ccm.bottom_radius = 0.28 * scale_mult
	ccm.height = 1.45 * scale_mult
	ccm.radial_segments = 14
	ccm.cap_top = false
	ccm.cap_bottom = false
	core.mesh = ccm
	core.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	core.position = Vector3(0.0, 0.0, -0.45 * scale_mult)
	var core_tint := color.lightened(0.50)
	var wmat := StandardMaterial3D.new()
	wmat.albedo_color = Color(core_tint.r, core_tint.g, core_tint.b, 0.88)
	wmat.emission_enabled = true
	wmat.emission = core_tint
	wmat.emission_energy_multiplier = 1.85
	wmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	core.material_override = wmat
	root.add_child(core)

	# 3) 2 crisp concentric thrust pressure rings perpendicular to punch direction
	var ring_mats: Array[StandardMaterial3D] = []
	var rings: Array[MeshInstance3D] = []
	for idx in 2:
		var rcol := color.darkened(0.25) if idx == 0 else color.lightened(0.45)
		var rmat := StandardMaterial3D.new()
		rmat.albedo_color = Color(rcol.r, rcol.g, rcol.b, 0.86)
		rmat.emission_enabled = true
		rmat.emission = color
		rmat.emission_energy_multiplier = 1.55
		rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var rm := _make_vfx_mesh(_get_unit_torus(), rmat)
		var r_rad := (0.38 + float(idx) * 0.18) * scale_mult
		rm.scale = Vector3(r_rad, r_rad, r_rad)
		rm.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		rm.position = Vector3(0.0, 0.0, (-0.22 - float(idx) * 0.34) * scale_mult)
		root.add_child(rm)
		rings.append(rm)
		ring_mats.append(rmat)

	cone.scale = Vector3(0.90, 0.40, 0.90)
	core.scale = Vector3(0.90, 0.40, 0.90)
	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(cone, "scale", Vector3(1.22, 1.45, 1.22), duration).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(cone, "position:z", -1.20 * scale_mult, duration).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(core, "scale", Vector3(1.08, 1.40, 1.08), duration).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(core, "position:z", -1.05 * scale_mult, duration).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(cmat, "albedo_color:a", 0.0, duration * 0.6).set_delay(duration * 0.4)
	tw.tween_property(wmat, "albedo_color:a", 0.0, duration * 0.55).set_delay(duration * 0.35)
	for j in rings.size():
		var r_end := (0.38 + float(j) * 0.18) * scale_mult
		tw.tween_property(rings[j], "scale", Vector3(r_end * 1.85, r_end, r_end * 1.85), duration).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw.tween_property(rings[j], "position:z", (-0.75 - float(j) * 0.52) * scale_mult, duration).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw.tween_property(ring_mats[j], "albedo_color:a", 0.0, duration * 0.6).set_delay(duration * 0.4)
	tw.chain().tween_callback(root.queue_free)

# ==============================================================================
# BESPOKE CROSSOVER SIGNATURE 3D VFX LIBRARY (8 UNIQUE EFFECT SYSTEMS)
# ==============================================================================

static func spawn_energy_beam(
	parent: Node,
	origin: Vector3,
	dir: Vector3,
	length: float = 12.0,
	radius: float = 0.68,
	core_col: Color = Color(1.0, 0.96, 0.72),
	outer_col: Color = Color(1.0, 0.32, 0.06),
	duration: float = 0.42
) -> void:
	if parent == null:
		return
	var d_n := dir.normalized() if dir.length_squared() > 0.001 else Vector3.RIGHT
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = origin
	root.look_at(origin + d_n, Vector3.UP)

	var omat := StandardMaterial3D.new()
	omat.albedo_color = Color(outer_col.r, outer_col.g, outer_col.b, 0.72)
	omat.emission_enabled = true
	omat.emission = outer_col
	omat.emission_energy_multiplier = 1.55
	omat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	omat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	omat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var outer_beam := _make_vfx_mesh()
	var ocm := CylinderMesh.new()
	ocm.top_radius = radius * 1.05
	ocm.bottom_radius = radius * 0.82
	ocm.height = length
	ocm.radial_segments = 16
	outer_beam.mesh = ocm
	outer_beam.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	outer_beam.position = Vector3(0.0, 0.0, -length * 0.5)
	outer_beam.material_override = omat
	root.add_child(outer_beam)

	var cmat := StandardMaterial3D.new()
	var tinted_core := core_col.lerp(outer_col, 0.35)
	cmat.albedo_color = Color(tinted_core.r, tinted_core.g, tinted_core.b, 0.88)
	cmat.emission_enabled = true
	cmat.emission = tinted_core
	cmat.emission_energy_multiplier = 1.88
	cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var core_beam := _make_vfx_mesh()
	var ccm := CylinderMesh.new()
	ccm.top_radius = radius * 0.38
	ccm.bottom_radius = radius * 0.34
	ccm.height = length
	core_beam.mesh = ccm
	core_beam.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	core_beam.position = Vector3(0.0, 0.0, -length * 0.5)
	core_beam.material_override = cmat
	root.add_child(core_beam)

	var r_mats: Array[StandardMaterial3D] = []
	var rings: Array[MeshInstance3D] = []
	for i in 4:
		var rm := _make_vfx_mesh()
		var tm := TorusMesh.new()
		tm.inner_radius = radius * 1.12
		tm.outer_radius = radius * 1.36
		rm.mesh = tm
		rm.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		rm.position = Vector3(0.0, 0.0, -(0.8 + float(i) * (length * 0.24)))
		var rmat := _make_mix_glow_mat(outer_col, 0.82, 1.68)
		rm.material_override = rmat
		root.add_child(rm)
		rings.append(rm)
		r_mats.append(rmat)

	for s_step in 3:
		var gp := origin + d_n * (2.2 + float(s_step) * (length * 0.28))
		spawn_floor_decal(parent, Vector3(gp.x, 0.05, gp.z), radius * 2.0, "burn", 1.2, outer_col)

	if DisplayServer.get_name() != "headless":
		spawn_gpu_particles(parent, origin + d_n * 1.8, outer_col, 8, 7.5, duration, 0.075)

	root.scale = Vector3(0.45, 0.45, 0.15)
	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(root, "scale", Vector3(1.15, 1.15, 1.0), duration * 0.28).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(omat, "albedo_color:a", 0.0, duration * 0.45).set_delay(duration * 0.55)
	tw.tween_property(cmat, "albedo_color:a", 0.0, duration * 0.4).set_delay(duration * 0.55)
	for j in rings.size():
		tw.tween_property(rings[j], "scale", Vector3(1.8, 1.0, 1.8), duration * 0.8)
		tw.tween_property(r_mats[j], "albedo_color:a", 0.0, duration * 0.6).set_delay(duration * 0.35)
	tw.chain().tween_callback(root.queue_free)

static func spawn_rasengan_vortex(
	parent: Node,
	world_pos: Vector3,
	radius: float = 1.6,
	core_col: Color = Color(0.88, 0.98, 1.0),
	outer_col: Color = Color(0.24, 0.80, 1.0),
	duration: float = 0.46
) -> void:
	if parent == null:
		return
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = world_pos

	var c_mat := _make_mix_glow_mat(core_col.lerp(outer_col, 0.35), 0.86, 1.80)
	var core := _make_vfx_mesh()
	var sp := SphereMesh.new()
	sp.radius = radius * 0.38
	sp.height = radius * 0.76
	core.mesh = sp
	core.material_override = c_mat
	root.add_child(core)

	var o_mat := _make_mix_glow_mat(outer_col, 0.58, 1.50)
	var shell := _make_vfx_mesh()
	var ssp := SphereMesh.new()
	ssp.radius = radius * 0.70
	ssp.height = radius * 1.40
	shell.mesh = ssp
	shell.material_override = o_mat
	root.add_child(shell)

	var t_mats: Array[StandardMaterial3D] = []
	var rings: Array[MeshInstance3D] = []
	var tilts := [Vector3(24.0, 0.0, 32.0), Vector3(-52.0, 18.0, -28.0), Vector3(76.0, -20.0, 14.0)]
	for i in 3:
		var rm := _make_vfx_mesh()
		var tm := TorusMesh.new()
		tm.inner_radius = radius * (0.68 + float(i) * 0.14)
		tm.outer_radius = radius * (0.80 + float(i) * 0.15)
		rm.mesh = tm
		rm.rotation_degrees = tilts[i]
		var rmat := _make_mix_glow_mat(core_col if i == 0 else outer_col, 0.82, 1.65)
		rm.material_override = rmat
		root.add_child(rm)
		rings.append(rm)
		t_mats.append(rmat)

	if DisplayServer.get_name() != "headless":
		spawn_gpu_particles(parent, world_pos, outer_col, 8, 7.5, duration * 0.85, 0.075)

	root.scale = Vector3.ONE * 0.35
	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(root, "scale", Vector3.ONE * 1.45, duration).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	for j in rings.size():
		tw.tween_property(rings[j], "rotation_degrees:y", rings[j].rotation_degrees.y + (420.0 if j % 2 == 0 else -420.0), duration)
		tw.tween_property(t_mats[j], "albedo_color:a", 0.0, duration * 0.5).set_delay(duration * 0.48)
	tw.tween_property(c_mat, "albedo_color:a", 0.0, duration * 0.45).set_delay(duration * 0.52)
	tw.tween_property(o_mat, "albedo_color:a", 0.0, duration * 0.5).set_delay(duration * 0.45)
	tw.chain().tween_callback(root.queue_free)

static func spawn_crow_swarm(
	parent: Node,
	origin: Vector3,
	dir: Vector3,
	count: int = 12,
	duration: float = 0.55
) -> void:
	if parent == null:
		return
	var d_n := dir.normalized() if dir.length_squared() > 0.001 else Vector3.RIGHT
	spawn_shockwave_ring(parent, origin + Vector3(0.0, 0.9, 0.0), Color(0.95, 0.12, 0.22), 0.3, 3.2, 0.26)
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color(0.04, 0.04, 0.08)
	cmat.emission_enabled = true
	cmat.emission = Color(0.65, 0.06, 0.14)
	cmat.emission_energy_multiplier = 0.8

	for i in count:
		var crow := Node3D.new()
		parent.add_child(crow)
		var spread := d_n.rotated(Vector3.UP, randf_range(-0.95, 0.95))
		crow.global_position = origin + Vector3(randf_range(-0.6, 0.6), randf_range(0.5, 1.5), randf_range(-0.6, 0.6))
		for side in [-1.0, 1.0]:
			var wing := _make_vfx_mesh()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.26, 0.03, 0.11)
			wing.mesh = bm
			wing.position = Vector3(side * 0.13, 0.0, 0.0)
			wing.rotation_degrees = Vector3(0.0, side * 14.0, side * 24.0)
			wing.material_override = cmat
			crow.add_child(wing)
		var dest := crow.global_position + spread * randf_range(3.2, 6.2) + Vector3(0.0, randf_range(0.6, 2.2), 0.0)
		var tw := crow.create_tween()
		tw.set_parallel(true)
		tw.tween_property(crow, "global_position", dest, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(crow, "rotation_degrees:y", randf_range(-360.0, 360.0), duration)
		tw.tween_property(crow, "scale", Vector3.ONE * 0.12, duration * 0.35).set_delay(duration * 0.65)
		tw.chain().tween_callback(crow.queue_free)

static func spawn_amaterasu_flames(
	parent: Node,
	center: Vector3,
	radius: float = 2.6,
	duration: float = 0.95
) -> void:
	if parent == null:
		return
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = Vector3(center.x, 0.05, center.z)
	spawn_floor_decal(parent, root.global_position, radius * 1.9, "shadow", duration)

	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(0.03, 0.02, 0.05, 0.94)
	fmat.emission_enabled = true
	fmat.emission = Color(0.65, 0.08, 0.85)
	fmat.emission_energy_multiplier = 1.65
	fmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	for i in 10:
		var ang := float(i) * TAU / 10.0 + randf_range(-0.2, 0.2)
		var dist := radius * (0.2 if i < 2 else randf_range(0.35, 0.85))
		var h := randf_range(0.9, 1.85)
		var sp := _make_vfx_mesh()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.02
		cm.bottom_radius = randf_range(0.24, 0.38)
		cm.height = h
		cm.radial_segments = 7
		sp.mesh = cm
		sp.position = Vector3(cos(ang) * dist, h * 0.45, sin(ang) * dist)
		sp.rotation_degrees = Vector3(randf_range(-10.0, 10.0), 0.0, randf_range(-10.0, 10.0))
		sp.material_override = fmat
		root.add_child(sp)

	if DisplayServer.get_name() != "headless":
		spawn_gpu_particles(parent, center + Vector3(0.0, 0.7, 0.0), Color(0.55, 0.12, 0.92), 16, 4.5, duration)

	root.scale = Vector3(1.0, 0.15, 1.0)
	var tw := root.create_tween()
	tw.tween_property(root, "scale", Vector3.ONE, duration * 0.18).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(fmat, "albedo_color:a", 0.0, duration * 0.35).set_delay(duration * 0.45)
	tw.tween_callback(root.queue_free)

static func spawn_dragon_twister(
	parent: Node,
	center: Vector3,
	radius: float = 2.8,
	height: float = 4.6,
	color: Color = Color(0.18, 0.88, 0.96),
	duration: float = 0.65
) -> void:
	if parent == null:
		return
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = Vector3(center.x, 0.1, center.z)
	spawn_tornado_vortex(parent, root.global_position, Vector3.RIGHT, radius, color, duration)

	var b_mats: Array[StandardMaterial3D] = []
	var tiers: Array[MeshInstance3D] = []
	for ti in 5:
		var frac := float(ti) / 4.0
		var rm := _make_vfx_mesh()
		var tm := TorusMesh.new()
		var r_here := radius * (0.45 + frac * 0.75)
		tm.inner_radius = r_here * 0.78
		tm.outer_radius = r_here
		rm.mesh = tm
		rm.position = Vector3(0.0, 0.35 + frac * height, 0.0)
		rm.rotation_degrees = Vector3(randf_range(-14.0, 14.0), float(ti) * 45.0, randf_range(-14.0, 14.0))
		var rmat := _make_mix_glow_mat(color, 0.80, 1.65)
		rm.material_override = rmat
		root.add_child(rm)
		tiers.append(rm)
		b_mats.append(rmat)

	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(root, "rotation_degrees:y", 720.0, duration)
	for j in tiers.size():
		tw.tween_property(tiers[j], "scale", Vector3(1.35, 1.0, 1.35), duration)
		tw.tween_property(b_mats[j], "albedo_color:a", 0.0, duration * 0.45).set_delay(duration * 0.5)
	tw.chain().tween_callback(root.queue_free)

static func spawn_shadow_clone_strike(
	parent: Node,
	origin: Vector3,
	dir: Vector3,
	color: Color = Color(0.28, 0.82, 1.0),
	duration: float = 0.36
) -> void:
	if parent == null:
		return
	var d_n := dir.normalized() if dir.length_squared() > 0.001 else Vector3.RIGHT
	spawn_dust(parent, origin, 5)
	var yaw := atan2(d_n.x, d_n.z)
	for step in 3:
		var pos := origin + Vector3(0.0, 0.9, 0.0) + d_n * (0.7 + float(step) * 1.15)
		spawn_afterimage(parent, pos, 0.34, 1.68, color, yaw, duration * 0.85)
	spawn_punch_thrust(parent, origin + Vector3(0.0, 1.0, 0.0) + d_n * 1.4, d_n, color, 1.35, duration)

static func spawn_glacier_spikes(
	parent: Node,
	origin: Vector3,
	dir: Vector3,
	count: int = 5,
	duration: float = 0.72
) -> void:
	if parent == null:
		return
	var d_n := dir.normalized() if dir.length_squared() > 0.001 else Vector3.RIGHT
	var icemat := StandardMaterial3D.new()
	icemat.albedo_color = Color(0.62, 0.95, 1.0, 0.86)
	icemat.emission_enabled = true
	icemat.emission = Color(0.32, 0.86, 1.0)
	icemat.emission_energy_multiplier = 2.1
	icemat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	icemat.roughness = 0.15

	for i in count:
		var dist := 1.1 + float(i) * 1.05
		var lat := (float(i % 2) * 2.0 - 1.0) * 0.35
		var perp := d_n.cross(Vector3.UP).normalized()
		var pos := Vector3(origin.x, 0.0, origin.z) + d_n * dist + perp * lat
		var h := 1.45 + float(i) * 0.25
		var sp := _make_vfx_mesh()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.03
		cm.bottom_radius = 0.32 + float(i) * 0.03
		cm.height = h
		cm.radial_segments = 6
		sp.mesh = cm
		parent.add_child(sp)
		sp.global_position = pos + Vector3(0.0, h * 0.42, 0.0)
		sp.look_at(sp.global_position + d_n + Vector3(0.0, 0.6, 0.0), Vector3.UP)
		sp.rotate_object_local(Vector3.RIGHT, deg_to_rad(52.0))
		sp.material_override = icemat

		sp.scale = Vector3(1.0, 0.08, 1.0)
		var delay := float(i) * 0.035
		var tw := sp.create_tween()
		tw.tween_property(sp, "scale", Vector3.ONE, 0.14).set_delay(delay).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw.tween_property(sp, "scale", Vector3(0.2, 0.05, 0.2), duration * 0.35).set_delay(duration * 0.45)
		tw.tween_callback(sp.queue_free)

static func spawn_melee_smear(
	parent: Node,
	origin: Vector3,
	dir: Vector3,
	color: Color,
	kind: String = "jab",
	scale_mult: float = 1.0
) -> void:
	if parent == null:
		return
	var d_n := Vector3(dir.x, 0.0, dir.z)
	if d_n.length_squared() < 0.0001:
		d_n = Vector3.FORWARD
	else:
		d_n = d_n.normalized()

	var tip_pos := origin + d_n * (0.95 * scale_mult)
	if kind == "launcher":
		var up_d := (d_n * 0.42 + Vector3.UP).normalized()
		spawn_punch_thrust(parent, origin + d_n * 0.3, up_d, color.lightened(0.22), 1.75 * scale_mult, 0.30)
		spawn_slash_arc(parent, origin + Vector3(0.0, 0.25, 0.0) + d_n * 0.4, d_n, color.lightened(0.15), Vector3(2.7 * scale_mult, 0.30, 1.15), 0.28, 86.0)
		spawn_shockwave_ring(parent, Vector3(origin.x, 0.14, origin.z), color, 0.35, 3.4 * scale_mult, 0.28)
		spawn_shockwave_ring(parent, tip_pos + Vector3(0.0, 0.65, 0.0), color.lightened(0.35), 0.25, 2.6 * scale_mult, 0.28)
	elif kind == "dragon_claw":
		for ang in [-20.0, 0.0, 20.0]:
			var arc_col := color.lightened(0.25) if ang == 0.0 else color
			spawn_slash_arc(parent, tip_pos + Vector3(0.0, 0.08 * ang * 0.05, 0.0), d_n, arc_col, Vector3(3.1 * scale_mult, 0.28, 1.25), 0.28, ang)
		spawn_shockwave_ring(parent, tip_pos, color, 0.30, 3.2 * scale_mult, 0.26)
		spawn_burst(parent, tip_pos + d_n * 0.4, color, 0.30, 2.3 * scale_mult, 0.24)
	elif kind == "hook" or kind == "flurry":
		var tilt := -22.0 if kind == "flurry" else 18.0
		spawn_slash_arc(parent, origin + d_n * 0.45, d_n, color.lightened(0.20), Vector3(2.55 * scale_mult, 0.28, 1.10), 0.26, tilt)
		spawn_punch_thrust(parent, origin + d_n * 0.3, d_n, color, 1.55 * scale_mult, 0.26)
		spawn_shockwave_ring(parent, tip_pos, color.lightened(0.25), 0.22, 2.5 * scale_mult, 0.22)
	else:
		# Sharp jab / straight punch smear with extended cone + crisp arc so unarmed punches read cleanly
		spawn_punch_thrust(parent, origin + d_n * 0.28, d_n, color, 1.48 * scale_mult, 0.24)
		spawn_slash_arc(parent, origin + d_n * 0.48, d_n, color.lightened(0.22), Vector3(2.15 * scale_mult, 0.24, 0.96), 0.22, 12.0)
		spawn_shockwave_ring(parent, tip_pos, color, 0.18, 2.05 * scale_mult, 0.20)


