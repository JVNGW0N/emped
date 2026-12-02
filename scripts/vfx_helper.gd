class_name VfxHelper
extends RefCounted

const SLASH_SHADER := preload("res://shaders/vfx_slash.gdshader")
const ELEMENT_SHADER := preload("res://shaders/vfx_element.gdshader")
const HAKI_SHADER := preload("res://shaders/vfx_haki_lightning.gdshader")
const GROUND_DECAL_SHADER := preload("res://shaders/vfx_ground_decal.gdshader")
const PVE_TELEGRAPH_SHADER := preload("res://shaders/vfx_pve_telegraph.gdshader")
const CEL_SMOKE_SHADER := preload("res://shaders/vfx_cel_smoke.gdshader")
const STARBURST_SHADER := preload("res://shaders/vfx_starburst.gdshader")
const IMPACT_FRAME_SHADER := preload("res://shaders/vfx_impact_frame.gdshader")

const MAX_ACTIVE_VFX := 65

class _VfxPoolJanitor extends Node:
	func _notification(what: int) -> void:
		if what == NOTIFICATION_EXIT_TREE:
			VfxHelper.cleanup_pools(true)
		elif what == NOTIFICATION_PREDELETE:
			VfxHelper.cleanup_pools(false)

static var _slash_ribbon_cache: ArrayMesh = null
static var _helix_ribbon_cache: ArrayMesh = null
static var _spark_streak_cache: CylinderMesh = null
static var _headless_cached: int = -1
static var _unit_sphere_cache: SphereMesh = null
static var _unit_cyl_cache: CylinderMesh = null
static var _unit_cyl_open_cache: CylinderMesh = null
static var _unit_cone_cache: CylinderMesh = null
static var _unit_spike_cache: CylinderMesh = null
static var _unit_torus_cache: TorusMesh = null
static var _unit_torus_thin_cache: TorusMesh = null
static var _unit_hex_prism_cache: CylinderMesh = null
static var _unit_shock_cone_cache: CylinderMesh = null
static var _unit_box_cache: BoxMesh = null
static var _unit_quad_cache: QuadMesh = null
static var _unit_plane_cache: PlaneMesh = null
static var _haki_bolt_caches: Array[ArrayMesh] = []
static var _prim_mesh_cache: Dictionary = {}
static var _static_mat_cache: Dictionary = {}
static var _template_shader_cache: Dictionary = {}
static var _vfx_tex_cache: Dictionary = {}

static var _pool_janitor: _VfxPoolJanitor = null
static var _pool_burst: Array[Dictionary] = []
static var _pool_hit_sparks: Array[Dictionary] = []
static var _pool_ring: Array[Dictionary] = []
static var _pool_slash: Array[Dictionary] = []
static var _pool_dust: Array[Dictionary] = []
static var _pool_afterimage: Array[Dictionary] = []
static var _pool_dash_ghost: Array[Dictionary] = []
static var _pool_telegraph: Array[Dictionary] = []
static var _pool_pve_telegraph: Array[Dictionary] = []
static var _pool_enrage_windup: Array[Dictionary] = []
static var _pool_decal: Array[Dictionary] = []
static var _pool_haki: Array[Dictionary] = []
static var _pool_flame_pillar: Array[Dictionary] = []
static var _pool_punch_thrust: Array[Dictionary] = []
static var _pool_elem_atk: Array[Dictionary] = []
static var _pool_elem_hit: Array[Dictionary] = []
static var _pool_gpu: Array[Dictionary] = []

static var _impact_overlay_layer: CanvasLayer = null
static var _impact_overlay_rect: ColorRect = null
static var _impact_overlay_mat: ShaderMaterial = null
static var _impact_overlay_tween: Tween = null

static func _ensure_pool_janitor(parent: Node) -> void:
	if is_instance_valid(_pool_janitor):
		return
	if parent == null or not is_instance_valid(parent):
		return
	var tree := parent.get_tree()
	if tree == null or tree.root == null:
		return
	_pool_janitor = _VfxPoolJanitor.new()
	_pool_janitor.name = "_VfxPoolJanitor"
	tree.root.add_child(_pool_janitor)

static func _free_pool_list(pool: Array[Dictionary], key: String) -> void:
	for entry in pool:
		var n: Node = entry.get(key, null)
		if is_instance_valid(n) and n.get_parent() == null:
			n.free()
	pool.clear()

static func cleanup_pools(from_tree_exit: bool = false) -> void:
	_free_pool_list(_pool_burst, "outer")
	_free_pool_list(_pool_hit_sparks, "root")
	_free_pool_list(_pool_ring, "mi")
	_free_pool_list(_pool_slash, "root")
	_free_pool_list(_pool_dust, "puff")
	_free_pool_list(_pool_afterimage, "mi")
	_free_pool_list(_pool_dash_ghost, "root")
	_free_pool_list(_pool_telegraph, "mi")
	_free_pool_list(_pool_pve_telegraph, "root")
	_free_pool_list(_pool_enrage_windup, "root")
	_free_pool_list(_pool_decal, "mi")
	_free_pool_list(_pool_haki, "root")
	_free_pool_list(_pool_flame_pillar, "root")
	_free_pool_list(_pool_punch_thrust, "root")
	_free_pool_list(_pool_elem_atk, "root")
	_free_pool_list(_pool_elem_hit, "root")
	_free_pool_list(_pool_gpu, "p")
	if _impact_overlay_tween != null and _impact_overlay_tween.is_valid():
		_impact_overlay_tween.kill()
	_impact_overlay_tween = null
	if is_instance_valid(_impact_overlay_layer):
		var op := _impact_overlay_layer.get_parent()
		if op == null:
			_impact_overlay_layer.free()
		elif not from_tree_exit:
			op.remove_child(_impact_overlay_layer)
			_impact_overlay_layer.free()
	_impact_overlay_layer = null
	_impact_overlay_rect = null
	_impact_overlay_mat = null
	_pool_janitor = null

static func recycle_children(parent: Node) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	for ch in parent.get_children():
		parent.remove_child(ch)
		ch.queue_free()

static func _recycle_entry(node: Node, pool: Array[Dictionary], entry: Dictionary, max_pool: int = 24) -> void:
	if not is_instance_valid(node) or node.is_queued_for_deletion():
		return
	var p := node.get_parent()
	if p != null:
		p.remove_child(node)
	if pool.size() < max_pool:
		pool.append(entry)
	else:
		node.queue_free()

static func _try_get_vfx_tex(path: String) -> Texture2D:
	if _vfx_tex_cache.has(path):
		return _vfx_tex_cache[path] as Texture2D
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		var res := ResourceLoader.load(path)
		if res is Texture2D:
			tex = res as Texture2D
	elif FileAccess.file_exists(path):
		var img := Image.load_from_file(path)
		if img != null:
			if not img.has_mipmaps():
				img.generate_mipmaps()
			tex = ImageTexture.create_from_image(img)
	_vfx_tex_cache[path] = tex
	return tex

static func _bind_optional_vfx_tex(mat: ShaderMaterial, candidates: PackedStringArray) -> void:
	if mat == null:
		return
	for p in candidates:
		var tex := _try_get_vfx_tex(p)
		if tex != null:
			mat.set_shader_parameter("vfx_tex", tex)
			mat.set_shader_parameter("use_vfx_tex", 1.0)
			return
	mat.set_shader_parameter("use_vfx_tex", 0.0)

static func prewarm(parent: Node) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	_ensure_pool_janitor(parent)
	var _s := _get_unit_sphere()
	var _c := _get_unit_cyl()
	var _co := _get_unit_cyl_open()
	var _cn := _get_unit_cone()
	var _ss := _get_spark_streak_mesh()
	var _sp := _get_unit_spike()
	var _t := _get_unit_torus()
	var _tt := _get_unit_torus_thin()
	var _hp := _get_unit_hex_prism()
	var _sc := _get_unit_shock_cone()
	var _b := _get_unit_box()
	var _q := _get_unit_quad()
	var _pl := _get_unit_plane()
	var _sr := _get_slash_ribbon_mesh()
	var _hr := _get_helix_ribbon_mesh()
	for bi in 6:
		var _hb := _get_haki_bolt_mesh(bi)
	for _k in 12:
		if _pool_burst.size() < 12:
			_pool_burst.append(_create_burst_entry())
		if _pool_hit_sparks.size() < 12:
			_pool_hit_sparks.append(_create_hit_sparks_entry())
		if _pool_slash.size() < 12:
			_pool_slash.append(_create_slash_entry())
		if _pool_ring.size() < 12:
			_pool_ring.append(_create_ring_entry())
	for _k in 6:
		if _pool_dust.size() < 6:
			_pool_dust.append(_create_dust_entry())
		if _pool_afterimage.size() < 6:
			_pool_afterimage.append(_create_afterimage_entry())
		if _pool_dash_ghost.size() < 6:
			_pool_dash_ghost.append(_create_dash_ghost_entry())
	for _k in 4:
		if _pool_telegraph.size() < 4:
			_pool_telegraph.append(_create_telegraph_entry())
		if _pool_pve_telegraph.size() < 4:
			_pool_pve_telegraph.append(_create_pve_telegraph_entry())
		if _pool_decal.size() < 4:
			_pool_decal.append(_create_decal_entry())
		if _pool_haki.size() < 4:
			_pool_haki.append(_create_haki_entry())
		if _pool_punch_thrust.size() < 4:
			_pool_punch_thrust.append(_create_punch_thrust_entry())
	for _k in 8:
		if _pool_elem_atk.size() < 8:
			_pool_elem_atk.append(_create_elem_atk_entry())
		if _pool_elem_hit.size() < 8:
			_pool_elem_hit.append(_create_elem_hit_entry())
	for _k in 3:
		if _pool_flame_pillar.size() < 3:
			_pool_flame_pillar.append(_create_flame_pillar_entry())
	for _k in 2:
		if _pool_enrage_windup.size() < 2:
			_pool_enrage_windup.append(_create_enrage_windup_entry())

static func _get_cached_sphere(rad: float, height: float, radial_segs: int = 12, rings: int = 6) -> SphereMesh:
	var key := "s:%.3f:%.3f:%d:%d" % [rad, height, radial_segs, rings]
	var sm: SphereMesh = _prim_mesh_cache.get(key, null)
	if sm == null:
		sm = SphereMesh.new()
		sm.radius = rad
		sm.height = height
		sm.radial_segments = radial_segs
		sm.rings = rings
		_prim_mesh_cache[key] = sm
	return sm

static func _get_cached_capsule(rad: float, height: float) -> CapsuleMesh:
	var key := "c:%.3f:%.3f" % [rad, height]
	var cm: CapsuleMesh = _prim_mesh_cache.get(key, null)
	if cm == null:
		cm = CapsuleMesh.new()
		cm.radius = rad
		cm.height = height
		cm.radial_segments = 12
		cm.rings = 4
		_prim_mesh_cache[key] = cm
	return cm

static func _get_cached_cyl(top_r: float, bot_r: float, height: float, radial_segs: int = 12, cap_top: bool = true, cap_bot: bool = true) -> CylinderMesh:
	var key := "y:%.3f:%.3f:%.3f:%d:%d:%d" % [top_r, bot_r, height, radial_segs, int(cap_top), int(cap_bot)]
	var cm: CylinderMesh = _prim_mesh_cache.get(key, null)
	if cm == null:
		cm = CylinderMesh.new()
		cm.top_radius = top_r
		cm.bottom_radius = bot_r
		cm.height = height
		cm.radial_segments = radial_segs
		cm.cap_top = cap_top
		cm.cap_bottom = cap_bot
		_prim_mesh_cache[key] = cm
	return cm

static func _get_cached_torus(inner_r: float, outer_r: float, rings: int = 16, ring_segs: int = 8) -> TorusMesh:
	var key := "t:%.3f:%.3f:%d:%d" % [inner_r, outer_r, rings, ring_segs]
	var tm: TorusMesh = _prim_mesh_cache.get(key, null)
	if tm == null:
		tm = TorusMesh.new()
		tm.inner_radius = inner_r
		tm.outer_radius = outer_r
		tm.rings = rings
		tm.ring_segments = ring_segs
		_prim_mesh_cache[key] = tm
	return tm

static func _get_cached_box(sz: Vector3) -> BoxMesh:
	var key := "b:%.3f:%.3f:%.3f" % [sz.x, sz.y, sz.z]
	var bm: BoxMesh = _prim_mesh_cache.get(key, null)
	if bm == null:
		bm = BoxMesh.new()
		bm.size = sz
		_prim_mesh_cache[key] = bm
	return bm

static func _get_unit_cyl_open() -> CylinderMesh:
	if _unit_cyl_open_cache == null:
		var cm := CylinderMesh.new()
		cm.top_radius = 1.0
		cm.bottom_radius = 1.0
		cm.height = 1.0
		cm.radial_segments = 14
		cm.cap_top = false
		cm.cap_bottom = false
		_unit_cyl_open_cache = cm
	return _unit_cyl_open_cache

static func _get_unit_spike() -> CylinderMesh:
	if _unit_spike_cache == null:
		var cm := CylinderMesh.new()
		cm.top_radius = 0.04
		cm.bottom_radius = 0.50
		cm.height = 1.0
		cm.radial_segments = 6
		_unit_spike_cache = cm
	return _unit_spike_cache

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
		cm.top_radius = 0.004
		cm.bottom_radius = 0.032
		cm.height = 1.0
		cm.radial_segments = 5
		_unit_cone_cache = cm
	return _unit_cone_cache

static func _get_spark_streak_mesh() -> CylinderMesh:
	if _spark_streak_cache == null:
		var cm := CylinderMesh.new()
		cm.top_radius = 0.0025
		cm.bottom_radius = 0.016
		cm.height = 1.0
		cm.radial_segments = 4
		cm.cap_top = false
		cm.cap_bottom = false
		_spark_streak_cache = cm
	return _spark_streak_cache

static func _get_unit_torus() -> TorusMesh:
	if _unit_torus_cache == null:
		var tm := TorusMesh.new()
		tm.inner_radius = 0.78
		tm.outer_radius = 1.0
		tm.rings = 18
		tm.ring_segments = 8
		_unit_torus_cache = tm
	return _unit_torus_cache

static func _get_unit_torus_thin() -> TorusMesh:
	if _unit_torus_thin_cache == null:
		var tm := TorusMesh.new()
		tm.inner_radius = 0.92
		tm.outer_radius = 1.0
		tm.rings = 20
		tm.ring_segments = 6
		_unit_torus_thin_cache = tm
	return _unit_torus_thin_cache

static func _get_unit_hex_prism() -> CylinderMesh:
	if _unit_hex_prism_cache == null:
		var cm := CylinderMesh.new()
		cm.top_radius = 0.06
		cm.bottom_radius = 0.24
		cm.height = 1.0
		cm.radial_segments = 6
		_unit_hex_prism_cache = cm
	return _unit_hex_prism_cache

static func _get_unit_shock_cone() -> CylinderMesh:
	if _unit_shock_cone_cache == null:
		var cm := CylinderMesh.new()
		cm.top_radius = 0.03
		cm.bottom_radius = 0.88
		cm.height = 1.0
		cm.radial_segments = 14
		cm.cap_top = false
		cm.cap_bottom = false
		_unit_shock_cone_cache = cm
	return _unit_shock_cone_cache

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
		for _v in 6:
			var pts: Array[Vector3] = []
			var segs := 12
			for s in segs + 1:
				var t := float(s) / float(segs)
				# Arc outward from perimeter (0.28..1.0) so inner character remains visible!
				var r_x := lerpf(0.24, 1.0, t)
				var arc_y := sin(t * PI) * (0.72 + rng.randf_range(-0.18, 0.28))
				var zig := (1.0 if s % 2 == 0 else -1.0) * rng.randf_range(0.06, 0.16) * sin(t * PI)
				pts.append(Vector3(r_x, arc_y, zig))
			# Ultra-slender half_width so even at 4x scale bolts stay razor-sharp!
			_haki_bolt_caches.append(_build_crossed_ribbon_mesh(pts, rng.randf_range(0.015, 0.022)))
	return _haki_bolt_caches[posmod(variant_idx, _haki_bolt_caches.size())]

static func _get_slash_ribbon_mesh() -> ArrayMesh:
	if _slash_ribbon_cache != null:
		return _slash_ribbon_cache
	# Sleek 28-segment crescent blade ribbon with razor-tapered horns and clean UVs
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 28
	var inner_r := 0.56
	var outer_r := 1.34
	for i in segs:
		var t0 := float(i) / float(segs)
		var t1 := float(i + 1) / float(segs)
		var a0 := lerpf(-PI * 0.56, PI * 0.56, t0)
		var a1 := lerpf(-PI * 0.56, PI * 0.56, t1)
		var pinch0 := pow(sin(t0 * PI), 0.78)
		var pinch1 := pow(sin(t1 * PI), 0.78)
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

static func _get_helix_ribbon_mesh() -> ArrayMesh:
	if _helix_ribbon_cache != null:
		return _helix_ribbon_cache
	# Rising open spiral ribbon around unit radius (keeps inner center completely unobstructed!)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 28
	var turns := 1.45
	for i in segs:
		var t0 := float(i) / float(segs)
		var t1 := float(i + 1) / float(segs)
		var ang0 := t0 * TAU * turns
		var ang1 := t1 * TAU * turns
		var rad0 := lerpf(0.88, 1.24, t0)
		var rad1 := lerpf(0.88, 1.24, t1)
		var half_h0 := sin(t0 * PI) * 0.16 + 0.02
		var half_h1 := sin(t1 * PI) * 0.16 + 0.02

		var c0 := Vector3(cos(ang0) * rad0, t0, sin(ang0) * rad0)
		var c1 := Vector3(cos(ang1) * rad1, t1, sin(ang1) * rad1)
		var p0_lo := c0 + Vector3(0.0, -half_h0, 0.0)
		var p0_hi := c0 + Vector3(0.0, half_h0, 0.0)
		var p1_lo := c1 + Vector3(0.0, -half_h1, 0.0)
		var p1_hi := c1 + Vector3(0.0, half_h1, 0.0)

		st.set_uv(Vector2(t0, 0.0)); st.add_vertex(p0_lo)
		st.set_uv(Vector2(t0, 1.0)); st.add_vertex(p0_hi)
		st.set_uv(Vector2(t1, 1.0)); st.add_vertex(p1_hi)

		st.set_uv(Vector2(t0, 0.0)); st.add_vertex(p0_lo)
		st.set_uv(Vector2(t1, 1.0)); st.add_vertex(p1_hi)
		st.set_uv(Vector2(t1, 0.0)); st.add_vertex(p1_lo)
	st.generate_normals()
	_helix_ribbon_cache = st.commit()
	return _helix_ribbon_cache

static func _make_element_mat(primary: Color, secondary: Color, intensity: float = 1.22, wobble: float = 0.07, speed: float = 3.5, base_alpha: float = 0.86) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = ELEMENT_SHADER
	m.set_shader_parameter("primary_color", primary)
	m.set_shader_parameter("secondary_color", secondary)
	m.set_shader_parameter("intensity", minf(intensity, 1.26))
	m.set_shader_parameter("wobble", wobble)
	m.set_shader_parameter("speed", speed)
	m.set_shader_parameter("dissolve", 0.0)
	m.set_shader_parameter("base_alpha", base_alpha)
	m.set_shader_parameter("ribbon_fade", 0.0)
	_bind_optional_vfx_tex(m, PackedStringArray([
		"res://assets/textures/vfx/flame_wisps_noise.png",
		"res://assets/textures/vfx/element_noise.png",
	]))
	return m

static func _make_cel_smoke_mat(
	lit_col: Color = Color(0.86, 0.83, 0.78),
	shadow_col: Color = Color(0.50, 0.49, 0.54),
	rim_col: Color = Color(0.92, 0.90, 0.86),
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
	m.set_shader_parameter("use_vfx_tex", 0.0)
	return m

static func _make_starburst_mat(primary: Color, intensity: float = 1.22, spin_angle: float = 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = STARBURST_SHADER
	m.set_shader_parameter("primary_color", primary)
	m.set_shader_parameter("intensity", minf(intensity, 1.28))
	m.set_shader_parameter("progress", 0.0)
	m.set_shader_parameter("spin_angle", spin_angle)
	_bind_optional_vfx_tex(m, PackedStringArray([
		"res://assets/textures/vfx/hit_spark_flare.png",
		"res://assets/textures/vfx/starburst.png",
	]))
	return m

static func _make_haki_mat(
	core_col: Color = Color(0.02, 0.0, 0.03),
	rim_col: Color = Color(0.86, 0.22, 0.34),
	rim_intensity: float = 1.32,
	crackle_fps: float = 24.0
) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = HAKI_SHADER
	m.set_shader_parameter("core_color", core_col)
	m.set_shader_parameter("rim_color", rim_col)
	m.set_shader_parameter("rim_intensity", minf(rim_intensity, 1.38))
	m.set_shader_parameter("progress", 0.0)
	m.set_shader_parameter("seed", randf_range(0.0, 99.0))
	m.set_shader_parameter("crackle_fps", crackle_fps)
	_bind_optional_vfx_tex(m, PackedStringArray([
		"res://assets/textures/vfx/lightning_ink_bolt.png",
		"res://assets/textures/vfx/haki_lightning.png",
	]))
	return m

static func _make_ground_decal_mat(mode: int, primary: Color, secondary: Color, intensity: float = 1.26) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = GROUND_DECAL_SHADER
	m.set_shader_parameter("decal_mode", mode)
	m.set_shader_parameter("primary_color", primary)
	m.set_shader_parameter("secondary_color", secondary)
	m.set_shader_parameter("progress", 0.0)
	m.set_shader_parameter("fade", 1.0)
	m.set_shader_parameter("intensity", minf(intensity, 1.32))
	_bind_optional_vfx_tex(m, PackedStringArray([
		"res://assets/textures/vfx/ground_crack_decal.png",
		"res://assets/textures/vfx/ground_crack.png",
	]))
	return m

static func _build_crossed_ribbon_mesh(points: Array[Vector3], half_width: float) -> ArrayMesh:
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

static func _make_add_mat(color: Color, alpha: float = 0.62, energy: float = 1.22) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color.r, color.g, color.b, clampf(alpha, 0.0, 0.62))
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = minf(energy, 1.24)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat

static func _make_mix_glow_mat(color: Color, alpha: float = 0.80, energy: float = 1.20) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color.r, color.g, color.b, clampf(alpha, 0.0, 0.90))
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = clampf(energy, 0.35, 1.26)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat

static func _create_burst_entry() -> Dictionary:
	var mat := _make_mix_glow_mat(Color.WHITE, 0.50, 1.45)
	var outer := _make_vfx_mesh(_get_unit_sphere(), mat)
	var cmat := _make_add_mat(Color.WHITE, 0.76, 1.75)
	var core := _make_vfx_mesh(_get_unit_sphere(), cmat)
	core.scale = Vector3.ONE * 0.36
	outer.add_child(core)
	return { "outer": outer, "core": core, "mat": mat, "cmat": cmat }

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
	_ensure_pool_janitor(parent)
	var entry: Dictionary = _pool_burst.pop_back() if not _pool_burst.is_empty() else _create_burst_entry()
	var outer: MeshInstance3D = entry["outer"]
	var mat: StandardMaterial3D = entry["mat"]
	var cmat: StandardMaterial3D = entry["cmat"]

	mat.albedo_color = Color(color.r, color.g, color.b, 0.48)
	mat.emission = color
	var cc := color.lightened(0.42)
	cmat.albedo_color = Color(cc.r, cc.g, cc.b, 0.74)
	cmat.emission = cc

	parent.add_child(outer)
	outer.global_position = world_pos
	outer.scale = Vector3.ONE * start_radius

	var tw := outer.create_tween()
	tw.set_parallel(true)
	tw.tween_property(outer, "scale", Vector3.ONE * (start_radius * end_scale * 0.84), duration).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, duration)
	tw.tween_property(cmat, "albedo_color:a", 0.0, duration * 0.45)
	tw.chain().tween_callback(Callable(VfxHelper, "_recycle_entry").bind(outer, _pool_burst, entry, 28))

	if not _is_headless():
		spawn_gpu_particles(parent, world_pos, color, 5 if end_scale >= 2.8 else 3, 5.0, duration + 0.14, 0.075)

static func _create_gpu_entry() -> Dictionary:
	var p := GPUParticles3D.new()
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.one_shot = true
	p.explosiveness = 0.92
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0.0, 0.5, 0.0)
	pm.spread = 180.0
	pm.gravity = Vector3(0.0, -9.8, 0.0)
	pm.damping_min = 3.2
	pm.damping_max = 6.0
	p.process_material = pm
	var mat := _make_mix_glow_mat(Color.WHITE, 0.88, 1.65)
	p.material_override = mat
	p.draw_pass_1 = _get_unit_box()
	return { "p": p, "pm": pm, "mat": mat }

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
	_ensure_pool_janitor(parent)
	var entry: Dictionary = _pool_gpu.pop_back() if not _pool_gpu.is_empty() else _create_gpu_entry()
	var p: GPUParticles3D = entry["p"]
	var pm: ParticleProcessMaterial = entry["pm"]
	var mat: StandardMaterial3D = entry["mat"]

	p.amount = clampi(amount, 1, 8)
	p.lifetime = minf(lifetime, 0.45)
	pm.initial_velocity_min = speed * 0.55
	pm.initial_velocity_max = speed * 1.15
	pm.scale_min = particle_size * 0.48
	pm.scale_max = particle_size * 0.95
	pm.color = color
	var mc := color.lightened(0.18)
	mat.albedo_color = Color(mc.r, mc.g, mc.b, 0.88)
	mat.emission = mc

	parent.add_child(p)
	p.global_position = world_pos
	p.restart()
	p.emitting = true

	var tw := p.create_tween()
	tw.tween_interval(lifetime + 0.15)
	tw.tween_callback(Callable(VfxHelper, "_recycle_entry").bind(p, _pool_gpu, entry, 18))

static func _create_hit_sparks_entry() -> Dictionary:
	var root := Node3D.new()
	var smat := _make_starburst_mat(Color.WHITE, 1.24, 0.0)
	var star := _make_vfx_mesh(_get_unit_quad(), smat)
	root.add_child(star)
	var smat2 := _make_starburst_mat(Color.WHITE, 1.16, 0.0)
	var star2 := _make_vfx_mesh(_get_unit_quad(), smat2)
	root.add_child(star2)
	var mat_even := _make_mix_glow_mat(Color.WHITE, 0.88, 1.26)
	var mat_odd := _make_mix_glow_mat(Color.WHITE, 0.86, 1.20)
	var sparks: Array[Node3D] = []
	var spark_meshes: Array[MeshInstance3D] = []
	var streak_mesh := _get_spark_streak_mesh()
	for i in 7:
		var piv := Node3D.new()
		var sp := _make_vfx_mesh(streak_mesh, mat_even if (i % 2 == 0) else mat_odd)
		sp.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		piv.add_child(sp)
		root.add_child(piv)
		sparks.append(piv)
		spark_meshes.append(sp)
	return {
		"root": root,
		"star": star,
		"smat": smat,
		"star2": star2,
		"smat2": smat2,
		"mat_even": mat_even,
		"mat_odd": mat_odd,
		"sparks": sparks,
		"spark_meshes": spark_meshes,
		"dirs": [],
		"dists": PackedFloat32Array(),
		"has_star2": false,
		"star1_start": 0.28,
		"star1_end": 0.96,
		"star2_start": 0.22,
		"star2_end": 0.68,
		"spin0": 0.0,
		"spark_count": 7,
	}

static func _tick_hit_sparks(v: float, entry: Dictionary) -> void:
	var star: MeshInstance3D = entry["star"]
	var smat: ShaderMaterial = entry["smat"]
	var t_pop1 := clampf(v / 0.30, 0.0, 1.0)
	var ease1 := 1.0 - pow(1.0 - t_pop1, 2.4)
	star.scale = Vector3.ONE * lerpf(float(entry["star1_start"]), float(entry["star1_end"]), ease1)
	smat.set_shader_parameter("progress", v)
	smat.set_shader_parameter("spin_angle", float(entry["spin0"]) + v * 0.25)
	if bool(entry["has_star2"]):
		var star2: MeshInstance3D = entry["star2"]
		var smat2: ShaderMaterial = entry["smat2"]
		var t_pop2 := clampf(v / 0.38, 0.0, 1.0)
		var ease2 := 1.0 - pow(1.0 - t_pop2, 3.0)
		star2.scale = Vector3.ONE * lerpf(float(entry["star2_start"]), float(entry["star2_end"]), ease2)
		smat2.set_shader_parameter("progress", clampf(v / 0.78, 0.0, 1.0))
	var ease_spk := 1.0 - pow(1.0 - v, 3.2)
	var cross_w := lerpf(0.85, 0.12, v)
	var len_z := lerpf(1.15, 0.24, v)
	var spk_scl := Vector3(cross_w, cross_w, len_z)
	var sparks: Array = entry["sparks"]
	var dirs: Array = entry["dirs"]
	var dists: PackedFloat32Array = entry["dists"]
	var cnt := int(entry["spark_count"])
	for i in cnt:
		var piv: Node3D = sparks[i]
		piv.position = (dirs[i] as Vector3) * (dists[i] * ease_spk)
		piv.scale = spk_scl
	var a_val := lerpf(0.94, 0.0, clampf((v - 0.12) / 0.88, 0.0, 1.0))
	(entry["mat_even"] as StandardMaterial3D).albedo_color.a = a_val
	(entry["mat_odd"] as StandardMaterial3D).albedo_color.a = a_val

static func spawn_hit_sparks(
	parent: Node,
	world_pos: Vector3,
	color: Color,
	count: int = 10,
	spread: float = 2.4,
	duration: float = 0.22,
	hit_dir: Vector3 = Vector3.ZERO
) -> void:
	if parent == null:
		return
	_ensure_pool_janitor(parent)
	var entry: Dictionary = _pool_hit_sparks.pop_back() if not _pool_hit_sparks.is_empty() else _create_hit_sparks_entry()
	var root: Node3D = entry["root"]
	var star: MeshInstance3D = entry["star"]
	var smat: ShaderMaterial = entry["smat"]
	var star2: MeshInstance3D = entry["star2"]
	var smat2: ShaderMaterial = entry["smat2"]
	var mat_even: StandardMaterial3D = entry["mat_even"]
	var mat_odd: StandardMaterial3D = entry["mat_odd"]
	var sparks: Array = entry["sparks"]
	var spark_meshes: Array = entry["spark_meshes"]

	# Compact razor cross-lens flare (no giant 8-petal daisy!)
	var flare_size := clampf(spread * 0.34, 0.56, 1.18)
	var has_dir := hit_dir.length_squared() > 0.0001
	var spin0 := atan2(hit_dir.y, hit_dir.x) if has_dir else randf_range(-PI, PI)
	entry["spin0"] = spin0
	entry["star1_start"] = 0.28 * flare_size
	entry["star1_end"] = 0.96 * flare_size
	star.scale = Vector3.ONE * float(entry["star1_start"])
	smat.set_shader_parameter("primary_color", color)
	smat.set_shader_parameter("progress", 0.0)
	smat.set_shader_parameter("spin_angle", spin0)

	var use_star2 := (count >= 9)
	entry["has_star2"] = use_star2
	star2.visible = use_star2
	if use_star2:
		entry["star2_start"] = 0.22 * flare_size * 0.72
		entry["star2_end"] = 0.78 * flare_size * 0.72
		star2.scale = Vector3.ONE * float(entry["star2_start"])
		smat2.set_shader_parameter("primary_color", color.lightened(0.28))
		smat2.set_shader_parameter("progress", 0.0)
		smat2.set_shader_parameter("spin_angle", spin0 + 0.58)

	var ce := color.lightened(0.30)
	mat_even.albedo_color = Color(ce.r, ce.g, ce.b, 0.88)
	mat_even.emission = ce
	mat_odd.albedo_color = Color(color.r, color.g, color.b, 0.86)
	mat_odd.emission = color

	var spark_count := mini(count, 7)
	if parent.get_child_count() >= MAX_ACTIVE_VFX:
		spark_count = mini(spark_count, 3)
	entry["spark_count"] = spark_count

	var dirs: Array = []
	var dists := PackedFloat32Array()
	var hd := hit_dir.normalized() if has_dir else Vector3.FORWARD
	var basis_up := Vector3.UP if absf(hd.y) < 0.92 else Vector3.RIGHT
	var tangent := hd.cross(basis_up).normalized()
	var bitangent := hd.cross(tangent).normalized()
	parent.add_child(root)
	root.global_position = world_pos
	for i in 7:
		var piv: Node3D = sparks[i]
		if i >= spark_count:
			piv.visible = false
			continue
		piv.visible = true
		piv.position = Vector3.ZERO
		piv.scale = Vector3.ONE
		var sm: MeshInstance3D = spark_meshes[i]
		# Elongated needle spark streaks along flight path
		sm.scale = Vector3(0.68, randf_range(0.72, 1.38), 0.68)
		var angle := (TAU * float(i) / float(maxi(1, spark_count))) + randf_range(-0.24, 0.24)
		var dir: Vector3
		if has_dir:
			var radial := tangent * cos(angle) + bitangent * sin(angle)
			if i % 3 != 0:
				dir = (hd * randf_range(0.78, 1.45) + radial * randf_range(0.32, 0.72)).normalized()
			else:
				dir = (radial * randf_range(0.75, 1.05) + hd * randf_range(-0.15, 0.25)).normalized()
		else:
			var elev := randf_range(-0.30, 0.65)
			dir = Vector3(cos(angle), elev, sin(angle)).normalized()
		var up := Vector3.UP if absf(dir.y) < 0.92 else Vector3.RIGHT
		piv.look_at(world_pos + dir, up)
		dirs.append(dir)
		dists.append(randf_range(spread * 0.72, spread * 1.32))
	entry["dirs"] = dirs
	entry["dists"] = dists

	var tot_dur := maxf(duration, maxf(0.14, duration * 0.84))
	var tw := root.create_tween()
	tw.tween_method(Callable(VfxHelper, "_tick_hit_sparks").bind(entry), 0.0, 1.0, tot_dur)
	tw.tween_callback(Callable(VfxHelper, "_recycle_entry").bind(root, _pool_hit_sparks, entry, 28))

static func _create_ring_entry() -> Dictionary:
	var mat := _make_mix_glow_mat(Color.WHITE, 0.64, 1.55)
	var mi := _make_vfx_mesh(_get_cached_torus(0.88, 1.0, 20, 6), mat)
	return { "mi": mi, "mat": mat }

static func spawn_shockwave_ring(
	parent: Node,
	world_pos: Vector3,
	color: Color,
	start_radius: float = 0.45,
	end_scale: float = 4.2,
	duration: float = 0.26,
	hit_dir: Vector3 = Vector3.UP
) -> void:
	if not _can_spawn_vfx(parent):
		return
	_ensure_pool_janitor(parent)
	var entry: Dictionary = _pool_ring.pop_back() if not _pool_ring.is_empty() else _create_ring_entry()
	var mi: MeshInstance3D = entry["mi"]
	var mat: StandardMaterial3D = entry["mat"]

	mat.albedo_color = Color(color.r, color.g, color.b, 0.64)
	mat.emission = color

	parent.add_child(mi)
	mi.global_position = world_pos
	var n := hit_dir.normalized() if hit_dir.length_squared() > 0.0001 else Vector3.UP
	if n.dot(Vector3.UP) > 0.995:
		mi.basis = Basis.IDENTITY
	elif n.dot(Vector3.UP) < -0.995:
		mi.basis = Basis(Vector3.RIGHT, PI)
	else:
		mi.basis = Basis(Quaternion(Vector3.UP, n))
	mi.scale = Vector3(start_radius, start_radius * 0.28, start_radius)

	var tw := mi.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(start_radius * end_scale, start_radius * 0.09, start_radius * end_scale), duration).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, duration)
	tw.chain().tween_callback(Callable(VfxHelper, "_recycle_entry").bind(mi, _pool_ring, entry, 24))

static func spawn_shockwave_ring_exact(
	parent: Node,
	world_pos: Vector3,
	color: Color,
	target_radius: float = 2.5,
	duration: float = 0.26,
	hit_dir: Vector3 = Vector3.UP,
	start_ratio: float = 0.22
) -> void:
	var t_r := maxf(0.35, target_radius)
	var sr := clampf(start_ratio, 0.08, 0.75)
	spawn_shockwave_ring(parent, world_pos, color, t_r * sr, 1.0 / sr, duration, hit_dir)

static func spawn_slash_arc_exact(
	parent: Node,
	hit_center: Vector3,
	facing_dir: Vector3,
	color: Color,
	target_radius: float = 2.0,
	duration: float = 0.20,
	tilt_deg: float = 14.0,
	element_id: String = "martial_impact"
) -> void:
	# _get_slash_ribbon_mesh outer_r == 1.34; target_end_scale = target_radius / 1.34
	if not _can_spawn_vfx(parent):
		return
	_ensure_pool_janitor(parent)
	var entry: Dictionary = _pool_slash.pop_back() if not _pool_slash.is_empty() else _create_slash_entry()
	var root: Node3D = entry["root"]
	var arc: MeshInstance3D = entry["arc"]
	var smat: ShaderMaterial = entry["smat"]
	var arc2: MeshInstance3D = entry["arc2"]
	var smat2: ShaderMaterial = entry["smat2"]

	var pal := get_element_palette(element_id, color)
	var pri: Color = pal["primary"]
	var sec: Color = pal["secondary"]
	var core: Color = pal["core"]
	var ink: Color = pal["ink"]
	var pat := float(pal["pattern_mode"])

	parent.add_child(root)
	root.global_position = hit_center
	root.rotation = Vector3.ZERO
	root.scale = Vector3.ONE
	var flat_dir := Vector3(facing_dir.x, 0.0, facing_dir.z)
	if flat_dir.length_squared() > 0.001:
		root.look_at(hit_center + flat_dir.normalized(), Vector3.UP)
	root.rotate_object_local(Vector3.FORWARD, deg_to_rad(tilt_deg))

	smat.set_shader_parameter("core_color", core)
	smat.set_shader_parameter("edge_color", Color(pri.r, pri.g, pri.b, 1.0))
	smat.set_shader_parameter("secondary_color", sec)
	smat.set_shader_parameter("use_secondary", 1.0 if pat > 0.5 else 0.0)
	smat.set_shader_parameter("pattern_mode", pat)
	smat.set_shader_parameter("ink_color", ink)
	smat.set_shader_parameter("intensity", 1.20)
	smat.set_shader_parameter("progress", 0.0)

	smat2.set_shader_parameter("core_color", pri.lerp(core, 0.40))
	smat2.set_shader_parameter("edge_color", sec)
	smat2.set_shader_parameter("secondary_color", ink)
	smat2.set_shader_parameter("use_secondary", 1.0)
	smat2.set_shader_parameter("pattern_mode", pat)
	smat2.set_shader_parameter("ink_color", ink)
	smat2.set_shader_parameter("intensity", 1.10)
	smat2.set_shader_parameter("progress", 0.0)

	var end_s := maxf(0.32, target_radius / 1.34)
	arc.scale = Vector3(end_s * 0.48, 1.0, end_s * 0.48)
	arc.rotation_degrees = Vector3(0.0, -56.0, 0.0)
	arc2.scale = Vector3(end_s * 0.42, 1.0, end_s * 0.42)
	arc2.rotation_degrees = Vector3(0.0, -70.0, 5.0)

	var dur := maxf(0.10, duration)
	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(arc, "scale", Vector3(end_s, 1.0, end_s), dur).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(arc, "rotation_degrees:y", 64.0, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(arc2, "scale", Vector3(end_s * 0.90, 1.0, end_s * 0.90), dur).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(arc2, "rotation_degrees:y", 48.0, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(v: float) -> void:
		smat.set_shader_parameter("progress", v)
		smat2.set_shader_parameter("progress", clampf(v * 1.15, 0.0, 1.0))
	, 0.0, 1.0, dur)
	tw.chain().tween_callback(Callable(VfxHelper, "_recycle_entry").bind(root, _pool_slash, entry, 28))

static func spawn_directional_impact(
	parent: Node,
	hit_pos: Vector3,
	hit_dir: Vector3,
	color: Color,
	is_heavy: bool = false,
	is_guard_broken: bool = false
) -> void:
	if parent == null:
		return
	var hd := hit_dir.normalized() if hit_dir.length_squared() > 0.0001 else Vector3.FORWARD
	var col := Color(1.0, 0.78, 0.22) if is_guard_broken else (color.lightened(0.28) if is_heavy else color)
	var cnt := 12 if is_guard_broken else (9 if is_heavy else 6)
	var spread := 3.1 if is_guard_broken else (2.5 if is_heavy else 1.85)
	spawn_hit_sparks(parent, hit_pos, col, cnt, spread, 0.22 if is_heavy else 0.17, hd)
	if is_heavy or is_guard_broken:
		spawn_shockwave_ring(parent, hit_pos, col, 0.38 if is_guard_broken else 0.30, 3.6 if is_guard_broken else 2.8, 0.22, hd)

static func _create_dust_entry() -> Dictionary:
	var mat := _make_cel_smoke_mat(Color(0.78, 0.74, 0.68), Color(0.44, 0.43, 0.48), Color(0.84, 0.81, 0.76), 0.06)
	var puff := _make_vfx_mesh(_get_unit_sphere(), mat)
	return { "puff": puff, "mat": mat }

static func spawn_dust(parent: Node, world_pos: Vector3, count: int = 3) -> void:
	if parent == null:
		return
	_ensure_pool_janitor(parent)
	for i in count:
		var entry: Dictionary = _pool_dust.pop_back() if not _pool_dust.is_empty() else _create_dust_entry()
		var puff: MeshInstance3D = entry["puff"]
		var mat: ShaderMaterial = entry["mat"]
		mat.set_shader_parameter("lit_color", Color(0.78, 0.74, 0.68))
		mat.set_shader_parameter("shadow_color", Color(0.44, 0.43, 0.48))
		mat.set_shader_parameter("rim_color", Color(0.84, 0.81, 0.76))
		mat.set_shader_parameter("dissolve", 0.0)
		mat.set_shader_parameter("wobble", 0.06)

		var rad := randf_range(0.15, 0.25)
		parent.add_child(puff)
		var off := Vector3(randf_range(-0.36, 0.36), randf_range(0.05, 0.22), randf_range(-0.36, 0.36))
		puff.global_position = world_pos + off
		puff.rotation = Vector3(randf() * TAU, randf() * TAU, randf() * TAU)
		puff.scale = Vector3.ONE * (0.52 * rad)

		var dur := randf_range(0.30, 0.40)
		var tw := puff.create_tween()
		tw.set_parallel(true)
		tw.tween_property(puff, "global_position", puff.global_position + Vector3(off.x * 1.10, randf_range(0.40, 0.65), off.z * 1.10), dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(puff, "scale", Vector3.ONE * (randf_range(1.65, 2.10) * rad), dur).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("dissolve", v), 0.0, 1.0, dur)
		tw.chain().tween_callback(Callable(VfxHelper, "_recycle_entry").bind(puff, _pool_dust, entry, 24))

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

static func _create_slash_entry() -> Dictionary:
	var root := Node3D.new()
	var smat := ShaderMaterial.new()
	smat.shader = SLASH_SHADER
	smat.set_shader_parameter("intensity", 1.20)
	smat.set_shader_parameter("scroll_speed", 7.2)
	smat.set_shader_parameter("trail_mode", 0.0)
	smat.set_shader_parameter("ink_color", Color(0.06, 0.04, 0.08, 1.0))
	_bind_optional_vfx_tex(smat, PackedStringArray(["res://assets/textures/vfx/slash_ribbon_trail.png"]))
	var arc := _make_vfx_mesh(_get_slash_ribbon_mesh(), smat)
	root.add_child(arc)

	# Second thin offset brush wake layer for crisp 2-layer anime crescent feel
	var smat2 := ShaderMaterial.new()
	smat2.shader = SLASH_SHADER
	smat2.set_shader_parameter("intensity", 1.10)
	smat2.set_shader_parameter("scroll_speed", 8.8)
	smat2.set_shader_parameter("trail_mode", 0.0)
	smat2.set_shader_parameter("ink_color", Color(0.05, 0.03, 0.07, 1.0))
	_bind_optional_vfx_tex(smat2, PackedStringArray(["res://assets/textures/vfx/slash_ribbon_trail.png"]))
	var arc2 := _make_vfx_mesh(_get_slash_ribbon_mesh(), smat2)
	arc2.position = Vector3(0.0, 0.04, 0.0)
	root.add_child(arc2)

	return { "root": root, "arc": arc, "smat": smat, "arc2": arc2, "smat2": smat2 }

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
	_ensure_pool_janitor(parent)
	var entry: Dictionary = _pool_slash.pop_back() if not _pool_slash.is_empty() else _create_slash_entry()
	var root: Node3D = entry["root"]
	var arc: MeshInstance3D = entry["arc"]
	var smat: ShaderMaterial = entry["smat"]
	var arc2: MeshInstance3D = entry["arc2"]
	var smat2: ShaderMaterial = entry["smat2"]

	parent.add_child(root)
	root.global_position = world_pos
	root.rotation = Vector3.ZERO
	root.scale = Vector3.ONE
	var flat_dir := Vector3(facing_dir.x, 0.0, facing_dir.z)
	if flat_dir.length_squared() > 0.001:
		root.look_at(world_pos + flat_dir.normalized(), Vector3.UP)
	root.rotate_object_local(Vector3.FORWARD, deg_to_rad(tilt_deg))

	var hot_core := color.lerp(Color(1.0, 0.99, 0.94), 0.68)
	smat.set_shader_parameter("core_color", hot_core)
	smat.set_shader_parameter("edge_color", Color(color.r, color.g, color.b, 1.0))
	smat.set_shader_parameter("ink_color", Color(0.06, 0.04, 0.08, 1.0))
	smat.set_shader_parameter("progress", 0.0)

	smat2.set_shader_parameter("core_color", color.lightened(0.32))
	smat2.set_shader_parameter("edge_color", color.darkened(0.22))
	smat2.set_shader_parameter("ink_color", Color(0.05, 0.03, 0.07, 1.0))
	smat2.set_shader_parameter("progress", 0.0)

	var base_rad := maxf(1.05, size.x * 0.76)
	arc.scale = Vector3(base_rad * 0.56, 1.0, base_rad * 0.56)
	arc.rotation_degrees = Vector3(0.0, -54.0, 0.0)
	arc2.scale = Vector3(base_rad * 0.48, 1.0, base_rad * 0.48)
	arc2.rotation_degrees = Vector3(0.0, -68.0, 4.0)

	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(arc, "scale", Vector3(base_rad * 1.28, 1.0, base_rad * 1.28), duration).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(arc, "rotation_degrees:y", 64.0, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(arc2, "scale", Vector3(base_rad * 1.14, 1.0, base_rad * 1.14), duration).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(arc2, "rotation_degrees:y", 48.0, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(v: float) -> void:
		smat.set_shader_parameter("progress", v)
		smat2.set_shader_parameter("progress", clampf(v * 1.15, 0.0, 1.0))
	, 0.0, 1.0, duration)
	tw.chain().tween_callback(Callable(VfxHelper, "_recycle_entry").bind(root, _pool_slash, entry, 28))

static func _create_afterimage_entry() -> Dictionary:
	var mat := _make_add_mat(Color.WHITE, 0.48, 1.8)
	var mi := _make_vfx_mesh(null, mat)
	return { "mi": mi, "mat": mat }

static func spawn_afterimage(parent: Node, world_pos: Vector3, radius: float, height: float, color: Color, yaw: float = 0.0, tilt_x: float = 0.35) -> void:
	if parent == null:
		return
	_ensure_pool_janitor(parent)
	var entry: Dictionary = _pool_afterimage.pop_back() if not _pool_afterimage.is_empty() else _create_afterimage_entry()
	var mesh_inst: MeshInstance3D = entry["mi"]
	var mat: StandardMaterial3D = entry["mat"]
	mesh_inst.mesh = _get_cached_capsule(radius * 0.85, height * 0.92)
	mat.albedo_color = Color(color.r, color.g, color.b, 0.48)
	mat.emission = color

	parent.add_child(mesh_inst)
	mesh_inst.global_position = world_pos
	mesh_inst.rotation = Vector3(tilt_x, yaw, 0.0)

	var tween := mesh_inst.create_tween()
	tween.tween_property(mat, "albedo_color:a", 0.0, 0.22)
	tween.tween_callback(Callable(VfxHelper, "_recycle_entry").bind(mesh_inst, _pool_afterimage, entry, 16))

static func _create_dash_ghost_entry() -> Dictionary:
	var root := Node3D.new()
	var mat := _make_element_mat(Color(0.32, 0.74, 0.88), Color(0.08, 0.14, 0.24), 1.18, 0.02, 5.2, 0.56)
	mat.set_shader_parameter("fresnel_power", 1.5)
	mat.set_shader_parameter("ribbon_fade", 0.0)

	var torso := _make_vfx_mesh(_get_cached_capsule(0.28, 1.05), mat)
	torso.position = Vector3(0.0, 0.78, 0.0)
	root.add_child(torso)

	var head := _make_vfx_mesh(_get_cached_sphere(0.24, 0.48, 10, 6), mat)
	head.position = Vector3(0.0, 1.44, 0.04)
	root.add_child(head)

	# Trailing aerodynamic dash scarf/aura wing behind silhouette
	var fin_mesh := _get_cached_box(Vector3(0.42, 0.85, 0.10))
	var fin := _make_vfx_mesh(fin_mesh, mat)
	fin.position = Vector3(0.0, 0.88, -0.22)
	fin.rotation_degrees = Vector3(-22.0, 0.0, 0.0)
	root.add_child(fin)

	return { "root": root, "mat": mat }

## Spawns a pooled translucent anime afterimage silhouette for dashes and flash-steps.
static func spawn_dash_ghost(
	parent: Node,
	world_pos: Vector3,
	yaw: float,
	color: Color,
	scale_vec: Vector3 = Vector3.ONE,
	duration: float = 0.20
) -> void:
	if not _can_spawn_vfx(parent):
		return
	_ensure_pool_janitor(parent)
	var entry: Dictionary = _pool_dash_ghost.pop_back() if not _pool_dash_ghost.is_empty() else _create_dash_ghost_entry()
	var root: Node3D = entry["root"]
	var mat: ShaderMaterial = entry["mat"]

	mat.set_shader_parameter("primary_color", color.lightened(0.24))
	mat.set_shader_parameter("secondary_color", color.darkened(0.68))
	mat.set_shader_parameter("dissolve", 0.0)
	mat.set_shader_parameter("base_alpha", 0.64)

	parent.add_child(root)
	root.global_position = world_pos
	root.rotation = Vector3(0.24, yaw, 0.0)
	root.scale = scale_vec

	var dur := maxf(0.08, duration)
	var back_dir := -Vector3(sin(yaw), 0.0, cos(yaw))
	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(root, "global_position", world_pos + back_dir * 0.35, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(root, "scale", scale_vec * Vector3(0.88, 1.06, 0.88), dur)
	tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("dissolve", v), 0.0, 1.0, dur)
	tw.chain().tween_callback(Callable(VfxHelper, "_recycle_entry").bind(root, _pool_dash_ghost, entry, 20))

## Triggers a 1-2 frame high-contrast Wano/JJK manga impact flash & speedline burst (skipped safely in headless).
static func spawn_anime_impact_frame(
	parent: Node,
	accent_color: Color = Color(1.0, 0.92, 0.35),
	duration: float = 0.065
) -> void:
	if _is_headless() or parent == null or not is_instance_valid(parent):
		return
	var tree := parent.get_tree()
	if tree == null or tree.root == null:
		return
	_ensure_pool_janitor(parent)

	if not is_instance_valid(_impact_overlay_layer):
		_impact_overlay_layer = CanvasLayer.new()
		_impact_overlay_layer.name = "VfxAnimeImpactLayer"
		_impact_overlay_layer.layer = 92
		tree.root.add_child(_impact_overlay_layer)

		_impact_overlay_rect = ColorRect.new()
		_impact_overlay_rect.name = "VfxAnimeImpactRect"
		_impact_overlay_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		_impact_overlay_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_impact_overlay_rect.color = Color.WHITE
		_impact_overlay_rect.visible = false

		_impact_overlay_mat = ShaderMaterial.new()
		_impact_overlay_mat.shader = IMPACT_FRAME_SHADER
		_impact_overlay_mat.set_shader_parameter("flash_alpha", 0.0)
		_impact_overlay_mat.set_shader_parameter("speedline_alpha", 0.0)
		_impact_overlay_mat.set_shader_parameter("impact_mode", 0)
		_impact_overlay_mat.set_shader_parameter("focus_uv", Vector2(0.5, 0.5))
		_bind_optional_vfx_tex(_impact_overlay_mat, PackedStringArray([
			"res://assets/textures/vfx/manga_speedlines.png",
			"res://assets/textures/vfx/impact_speedlines.png",
		]))
		_impact_overlay_rect.material = _impact_overlay_mat
		_impact_overlay_layer.add_child(_impact_overlay_rect)

	if _impact_overlay_tween != null and _impact_overlay_tween.is_valid():
		_impact_overlay_tween.kill()

	var dur := maxf(0.03, duration)
	_impact_overlay_mat.set_shader_parameter("accent_color", accent_color)
	_impact_overlay_mat.set_shader_parameter("impact_mode", 1)
	_impact_overlay_mat.set_shader_parameter("flash_alpha", 0.92)
	_impact_overlay_mat.set_shader_parameter("speedline_alpha", 0.90)
	_impact_overlay_rect.visible = true

	var tw := _impact_overlay_layer.create_tween()
	tw.set_ignore_time_scale(true)
	_impact_overlay_tween = tw
	tw.tween_method(func(v: float) -> void:
		if not is_instance_valid(_impact_overlay_mat) or not is_instance_valid(_impact_overlay_rect):
			return
		if v < 0.42:
			_impact_overlay_mat.set_shader_parameter("impact_mode", 1)
			_impact_overlay_mat.set_shader_parameter("flash_alpha", 0.92)
			_impact_overlay_mat.set_shader_parameter("speedline_alpha", 0.90)
		elif v < 0.78:
			_impact_overlay_mat.set_shader_parameter("impact_mode", 0)
			_impact_overlay_mat.set_shader_parameter("flash_alpha", 0.84)
			_impact_overlay_mat.set_shader_parameter("speedline_alpha", 0.82)
		else:
			var t_out := clampf((v - 0.78) / 0.22, 0.0, 1.0)
			_impact_overlay_mat.set_shader_parameter("impact_mode", 0)
			_impact_overlay_mat.set_shader_parameter("flash_alpha", lerpf(0.70, 0.0, t_out))
			_impact_overlay_mat.set_shader_parameter("speedline_alpha", lerpf(0.78, 0.0, t_out))
	, 0.0, 1.0, dur)
	tw.tween_callback(func() -> void:
		if is_instance_valid(_impact_overlay_mat):
			_impact_overlay_mat.set_shader_parameter("flash_alpha", 0.0)
			_impact_overlay_mat.set_shader_parameter("speedline_alpha", 0.0)
		if is_instance_valid(_impact_overlay_rect):
			_impact_overlay_rect.visible = false
	)

static func spawn_foot_dust(parent: Node, world_pos: Vector3, color: Color = Color(0.84, 0.82, 0.78)) -> void:
	if parent == null:
		return
	_ensure_pool_janitor(parent)
	var lit_c := color.lerp(Color(0.86, 0.84, 0.80), 0.55)
	var shad_c := color.darkened(0.38)
	for i in 2:
		var entry: Dictionary = _pool_dust.pop_back() if not _pool_dust.is_empty() else _create_dust_entry()
		var mesh_inst: MeshInstance3D = entry["puff"]
		var mat: ShaderMaterial = entry["mat"]
		mat.set_shader_parameter("lit_color", lit_c)
		mat.set_shader_parameter("shadow_color", shad_c)
		mat.set_shader_parameter("rim_color", lit_c.lightened(0.12))
		mat.set_shader_parameter("dissolve", 0.0)
		mat.set_shader_parameter("wobble", 0.06)

		var r := 0.22 if i == 0 else 0.14
		parent.add_child(mesh_inst)
		var off := Vector3.ZERO if i == 0 else Vector3(randf_range(-0.24, 0.24), 0.06, randf_range(-0.24, 0.24))
		mesh_inst.global_position = world_pos + off
		mesh_inst.rotation = Vector3(randf() * TAU, randf() * TAU, randf() * TAU)
		mesh_inst.scale = Vector3(0.65 * r, 0.55 * r * 0.75, 0.65 * r)

		var dur := 0.26 if i == 0 else 0.22
		var tween := mesh_inst.create_tween()
		tween.set_parallel(true)
		tween.tween_property(mesh_inst, "global_position", mesh_inst.global_position + Vector3(off.x * 1.1, 0.22, off.z * 1.1), dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(mesh_inst, "scale", Vector3(1.85 * r, 0.95 * r * 0.75, 1.85 * r), dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_method(func(v: float) -> void: mat.set_shader_parameter("dissolve", v), 0.0, 1.0, dur)
		tween.chain().tween_callback(Callable(VfxHelper, "_recycle_entry").bind(mesh_inst, _pool_dust, entry, 24))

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

	var arm := _make_vfx_mesh(_get_cached_cyl(0.11, 0.12, 1.0, 12))
	arm.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	arm.position = Vector3(0.0, 0.0, -0.5)
	var amat: StandardMaterial3D = _static_mat_cache.get("rubber_arm", null)
	if amat == null:
		amat = StandardMaterial3D.new()
		amat.albedo_color = Color(0.95, 0.72, 0.58)
		amat.roughness = 0.45
		_static_mat_cache["rubber_arm"] = amat
	arm.material_override = amat

	var arm_pivot := Node3D.new()
	arm_pivot.add_child(arm)
	root.add_child(arm_pivot)

	var fist := _make_vfx_mesh(_get_cached_sphere(fist_radius, fist_radius * 2.0, 14, 8))
	var fmat: StandardMaterial3D = _static_mat_cache.get("rubber_fist", null)
	if fmat == null:
		fmat = StandardMaterial3D.new()
		fmat.albedo_color = Color(0.14, 0.05, 0.07)
		fmat.metallic = 0.55
		fmat.roughness = 0.25
		fmat.emission_enabled = true
		fmat.emission = Color(0.86, 0.22, 0.24)
		fmat.emission_energy_multiplier = 1.25
		_static_mat_cache["rubber_fist"] = fmat
	fist.material_override = fmat
	fist.position = Vector3(0.0, 0.0, -0.8)
	root.add_child(fist)

	var arm_reach := maxf(0.35, max_len - fist_radius)
	var out_t := duration * 0.42
	var back_t := duration * 0.58
	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(arm_pivot, "scale:z", arm_reach, out_t).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(fist, "position:z", -arm_reach, out_t).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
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
		var fist := _make_vfx_mesh(_get_unit_sphere())
		var r_f := randf_range(0.22, 0.34)
		var mat := _make_mix_glow_mat(Color(1.0, 0.24, 0.26) if i % 2 == 0 else Color(0.95, 0.72, 0.56), 0.85, 1.65)
		fist.material_override = mat
		parent.add_child(fist)
		fist.global_position = start_p
		fist.scale = Vector3.ONE * r_f
		var tw := fist.create_tween()
		tw.set_parallel(true)
		tw.tween_property(fist, "global_position", end_p, 0.14).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw.tween_property(fist, "scale", Vector3(1.25 * r_f, 1.25 * r_f, 2.2 * r_f), 0.14)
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
		var jitter := Vector3(randf_range(-0.48, 0.48), randf_range(-0.30, 0.30), randf_range(-0.48, 0.48))
		pts.append(start_pos + span * t + jitter)
	pts.append(end_pos)

	var mat := _make_mix_glow_mat(color, 0.84, 1.24)
	var core_mat := _make_add_mat(color.lightened(0.38), 0.60, 1.25)
	for i in pts.size() - 1:
		var a := pts[i]
		var b := pts[i + 1]
		var d := a.distance_to(b)
		if d < 0.02:
			continue
		var seg := _make_vfx_mesh(_get_unit_box(), mat)
		seg.scale = Vector3(0.085, 0.085, d + 0.06)
		root.add_child(seg)
		seg.global_position = (a + b) * 0.5
		seg.look_at(b, Vector3.UP if absf((b - a).normalized().y) < 0.95 else Vector3.RIGHT)

		var core := _make_vfx_mesh(_get_unit_box(), core_mat)
		core.scale = Vector3(0.42, 0.42, (d + 0.04) / (d + 0.06))
		seg.add_child(core)

	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mat, "albedo_color:a", 0.0, duration)
	tw.tween_property(core_mat, "albedo_color:a", 0.0, duration * 0.75)
	tw.chain().tween_callback(root.queue_free)

static func spawn_shadow_clone_rush(parent: Node, start_pos: Vector3, target_pos: Vector3, body_color: Color = Color(0.28, 0.80, 1.0)) -> void:
	if parent == null:
		return
	spawn_dust(parent, start_pos + Vector3(0.0, 0.6, 0.0), 6)
	var clone := Node3D.new()
	parent.add_child(clone)
	clone.global_position = start_pos
	var flat_t := Vector3(target_pos.x, start_pos.y, target_pos.z)
	if start_pos.distance_to(flat_t) > 0.05:
		clone.look_at(flat_t, Vector3.UP)

	var body := _make_vfx_mesh(_get_cached_capsule(0.34, 1.45))
	body.position = Vector3(0.0, 0.82, 0.0)
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(body_color.r, body_color.g, body_color.b, 0.85)
	bmat.emission_enabled = true
	bmat.emission = body_color
	bmat.emission_energy_multiplier = 1.3
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	body.material_override = bmat
	clone.add_child(body)

	var head := _make_vfx_mesh(_get_cached_sphere(0.28, 0.56, 12, 6), bmat)
	head.position = Vector3(0.0, 1.52, 0.0)
	clone.add_child(head)

	var tw := clone.create_tween()
	tw.tween_property(clone, "global_position", target_pos, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void:
		spawn_dust(parent, target_pos + Vector3(0.0, 0.7, 0.0), 5)
		spawn_hit_sparks(parent, target_pos + Vector3(0.0, 0.9, 0.0), Color(0.45, 0.88, 1.0), 8, 2.2)
	)
	tw.tween_property(bmat, "albedo_color:a", 0.0, 0.12)
	tw.tween_callback(clone.queue_free)

static func _create_flame_pillar_entry() -> Dictionary:
	var root := Node3D.new()
	var helix_mesh := _get_helix_ribbon_mesh()
	var rmat_a := _make_element_mat(Color(0.92, 0.38, 0.14), Color(0.18, 0.05, 0.03), 1.22, 0.035, 6.2, 0.72)
	rmat_a.set_shader_parameter("ribbon_fade", 1.0)
	rmat_a.set_shader_parameter("fresnel_power", 1.8)
	var rmat_b := _make_element_mat(Color(0.94, 0.72, 0.30), Color(0.24, 0.07, 0.03), 1.24, 0.025, 7.6, 0.64)
	rmat_b.set_shader_parameter("ribbon_fade", 1.0)
	rmat_b.set_shader_parameter("fresnel_power", 1.6)

	# 4 outer swirling ribbons wrapping around the character without blocking the center!
	var ribbons: Array[MeshInstance3D] = []
	for i in 4:
		var rm := _make_vfx_mesh(helix_mesh, rmat_a if (i % 2 == 0) else rmat_b)
		rm.rotation_degrees = Vector3(0.0, float(i) * 90.0, 0.0)
		root.add_child(rm)
		ribbons.append(rm)

	# 3 slender ascending airflow rings
	var ring_mat := _make_mix_glow_mat(Color(1.0, 0.45, 0.12), 0.72, 1.75)
	var thin_ring := _get_unit_torus_thin()
	var rings: Array[MeshInstance3D] = []
	for j in 3:
		var ring := _make_vfx_mesh(thin_ring, ring_mat)
		ring.position = Vector3(0.0, 0.12 + float(j) * 0.24, 0.0)
		ring.scale = Vector3(0.95 + float(j) * 0.14, 0.55, 0.95 + float(j) * 0.14)
		root.add_child(ring)
		rings.append(ring)

	return {
		"root": root,
		"rmat_a": rmat_a,
		"rmat_b": rmat_b,
		"ring_mat": ring_mat,
		"ribbons": ribbons,
		"rings": rings,
	}

static func spawn_flame_pillar(parent: Node, base_pos: Vector3, height: float = 5.5, radius: float = 1.6, color: Color = Color(1.0, 0.36, 0.08), duration: float = 0.45) -> void:
	if not _can_spawn_vfx(parent):
		return
	_ensure_pool_janitor(parent)
	var entry: Dictionary = _pool_flame_pillar.pop_back() if not _pool_flame_pillar.is_empty() else _create_flame_pillar_entry()
	var root: Node3D = entry["root"]
	var rmat_a: ShaderMaterial = entry["rmat_a"]
	var rmat_b: ShaderMaterial = entry["rmat_b"]
	var ring_std: StandardMaterial3D = entry["ring_mat"]
	var rings: Array = entry["rings"]

	var dark_core := color.darkened(0.72)
	var hot_hi := color.lightened(0.38)
	rmat_a.set_shader_parameter("primary_color", color)
	rmat_a.set_shader_parameter("secondary_color", dark_core)
	rmat_a.set_shader_parameter("dissolve", 0.0)
	rmat_b.set_shader_parameter("primary_color", hot_hi)
	rmat_b.set_shader_parameter("secondary_color", color.darkened(0.55))
	rmat_b.set_shader_parameter("dissolve", 0.0)

	ring_std.albedo_color = Color(hot_hi.r, hot_hi.g, hot_hi.b, 0.72)
	ring_std.emission = color

	parent.add_child(root)
	root.global_position = base_pos
	root.rotation = Vector3.ZERO

	# _get_helix_ribbon_mesh outer_r == 1.24 -> exact scale = radius / 1.24 so outer helix aligns 1:1 with AoE radius
	var outer_r := maxf(0.55, radius / 1.24)
	var pillar_h := maxf(2.2, height)
	for j in rings.size():
		var rn: MeshInstance3D = rings[j]
		rn.position = Vector3(0.0, 0.08 + float(j) * 0.22, 0.0)
		rn.scale = Vector3(0.68 + float(j) * 0.08, 0.45, 0.68 + float(j) * 0.08)

	# Ground shockwave ring calibrated 1:1 to exact AoE radius
	spawn_shockwave_ring_exact(parent, base_pos + Vector3(0.0, 0.14, 0.0), color, radius, duration * 0.85)

	root.scale = Vector3(outer_r * 0.42, pillar_h * 0.15, outer_r * 0.42)
	var dur := maxf(0.18, duration)
	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(root, "scale", Vector3(outer_r, pillar_h, outer_r), dur * 0.32).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(root, "rotation_degrees:y", 420.0, dur)
	for j in rings.size():
		var rn: MeshInstance3D = rings[j]
		tw.tween_property(rn, "position:y", 0.28 + float(j) * 0.30, dur)
		tw.tween_property(rn, "scale", Vector3(0.95 + float(j) * 0.10, 0.35, 0.95 + float(j) * 0.10), dur)
	tw.tween_method(func(v: float) -> void:
		rmat_a.set_shader_parameter("dissolve", v)
		rmat_b.set_shader_parameter("dissolve", v)
	, 0.0, 1.0, dur * 0.60).set_delay(dur * 0.40)
	tw.tween_property(ring_std, "albedo_color:a", 0.0, dur * 0.55).set_delay(dur * 0.40)
	tw.chain().tween_callback(Callable(VfxHelper, "_recycle_entry").bind(root, _pool_flame_pillar, entry, 10))

static func spawn_energy_dome(parent: Node, center_pos: Vector3, max_radius: float = 3.8, color: Color = Color(0.40, 0.90, 1.0), duration: float = 0.55) -> void:
	if parent == null:
		return
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = center_pos

	var mat := _make_mix_glow_mat(color, 0.42, 1.55)
	var outer := _make_vfx_mesh(_get_unit_sphere(), mat)
	root.add_child(outer)

	var rmat := _make_mix_glow_mat(color.lightened(0.32), 0.78, 1.75)
	var t_mesh := _get_cached_torus(1.05, 1.24, 20, 8)
	var ring1 := _make_vfx_mesh(t_mesh, rmat)
	root.add_child(ring1)

	var ring2 := _make_vfx_mesh(t_mesh, rmat)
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

	var mat := _make_element_mat(Color(0.88, 0.28, 0.08), Color(0.08, 0.02, 0.02), 1.24, 0.10, 4.5, 0.84)
	var fist := _make_vfx_mesh(_get_cached_sphere(radius, radius * 2.1, 14, 8), mat)
	fist.position = Vector3(0.0, 0.0, -0.8)
	root.add_child(fist)

	var trail := _make_vfx_mesh(_get_cached_cyl(radius * 0.55, radius * 0.35, 1.0, 12), mat)
	trail.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	trail.position = Vector3(0.0, 0.0, -0.5)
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
	var mat := _make_element_mat(Color(0.88, 0.26, 0.06), Color(0.08, 0.02, 0.02), 1.24, 0.12, 5.5, 0.86)
	var orb := _make_vfx_mesh(_get_cached_sphere(0.85, 1.7, 14, 8), mat)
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

	var mat := _make_element_mat(Color(0.38, 0.76, 0.90), Color(0.10, 0.30, 0.54), 1.18, 0.02, 1.2, 0.64)
	var main_c := _make_vfx_mesh(_get_cached_cyl(0.45, 0.85, 2.35, 6), mat)
	main_c.position = Vector3(0.0, 1.1, 0.0)
	root.add_child(main_c)

	var shard_mesh := _get_cached_cyl(0.02, 0.34, 1.55, 5)
	for i in 4:
		var ang := float(i) * PI * 0.5 + 0.4
		var shard := _make_vfx_mesh(shard_mesh, mat)
		shard.position = Vector3(cos(ang) * 0.52, 0.65, sin(ang) * 0.52)
		shard.rotation_degrees = Vector3(sin(ang) * 26.0, 0.0, -cos(ang) * 26.0)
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
	var mat := _make_element_mat(Color(0.34, 0.72, 0.88), Color(0.08, 0.24, 0.46), 1.18, 0.015, 1.4, 0.74)
	var spike_mesh := _get_unit_spike()
	for i in count:
		var ang := (TAU / float(count)) * float(i) + randf_range(-0.12, 0.12)
		var r := randf_range(0.65, maxf(0.85, radius - 0.32))
		var br := randf_range(0.28, 0.42)
		var h := randf_range(2.0, 3.3)
		var spike := _make_vfx_mesh(spike_mesh, mat)
		spike.scale = Vector3(br * 2.0, h, br * 2.0)
		spike.position = Vector3(cos(ang) * r, h * 0.42, sin(ang) * r)
		spike.rotation_degrees = Vector3(sin(ang) * 22.0, rad_to_deg(ang), -cos(ang) * 22.0)
		root.add_child(spike)
	spawn_shockwave_ring_exact(parent, center + Vector3(0.0, 0.14, 0.0), Color(0.28, 0.82, 1.0), radius, 0.32)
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

	var mat := _make_mix_glow_mat(Color(0.92, 0.80, 0.30), 0.80, 1.24)
	var core_mat := _make_add_mat(Color(0.96, 0.90, 0.68), 0.60, 1.24)

	var outer := _make_vfx_mesh(_get_cached_cyl(radius, radius, d, 12), mat)
	outer.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	root.add_child(outer)

	var core := _make_vfx_mesh(_get_cached_cyl(radius * 0.42, radius * 0.42, d, 10), core_mat)
	core.rotation_degrees = Vector3(90.0, 0.0, 0.0)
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

static func _create_haki_entry() -> Dictionary:
	var root := Node3D.new()
	var haki_a := _make_haki_mat(Color(0.02, 0.0, 0.03), Color(0.86, 0.22, 0.34), 1.32, 24.0)
	var haki_b := _make_haki_mat(Color(0.02, 0.0, 0.03), Color(0.72, 0.20, 0.78), 1.28, 24.0)
	var bolt_nodes: Array[MeshInstance3D] = []
	for i in 8:
		var bolt := _make_vfx_mesh(_get_haki_bolt_mesh(i), haki_a if (i % 2 == 0) else haki_b)
		root.add_child(bolt)
		bolt_nodes.append(bolt)

	var smat := _make_starburst_mat(Color(0.88, 0.20, 0.36), 1.24, 0.0)
	var core_star := _make_vfx_mesh(_get_unit_quad(), smat)
	root.add_child(core_star)

	return {
		"root": root,
		"haki_a": haki_a,
		"haki_b": haki_b,
		"bolts": bolt_nodes,
		"smat": smat,
		"core_star": core_star,
	}

static func spawn_haki_lightning(parent: Node, origin: Vector3, radius: float = 3.2, bolts: int = 6, duration: float = 0.34) -> void:
	if not _can_spawn_vfx(parent):
		return
	_ensure_pool_janitor(parent)
	var entry: Dictionary = _pool_haki.pop_back() if not _pool_haki.is_empty() else _create_haki_entry()
	var root: Node3D = entry["root"]
	var haki_a: ShaderMaterial = entry["haki_a"]
	var haki_b: ShaderMaterial = entry["haki_b"]
	var smat: ShaderMaterial = entry["smat"]
	var core_star: MeshInstance3D = entry["core_star"]
	var bolt_nodes: Array = entry["bolts"]

	var bolt_count := clampi(bolts, 1, 8)
	haki_a.set_shader_parameter("progress", 0.0)
	haki_a.set_shader_parameter("seed", randf_range(0.0, 99.0))
	haki_b.set_shader_parameter("progress", 0.0)
	haki_b.set_shader_parameter("seed", randf_range(0.0, 99.0))
	smat.set_shader_parameter("progress", 0.0)
	smat.set_shader_parameter("spin_angle", randf_range(-PI, PI))

	parent.add_child(root)
	root.global_position = origin
	root.rotation = Vector3.ZERO

	for i in 8:
		var bolt: MeshInstance3D = bolt_nodes[i]
		if i >= bolt_count:
			bolt.visible = false
			continue
		bolt.visible = true
		var ang := (TAU * float(i) / float(bolt_count)) + randf_range(-0.32, 0.32)
		var reach := randf_range(radius * 0.72, radius * 0.94) / 1.08
		var peak_y := randf_range(0.55, maxf(1.15, radius * 0.56))
		bolt.rotation = Vector3(randf_range(-0.28, 0.28), -ang, randf_range(-0.22, 0.22))
		bolt.scale = Vector3(reach, peak_y, reach)

	# Compact anisotropic core glint instead of oversized starburst
	var star_sz := clampf(radius * 0.26, 0.55, 1.08)
	core_star.scale = Vector3.ONE * star_sz

	# Crisp expanding crimson-violet shockwave ring matching exact AoE radius 1:1
	spawn_shockwave_ring_exact(parent, origin + Vector3(0.0, 0.15, 0.0), Color(1.0, 0.14, 0.34), radius, duration * 0.85)

	root.scale = Vector3.ONE * 0.42
	var dur := maxf(0.14, duration)
	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(root, "scale", Vector3.ONE * 1.08, minf(0.08, dur * 0.24)).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(v: float) -> void:
		haki_a.set_shader_parameter("progress", v)
		haki_b.set_shader_parameter("progress", v)
		smat.set_shader_parameter("progress", clampf(v * 1.45, 0.0, 1.0))
	, 0.0, 1.0, dur)
	tw.chain().tween_callback(Callable(VfxHelper, "_recycle_entry").bind(root, _pool_haki, entry, 14))

static func _create_telegraph_entry() -> Dictionary:
	var mat := _make_ground_decal_mat(0, Color.RED, Color(0.10, 0.03, 0.03), 1.24)
	mat.render_priority = 3
	var mi := _make_vfx_mesh(_get_unit_plane(), mat)
	return { "mi": mi, "mat": mat }

static func _create_decal_entry() -> Dictionary:
	var mat := _make_ground_decal_mat(1, Color(0.88, 0.30, 0.08), Color(0.06, 0.03, 0.03), 1.26)
	mat.render_priority = 2
	var mi := _make_vfx_mesh(_get_unit_plane(), mat)
	return { "mi": mi, "mat": mat }

static func spawn_ground_telegraph(parent: Node, world_pos: Vector3, radius: float = 3.5, color: Color = Color(0.90, 0.30, 0.20), duration: float = 0.25) -> void:
	if parent == null:
		return
	_ensure_pool_janitor(parent)
	var entry: Dictionary = _pool_telegraph.pop_back() if not _pool_telegraph.is_empty() else _create_telegraph_entry()
	var mesh_inst: MeshInstance3D = entry["mi"]
	var mat: ShaderMaterial = entry["mat"]
	var diam := maxf(0.5, radius * 2.0)

	mat.set_shader_parameter("decal_mode", 0)
	mat.set_shader_parameter("primary_color", color)
	mat.set_shader_parameter("secondary_color", Color(0.10, 0.03, 0.03))
	mat.set_shader_parameter("intensity", 1.24)
	mat.set_shader_parameter("progress", 0.0)
	mat.set_shader_parameter("fade", 1.0)

	parent.add_child(mesh_inst)
	mesh_inst.global_position = Vector3(world_pos.x, maxf(world_pos.y, 0.0) + 0.075, world_pos.z)
	mesh_inst.scale = Vector3(0.92 * diam, 1.0, 0.92 * diam)

	var fill_dur := maxf(0.06, duration)
	var tw := mesh_inst.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mesh_inst, "scale", Vector3(diam, 1.0, diam), minf(0.06, fill_dur * 0.35)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("progress", v), 0.0, 1.0, fill_dur)
	tw.chain().tween_method(func(v: float) -> void: mat.set_shader_parameter("fade", v), 1.0, 0.0, 0.08)
	tw.tween_callback(Callable(VfxHelper, "_recycle_entry").bind(mesh_inst, _pool_telegraph, entry, 14))

static func _make_pve_telegraph_mat(shape_mode: int, primary: Color, secondary: Color, intensity: float = 1.24) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = PVE_TELEGRAPH_SHADER
	m.set_shader_parameter("shape_mode", shape_mode)
	m.set_shader_parameter("primary_color", primary)
	m.set_shader_parameter("secondary_color", secondary)
	m.set_shader_parameter("progress", 0.0)
	m.set_shader_parameter("counter_flash", 0.0)
	m.set_shader_parameter("fade", 1.0)
	m.set_shader_parameter("intensity", minf(intensity, 1.32))
	return m

static func _create_pve_telegraph_entry() -> Dictionary:
	var root := Node3D.new()
	root.name = "BossTelegraph"
	var mat := _make_pve_telegraph_mat(0, Color(0.90, 0.30, 0.20), Color(0.88, 0.70, 0.26), 1.24)
	mat.render_priority = 4
	var plane := _make_vfx_mesh(_get_unit_plane(), mat)
	root.add_child(plane)
	return { "root": root, "plane": plane, "mat": mat, "shape": "circle", "flash": 0.0 }

## Spawns or recycles a pooled multi-shape 3D Boss Telegraph (circle / ring / cone / line).
static func create_pve_telegraph_visual(parent: Node, tel: Dictionary) -> Dictionary:
	if parent == null or not is_instance_valid(parent):
		return {}
	_ensure_pool_janitor(parent)
	var entry: Dictionary = _pool_pve_telegraph.pop_back() if not _pool_pve_telegraph.is_empty() else _create_pve_telegraph_entry()
	var root: Node3D = entry["root"]
	var plane: MeshInstance3D = entry["plane"]
	var mat: ShaderMaterial = entry["mat"]

	var shape := str(tel.get("shape", "circle"))
	var origin: Vector3 = tel.get("origin", Vector3.ZERO)
	var col: Color = tel.get("color", Color(1.0, 0.25, 0.12))
	var dir: Vector3 = tel.get("dir", Vector3.LEFT)
	dir.y = 0.0
	if dir.length_squared() < 0.0001:
		dir = Vector3.LEFT
	else:
		dir = dir.normalized()

	var shape_mode := 0
	if shape == "ring":
		shape_mode = 1
	elif shape == "cone":
		shape_mode = 2
	elif shape == "line":
		shape_mode = 3

	mat.set_shader_parameter("shape_mode", shape_mode)
	mat.set_shader_parameter("primary_color", col)
	mat.set_shader_parameter("secondary_color", Color(0.90, 0.72, 0.28))
	mat.set_shader_parameter("progress", clampf(float(tel.get("progress", 0.0)), 0.0, 1.0))
	mat.set_shader_parameter("counter_flash", 0.0)
	mat.set_shader_parameter("fade", 1.0)
	mat.set_shader_parameter("intensity", 1.26)

	entry["shape"] = shape
	entry["flash"] = 0.0

	if root.get_parent() != parent:
		if root.get_parent() != null:
			root.get_parent().remove_child(root)
		parent.add_child(root)

	root.global_position = Vector3(origin.x, maxf(origin.y, 0.0) + 0.075, origin.z)
	root.scale = Vector3.ONE

	if shape == "line":
		var len_m := maxf(1.0, float(tel.get("length", 10.0)))
		var wid_m := maxf(0.8, float(tel.get("width", 2.2)))
		root.rotation = Vector3(0.0, atan2(dir.x, dir.z), 0.0)
		plane.position = Vector3(0.0, 0.0, len_m * 0.5)
		plane.scale = Vector3(wid_m, 1.0, len_m)
	elif shape == "cone":
		var rad := maxf(1.0, float(tel.get("radius", 6.5)))
		root.rotation = Vector3(0.0, atan2(dir.x, dir.z), 0.0)
		plane.position = Vector3.ZERO
		plane.scale = Vector3(rad * 2.0, 1.0, rad * 2.0)
	else:
		var rad := maxf(1.0, float(tel.get("radius", 3.5)))
		root.rotation = Vector3.ZERO
		plane.position = Vector3.ZERO
		plane.scale = Vector3(rad * 2.0, 1.0, rad * 2.0)

	return entry

static func update_pve_telegraph_visual(entry: Dictionary, progress: float, counter_flash: float = -1.0) -> void:
	if entry.is_empty():
		return
	var mat: ShaderMaterial = entry.get("mat", null)
	if mat == null or not is_instance_valid(mat):
		return
	var prog := clampf(progress, 0.02, 1.0)
	mat.set_shader_parameter("progress", prog)
	if counter_flash >= 0.0:
		entry["flash"] = clampf(counter_flash, 0.0, 1.0)
	var base_pulse := 0.18 + 0.16 * sin(float(Time.get_ticks_msec()) * 0.015)
	var eff_flash := maxf(base_pulse, float(entry.get("flash", 0.0)))
	mat.set_shader_parameter("counter_flash", eff_flash)

static func recycle_pve_telegraph_visual(entry: Dictionary) -> void:
	if entry.is_empty():
		return
	var root: Node3D = entry.get("root", null)
	if root == null or not is_instance_valid(root):
		return
	_recycle_entry(root, _pool_pve_telegraph, entry, 12)

static func _create_enrage_windup_entry() -> Dictionary:
	var root := Node3D.new()
	root.name = "BossEnrageTelegraph"

	var floor_mat := _make_pve_telegraph_mat(4, Color(0.88, 0.22, 0.22), Color(0.88, 0.70, 0.26), 1.30)
	floor_mat.render_priority = 5
	var floor_plane := _make_vfx_mesh(_get_unit_plane(), floor_mat)
	floor_plane.position = Vector3(0.0, 0.08, 0.0)
	root.add_child(floor_plane)

	# Vertical ascending warning energy pillar (zero OmniLight3D!)
	var col_mat := _make_element_mat(Color(0.90, 0.28, 0.18), Color(0.24, 0.04, 0.05), 1.24, 0.04, 5.8, 0.50)
	col_mat.set_shader_parameter("ribbon_fade", 0.92)
	col_mat.set_shader_parameter("fresnel_power", 1.7)
	var pillar_cyl := _make_vfx_mesh(_get_unit_cyl_open(), col_mat)
	pillar_cyl.position = Vector3(0.0, 2.5, 0.0)
	root.add_child(pillar_cyl)

	var helix_mesh := _get_helix_ribbon_mesh()
	var hmat := _make_element_mat(Color(0.90, 0.70, 0.26), Color(0.86, 0.22, 0.22), 1.26, 0.03, 7.2, 0.72)
	hmat.set_shader_parameter("ribbon_fade", 1.0)
	hmat.set_shader_parameter("fresnel_power", 1.5)
	var spiral_piv := Node3D.new()
	root.add_child(spiral_piv)
	for i in 3:
		var hr := _make_vfx_mesh(helix_mesh, hmat)
		hr.rotation_degrees = Vector3(0.0, float(i) * 120.0, 0.0)
		spiral_piv.add_child(hr)

	var halo_mat := _make_mix_glow_mat(Color(1.0, 0.76, 0.18), 0.86, 1.85)
	var halo_ring := _make_vfx_mesh(_get_unit_torus_thin(), halo_mat)
	halo_ring.position = Vector3(0.0, 0.22, 0.0)
	root.add_child(halo_ring)

	return {
		"root": root,
		"floor_plane": floor_plane,
		"floor_mat": floor_mat,
		"pillar_cyl": pillar_cyl,
		"col_mat": col_mat,
		"spiral_piv": spiral_piv,
		"hmat": hmat,
		"halo_ring": halo_ring,
		"halo_mat": halo_mat,
		"radius": 5.4,
	}

## Spawns or recycles the Boss Phase 2 Enrage Windup 3D floor ring + ascending warning pillar.
static func spawn_boss_enrage_windup(parent: Node, origin: Vector3, radius: float = 5.4, accent_col: Color = Color(1.0, 0.20, 0.14)) -> Dictionary:
	if parent == null or not is_instance_valid(parent):
		return {}
	_ensure_pool_janitor(parent)
	var entry: Dictionary = _pool_enrage_windup.pop_back() if not _pool_enrage_windup.is_empty() else _create_enrage_windup_entry()
	var root: Node3D = entry["root"]
	var floor_plane: MeshInstance3D = entry["floor_plane"]
	var floor_mat: ShaderMaterial = entry["floor_mat"]
	var col_mat: ShaderMaterial = entry["col_mat"]
	var hmat: ShaderMaterial = entry["hmat"]
	var halo_mat: StandardMaterial3D = entry["halo_mat"]

	var rad := maxf(2.0, radius)
	entry["radius"] = rad
	var gold := Color(1.0, 0.80, 0.18)

	floor_mat.set_shader_parameter("shape_mode", 4)
	floor_mat.set_shader_parameter("primary_color", accent_col)
	floor_mat.set_shader_parameter("secondary_color", gold)
	floor_mat.set_shader_parameter("progress", 0.04)
	floor_mat.set_shader_parameter("counter_flash", 0.35)
	floor_mat.set_shader_parameter("fade", 1.0)
	floor_plane.scale = Vector3(rad * 2.0, 1.0, rad * 2.0)

	col_mat.set_shader_parameter("primary_color", accent_col)
	col_mat.set_shader_parameter("secondary_color", accent_col.darkened(0.65))
	col_mat.set_shader_parameter("dissolve", 0.0)
	hmat.set_shader_parameter("primary_color", gold)
	hmat.set_shader_parameter("secondary_color", accent_col)
	hmat.set_shader_parameter("dissolve", 0.0)
	halo_mat.albedo_color = Color(gold.r, gold.g, gold.b, 0.86)
	halo_mat.emission = gold

	if root.get_parent() != parent:
		if root.get_parent() != null:
			root.get_parent().remove_child(root)
		parent.add_child(root)
	root.global_position = Vector3(origin.x, maxf(origin.y, 0.0), origin.z)
	root.rotation = Vector3.ZERO
	root.scale = Vector3.ONE
	update_boss_enrage_windup(entry, origin, 0.04, 0.0)
	return entry

static func update_boss_enrage_windup(entry: Dictionary, origin: Vector3, ratio: float, dt: float) -> void:
	if entry.is_empty():
		return
	var root: Node3D = entry.get("root", null)
	if root == null or not is_instance_valid(root):
		return
	var r_clamped := clampf(ratio, 0.02, 1.0)
	root.global_position = Vector3(origin.x, maxf(origin.y, 0.0), origin.z)
	var rad := float(entry.get("radius", 5.4))

	var floor_mat: ShaderMaterial = entry["floor_mat"]
	floor_mat.set_shader_parameter("progress", r_clamped)
	floor_mat.set_shader_parameter("counter_flash", 0.25 + 0.55 * r_clamped)

	var pillar_cyl: MeshInstance3D = entry["pillar_cyl"]
	var p_h := lerpf(2.8, 7.6, r_clamped)
	var p_r := lerpf(1.35, 1.85, r_clamped) * (1.0 + 0.08 * sin(r_clamped * 24.0))
	pillar_cyl.scale = Vector3(p_r, p_h, p_r)
	pillar_cyl.position.y = p_h * 0.5

	var spiral_piv: Node3D = entry["spiral_piv"]
	spiral_piv.scale = Vector3(lerpf(1.1, 1.95, r_clamped), lerpf(2.4, 7.2, r_clamped), lerpf(1.1, 1.95, r_clamped))
	spiral_piv.rotation.y += dt * (4.2 + 5.5 * r_clamped)

	var halo_ring: MeshInstance3D = entry["halo_ring"]
	var ring_cyc := fmod(r_clamped * 3.0, 1.0)
	var hr_s := lerpf(rad * 0.92, rad * 0.26, ring_cyc)
	halo_ring.position.y = 0.16 + ring_cyc * 5.2
	halo_ring.scale = Vector3(hr_s, 0.45, hr_s)
	var halo_mat: StandardMaterial3D = entry["halo_mat"]
	halo_mat.albedo_color.a = (1.0 - ring_cyc * 0.72) * 0.88

static func recycle_boss_enrage_windup(entry: Dictionary) -> void:
	if entry.is_empty():
		return
	var root: Node3D = entry.get("root", null)
	if root == null or not is_instance_valid(root):
		return
	_recycle_entry(root, _pool_enrage_windup, entry, 6)

## Spawns golden counter-break explosion & callout when interrupting a boss telegraph.
static func spawn_counter_break_burst(parent: Node, pos: Vector3) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var gold := Color(1.0, 0.88, 0.20)
	spawn_burst(parent, pos + Vector3(0.0, 1.0, 0.0), gold, 0.45, 4.4, 0.32)
	spawn_hit_sparks(parent, pos + Vector3(0.0, 1.1, 0.0), gold, 18, 3.6, 0.28)
	spawn_shockwave_ring(parent, pos + Vector3(0.0, 0.18, 0.0), gold, 0.45, 5.8, 0.34)
	spawn_floating_text(parent, pos + Vector3(0.0, 2.85, 0.0), "COUNTER BREAK!!", Color(1.0, 0.92, 0.24), 1.55)

static func spawn_floor_decal(parent: Node, world_pos: Vector3, radius: float = 3.5, kind: String = "magma", duration: float = 2.4, custom_color: Color = Color(-1.0, 0.0, 0.0)) -> void:
	if parent == null:
		return
	var k := kind.to_lower()
	var mode := 5
	var primary := Color(0.46, 0.54, 0.66)
	var secondary := Color(0.07, 0.07, 0.09)
	var intensity := 1.18
	var rand_rot := true

	if k == "magma" or k == "lava":
		mode = 1
		primary = Color(0.90, 0.32, 0.10)
		secondary = Color(0.08, 0.04, 0.04)
		intensity = 1.26
	elif k == "ice" or k == "frost":
		mode = 2
		primary = Color(0.36, 0.74, 0.88)
		secondary = Color(0.08, 0.28, 0.52)
		intensity = 1.20
	elif k == "amaterasu" or k == "black_flames" or k == "black_flame" or k == "shadow":
		mode = 3
		primary = Color(0.80, 0.16, 0.38)
		secondary = Color(0.02, 0.01, 0.03)
		intensity = 1.26
	elif k == "room":
		mode = 4
		primary = Color(0.28, 0.70, 0.84)
		secondary = Color(0.06, 0.18, 0.28)
		intensity = 1.22
		rand_rot = false
	elif k == "telegraph":
		mode = 0
		primary = Color(0.90, 0.28, 0.20)
		secondary = Color(0.10, 0.03, 0.03)
		intensity = 1.22
		rand_rot = false
	elif k == "light" or k == "prism":
		mode = 5
		primary = Color(0.82, 0.68, 0.92) if custom_color.r < 0.0 else custom_color
		secondary = Color(0.14, 0.09, 0.22)
		intensity = 1.20
	elif custom_color.r >= 0.0:
		mode = 5
		primary = custom_color
		secondary = custom_color.darkened(0.75)
		intensity = 1.18

	_ensure_pool_janitor(parent)
	var entry: Dictionary = _pool_decal.pop_back() if not _pool_decal.is_empty() else {}
	var mesh_inst: MeshInstance3D
	var mat: ShaderMaterial
	if entry.is_empty():
		entry = _create_decal_entry()
	mesh_inst = entry["mi"]
	mat = entry["mat"]
	mat.set_shader_parameter("decal_mode", mode)
	mat.set_shader_parameter("primary_color", primary)
	mat.set_shader_parameter("secondary_color", secondary)
	mat.set_shader_parameter("intensity", intensity)
	mat.set_shader_parameter("progress", 0.0)
	mat.set_shader_parameter("fade", 1.0)
	mesh_inst.name = "FloorDecal"
	var diam := maxf(0.5, radius * 2.0)

	parent.add_child(mesh_inst)
	mesh_inst.global_position = Vector3(world_pos.x, maxf(world_pos.y, 0.0) + 0.065, world_pos.z)
	mesh_inst.rotation = Vector3(0.0, randf() * TAU if rand_rot else 0.0, 0.0)
	mesh_inst.scale = Vector3(0.62 * diam, 1.0, 0.62 * diam)

	var total_dur := maxf(0.25, duration)
	var hold_dur := total_dur * 0.45
	var erode_dur := total_dur * 0.55

	var tw := mesh_inst.create_tween()
	tw.tween_property(mesh_inst, "scale", Vector3(diam, 1.0, diam), minf(0.12, total_dur * 0.18)).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_interval(hold_dur)
	tw.tween_method(func(v: float) -> void:
		mat.set_shader_parameter("progress", v)
		mat.set_shader_parameter("fade", 1.0 - smoothstep(0.70, 1.0, v))
	, 0.0, 1.0, erode_dur)
	tw.tween_callback(Callable(VfxHelper, "_recycle_entry").bind(mesh_inst, _pool_decal, entry, 14))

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

	var core_mat := _make_add_mat(core_col.lerp(shell_col, 0.35), 0.78, 1.75)
	var core := _make_vfx_mesh(_get_cached_sphere(0.40, 0.80, 16, 10), core_mat)
	root.add_child(core)

	var shell_mat := _make_element_mat(shell_col, shell_col.darkened(0.45), 1.65, 0.065, 5.8, 0.66)
	var shell := _make_vfx_mesh(_get_cached_sphere(1.0, 2.0, 20, 12), shell_mat)
	root.add_child(shell)

	var t1 := _get_cached_torus(1.06, 1.20, 20, 8)
	var rmat := _make_mix_glow_mat(core_col.lerp(shell_col, 0.55), 0.84, 1.75)
	var ring1 := _make_vfx_mesh(t1, rmat)
	root.add_child(ring1)

	var ring2 := _make_vfx_mesh(t1, rmat)
	ring2.rotation_degrees = Vector3(68.0, 0.0, 42.0)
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

	var core_mat := _make_mix_glow_mat(color.lightened(0.55), 0.90, 1.95)
	var core := _make_vfx_mesh(_get_cached_cyl(beam_rad * 0.28, beam_rad * 0.28, beam_len, 12), core_mat)
	core.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	core.position = Vector3(0.0, 0.0, -beam_len * 0.5)
	root.add_child(core)

	var outer_mat := _make_element_mat(color, color.darkened(0.42), 1.65, 0.03, 7.5, 0.68)
	var outer := _make_vfx_mesh(_get_cached_cyl(beam_rad * 0.86, beam_rad * 0.86, beam_len, 16), outer_mat)
	outer.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	outer.position = Vector3(0.0, 0.0, -beam_len * 0.5)
	root.add_child(outer)

	var ring_mat := _make_mix_glow_mat(color.lightened(0.18), 0.72, 1.65)
	var ring_mesh := _get_cached_torus(beam_rad * 0.88, beam_rad * 0.98, 18, 6)
	var ring_nodes: Array[MeshInstance3D] = []
	for i in 4:
		var t_pos := lerpf(0.08, 0.90, float(i) / 3.0)
		var ring := _make_vfx_mesh(ring_mesh, ring_mat)
		ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		ring.position = Vector3(0.0, 0.0, -beam_len * t_pos)
		root.add_child(ring)
		ring_nodes.append(ring)

	var mmat := _make_starburst_mat(color, 1.78, randf_range(-PI, PI))
	var muzzle := _make_vfx_mesh(_get_unit_quad(), mmat)
	muzzle.scale = Vector3.ONE * (beam_rad * 2.1)
	root.add_child(muzzle)

	spawn_burst(parent, origin + beam_dir * beam_len, color, beam_rad * 0.60, 2.0, duration * 0.72)
	spawn_gpu_particles(parent, origin + beam_dir * (beam_len * 0.5), color, 8, 7.5, duration, 0.075)

	root.scale = Vector3(0.18, 0.18, 1.0)
	var dur := maxf(0.16, duration)
	var pop_t := minf(0.07, dur * 0.22)
	var fade_t := maxf(0.08, dur - pop_t)

	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(root, "scale", Vector3(1.24, 1.24, 1.0), pop_t).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	for rn in ring_nodes:
		tw.tween_property(rn, "scale", Vector3(1.12, 1.0, 1.12), dur * 0.85).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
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
	spawn_floor_decal(parent, center_pos, max_radius, "room", dur + 0.30)

	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = center_pos

	var dmat := _make_element_mat(Color(0.28, 0.72, 0.86), Color(0.05, 0.14, 0.24), 1.18, 0.012, 1.8, 0.30)
	dmat.set_shader_parameter("fresnel_power", 2.8)
	var dome := _make_vfx_mesh(_get_cached_sphere(1.0, 2.0, 22, 12), dmat)
	root.add_child(dome)

	var ring_mat := _make_mix_glow_mat(Color(0.36, 0.78, 0.90), 0.76, 1.24)
	var tm := _get_cached_torus(0.97, 1.02, 24, 8)
	var eq_ring := _make_vfx_mesh(tm, ring_mat)
	root.add_child(eq_ring)

	var mer_ring := _make_vfx_mesh(tm, ring_mat)
	mer_ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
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
		spire.mesh = _build_crossed_ribbon_mesh(pts, randf_range(0.22, 0.36))
		var fmat := _make_haki_mat(Color(0.015, 0.005, 0.025), Color(0.80, 0.18, 0.52), 1.32, 15.0)
		spire.material_override = fmat
		root.add_child(spire)
		mats.append(fmat)

	var smoke_mats: Array[ShaderMaterial] = []
	var smat_shared := _make_cel_smoke_mat(Color(0.10, 0.04, 0.14), Color(0.02, 0.01, 0.03), Color(0.82, 0.18, 0.42), 0.09)
	smoke_mats.append(smat_shared)
	for j in 3:
		var r_p := randf_range(0.42, 0.62)
		var puff := _make_vfx_mesh(_get_unit_sphere(), smat_shared)
		var off := Vector3(randf_range(-radius * 0.35, radius * 0.35), 0.35 + float(j) * 0.35, randf_range(-radius * 0.35, radius * 0.35))
		puff.position = off
		puff.scale = Vector3.ONE * r_p
		root.add_child(puff)
		var ptw := puff.create_tween()
		ptw.set_parallel(true)
		ptw.tween_property(puff, "position:y", off.y + randf_range(1.4, 2.3), dur)
		ptw.tween_property(puff, "scale", Vector3.ONE * (1.7 * r_p), dur)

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

	var fmat := _make_element_mat(color, color.darkened(0.46), 1.55, 0.08, 7.0, 0.54)
	fmat.set_shader_parameter("ribbon_fade", 0.85)
	var funnel := _make_vfx_mesh(_get_cached_cyl(1.65, 0.42, 3.8, 16, false, false), fmat)
	funnel.position = Vector3(0.0, 1.9, 0.0)
	spin_pivot.add_child(funnel)

	var smat := ShaderMaterial.new()
	smat.shader = SLASH_SHADER
	smat.set_shader_parameter("core_color", color.lightened(0.44))
	smat.set_shader_parameter("edge_color", Color(color.r, color.g, color.b, 1.0))
	smat.set_shader_parameter("progress", 0.0)
	smat.set_shader_parameter("intensity", 1.58)
	smat.set_shader_parameter("scroll_speed", 8.5)
	smat.set_shader_parameter("trail_mode", 0.0)
	var slash_mats: Array[ShaderMaterial] = [smat]
	var slash_mesh := _get_slash_ribbon_mesh()
	for i in 4:
		var t := float(i) / 3.0
		var ribbon := _make_vfx_mesh(slash_mesh, smat)
		var rad := lerpf(0.65, 1.75, t)
		ribbon.position = Vector3(0.0, 0.45 + t * 2.85, 0.0)
		ribbon.rotation_degrees = Vector3(12.0, float(i) * 95.0, 16.0)
		ribbon.scale = Vector3(rad, 1.0, rad)
		spin_pivot.add_child(ribbon)

	var cmat := _make_cel_smoke_mat(color.lerp(Color(0.86, 0.84, 0.78), 0.35), color.darkened(0.32), Color(0.92, 0.90, 0.86), 0.06)
	var smoke_mats: Array[ShaderMaterial] = [cmat]
	var puff_mesh := _get_cached_sphere(0.38, 0.58, 12, 6)
	for j in 3:
		var ang := (TAU / 3.0) * float(j)
		var puff := _make_vfx_mesh(puff_mesh, cmat)
		puff.position = Vector3(cos(ang) * 0.85, 0.30, sin(ang) * 0.85)
		spin_pivot.add_child(puff)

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

static func _create_punch_thrust_entry() -> Dictionary:
	var root := Node3D.new()
	var cmat := _make_element_mat(Color.WHITE, Color(0.15, 0.08, 0.06), 1.75, 0.02, 7.5, 0.64)
	cmat.set_shader_parameter("ribbon_fade", 0.90)
	cmat.set_shader_parameter("fresnel_power", 1.7)
	var cone := _make_vfx_mesh(_get_cached_cyl(0.04, 0.46, 1.65, 14, false, false), cmat)
	cone.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	root.add_child(cone)

	var wmat := _make_mix_glow_mat(Color.WHITE, 0.88, 1.85)
	var core := _make_vfx_mesh(_get_cached_cyl(0.025, 0.18, 1.32, 12, false, false), wmat)
	core.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	root.add_child(core)

	var rmat0 := _make_mix_glow_mat(Color.WHITE, 0.84, 1.65)
	var rmat1 := _make_mix_glow_mat(Color.WHITE, 0.86, 1.75)
	var thin_ring := _get_unit_torus_thin()
	var ring0 := _make_vfx_mesh(thin_ring, rmat0)
	ring0.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	root.add_child(ring0)
	var ring1 := _make_vfx_mesh(thin_ring, rmat1)
	ring1.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	root.add_child(ring1)

	return {
		"root": root,
		"cone": cone,
		"core": core,
		"cmat": cmat,
		"wmat": wmat,
		"rings": [ring0, ring1],
		"ring_mats": [rmat0, rmat1],
	}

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
	_ensure_pool_janitor(parent)
	var entry: Dictionary = _pool_punch_thrust.pop_back() if not _pool_punch_thrust.is_empty() else _create_punch_thrust_entry()
	var root: Node3D = entry["root"]
	var cone: MeshInstance3D = entry["cone"]
	var core: MeshInstance3D = entry["core"]
	var cmat: ShaderMaterial = entry["cmat"]
	var wmat: StandardMaterial3D = entry["wmat"]
	var rings: Array = entry["rings"]
	var ring_mats: Array = entry["ring_mats"]

	var d_n := dir.normalized()
	if d_n.length_squared() < 0.001:
		d_n = Vector3.FORWARD
	parent.add_child(root)
	root.global_position = origin
	var up := Vector3.UP if absf(d_n.y) < 0.95 else Vector3.RIGHT
	root.look_at(origin + d_n, up)
	root.scale = Vector3.ONE

	cmat.set_shader_parameter("primary_color", color)
	cmat.set_shader_parameter("secondary_color", color.darkened(0.65))
	cmat.set_shader_parameter("dissolve", 0.0)
	cmat.set_shader_parameter("base_alpha", 0.66)

	var core_tint := color.lightened(0.55)
	wmat.albedo_color = Color(core_tint.r, core_tint.g, core_tint.b, 0.88)
	wmat.emission = core_tint

	cone.position = Vector3(0.0, 0.0, -0.50 * scale_mult)
	cone.scale = Vector3(0.85 * scale_mult, 0.40 * scale_mult, 0.85 * scale_mult)
	core.position = Vector3(0.0, 0.0, -0.42 * scale_mult)
	core.scale = Vector3(0.85 * scale_mult, 0.40 * scale_mult, 0.85 * scale_mult)

	for idx in rings.size():
		var rcol := color.darkened(0.20) if idx == 0 else color.lightened(0.48)
		var rm_mat: StandardMaterial3D = ring_mats[idx]
		rm_mat.albedo_color = Color(rcol.r, rcol.g, rcol.b, 0.84)
		rm_mat.emission = color
		var rm: MeshInstance3D = rings[idx]
		var r_rad := (0.34 + float(idx) * 0.16) * scale_mult
		rm.scale = Vector3(r_rad, r_rad, r_rad)
		rm.position = Vector3(0.0, 0.0, (-0.22 - float(idx) * 0.30) * scale_mult)

	var dur := maxf(0.10, duration)
	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(cone, "scale", Vector3(1.12 * scale_mult, 1.38 * scale_mult, 1.12 * scale_mult), dur).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(cone, "position:z", -1.10 * scale_mult, dur).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(core, "scale", Vector3(1.00 * scale_mult, 1.32 * scale_mult, 1.00 * scale_mult), dur).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(core, "position:z", -0.96 * scale_mult, dur).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(v: float) -> void: cmat.set_shader_parameter("dissolve", v), 0.0, 1.0, dur * 0.65).set_delay(dur * 0.35)
	tw.tween_property(wmat, "albedo_color:a", 0.0, dur * 0.55).set_delay(dur * 0.35)
	for j in rings.size():
		var r_end := (0.34 + float(j) * 0.16) * scale_mult
		var rm: MeshInstance3D = rings[j]
		var rm_mat: StandardMaterial3D = ring_mats[j]
		tw.tween_property(rm, "scale", Vector3(r_end * 1.75, r_end, r_end * 1.75), dur).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw.tween_property(rm, "position:z", (-0.72 - float(j) * 0.48) * scale_mult, dur).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw.tween_property(rm_mat, "albedo_color:a", 0.0, dur * 0.60).set_delay(dur * 0.40)
	tw.chain().tween_callback(Callable(VfxHelper, "_recycle_entry").bind(root, _pool_punch_thrust, entry, 16))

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
	omat.albedo_color = Color(outer_col.r, outer_col.g, outer_col.b, 0.70)
	omat.emission_enabled = true
	omat.emission = outer_col
	omat.emission_energy_multiplier = 1.18
	omat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	omat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	omat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var outer_beam := _make_vfx_mesh(_get_cached_cyl(radius * 1.05, radius * 0.82, length, 16), omat)
	outer_beam.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	outer_beam.position = Vector3(0.0, 0.0, -length * 0.5)
	root.add_child(outer_beam)

	var cmat := StandardMaterial3D.new()
	var tinted_core := core_col.lerp(outer_col, 0.35)
	cmat.albedo_color = Color(tinted_core.r, tinted_core.g, tinted_core.b, 0.84)
	cmat.emission_enabled = true
	cmat.emission = tinted_core
	cmat.emission_energy_multiplier = 1.26
	cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var core_beam := _make_vfx_mesh(_get_cached_cyl(radius * 0.38, radius * 0.34, length, 12), cmat)
	core_beam.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	core_beam.position = Vector3(0.0, 0.0, -length * 0.5)
	root.add_child(core_beam)

	var r_mats: Array[StandardMaterial3D] = []
	var rings: Array[MeshInstance3D] = []
	var ring_mesh := _get_cached_torus(radius * 0.90, radius * 1.02, 16, 6)
	var rmat := _make_mix_glow_mat(outer_col, 0.72, 1.58)
	r_mats.append(rmat)
	for i in 4:
		var rm := _make_vfx_mesh(ring_mesh, rmat)
		rm.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		rm.position = Vector3(0.0, 0.0, -(minf(length * 0.14, 0.8) + float(i) * (length * 0.24)))
		root.add_child(rm)
		rings.append(rm)

	for s_step in 3:
		var gp := origin + d_n * (minf(length * 0.22, 1.8) + float(s_step) * (length * 0.28))
		spawn_floor_decal(parent, Vector3(gp.x, 0.05, gp.z), radius * 1.05, "burn", 1.2, outer_col)

	if DisplayServer.get_name() != "headless":
		spawn_gpu_particles(parent, origin + d_n * 1.8, outer_col, 8, 7.5, duration, 0.075)

	root.scale = Vector3(0.45, 0.45, 0.15)
	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(root, "scale", Vector3(1.15, 1.15, 1.0), duration * 0.28).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(omat, "albedo_color:a", 0.0, duration * 0.45).set_delay(duration * 0.55)
	tw.tween_property(cmat, "albedo_color:a", 0.0, duration * 0.4).set_delay(duration * 0.55)
	for j in rings.size():
		tw.tween_property(rings[j], "scale", Vector3(1.12, 1.0, 1.12), duration * 0.8)
	for rm_alpha in r_mats:
		tw.tween_property(rm_alpha, "albedo_color:a", 0.0, duration * 0.6).set_delay(duration * 0.35)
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
	var core := _make_vfx_mesh(_get_cached_sphere(radius * 0.38, radius * 0.76, 12, 6), c_mat)
	root.add_child(core)

	var o_mat := _make_mix_glow_mat(outer_col, 0.58, 1.50)
	var shell := _make_vfx_mesh(_get_cached_sphere(radius * 0.70, radius * 1.40, 12, 6), o_mat)
	root.add_child(shell)

	var t_mats: Array[StandardMaterial3D] = []
	var rings: Array[MeshInstance3D] = []
	var tilts := [Vector3(24.0, 0.0, 32.0), Vector3(-52.0, 18.0, -28.0), Vector3(76.0, -20.0, 14.0)]
	for i in 3:
		var rm := _make_vfx_mesh(_get_cached_torus(radius * (0.68 + float(i) * 0.14), radius * (0.80 + float(i) * 0.15), 16, 8))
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
	var cmat: StandardMaterial3D = _static_mat_cache.get("crow_mat", null)
	if cmat == null:
		cmat = StandardMaterial3D.new()
		cmat.albedo_color = Color(0.04, 0.04, 0.08)
		cmat.emission_enabled = true
		cmat.emission = Color(0.65, 0.06, 0.14)
		cmat.emission_energy_multiplier = 0.8
		_static_mat_cache["crow_mat"] = cmat

	var wing_mesh := _get_cached_box(Vector3(0.26, 0.03, 0.11))
	for i in count:
		var crow := Node3D.new()
		parent.add_child(crow)
		var spread := d_n.rotated(Vector3.UP, randf_range(-0.95, 0.95))
		crow.global_position = origin + Vector3(randf_range(-0.6, 0.6), randf_range(0.5, 1.5), randf_range(-0.6, 0.6))
		for side in [-1.0, 1.0]:
			var wing := _make_vfx_mesh(wing_mesh, cmat)
			wing.position = Vector3(side * 0.13, 0.0, 0.0)
			wing.rotation_degrees = Vector3(0.0, side * 14.0, side * 24.0)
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
	fmat.albedo_color = Color(0.03, 0.02, 0.05, 0.92)
	fmat.emission_enabled = true
	fmat.emission = Color(0.60, 0.14, 0.74)
	fmat.emission_energy_multiplier = 1.20
	fmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	var flame_mesh := _get_unit_spike()
	for i in 10:
		var ang := float(i) * TAU / 10.0 + randf_range(-0.2, 0.2)
		var dist := radius * (0.2 if i < 2 else randf_range(0.35, 0.85))
		var h := randf_range(0.9, 1.85)
		var br := randf_range(0.24, 0.38)
		var sp := _make_vfx_mesh(flame_mesh, fmat)
		sp.scale = Vector3(br * 2.0, h, br * 2.0)
		sp.position = Vector3(cos(ang) * dist, h * 0.45, sin(ang) * dist)
		sp.rotation_degrees = Vector3(randf_range(-10.0, 10.0), 0.0, randf_range(-10.0, 10.0))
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

	var rmat := _make_mix_glow_mat(color, 0.80, 1.65)
	var b_mats: Array[StandardMaterial3D] = [rmat]
	var tiers: Array[MeshInstance3D] = []
	for ti in 5:
		var frac := float(ti) / 4.0
		var r_here := radius * (0.45 + frac * 0.75)
		var rm := _make_vfx_mesh(_get_unit_torus(), rmat)
		rm.scale = Vector3(r_here, r_here, r_here)
		rm.position = Vector3(0.0, 0.35 + frac * height, 0.0)
		rm.rotation_degrees = Vector3(randf_range(-14.0, 14.0), float(ti) * 45.0, randf_range(-14.0, 14.0))
		root.add_child(rm)
		tiers.append(rm)

	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(root, "rotation_degrees:y", 720.0, duration)
	for j in tiers.size():
		tw.tween_property(tiers[j], "scale", tiers[j].scale * Vector3(1.35, 1.0, 1.35), duration)
	for b_m in b_mats:
		tw.tween_property(b_m, "albedo_color:a", 0.0, duration * 0.45).set_delay(duration * 0.5)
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
	var icemat: StandardMaterial3D = _static_mat_cache.get("glacier_ice", null)
	if icemat == null:
		icemat = StandardMaterial3D.new()
		icemat.albedo_color = Color(0.56, 0.84, 0.94, 0.84)
		icemat.emission_enabled = true
		icemat.emission = Color(0.32, 0.72, 0.88)
		icemat.emission_energy_multiplier = 1.22
		icemat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		icemat.roughness = 0.20
		_static_mat_cache["glacier_ice"] = icemat

	var spike_mesh := _get_unit_spike()
	for i in count:
		var dist := 1.1 + float(i) * 1.05
		var lat := (float(i % 2) * 2.0 - 1.0) * 0.35
		var perp := d_n.cross(Vector3.UP).normalized()
		var pos := Vector3(origin.x, 0.0, origin.z) + d_n * dist + perp * lat
		var h := 1.45 + float(i) * 0.25
		var br := 0.32 + float(i) * 0.03
		var sp := _make_vfx_mesh(spike_mesh, icemat)
		parent.add_child(sp)
		sp.global_position = pos + Vector3(0.0, h * 0.42, 0.0)
		sp.look_at(sp.global_position + d_n + Vector3(0.0, 0.6, 0.0), Vector3.UP)
		sp.rotate_object_local(Vector3.RIGHT, deg_to_rad(52.0))

		var tgt_scl := Vector3(br * 2.0, h, br * 2.0)
		sp.scale = Vector3(br * 2.0, 0.08 * h, br * 2.0)
		var delay := float(i) * 0.035
		var tw := sp.create_tween()
		tw.tween_property(sp, "scale", tgt_scl, 0.14).set_delay(delay).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw.tween_property(sp, "scale", Vector3(0.4 * br, 0.05 * h, 0.4 * br), duration * 0.35).set_delay(duration * 0.45)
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
		spawn_punch_thrust(parent, origin + d_n * 0.3, up_d, color.lightened(0.22), 1.60 * scale_mult, 0.26)
		spawn_slash_arc(parent, origin + Vector3(0.0, 0.25, 0.0) + d_n * 0.4, d_n, color.lightened(0.15), Vector3(2.6 * scale_mult, 0.30, 1.15), 0.26, 86.0)
		spawn_shockwave_ring(parent, Vector3(origin.x, 0.14, origin.z), color, 0.35, 3.2 * scale_mult, 0.24)
	elif kind == "dragon_claw":
		for ang in [-20.0, 0.0, 20.0]:
			var arc_col := color.lightened(0.25) if ang == 0.0 else color
			spawn_slash_arc(parent, tip_pos + Vector3(0.0, 0.08 * ang * 0.05, 0.0), d_n, arc_col, Vector3(3.0 * scale_mult, 0.28, 1.25), 0.26, ang)
		spawn_shockwave_ring(parent, tip_pos, color, 0.30, 3.1 * scale_mult, 0.24)
	elif kind == "hook" or kind == "flurry":
		var tilt := -22.0 if kind == "flurry" else 18.0
		spawn_slash_arc(parent, origin + d_n * 0.45, d_n, color.lightened(0.20), Vector3(2.45 * scale_mult, 0.28, 1.10), 0.24, tilt)
		spawn_punch_thrust(parent, origin + d_n * 0.3, d_n, color, 1.42 * scale_mult, 0.22)
		spawn_shockwave_ring(parent, tip_pos, color.lightened(0.25), 0.22, 2.4 * scale_mult, 0.20)
	else:
		spawn_punch_thrust(parent, origin + d_n * 0.28, d_n, color, 1.35 * scale_mult, 0.20)
		spawn_slash_arc(parent, origin + d_n * 0.48, d_n, color.lightened(0.22), Vector3(2.05 * scale_mult, 0.24, 0.96), 0.20, 12.0)
		spawn_shockwave_ring(parent, tip_pos, color, 0.18, 1.95 * scale_mult, 0.18)

# ==============================================================================
# UNIFIED 6-ELEMENT MULTI-LAYER VFX + 1:1 HITBOX BOUNDARY SYNC ENGINE
# ==============================================================================

const ELEMENT_PALETTES := {
	"flame": {
		"pattern": 1.0,
		"primary": Color(0.92, 0.40, 0.14),
		"secondary": Color(0.68, 0.15, 0.08),
		"core": Color(0.96, 0.82, 0.44),
		"ink": Color(0.14, 0.04, 0.02, 1.0),
		"smoke_lit": Color(0.84, 0.46, 0.24),
		"smoke_shadow": Color(0.22, 0.09, 0.08),
	},
	"lightning_haki": {
		"pattern": 2.0,
		"primary": Color(0.86, 0.22, 0.34),
		"secondary": Color(0.38, 0.10, 0.34),
		"core": Color(0.95, 0.78, 0.42),
		"ink": Color(0.03, 0.01, 0.05, 1.0),
		"smoke_lit": Color(0.46, 0.18, 0.40),
		"smoke_shadow": Color(0.08, 0.04, 0.10),
	},
	"wind_blade": {
		"pattern": 3.0,
		"primary": Color(0.24, 0.76, 0.56),
		"secondary": Color(0.09, 0.40, 0.34),
		"core": Color(0.78, 0.93, 0.86),
		"ink": Color(0.03, 0.10, 0.08, 1.0),
		"smoke_lit": Color(0.74, 0.86, 0.80),
		"smoke_shadow": Color(0.18, 0.34, 0.32),
	},
	"ice_prism": {
		"pattern": 4.0,
		"primary": Color(0.32, 0.74, 0.90),
		"secondary": Color(0.40, 0.34, 0.78),
		"core": Color(0.84, 0.93, 0.96),
		"ink": Color(0.04, 0.09, 0.22, 1.0),
		"smoke_lit": Color(0.78, 0.88, 0.93),
		"smoke_shadow": Color(0.26, 0.40, 0.66),
	},
	"shadow_cyber": {
		"pattern": 5.0,
		"primary": Color(0.28, 0.72, 0.84),
		"secondary": Color(0.74, 0.22, 0.48),
		"core": Color(0.82, 0.91, 0.95),
		"ink": Color(0.03, 0.03, 0.09, 1.0),
		"smoke_lit": Color(0.36, 0.20, 0.42),
		"smoke_shadow": Color(0.07, 0.04, 0.10),
	},
	"martial_impact": {
		"pattern": 0.0,
		"primary": Color(0.92, 0.64, 0.24),
		"secondary": Color(0.66, 0.28, 0.12),
		"core": Color(0.95, 0.88, 0.66),
		"ink": Color(0.08, 0.05, 0.04, 1.0),
		"smoke_lit": Color(0.86, 0.83, 0.78),
		"smoke_shadow": Color(0.48, 0.48, 0.54),
	},
}

static func resolve_accessory_element(
	acc_id: int,
	is_awakened: bool = false,
	awakening_stage: int = 1,
	move_tag: String = ""
) -> String:
	var tag := move_tag.to_lower()
	if tag.find("red_hawk") >= 0 or tag.find("flame") >= 0 or tag.find("fire") >= 0 or tag.find("magma") >= 0 or tag.find("bolo") >= 0 or tag.find("susanoo") >= 0:
		return "flame"
	if tag.find("amaterasu") >= 0 or tag.find("crow") >= 0 or tag.find("zed") >= 0 or tag.find("shadow") >= 0:
		return "shadow_cyber"
	if tag.find("thunder") >= 0 or tag.find("haki") >= 0 or tag.find("kamusari") >= 0 or tag.find("lightning") >= 0 or tag.find("charge_break") >= 0 or tag.find("radio") >= 0:
		return "lightning_haki"
	if tag.find("ice") >= 0 or tag.find("glacier") >= 0 or tag.find("lux") >= 0 or tag.find("light") >= 0 or tag.find("spark") >= 0 or tag.find("gravity") >= 0:
		return "ice_prism"
	if tag.find("wind") >= 0 or tag.find("gust") >= 0 or tag.find("yasuo") >= 0 or tag.find("sanzen") >= 0 or tag.find("room") >= 0 or tag.find("gamma") >= 0:
		return "wind_blade"

	match acc_id:
		CharacterStyleData.AccessoryId.FLAME_GAUNTLET, CharacterStyleData.AccessoryId.ADMIRAL_MAGMA:
			return "flame"
		CharacterStyleData.AccessoryId.LIGHTNING_CLAW, CharacterStyleData.AccessoryId.OP_SHANKS, CharacterStyleData.AccessoryId.OP_KAIDO:
			return "lightning_haki"
		CharacterStyleData.AccessoryId.GRAVITY_HAMMER:
			return "lightning_haki" if is_awakened else "ice_prism"
		CharacterStyleData.AccessoryId.WIND_KATANA, CharacterStyleData.AccessoryId.OP_LAW:
			return "wind_blade"
		CharacterStyleData.AccessoryId.LOL_YASUO:
			return "flame" if is_awakened else "wind_blade"
		CharacterStyleData.AccessoryId.ADMIRAL_ICE, CharacterStyleData.AccessoryId.ADMIRAL_LIGHT, CharacterStyleData.AccessoryId.LOL_LUX:
			return "ice_prism"
		CharacterStyleData.AccessoryId.CYBER_BLADE, CharacterStyleData.AccessoryId.LOL_ZED, CharacterStyleData.AccessoryId.NARUTO_ITACHI:
			return "shadow_cyber"
		CharacterStyleData.AccessoryId.LOL_LEESIN:
			return "lightning_haki" if is_awakened else "martial_impact"
		CharacterStyleData.AccessoryId.RASENGAN_SCROLL:
			return "flame" if (is_awakened and awakening_stage >= 1) else "martial_impact"
		CharacterStyleData.AccessoryId.RUBBER_FIST, CharacterStyleData.AccessoryId.NARUTO_PAIN:
			return "flame" if (acc_id == CharacterStyleData.AccessoryId.RUBBER_FIST and is_awakened) else "martial_impact"
	return "martial_impact"

static func get_element_palette(element_id: String, tint_override: Color = Color(-1.0, 0.0, 0.0)) -> Dictionary:
	var key := element_id if ELEMENT_PALETTES.has(element_id) else "martial_impact"
	var base: Dictionary = ELEMENT_PALETTES[key].duplicate()
	base["pattern_mode"] = float(base.get("pattern", 0.0))
	if tint_override.r >= 0.0:
		if key == "lightning_haki":
			# Differentiate electric blue/gold (Lightning Claw, Lee Sin Storm Dragon) vs crimson conqueror haki (Shanks, Kaido)
			if tint_override.b > tint_override.r + 0.12:
				base["primary"] = Color(0.30, 0.70, 0.88)
				base["secondary"] = Color(0.32, 0.26, 0.78)
				base["core"] = Color(0.88, 0.92, 0.96)
			elif tint_override.g > tint_override.b + 0.25 and tint_override.r > 0.70:
				base["primary"] = Color(0.92, 0.72, 0.24)
				base["secondary"] = Color(0.28, 0.52, 0.84)
				base["core"] = Color(0.95, 0.90, 0.68)
			else:
				base["primary"] = base["primary"].lerp(tint_override, 0.24)
		elif key == "ice_prism":
			# Golden rainbow prism variant for Kizaru / Lux vs cool frost crystal for Aokiji
			if tint_override.r > 0.72 and tint_override.g > 0.62 and tint_override.b < 0.62:
				base["primary"] = Color(0.92, 0.76, 0.28)
				base["secondary"] = Color(0.64, 0.34, 0.82)
				base["core"] = Color(0.96, 0.90, 0.72)
				base["ink"] = Color(0.14, 0.06, 0.16, 1.0)
				base["smoke_lit"] = Color(0.90, 0.82, 0.56)
				base["smoke_shadow"] = Color(0.42, 0.28, 0.60)
			elif tint_override.r > 0.45 and tint_override.b > 0.75:
				base["primary"] = base["primary"].lerp(tint_override, 0.55)
		elif key == "shadow_cyber":
			if tint_override.r > tint_override.b + 0.10:
				base["primary"] = Color(0.84, 0.22, 0.44)
				base["secondary"] = Color(0.32, 0.09, 0.32)
				base["core"] = Color(0.94, 0.66, 0.78)
		elif key == "wind_blade":
			if tint_override.b > tint_override.g + 0.08:
				base["primary"] = base["primary"].lerp(tint_override, 0.55)
				base["secondary"] = Color(0.10, 0.36, 0.50)
		elif key == "martial_impact":
			base["primary"] = tint_override.lerp(Color(0.90, 0.70, 0.30), 0.32)
			base["secondary"] = tint_override.darkened(0.55)
			base["core"] = tint_override.lerp(Color(0.95, 0.90, 0.74), 0.58)
	return base

static func spawn_punch_thrust_exact(
	parent: Node,
	origin: Vector3,
	dir: Vector3,
	color: Color,
	reach_len: float = 2.4,
	half_width: float = 0.85,
	duration: float = 0.18
) -> void:
	# Unit punch cone tip reaches -2.24 * z_scale in spawn_punch_thrust
	var z_s := clampf(reach_len / 2.24, 0.45, 3.2)
	var w_s := clampf(half_width / 0.52, 0.45, 2.8)
	var eff_scale := clampf((z_s + w_s) * 0.5, 0.50, 2.8)
	spawn_punch_thrust(parent, origin, dir, color, eff_scale, duration)

static func _create_elem_atk_entry() -> Dictionary:
	var root := Node3D.new()
	var arc_piv := Node3D.new()
	root.add_child(arc_piv)

	var smat_a := ShaderMaterial.new()
	smat_a.shader = SLASH_SHADER
	smat_a.set_shader_parameter("trail_mode", 0.0)
	smat_a.set_shader_parameter("intensity", 1.18)
	smat_a.set_shader_parameter("scroll_speed", 8.2)
	_bind_optional_vfx_tex(smat_a, PackedStringArray(["res://assets/textures/vfx/slash_ribbon_trail.png"]))
	var arc_a := _make_vfx_mesh(_get_slash_ribbon_mesh(), smat_a)
	arc_piv.add_child(arc_a)

	var smat_b := ShaderMaterial.new()
	smat_b.shader = SLASH_SHADER
	smat_b.set_shader_parameter("trail_mode", 0.0)
	smat_b.set_shader_parameter("intensity", 1.08)
	smat_b.set_shader_parameter("scroll_speed", 9.4)
	_bind_optional_vfx_tex(smat_b, PackedStringArray(["res://assets/textures/vfx/slash_ribbon_trail.png"]))
	var arc_b := _make_vfx_mesh(_get_slash_ribbon_mesh(), smat_b)
	arc_piv.add_child(arc_b)

	var emat_core := _make_element_mat(Color.WHITE, Color.BLACK, 1.18, 0.04, 6.2, 0.52)
	emat_core.set_shader_parameter("ribbon_fade", 0.86)
	emat_core.set_shader_parameter("fresnel_power", 1.65)
	var core_cone := _make_vfx_mesh(_get_unit_shock_cone(), emat_core)
	core_cone.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	root.add_child(core_cone)

	var rmat := _make_mix_glow_mat(Color.WHITE, 0.52, 1.16)
	var ring := _make_vfx_mesh(_get_unit_torus_thin(), rmat)
	root.add_child(ring)

	var dmat := _make_mix_glow_mat(Color.WHITE, 0.82, 1.20)
	var debris: Array[MeshInstance3D] = []
	for _i in 4:
		var dm := _make_vfx_mesh(_get_unit_hex_prism(), dmat)
		root.add_child(dm)
		debris.append(dm)

	var pmat := _make_cel_smoke_mat(Color(0.86, 0.83, 0.78), Color(0.48, 0.48, 0.54), Color(0.92, 0.90, 0.86), 0.06)
	var puffs: Array[MeshInstance3D] = []
	for _j in 2:
		var pm := _make_vfx_mesh(_get_unit_sphere(), pmat)
		root.add_child(pm)
		puffs.append(pm)

	return {
		"root": root,
		"arc_piv": arc_piv,
		"arc_a": arc_a,
		"arc_b": arc_b,
		"smat_a": smat_a,
		"smat_b": smat_b,
		"core_cone": core_cone,
		"emat_core": emat_core,
		"ring": ring,
		"rmat": rmat,
		"debris": debris,
		"dmat": dmat,
		"puffs": puffs,
		"pmat": pmat,
	}

static func _create_elem_hit_entry() -> Dictionary:
	var root := Node3D.new()
	var smat_a := _make_starburst_mat(Color.WHITE, 1.22, 0.0)
	var star_a := _make_vfx_mesh(_get_unit_quad(), smat_a)
	root.add_child(star_a)

	var smat_b := _make_starburst_mat(Color.WHITE, 1.12, 0.55)
	var star_b := _make_vfx_mesh(_get_unit_quad(), smat_b)
	root.add_child(star_b)

	var rmat := _make_mix_glow_mat(Color.WHITE, 0.60, 1.18)
	var ring := _make_vfx_mesh(_get_unit_torus_thin(), rmat)
	root.add_child(ring)

	var shmat := _make_mix_glow_mat(Color.WHITE, 0.82, 1.22)
	var shards: Array[MeshInstance3D] = []
	for _i in 5:
		var sh := _make_vfx_mesh(_get_unit_hex_prism(), shmat)
		root.add_child(sh)
		shards.append(sh)

	var pmat := _make_cel_smoke_mat(Color(0.86, 0.83, 0.78), Color(0.48, 0.48, 0.54), Color(0.92, 0.90, 0.86), 0.06)
	var puff := _make_vfx_mesh(_get_unit_sphere(), pmat)
	root.add_child(puff)

	return {
		"root": root,
		"star_a": star_a,
		"smat_a": smat_a,
		"star_b": star_b,
		"smat_b": smat_b,
		"ring": ring,
		"rmat": rmat,
		"shards": shards,
		"shmat": shmat,
		"puff": puff,
		"pmat": pmat,
	}

static func spawn_elemental_attack_vfx(
	parent: Node,
	origin: Vector3,
	dir: Vector3,
	element_id: String,
	reach: float,
	width: float,
	col: Color,
	is_heavy: bool = false,
	center_offset: float = -1.0,
	tilt_deg: float = 14.0,
	duration: float = 0.22
) -> void:
	if not _can_spawn_vfx(parent):
		return
	_ensure_pool_janitor(parent)

	var d_n := Vector3(dir.x, 0.0, dir.z)
	if d_n.length_squared() < 0.0001:
		d_n = Vector3.FORWARD
	else:
		d_n = d_n.normalized()

	var eff_radius := maxf(0.55, width)
	var c_off := center_offset if center_offset >= 0.0 else maxf(0.0, reach - eff_radius)
	var hit_center := origin + d_n * c_off
	var floor_y := maxf(0.0, origin.y - 0.85) + 0.14

	var entry: Dictionary = _pool_elem_atk.pop_back() if not _pool_elem_atk.is_empty() else _create_elem_atk_entry()
	var root: Node3D = entry["root"]
	var arc_piv: Node3D = entry["arc_piv"]
	var arc_a: MeshInstance3D = entry["arc_a"]
	var arc_b: MeshInstance3D = entry["arc_b"]
	var smat_a: ShaderMaterial = entry["smat_a"]
	var smat_b: ShaderMaterial = entry["smat_b"]
	var core_cone: MeshInstance3D = entry["core_cone"]
	var emat_core: ShaderMaterial = entry["emat_core"]
	var ring: MeshInstance3D = entry["ring"]
	var rmat: StandardMaterial3D = entry["rmat"]
	var debris: Array = entry["debris"]
	var dmat: StandardMaterial3D = entry["dmat"]
	var puffs: Array = entry["puffs"]
	var pmat: ShaderMaterial = entry["pmat"]

	var pal := get_element_palette(element_id, col)
	var pri: Color = pal["primary"]
	var sec: Color = pal["secondary"]
	var core_c: Color = pal["core"]
	var ink_c: Color = pal["ink"]
	var pat := float(pal["pattern_mode"])

	parent.add_child(root)
	root.global_position = hit_center
	root.rotation = Vector3.ZERO
	root.scale = Vector3.ONE
	root.look_at(hit_center + d_n, Vector3.UP)

	arc_piv.position = Vector3.ZERO
	arc_piv.rotation_degrees = Vector3(0.0, 0.0, tilt_deg)

	smat_a.set_shader_parameter("core_color", pri.lerp(core_c, 0.54))
	smat_a.set_shader_parameter("edge_color", pri)
	smat_a.set_shader_parameter("secondary_color", sec)
	smat_a.set_shader_parameter("use_secondary", 1.0 if pat > 0.5 else 0.0)
	smat_a.set_shader_parameter("pattern_mode", pat)
	smat_a.set_shader_parameter("ink_color", ink_c)
	smat_a.set_shader_parameter("intensity", 1.18 if is_heavy else 1.12)
	smat_a.set_shader_parameter("progress", 0.0)

	smat_b.set_shader_parameter("core_color", pri.lerp(core_c, 0.36))
	smat_b.set_shader_parameter("edge_color", sec)
	smat_b.set_shader_parameter("secondary_color", pri)
	smat_b.set_shader_parameter("use_secondary", 1.0)
	smat_b.set_shader_parameter("pattern_mode", pat)
	smat_b.set_shader_parameter("ink_color", ink_c)
	smat_b.set_shader_parameter("intensity", 1.08)
	smat_b.set_shader_parameter("progress", 0.0)

	# _get_slash_ribbon_mesh outer_r == 1.34 -> arc edge sits strictly at eff_radius (1:1 hitbox match!)
	var arc_end_s := maxf(0.35, eff_radius / 1.34)
	var arc_b_end_s := arc_end_s * (0.98 if (element_id == "shadow_cyber" or element_id == "wind_blade") else 0.90)
	arc_a.visible = true
	arc_b.visible = true
	arc_a.scale = Vector3(arc_end_s * 0.44, 1.0, arc_end_s * 0.44)
	arc_b.scale = Vector3(arc_b_end_s * 0.40, 1.0, arc_b_end_s * 0.40)
	if element_id == "shadow_cyber":
		# Signature X-cross double blade slice!
		arc_a.rotation_degrees = Vector3(0.0, -56.0, 28.0)
		arc_b.rotation_degrees = Vector3(0.0, 56.0, -28.0)
	elif element_id == "wind_blade":
		# Twin crescent cyclone blades opposing each other
		arc_a.rotation_degrees = Vector3(0.0, -64.0, 8.0)
		arc_b.rotation_degrees = Vector3(0.0, 118.0, -14.0)
	else:
		arc_a.rotation_degrees = Vector3(0.0, -54.0, 0.0)
		arc_b.rotation_degrees = Vector3(0.0, -68.0, 16.0 if is_heavy else 10.0)

	# Directional shock cone bounded strictly between attacker waist (+c_off) and front hit rim (-eff_radius)
	var cone_span := clampf(c_off + eff_radius, 0.95, reach)
	var cone_w := clampf(eff_radius * (0.54 if element_id == "martial_impact" else 0.44), 0.35, eff_radius * 0.80)
	emat_core.set_shader_parameter("primary_color", pri)
	emat_core.set_shader_parameter("secondary_color", sec)
	emat_core.set_shader_parameter("pattern_mode", pat)
	emat_core.set_shader_parameter("dissolve", 0.0)
	emat_core.set_shader_parameter("base_alpha", 0.36 if is_heavy else 0.28)
	core_cone.visible = true
	core_cone.position = Vector3(0.0, 0.0, c_off - cone_span * 0.35)
	core_cone.scale = Vector3(cone_w * 0.65, cone_span * 0.35, cone_w * 0.65)

	# Horizontal razor perimeter ring showing exact melee AoE hitbox radius!
	ring.visible = true
	ring.position = Vector3(0.0, floor_y - hit_center.y, 0.0)
	ring.rotation = Vector3.ZERO
	ring.scale = Vector3(eff_radius * 0.28, eff_radius * 0.16, eff_radius * 0.28)
	rmat.albedo_color = Color(pri.r, pri.g, pri.b, 0.56)
	rmat.emission = pri

	# 4 attribute debris pieces kept strictly inside eff_radius * 0.90
	dmat.albedo_color = Color(core_c.r, core_c.g, core_c.b, 0.90)
	dmat.emission = pri
	var shard_mesh: Mesh = _get_unit_hex_prism() if element_id == "ice_prism" else (_get_spark_streak_mesh() if element_id != "flame" else _get_unit_box())
	var deb_start_pos: Array[Vector3] = []
	var deb_end_pos: Array[Vector3] = []
	var deb_cnt := 4 if is_heavy else 3
	for i in 4:
		var dm: MeshInstance3D = debris[i]
		if i >= deb_cnt:
			dm.visible = false
			deb_start_pos.append(Vector3.ZERO)
			deb_end_pos.append(Vector3.ZERO)
			continue
		dm.visible = true
		dm.mesh = shard_mesh
		var ang := lerpf(-1.05, 1.05, float(i) / maxf(1.0, float(deb_cnt - 1)))
		var p_s := Vector3(sin(ang) * eff_radius * 0.26, -0.15 + float(i % 2) * 0.22, -cos(ang) * eff_radius * 0.26)
		var r_end := eff_radius * randf_range(0.68, 0.88)
		var y_rise := randf_range(0.38, 0.92) if element_id == "flame" else randf_range(-0.18, 0.44)
		var p_e := Vector3(sin(ang) * r_end, y_rise, -cos(ang) * r_end)
		dm.position = p_s
		deb_start_pos.append(p_s)
		deb_end_pos.append(p_e)
		if element_id == "ice_prism":
			dm.scale = Vector3(0.30, 0.56, 0.30)
			dm.rotation_degrees = Vector3(randf_range(-35, 35), rad_to_deg(ang), randf_range(-35, 35))
		elif element_id == "flame":
			dm.scale = Vector3(0.11, 0.28, 0.11)
			dm.rotation_degrees = Vector3(25.0, rad_to_deg(ang), 18.0)
		elif element_id == "wind_blade" or element_id == "shadow_cyber":
			dm.scale = Vector3(1.15, eff_radius * 0.36, 0.35)
			dm.rotation_degrees = Vector3(90.0, rad_to_deg(ang) + 25.0, 20.0)
		else:
			dm.scale = Vector3(1.15, eff_radius * 0.44, 1.15)
			dm.rotation_degrees = Vector3(84.0, rad_to_deg(ang), 0.0)

	# 2 compact low-profile cel-smoke ground tufts at outer trailing corners (never blocking fighters!)
	pmat.set_shader_parameter("lit_color", pal["smoke_lit"])
	pmat.set_shader_parameter("shadow_color", pal["smoke_shadow"])
	pmat.set_shader_parameter("rim_color", core_c)
	pmat.set_shader_parameter("dissolve", 0.28)
	var puff_starts: Array[Vector3] = []
	var puff_ends: Array[Vector3] = []
	var puff_base_s := clampf(eff_radius * 0.08, 0.11, 0.18)
	var puff_end_s := clampf(eff_radius * 0.13, 0.18, 0.28)
	for j in 2:
		var pm: MeshInstance3D = puffs[j]
		var side := -1.0 if j == 0 else 1.0
		var ps := Vector3(side * eff_radius * 0.46, floor_y - hit_center.y + 0.06, -eff_radius * 0.26)
		var pe := Vector3(side * eff_radius * 0.78, floor_y - hit_center.y + 0.24, -eff_radius * 0.56)
		pm.visible = true
		pm.position = ps
		pm.scale = Vector3(1.15, 0.46, 1.15) * puff_base_s
		puff_starts.append(ps)
		puff_ends.append(pe)

	var dur := maxf(0.14, duration)
	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(arc_a, "scale", Vector3(arc_end_s, 1.0, arc_end_s), dur).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(arc_b, "scale", Vector3(arc_b_end_s, 1.0, arc_b_end_s), dur).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	if element_id == "shadow_cyber":
		tw.tween_property(arc_a, "rotation_degrees:y", 62.0, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(arc_b, "rotation_degrees:y", -62.0, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	elif element_id == "wind_blade":
		tw.tween_property(arc_a, "rotation_degrees:y", 88.0, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(arc_b, "rotation_degrees:y", -45.0, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		tw.tween_property(arc_a, "rotation_degrees:y", 64.0, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(arc_b, "rotation_degrees:y", 48.0, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(core_cone, "scale", Vector3(cone_w, cone_span, cone_w), dur * 0.80).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(core_cone, "position:z", c_off - cone_span * 0.5, dur * 0.80).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(ring, "scale", Vector3(eff_radius, eff_radius * 0.08, eff_radius), dur).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(rmat, "albedo_color:a", 0.0, dur)
	tw.tween_property(dmat, "albedo_color:a", 0.0, dur * 0.65).set_delay(dur * 0.35)
	for i in deb_cnt:
		var dm: MeshInstance3D = debris[i]
		tw.tween_property(dm, "position", deb_end_pos[i], dur * 0.85).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		if element_id == "ice_prism" or element_id == "flame":
			tw.tween_property(dm, "rotation_degrees:y", dm.rotation_degrees.y + 180.0, dur)
	for j in 2:
		var pm: MeshInstance3D = puffs[j]
		tw.tween_property(pm, "position", puff_ends[j], dur)
		tw.tween_property(pm, "scale", Vector3(1.15, 0.46, 1.15) * puff_end_s, dur).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(v: float) -> void:
		smat_a.set_shader_parameter("progress", v)
		smat_b.set_shader_parameter("progress", clampf(v * 1.15, 0.0, 1.0))
		emat_core.set_shader_parameter("dissolve", clampf((v - 0.25) / 0.75, 0.0, 1.0))
		pmat.set_shader_parameter("dissolve", lerpf(0.28, 1.0, v))
	, 0.0, 1.0, dur)
	tw.chain().tween_callback(Callable(VfxHelper, "_recycle_entry").bind(root, _pool_elem_atk, entry, 24))

static func spawn_elemental_hit_burst(
	parent: Node,
	hit_pos: Vector3,
	hit_dir: Vector3,
	element_id: String,
	col: Color,
	is_heavy: bool = false,
	is_guard_broken: bool = false
) -> void:
	if not _can_spawn_vfx(parent):
		return
	_ensure_pool_janitor(parent)

	var hd := hit_dir.normalized() if hit_dir.length_squared() > 0.0001 else Vector3.FORWARD
	var entry: Dictionary = _pool_elem_hit.pop_back() if not _pool_elem_hit.is_empty() else _create_elem_hit_entry()
	var root: Node3D = entry["root"]
	var star_a: MeshInstance3D = entry["star_a"]
	var smat_a: ShaderMaterial = entry["smat_a"]
	var star_b: MeshInstance3D = entry["star_b"]
	var smat_b: ShaderMaterial = entry["smat_b"]
	var ring: MeshInstance3D = entry["ring"]
	var rmat: StandardMaterial3D = entry["rmat"]
	var shards: Array = entry["shards"]
	var shmat: StandardMaterial3D = entry["shmat"]
	var puff: MeshInstance3D = entry["puff"]
	var pmat: ShaderMaterial = entry["pmat"]

	var pal := get_element_palette(element_id, Color(1.0, 0.76, 0.22) if is_guard_broken else col)
	var pri: Color = pal["primary"]
	var sec: Color = pal["secondary"]
	var core_c: Color = pal["core"]
	var ink_c: Color = pal["ink"]
	var pat := float(pal["pattern_mode"])

	parent.add_child(root)
	root.global_position = hit_pos
	root.rotation = Vector3.ZERO
	root.scale = Vector3.ONE

	var star_s := 1.42 if is_guard_broken else (1.12 if is_heavy else 0.78)
	var spin0 := atan2(hd.y, hd.x)
	smat_a.set_shader_parameter("primary_color", pri)
	smat_a.set_shader_parameter("secondary_color", sec)
	smat_a.set_shader_parameter("use_secondary", 1.0)
	smat_a.set_shader_parameter("style_mode", pat)
	smat_a.set_shader_parameter("ink_color", ink_c)
	smat_a.set_shader_parameter("intensity", 1.24 if (is_heavy or is_guard_broken) else 1.16)
	smat_a.set_shader_parameter("progress", 0.0)
	smat_a.set_shader_parameter("spin_angle", spin0)
	star_a.scale = Vector3.ONE * (star_s * 0.34)

	star_b.visible = (is_heavy or is_guard_broken or element_id == "ice_prism" or element_id == "wind_blade")
	smat_b.set_shader_parameter("primary_color", sec)
	smat_b.set_shader_parameter("secondary_color", core_c)
	smat_b.set_shader_parameter("use_secondary", 1.0)
	smat_b.set_shader_parameter("style_mode", pat)
	smat_b.set_shader_parameter("ink_color", ink_c)
	smat_b.set_shader_parameter("progress", 0.0)
	smat_b.set_shader_parameter("spin_angle", spin0 + 0.78)
	star_b.scale = Vector3.ONE * (star_s * 0.26)

	var ring_end := 1.55 if is_guard_broken else (1.20 if is_heavy else 0.85)
	if absf(hd.dot(Vector3.UP)) > 0.96:
		ring.basis = Basis.IDENTITY
	else:
		ring.basis = Basis(Quaternion(Vector3.UP, hd))
	ring.scale = Vector3(ring_end * 0.28, ring_end * 0.20, ring_end * 0.28)
	rmat.albedo_color = Color(pri.r, pri.g, pri.b, 0.84)
	rmat.emission = pri

	shmat.albedo_color = Color(core_c.r, core_c.g, core_c.b, 0.90)
	shmat.emission = pri
	var shard_mesh: Mesh = _get_unit_hex_prism() if element_id == "ice_prism" else (_get_unit_box() if element_id == "flame" else _get_spark_streak_mesh())
	var basis_up := Vector3.UP if absf(hd.y) < 0.92 else Vector3.RIGHT
	var tangent := hd.cross(basis_up).normalized()
	var bitangent := hd.cross(tangent).normalized()
	var sh_cnt := 5 if (is_heavy or is_guard_broken) else 3
	var sh_ends: Array[Vector3] = []
	for i in 5:
		var sh: MeshInstance3D = shards[i]
		if i >= sh_cnt:
			sh.visible = false
			sh_ends.append(Vector3.ZERO)
			continue
		sh.visible = true
		sh.mesh = shard_mesh
		sh.position = Vector3.ZERO
		var a := (TAU * float(i) / float(sh_cnt)) + randf_range(-0.22, 0.22)
		var radial := tangent * cos(a) + bitangent * sin(a)
		var sdir := (hd * randf_range(0.55, 1.15) + radial * randf_range(0.45, 0.95)).normalized()
		var dist := randf_range(0.75, 1.38 if is_heavy else 0.95)
		sh_ends.append(sdir * dist)
		sh.look_at(hit_pos + sdir, basis_up)
		sh.rotate_object_local(Vector3.RIGHT, PI * 0.5)
		if element_id == "ice_prism":
			sh.scale = Vector3(0.32, 0.34, 0.32)
		elif element_id == "flame":
			sh.scale = Vector3(0.09, 0.16, 0.09)
		else:
			sh.scale = Vector3(0.85, randf_range(0.28, 0.56), 0.85)

	pmat.set_shader_parameter("lit_color", pal["smoke_lit"])
	pmat.set_shader_parameter("shadow_color", pal["smoke_shadow"])
	pmat.set_shader_parameter("rim_color", core_c)
	pmat.set_shader_parameter("dissolve", 0.26)
	puff.visible = true
	puff.position = -hd * 0.14
	puff.scale = Vector3(1.1, 0.55, 1.1) * (0.14 if is_heavy else 0.10)

	var dur := 0.26 if is_guard_broken else (0.22 if is_heavy else 0.16)
	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(star_a, "scale", Vector3.ONE * star_s, dur * 0.45).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	if star_b.visible:
		tw.tween_property(star_b, "scale", Vector3.ONE * (star_s * 0.82), dur * 0.55).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(ring, "scale", Vector3(ring_end, ring_end * 0.10, ring_end), dur).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(rmat, "albedo_color:a", 0.0, dur)
	tw.tween_property(shmat, "albedo_color:a", 0.0, dur * 0.60).set_delay(dur * 0.40)
	for i in sh_cnt:
		var sh: MeshInstance3D = shards[i]
		tw.tween_property(sh, "position", sh_ends[i], dur).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(puff, "position", -hd * 0.28 + Vector3(0.0, 0.24, 0.0), dur)
	tw.tween_property(puff, "scale", Vector3(1.1, 0.55, 1.1) * (0.24 if is_heavy else 0.16), dur)
	tw.tween_method(func(v: float) -> void:
		smat_a.set_shader_parameter("progress", v)
		smat_a.set_shader_parameter("spin_angle", spin0 + v * 0.32)
		if star_b.visible:
			smat_b.set_shader_parameter("progress", clampf(v * 1.18, 0.0, 1.0))
		pmat.set_shader_parameter("dissolve", lerpf(0.26, 1.0, v))
	, 0.0, 1.0, dur)
	tw.chain().tween_callback(Callable(VfxHelper, "_recycle_entry").bind(root, _pool_elem_hit, entry, 24))
