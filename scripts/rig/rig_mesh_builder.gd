class_name RigMeshBuilder
extends RefCounted

# Shared organic 3D sculpting & cel-shaded material builder for EMPED rigs,
# crossover accessories (19x), and multi-stage awakening transformations.
# WebGL2 (gl_compatibility) 100% safe: uses SurfaceTool ArrayMesh + toon/outline shaders.

const TOON_SHADER := preload("res://shaders/toon_character.gdshader")
const OUTLINE_SHADER := preload("res://shaders/toon_outline.gdshader")
const SCALES_SHADER := preload("res://shaders/rig_toon_scales.gdshader")
const AURA_SHADER := preload("res://shaders/rig_toon_aura.gdshader")
const CHAKRA_CORE_SHADER := preload("res://shaders/emped_chakra_core.gdshader")
const FLAME_BLADE_SHADER := preload("res://shaders/emped_flame_blade.gdshader")
const DOME_SHIELD_SHADER := preload("res://shaders/emped_dome_shield.gdshader")
const HOMURAGUMO_SHADER := preload("res://shaders/emped_homuragumo.gdshader")
const OBSIDIAN_LAVA_SHADER := preload("res://shaders/emped_obsidian_lava.gdshader")
const BLACK_LIGHTNING_SHADER := preload("res://shaders/emped_black_lightning.gdshader")
const KURAMA_CHAKRA_SHADER := preload("res://shaders/emped_kurama_chakra.gdshader")
const CEL_HUE_SHADER := preload("res://shaders/emped_toon_cel.gdshader")
const SUSANOO_SPIRIT_SHADER := preload("res://shaders/emped_susanoo_spirit.gdshader")

static var _outline_cache: Dictionary = {}
static var _prim_mesh_cache: Dictionary = {}
static var _proc_mesh_cache: Dictionary = {}
static var _immutable_mat_cache: Dictionary = {}
static var _mat_template_cache: Dictionary = {}
static var _tex_cache: Dictionary = {}
static var _glb_scene_cache: Dictionary = {}
static var _weapon_mat_cache: Dictionary = {}
static var _shared_mat_mode: bool = false

const FABRIC_WEAVE_NORMAL_PATH := "res://assets/textures/char/fabric_weave_normal.png"
const KATANA_HAMON_ALBEDO_PATH := "res://assets/textures/char/katana_hamon_albedo.png"
const FLAME_WISPS_NOISE_PATH := "res://assets/textures/vfx/flame_wisps_noise.png"

## Loads and statically caches a texture resource from res://.
static func load_cached_texture(path: String) -> Texture2D:
	if path == "":
		return null
	if _tex_cache.has(path):
		return _tex_cache[path] as Texture2D
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		var res := load(path)
		if res is Texture2D:
			tex = res as Texture2D
	_tex_cache[path] = tex
	return tex

## Loads and statically caches a PackedScene (.glb) resource.
static func load_cached_glb_scene(path: String) -> PackedScene:
	if path == "":
		return null
	if _glb_scene_cache.has(path):
		return _glb_scene_cache[path] as PackedScene
	var ps: PackedScene = null
	if ResourceLoader.exists(path):
		var res := load(path)
		if res is PackedScene:
			ps = res as PackedScene
	_glb_scene_cache[path] = ps
	return ps

## Returns a statically cached toon-compatible alpha material for anime face decal overlays.
static func get_cached_face_mat(face_tex_path: String) -> StandardMaterial3D:
	var key := "face:%s" % face_tex_path
	if _immutable_mat_cache.has(key):
		return _immutable_mat_cache[key] as StandardMaterial3D
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	mat.roughness = 1.0
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mat.render_priority = 2
	mat.albedo_color = Color(0.92, 0.92, 0.92, 1.0)
	mat.albedo_texture = load_cached_texture(face_tex_path)
	_immutable_mat_cache[key] = mat
	return mat

static func _get_katana_hamon_mat(base_mat: Material, blade_tint: Color) -> StandardMaterial3D:
	var key := "hamon:%s" % blade_tint.to_html()
	if _weapon_mat_cache.has(key):
		return _weapon_mat_cache[key] as StandardMaterial3D
	var m: StandardMaterial3D = null
	if base_mat is StandardMaterial3D:
		m = (base_mat as StandardMaterial3D).duplicate() as StandardMaterial3D
	else:
		m = StandardMaterial3D.new()
	m.albedo_color = blade_tint
	var hamon_tex := load_cached_texture(KATANA_HAMON_ALBEDO_PATH)
	if hamon_tex != null:
		m.albedo_texture = hamon_tex
	m.metallic = maxf(m.metallic, 0.84)
	m.roughness = minf(m.roughness, 0.26)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_weapon_mat_cache[key] = m
	return m

static func _prep_weapon_glb_recursive(node: Node, apply_hamon_surf0: bool, blade_tint: Color) -> void:
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if apply_hamon_surf0 and node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null and mi.mesh.get_surface_count() > 0:
			var orig_m := mi.mesh.surface_get_material(0)
			mi.set_surface_override_material(0, _get_katana_hamon_mat(orig_m, blade_tint))
	for ch in node.get_children():
		_prep_weapon_glb_recursive(ch, apply_hamon_surf0, blade_tint)

## Instantiates a weapon/prop GLB using cached scene/materials, disabling shadows and optionally applying katana hamon on Surface 0.
static func instantiate_weapon_glb(
	glb_path: String,
	apply_hamon_surf0: bool = false,
	blade_tint: Color = Color(1.0, 1.0, 1.0, 1.0)
) -> Node3D:
	var ps := load_cached_glb_scene(glb_path)
	if ps == null:
		return null
	var inst := ps.instantiate()
	if not (inst is Node3D):
		if inst != null:
			inst.queue_free()
		return null
	var n3 := inst as Node3D
	_prep_weapon_glb_recursive(n3, apply_hamon_surf0, blade_tint)
	return n3

static func _v3_f32_key(prefix: String, pts: PackedVector3Array, vals: PackedFloat32Array, extra: String) -> String:
	var n := pts.size()
	var parts := PackedStringArray([prefix, str(n), extra])
	for i in n:
		var p := pts[i]
		parts.append("%.4f,%.4f,%.4f,%.4f" % [p.x, p.y, p.z, vals[i]])
	return "|".join(parts)

static func get_sphere_mesh(rad: float, height: float = -1.0, radial_segs: int = 16, rings: int = 10) -> SphereMesh:
	var h := (rad * 2.0) if height < 0.0 else height
	var key := "s:%.4f:%.4f:%d:%d" % [rad, h, radial_segs, rings]
	if _prim_mesh_cache.has(key):
		return _prim_mesh_cache[key]
	var sm := SphereMesh.new()
	sm.radius = rad
	sm.height = h
	sm.radial_segments = radial_segs
	sm.rings = rings
	_prim_mesh_cache[key] = sm
	return sm

static func get_outline_mat(width: float = 0.016, col: Color = Color(0.03, 0.04, 0.08, 1.0)) -> ShaderMaterial:
	var key := "%.3f_%s" % [width, col.to_html()]
	if _outline_cache.has(key):
		return _outline_cache[key]
	var m := ShaderMaterial.new()
	m.shader = OUTLINE_SHADER
	m.set_shader_parameter("outline_color", col)
	m.set_shader_parameter("outline_width", width)
	_outline_cache[key] = m
	return m

static func make_toon_mat(
	col: Color,
	rim_col: Color = Color(-1.0, 0.0, 0.0),
	rim_strength: float = 0.38,
	outline_width: float = 0.016,
	outline_col: Color = Color(0.03, 0.04, 0.08, 1.0)
) -> ShaderMaterial:
	var rc: Color = col.lightened(0.42) if rim_col.r < 0.0 else rim_col
	var key := "toon:%s:%s:%.3f:%.4f:%s" % [col.to_html(), rc.to_html(), rim_strength, outline_width, outline_col.to_html()]
	var m: ShaderMaterial = _mat_template_cache.get(key, null)
	if m == null:
		m = ShaderMaterial.new()
		m.shader = TOON_SHADER
		m.set_shader_parameter("albedo_color", col)
		m.set_shader_parameter("rim_color", rc)
		m.set_shader_parameter("rim_strength", rim_strength)
		if outline_width > 0.0005:
			m.next_pass = get_outline_mat(outline_width, outline_col)
		_mat_template_cache[key] = m
	return m if _shared_mat_mode else (m.duplicate(false) as ShaderMaterial)

static func make_scale_mat(
	col: Color,
	dark_col: Color,
	rim_col: Color,
	density: float = 12.0,
	outline_width: float = 0.018,
	outline_col: Color = Color(0.02, 0.04, 0.09, 1.0)
) -> ShaderMaterial:
	var key := "scale:%s:%s:%s:%.2f:%.4f:%s" % [col.to_html(), dark_col.to_html(), rim_col.to_html(), density, outline_width, outline_col.to_html()]
	var m: ShaderMaterial = _mat_template_cache.get(key, null)
	if m == null:
		m = ShaderMaterial.new()
		m.shader = SCALES_SHADER
		m.set_shader_parameter("albedo_color", col)
		m.set_shader_parameter("scale_dark_color", dark_col)
		m.set_shader_parameter("rim_color", rim_col)
		m.set_shader_parameter("scale_density", density)
		if outline_width > 0.0005:
			m.next_pass = get_outline_mat(outline_width, outline_col)
		_mat_template_cache[key] = m
	return m if _shared_mat_mode else (m.duplicate(false) as ShaderMaterial)

static func make_metal_mat(
	col: Color,
	metallic: float = 0.85,
	roughness: float = 0.20,
	emit_col: Color = Color(-1.0, 0.0, 0.0),
	emit_energy: float = 0.0,
	outline_width: float = 0.012
) -> StandardMaterial3D:
	var key := "metal:%s:%.3f:%.3f:%s:%.3f:%.4f" % [col.to_html(), metallic, roughness, emit_col.to_html(), emit_energy, outline_width]
	if _immutable_mat_cache.has(key):
		return _immutable_mat_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.metallic = metallic
	m.roughness = roughness
	if emit_col.r >= 0.0 and emit_energy > 0.0:
		m.emission_enabled = true
		m.emission = emit_col
		m.emission_energy_multiplier = emit_energy
	if outline_width > 0.0005:
		m.next_pass = get_outline_mat(outline_width)
	_immutable_mat_cache[key] = m
	return m

static func make_aura_mat(
	core_col: Color,
	rim_col: Color = Color(-1.0, 0.0, 0.0),
	alpha: float = 0.72,
	boost: float = 1.65,
	scroll: float = 1.8,
	pulse: float = 3.8
) -> ShaderMaterial:
	var rc := core_col.lightened(0.55) if rim_col.r < 0.0 else rim_col
	var key := "aura:%s:%s:%.3f:%.3f:%.3f:%.3f" % [core_col.to_html(), rc.to_html(), alpha, boost, scroll, pulse]
	var m: ShaderMaterial = _mat_template_cache.get(key, null)
	if m == null:
		m = ShaderMaterial.new()
		m.shader = AURA_SHADER
		m.set_shader_parameter("core_color", core_col)
		m.set_shader_parameter("rim_color", rc)
		m.set_shader_parameter("base_alpha", alpha)
		m.set_shader_parameter("emission_boost", boost)
		m.set_shader_parameter("scroll_speed", scroll)
		m.set_shader_parameter("pulse_speed", pulse)
		_mat_template_cache[key] = m
	return m if _shared_mat_mode else (m.duplicate(false) as ShaderMaterial)

static func make_glow_mat(
	col: Color,
	energy: float = 2.0,
	alpha: float = 1.0,
	outline_width: float = 0.0
) -> StandardMaterial3D:
	var key := "glow:%s:%.3f:%.3f:%.4f" % [col.to_html(), energy, alpha, outline_width]
	if _immutable_mat_cache.has(key):
		return _immutable_mat_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = energy
	if alpha < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if outline_width > 0.0005 and alpha >= 0.99:
		m.next_pass = get_outline_mat(outline_width)
	_immutable_mat_cache[key] = m
	return m

static func add_mesh(
	parent: Node3D,
	mesh: Mesh,
	mat: Material,
	pos: Vector3 = Vector3.ZERO,
	rot_deg: Vector3 = Vector3.ZERO,
	scl: Vector3 = Vector3.ONE
) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.scale = scl
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

# Smooth lofted organic tube along arbitrary 3D centerline points with per-station radius.
# Ideal for curved horns, dragon necks/bodies, flowing scarves, tails, ribs, whiskers, claws.
static func build_lofted_tube(
	points: PackedVector3Array,
	radii: PackedFloat32Array,
	radial_segs: int = 12,
	cap_start: bool = true,
	cap_end: bool = true,
	aspect_xy: Vector2 = Vector2.ONE
) -> ArrayMesh:
	var n := points.size()
	if n < 2 or radii.size() < n:
		return ArrayMesh.new()
	var ckey := _v3_f32_key("tube", points, radii, "%d:%d:%d:%.3f,%.3f" % [radial_segs, int(cap_start), int(cap_end), aspect_xy.x, aspect_xy.y])
	if _proc_mesh_cache.has(ckey):
		return _proc_mesh_cache[ckey]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var rings: Array = []
	var prev_up := Vector3.UP
	for i in n:
		var tang: Vector3
		if i == 0:
			tang = (points[1] - points[0]).normalized()
		elif i == n - 1:
			tang = (points[n - 1] - points[n - 2]).normalized()
		else:
			tang = (points[i + 1] - points[i - 1]).normalized()
		if tang.length_squared() < 0.0001:
			tang = Vector3.FORWARD

		var right := tang.cross(prev_up)
		if right.length_squared() < 0.0001:
			right = tang.cross(Vector3.RIGHT)
		if right.length_squared() < 0.0001:
			right = tang.cross(Vector3.FORWARD)
		right = right.normalized()
		var up := right.cross(tang).normalized()
		prev_up = up

		var ring := PackedVector3Array()
		var r := maxf(0.001, radii[i])
		for j in radial_segs + 1:
			var ang := (float(j) / float(radial_segs)) * TAU
			var offset := right * (cos(ang) * r * aspect_xy.x) + up * (sin(ang) * r * aspect_xy.y)
			ring.append(points[i] + offset)
		rings.append(ring)

	for i in n - 1:
		var v0 := float(i) / float(n - 1)
		var v1 := float(i + 1) / float(n - 1)
		var r0: PackedVector3Array = rings[i]
		var r1: PackedVector3Array = rings[i + 1]
		for j in radial_segs:
			var u0 := float(j) / float(radial_segs)
			var u1 := float(j + 1) / float(radial_segs)
			var a := r0[j]
			var b := r0[j + 1]
			var c := r1[j + 1]
			var d := r1[j]
			st.set_uv(Vector2(u0, v0)); st.add_vertex(a)
			st.set_uv(Vector2(u1, v0)); st.add_vertex(b)
			st.set_uv(Vector2(u1, v1)); st.add_vertex(c)
			st.set_uv(Vector2(u0, v0)); st.add_vertex(a)
			st.set_uv(Vector2(u1, v1)); st.add_vertex(c)
			st.set_uv(Vector2(u0, v1)); st.add_vertex(d)

	if cap_start:
		var center0 := points[0]
		var r0: PackedVector3Array = rings[0]
		for j in radial_segs:
			st.set_uv(Vector2(0.5, 0.0)); st.add_vertex(center0)
			st.set_uv(Vector2(float(j + 1) / float(radial_segs), 0.0)); st.add_vertex(r0[j + 1])
			st.set_uv(Vector2(float(j) / float(radial_segs), 0.0)); st.add_vertex(r0[j])
	if cap_end:
		var center1 := points[n - 1]
		var r1: PackedVector3Array = rings[n - 1]
		for j in radial_segs:
			st.set_uv(Vector2(0.5, 1.0)); st.add_vertex(center1)
			st.set_uv(Vector2(float(j) / float(radial_segs), 1.0)); st.add_vertex(r1[j])
			st.set_uv(Vector2(float(j + 1) / float(radial_segs), 1.0)); st.add_vertex(r1[j + 1])

	st.generate_normals()
	var mesh_res := st.commit()
	_proc_mesh_cache[ckey] = mesh_res
	return mesh_res

# Sharp tapered anime sword/katana/sabre/dagger blade extending along +Z.
# Diamond cross-section with authentic spine curve & razor kisaki tip!
static func build_blade_mesh(
	length: float = 1.65,
	width: float = 0.085,
	thickness: float = 0.026,
	curve_y: float = 0.08,
	segs: int = 10,
	double_edge: bool = false
) -> ArrayMesh:
	var ckey := "blade:%.4f:%.4f:%.4f:%.4f:%d:%d" % [length, width, thickness, curve_y, segs, int(double_edge)]
	if _proc_mesh_cache.has(ckey):
		return _proc_mesh_cache[ckey]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var stations: Array = []
	for i in segs + 1:
		var t := float(i) / float(segs)
		var z := t * length
		var y_off := curve_y * t * t
		# Taper near tip (last 22% narrows sharply to point)
		var w_scale := 1.0 if t < 0.78 else maxf(0.02, (1.0 - t) / 0.22)
		var th_scale := 1.0 - t * 0.45
		if i == segs:
			w_scale = 0.004
			th_scale = 0.004
		var hw := width * 0.5 * w_scale
		var ht := thickness * 0.5 * th_scale
		# 4 diamond vertices: top edge (cutting/spine), right flat, bottom edge, left flat
		var spine_y := y_off + (hw if double_edge else hw * 0.72)
		var edge_y := y_off - (hw if double_edge else hw * 1.28)
		var ring := PackedVector3Array([
			Vector3(0.0, spine_y, z),
			Vector3(ht, y_off, z),
			Vector3(0.0, edge_y, z),
			Vector3(-ht, y_off, z),
		])
		stations.append(ring)

	for i in segs:
		var v0 := float(i) / float(segs)
		var v1 := float(i + 1) / float(segs)
		var r0: PackedVector3Array = stations[i]
		var r1: PackedVector3Array = stations[i + 1]
		for s in 4:
			var sn := (s + 1) % 4
			var u0 := float(s) * 0.25
			var u1 := float(s + 1) * 0.25
			st.set_uv(Vector2(u0, v0)); st.add_vertex(r0[s])
			st.set_uv(Vector2(u1, v0)); st.add_vertex(r0[sn])
			st.set_uv(Vector2(u1, v1)); st.add_vertex(r1[sn])
			st.set_uv(Vector2(u0, v0)); st.add_vertex(r0[s])
			st.set_uv(Vector2(u1, v1)); st.add_vertex(r1[sn])
			st.set_uv(Vector2(u0, v1)); st.add_vertex(r1[s])

	st.generate_normals()
	var mesh_res := st.commit()
	_proc_mesh_cache[ckey] = mesh_res
	return mesh_res

# Curved billowing anime cloak/coat mesh wrapping slightly around shoulders & flaring backward.
# Double-sided via slight thickness shell so it never looks paper-thin or inverted.
static func build_curved_cape(
	width_top: float = 0.56,
	width_bot: float = 1.05,
	length: float = 1.08,
	arch_depth: float = 0.20,
	billow_z: float = -0.32,
	segs_x: int = 8,
	segs_y: int = 7,
	thickness: float = 0.028
) -> ArrayMesh:
	var ckey := "cape:%.4f:%.4f:%.4f:%.4f:%.4f:%d:%d:%.4f" % [width_top, width_bot, length, arch_depth, billow_z, segs_x, segs_y, thickness]
	if _proc_mesh_cache.has(ckey):
		return _proc_mesh_cache[ckey]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var front_grid: Array = []
	var back_grid: Array = []
	for iy in segs_y + 1:
		var ty := float(iy) / float(segs_y)
		var w := lerpf(width_top, width_bot, pow(ty, 0.85))
		var y := 0.28 - ty * length
		var z_sweep := billow_z * pow(ty, 1.25) - sin(ty * PI) * 0.06
		var f_row := PackedVector3Array()
		var b_row := PackedVector3Array()
		for ix in segs_x + 1:
			var tx := float(ix) / float(segs_x) # 0..1
			var sx := (tx - 0.5) * 2.0 # -1..1
			var x := sx * w * 0.5
			# Wrap around back/shoulders (edges curve forward +Z)
			var wrap := (sx * sx) * arch_depth * (1.0 - ty * 0.35)
			# Subtle pleated wave at hem
			var pleat := sin(sx * PI * 3.0) * 0.035 * ty
			var z := z_sweep + wrap + pleat
			f_row.append(Vector3(x, y, z + thickness * 0.5))
			b_row.append(Vector3(x, y, z - thickness * 0.5))
		front_grid.append(f_row)
		back_grid.append(b_row)

	# Outer surface (back of cloak facing -Z)
	for iy in segs_y:
		var v0 := float(iy) / float(segs_y)
		var v1 := float(iy + 1) / float(segs_y)
		for ix in segs_x:
			var u0 := float(ix) / float(segs_x)
			var u1 := float(ix + 1) / float(segs_x)
			var a: Vector3 = back_grid[iy][ix]
			var b: Vector3 = back_grid[iy][ix + 1]
			var c: Vector3 = back_grid[iy + 1][ix + 1]
			var d: Vector3 = back_grid[iy + 1][ix]
			st.set_uv(Vector2(u0, v0)); st.add_vertex(a)
			st.set_uv(Vector2(u0, v1)); st.add_vertex(d)
			st.set_uv(Vector2(u1, v1)); st.add_vertex(c)
			st.set_uv(Vector2(u0, v0)); st.add_vertex(a)
			st.set_uv(Vector2(u1, v1)); st.add_vertex(c)
			st.set_uv(Vector2(u1, v0)); st.add_vertex(b)

			# Inner lining surface (facing +Z)
			var fa: Vector3 = front_grid[iy][ix]
			var fb: Vector3 = front_grid[iy][ix + 1]
			var fc: Vector3 = front_grid[iy + 1][ix + 1]
			var fd: Vector3 = front_grid[iy + 1][ix]
			st.set_uv(Vector2(u0, v0)); st.add_vertex(fa)
			st.set_uv(Vector2(u1, v0)); st.add_vertex(fb)
			st.set_uv(Vector2(u1, v1)); st.add_vertex(fc)
			st.set_uv(Vector2(u0, v0)); st.add_vertex(fa)
			st.set_uv(Vector2(u1, v1)); st.add_vertex(fc)
			st.set_uv(Vector2(u0, v1)); st.add_vertex(fd)

	st.generate_normals()
	var mesh_res := st.commit()
	_proc_mesh_cache[ckey] = mesh_res
	return mesh_res

# Curved horn / claw / spike / anime hair tuft / dragon fang extending along +Y with bend in X/Z.
static func build_curved_horn(
	length: float = 0.55,
	base_radius: float = 0.075,
	tip_radius: float = 0.008,
	curve_x: float = 0.16,
	curve_z: float = -0.10,
	segs: int = 8,
	radial_segs: int = 10
) -> ArrayMesh:
	var hkey := "horn:%.4f:%.4f:%.4f:%.4f:%.4f:%d:%d" % [length, base_radius, tip_radius, curve_x, curve_z, segs, radial_segs]
	if _proc_mesh_cache.has(hkey):
		return _proc_mesh_cache[hkey]
	var pts := PackedVector3Array()
	var rads := PackedFloat32Array()
	for i in segs + 1:
		var t := float(i) / float(segs)
		var p := Vector3(
			curve_x * sin(t * PI * 0.85),
			t * length,
			curve_z * t * t
		)
		pts.append(p)
		rads.append(lerpf(base_radius, tip_radius, pow(t, 0.85)))
	var mesh_res := build_lofted_tube(pts, rads, radial_segs, true, true)
	_proc_mesh_cache[hkey] = mesh_res
	return mesh_res

# Fitted circular headband / crown / collar band (replaces ugly square BoxMesh headbands!).
static func build_band_ring(
	radius_x: float = 0.255,
	radius_z: float = 0.250,
	height: float = 0.095,
	thickness: float = 0.022,
	segs: int = 24
) -> ArrayMesh:
	var ckey := "band:%.4f:%.4f:%.4f:%.4f:%d" % [radius_x, radius_z, height, thickness, segs]
	if _proc_mesh_cache.has(ckey):
		return _proc_mesh_cache[ckey]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hh := height * 0.5
	for i in segs:
		var a0 := (float(i) / float(segs)) * TAU
		var a1 := (float(i + 1) / float(segs)) * TAU
		var u0 := float(i) / float(segs)
		var u1 := float(i + 1) / float(segs)
		var c0 := cos(a0); var s0 := sin(a0)
		var c1 := cos(a1); var s1 := sin(a1)

		var o_t0 := Vector3(c0 * (radius_x + thickness), hh, s0 * (radius_z + thickness))
		var o_b0 := Vector3(c0 * (radius_x + thickness), -hh, s0 * (radius_z + thickness))
		var o_t1 := Vector3(c1 * (radius_x + thickness), hh, s1 * (radius_z + thickness))
		var o_b1 := Vector3(c1 * (radius_x + thickness), -hh, s1 * (radius_z + thickness))

		var i_t0 := Vector3(c0 * radius_x, hh, s0 * radius_z)
		var i_b0 := Vector3(c0 * radius_x, -hh, s0 * radius_z)
		var i_t1 := Vector3(c1 * radius_x, hh, s1 * radius_z)
		var i_b1 := Vector3(c1 * radius_x, -hh, s1 * radius_z)

		# Outer face (outward CW winding)
		st.set_uv(Vector2(u0, 0.0)); st.add_vertex(o_t0)
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(o_b1)
		st.set_uv(Vector2(u1, 0.0)); st.add_vertex(o_t1)
		st.set_uv(Vector2(u0, 0.0)); st.add_vertex(o_t0)
		st.set_uv(Vector2(u0, 1.0)); st.add_vertex(o_b0)
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(o_b1)
		# Inner face (inward CW winding so thick rings/collars never look hollow)
		st.set_uv(Vector2(u0, 0.0)); st.add_vertex(i_t0)
		st.set_uv(Vector2(u1, 0.0)); st.add_vertex(i_t1)
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(i_b1)
		st.set_uv(Vector2(u0, 0.0)); st.add_vertex(i_t0)
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(i_b1)
		st.set_uv(Vector2(u0, 1.0)); st.add_vertex(i_b0)
		# Top cap (+Y outward CW winding)
		st.set_uv(Vector2(u0, 0.0)); st.add_vertex(i_t0)
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(o_t1)
		st.set_uv(Vector2(u1, 0.0)); st.add_vertex(i_t1)
		st.set_uv(Vector2(u0, 0.0)); st.add_vertex(i_t0)
		st.set_uv(Vector2(u0, 1.0)); st.add_vertex(o_t0)
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(o_t1)
		# Bottom cap (-Y outward CW winding)
		st.set_uv(Vector2(u0, 0.0)); st.add_vertex(o_b0)
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(i_b1)
		st.set_uv(Vector2(u1, 0.0)); st.add_vertex(o_b1)
		st.set_uv(Vector2(u0, 0.0)); st.add_vertex(o_b0)
		st.set_uv(Vector2(u0, 1.0)); st.add_vertex(i_b0)
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(i_b1)

	st.generate_normals()
	var mesh_res := st.commit()
	_proc_mesh_cache[ckey] = mesh_res
	return mesh_res

# Sculpted organic puffy cloud cluster (for Kaido Homuragumo, Gear 5 Hagoromo, Akatsuki clouds)
static func build_cloud_puff(
	parent: Node3D,
	mat: Material,
	pos: Vector3,
	base_radius: float = 0.16,
	lobes: int = 5,
	seed_offset: float = 0.0
) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)
	var sp := get_sphere_mesh(base_radius, base_radius * 1.68, 14, 8)
	add_mesh(root, sp, mat, Vector3.ZERO, Vector3.ZERO, Vector3(1.15, 0.85, 1.05))
	for i in lobes:
		var ang := seed_offset + (float(i) / float(lobes)) * TAU
		var r_off := base_radius * 0.74
		var l_rad := base_radius * (0.58 + 0.16 * sin(float(i) * 2.3 + seed_offset))
		var lsp := get_sphere_mesh(l_rad, l_rad * 1.7, 12, 7)
		add_mesh(root, lsp, mat, Vector3(cos(ang) * r_off, sin(ang * 1.7) * base_radius * 0.25, sin(ang) * r_off * 0.85))
	return root

# Faceted crystal / energy prism shard (Aokiji ice, Lux prism, Cyber crystal, Dragon dorsal spine)
static func build_faceted_shard(
	length: float = 0.45,
	radius: float = 0.08,
	sides: int = 6,
	mid_ratio: float = 0.30
) -> ArrayMesh:
	var ckey := "shard:%.4f:%.4f:%d:%.4f" % [length, radius, sides, mid_ratio]
	if _proc_mesh_cache.has(ckey):
		return _proc_mesh_cache[ckey]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bot := Vector3(0.0, 0.0, 0.0)
	var top := Vector3(0.0, length, 0.0)
	var mid_y := length * mid_ratio
	var ring := PackedVector3Array()
	for i in sides:
		var a := (float(i) / float(sides)) * TAU
		ring.append(Vector3(cos(a) * radius, mid_y, sin(a) * radius))
	for i in sides:
		var ni := (i + 1) % sides
		var u0 := float(i) / float(sides)
		var u1 := float(i + 1) / float(sides)
		# Lower pyramid
		st.set_uv(Vector2(0.5, 0.0)); st.add_vertex(bot)
		st.set_uv(Vector2(u1, 0.35)); st.add_vertex(ring[ni])
		st.set_uv(Vector2(u0, 0.35)); st.add_vertex(ring[i])
		# Upper spear tip
		st.set_uv(Vector2(0.5, 1.0)); st.add_vertex(top)
		st.set_uv(Vector2(u0, 0.35)); st.add_vertex(ring[i])
		st.set_uv(Vector2(u1, 0.35)); st.add_vertex(ring[ni])
	st.generate_normals()
	var mesh_res := st.commit()
	_proc_mesh_cache[ckey] = mesh_res
	return mesh_res

# Sculpted tapered wing/feather blade (Susanoo, Cyber wings, Curse Mark, Lux seraph wing, Ace fire wing)
static func build_wing_feather(
	length: float = 0.72,
	width: float = 0.16,
	thickness: float = 0.025,
	curve_y: float = 0.12
) -> ArrayMesh:
	return build_blade_mesh(length, width, thickness, curve_y, 8, true)

# Helper for smooth rounded sphere/capsule/cylinder with explicit toon material
static func add_sphere(parent: Node3D, rad: float, pos: Vector3, mat: Material, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var sm := get_sphere_mesh(rad, rad * 2.0, 16, 10)
	return add_mesh(parent, sm, mat, pos, Vector3.ZERO, scl)

static func add_capsule(parent: Node3D, rad: float, height: float, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var key := "c:%.4f:%.4f:14" % [rad, height]
	var cm: CapsuleMesh = _prim_mesh_cache.get(key, null)
	if cm == null:
		cm = CapsuleMesh.new()
		cm.radius = rad
		cm.height = height
		cm.radial_segments = 14
		_prim_mesh_cache[key] = cm
	return add_mesh(parent, cm, mat, pos, rot_deg)

static func add_cyl(parent: Node3D, top_r: float, bot_r: float, height: float, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, radial_segs: int = 16) -> MeshInstance3D:
	var key := "y:%.4f:%.4f:%.4f:%d" % [top_r, bot_r, height, radial_segs]
	var cm: CylinderMesh = _prim_mesh_cache.get(key, null)
	if cm == null:
		cm = CylinderMesh.new()
		cm.top_radius = top_r
		cm.bottom_radius = bot_r
		cm.height = height
		cm.radial_segments = radial_segs
		_prim_mesh_cache[key] = cm
	return add_mesh(parent, cm, mat, pos, rot_deg)

static func add_torus(parent: Node3D, inner_r: float, outer_r: float, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var key := "t:%.4f:%.4f:24:12" % [inner_r, outer_r]
	var tm: TorusMesh = _prim_mesh_cache.get(key, null)
	if tm == null:
		tm = TorusMesh.new()
		tm.inner_radius = inner_r
		tm.outer_radius = outer_r
		tm.rings = 24
		tm.ring_segments = 12
		_prim_mesh_cache[key] = tm
	return add_mesh(parent, tm, mat, pos, rot_deg)


# ==============================================================================
# REFERENCE-QUALITY AWAKENING SHADER MATERIAL FACTORIES (WebGL2 Safe)
# ==============================================================================

static func make_chakra_mat(
	core_col: Color,
	mid_col: Color,
	rim_col: Color,
	rim_pow: float = 2.4,
	boost: float = 2.6,
	smoke: float = 0.45,
	armor_mix: float = 0.0,
	plate_bands: float = 0.0,
	scale_density: float = 0.0,
	scroll: Vector2 = Vector2(0.06, -0.85)
) -> ShaderMaterial:
	var key := "chakra:%s:%s:%s:%.2f:%.2f:%.2f:%.2f:%.2f:%.2f:%.2f,%.2f" % [core_col.to_html(), mid_col.to_html(), rim_col.to_html(), rim_pow, boost, smoke, armor_mix, plate_bands, scale_density, scroll.x, scroll.y]
	var m: ShaderMaterial = _mat_template_cache.get(key, null)
	if m == null:
		m = ShaderMaterial.new()
		m.shader = CHAKRA_CORE_SHADER
		m.set_shader_parameter("core_color", core_col)
		m.set_shader_parameter("mid_color", mid_col)
		m.set_shader_parameter("rim_color", rim_col)
		m.set_shader_parameter("rim_power", rim_pow)
		m.set_shader_parameter("emission_boost", boost)
		m.set_shader_parameter("smoke_strength", smoke)
		m.set_shader_parameter("armor_mix", armor_mix)
		m.set_shader_parameter("plate_bands", plate_bands)
		m.set_shader_parameter("scale_density", scale_density)
		m.set_shader_parameter("scroll_speed", scroll)
		_mat_template_cache[key] = m
	return m if _shared_mat_mode else (m.duplicate(false) as ShaderMaterial)


static func make_flame_blade_mat(
	outer_col: Color,
	inner_col: Color,
	boost: float = 3.0,
	wave_amp: float = 0.055,
	wave_spd: float = 8.5,
	smoke_mix: float = 0.0,
	dark_col: Color = Color(0.078, 0.059, 0.071, 0.85),
	core_w: float = 0.20,
	dissolve: float = 0.35,
	alpha: float = 0.92,
	scroll: Vector2 = Vector2(0.12, -1.65)
) -> ShaderMaterial:
	var key := "fblade:%s:%s:%s:%.2f:%.3f:%.2f:%.2f:%.2f:%.2f:%.2f:%.2f,%.2f" % [outer_col.to_html(), inner_col.to_html(), dark_col.to_html(), boost, wave_amp, wave_spd, smoke_mix, core_w, dissolve, alpha, scroll.x, scroll.y]
	var m: ShaderMaterial = _mat_template_cache.get(key, null)
	if m == null:
		m = ShaderMaterial.new()
		m.shader = FLAME_BLADE_SHADER
		m.set_shader_parameter("outer_color", outer_col)
		m.set_shader_parameter("inner_color", inner_col)
		m.set_shader_parameter("dark_smoke_color", dark_col)
		m.set_shader_parameter("emission_boost", boost)
		m.set_shader_parameter("wave_amp", wave_amp)
		m.set_shader_parameter("wave_speed", wave_spd)
		m.set_shader_parameter("smoke_core_mix", smoke_mix)
		m.set_shader_parameter("core_width", core_w)
		m.set_shader_parameter("edge_dissolve", dissolve)
		m.set_shader_parameter("base_alpha", alpha)
		m.set_shader_parameter("scroll_speed", scroll)
		var fb_noise := load_cached_texture(FLAME_WISPS_NOISE_PATH)
		if fb_noise != null:
			m.set_shader_parameter("noise_tex", fb_noise)
			m.set_shader_parameter("use_noise_tex", 1.0)
		_mat_template_cache[key] = m
	return m if _shared_mat_mode else (m.duplicate(false) as ShaderMaterial)


static func make_dome_shield_mat(
	center_col: Color = Color(0.910, 0.329, 0.071, 0.22),
	rim_col: Color = Color(1.000, 0.914, 0.600, 0.96),
	rim_pow: float = 1.8,
	boost: float = 2.8,
	ripple_spd: float = 2.4
) -> ShaderMaterial:
	var key := "dome_sh:%s:%s:%.2f:%.2f:%.2f" % [center_col.to_html(), rim_col.to_html(), rim_pow, boost, ripple_spd]
	if _immutable_mat_cache.has(key):
		return _immutable_mat_cache[key]
	var m := ShaderMaterial.new()
	m.shader = DOME_SHIELD_SHADER
	m.set_shader_parameter("center_color", center_col)
	m.set_shader_parameter("rim_color", rim_col)
	m.set_shader_parameter("rim_power", rim_pow)
	m.set_shader_parameter("emission_boost", boost)
	m.set_shader_parameter("ripple_speed", ripple_spd)
	_immutable_mat_cache[key] = m
	return m


static func make_homuragumo_mat(
	soot_col: Color = Color(0.141, 0.090, 0.086, 0.92),
	fire_col: Color = Color(1.000, 0.416, 0.102, 0.96),
	rim_gold: Color = Color(1.000, 0.816, 0.349, 1.00),
	rim_pow: float = 2.1,
	boost: float = 2.6
) -> ShaderMaterial:
	var key := "homura:%s:%s:%s:%.2f:%.2f" % [soot_col.to_html(), fire_col.to_html(), rim_gold.to_html(), rim_pow, boost]
	if _immutable_mat_cache.has(key):
		return _immutable_mat_cache[key]
	var m := ShaderMaterial.new()
	m.shader = HOMURAGUMO_SHADER
	m.set_shader_parameter("soot_color", soot_col)
	m.set_shader_parameter("fire_color", fire_col)
	m.set_shader_parameter("rim_gold", rim_gold)
	m.set_shader_parameter("rim_power", rim_pow)
	m.set_shader_parameter("emission_boost", boost)
	_immutable_mat_cache[key] = m
	return m


static func make_obsidian_lava_mat(
	crack_density: float = 7.5,
	crack_amount: float = 0.85,
	boost: float = 3.4,
	outline_width: float = 0.014,
	outline_col: Color = Color(0.04, 0.03, 0.05, 1.0)
) -> ShaderMaterial:
	var key := "obslava:%.2f:%.2f:%.2f:%.4f:%s" % [crack_density, crack_amount, boost, outline_width, outline_col.to_html()]
	var m: ShaderMaterial = _mat_template_cache.get(key, null)
	if m == null:
		m = ShaderMaterial.new()
		m.shader = OBSIDIAN_LAVA_SHADER
		m.set_shader_parameter("crack_density", crack_density)
		m.set_shader_parameter("crack_amount", crack_amount)
		m.set_shader_parameter("emission_boost", boost)
		if outline_width > 0.0005:
			m.next_pass = get_outline_mat(outline_width, outline_col)
		_mat_template_cache[key] = m
	return m if _shared_mat_mode else (m.duplicate(false) as ShaderMaterial)


static func make_black_lightning_mat(
	core_col: Color = Color(0.031, 0.016, 0.027, 1.0),
	rim_col: Color = Color(0.941, 0.118, 0.220, 1.0),
	boost: float = 3.6,
	seed: float = 1.0,
	crackle_fps: float = 14.0
) -> ShaderMaterial:
	var key := "blight:%s:%s:%.2f:%.2f:%.1f" % [core_col.to_html(), rim_col.to_html(), boost, seed, crackle_fps]
	if _immutable_mat_cache.has(key):
		return _immutable_mat_cache[key]
	var m := ShaderMaterial.new()
	m.shader = BLACK_LIGHTNING_SHADER
	m.set_shader_parameter("core_color", core_col)
	m.set_shader_parameter("rim_color", rim_col)
	m.set_shader_parameter("emission_boost", boost)
	m.set_shader_parameter("seed", seed)
	m.set_shader_parameter("crackle_fps", crackle_fps)
	_immutable_mat_cache[key] = m
	return m


static func make_kurama_mat(
	core_col: Color = Color(0.278, 0.118, 0.020, 0.86),
	mid_col: Color = Color(0.961, 0.678, 0.106, 0.94),
	rim_col: Color = Color(1.000, 0.961, 0.722, 1.00),
	rim_pow: float = 2.2,
	boost: float = 2.8,
	smoke: float = 0.48,
	body_fill: float = 0.42,
	sway_amp: float = 0.0,
	tail_phase: float = 0.0
) -> ShaderMaterial:
	var key := "kurama:%s:%s:%s:%.2f:%.2f:%.2f:%.2f:%.2f:%.2f" % [core_col.to_html(), mid_col.to_html(), rim_col.to_html(), rim_pow, boost, smoke, body_fill, sway_amp, tail_phase]
	var m: ShaderMaterial = _mat_template_cache.get(key, null)
	if m == null:
		m = ShaderMaterial.new()
		m.shader = KURAMA_CHAKRA_SHADER
		m.set_shader_parameter("core_color", core_col)
		m.set_shader_parameter("mid_color", mid_col)
		m.set_shader_parameter("rim_color", rim_col)
		m.set_shader_parameter("rim_power", rim_pow)
		m.set_shader_parameter("emission_boost", boost)
		m.set_shader_parameter("smoke_strength", smoke)
		m.set_shader_parameter("body_fill", body_fill)
		m.set_shader_parameter("tail_sway_amp", sway_amp)
		m.set_shader_parameter("tail_phase", tail_phase)
		var ftex := load_cached_texture(FLAME_WISPS_NOISE_PATH)
		if ftex != null:
			m.set_shader_parameter("noise_tex", ftex)
			m.set_shader_parameter("use_noise_tex", 1.0)
		_mat_template_cache[key] = m
	return m if _shared_mat_mode else (m.duplicate(false) as ShaderMaterial)


static func make_cel_mat(
	lit_col: Color,
	shadow_col: Color,
	rim_col: Color = Color.WHITE,
	rim_str: float = 0.25,
	outline_width: float = 0.015,
	outline_col: Color = Color(0.110, 0.090, 0.149, 1.0),
	min_emit: float = 0.18,
	spiral_str: float = 0.0,
	spiral_col: Color = Color(0.545, 0.510, 0.722, 1.0)
) -> ShaderMaterial:
	var key := "cel:%s:%s:%s:%.2f:%.4f:%s:%.2f:%.2f:%s" % [lit_col.to_html(), shadow_col.to_html(), rim_col.to_html(), rim_str, outline_width, outline_col.to_html(), min_emit, spiral_str, spiral_col.to_html()]
	var m: ShaderMaterial = _mat_template_cache.get(key, null)
	if m == null:
		m = ShaderMaterial.new()
		m.shader = CEL_HUE_SHADER
		m.set_shader_parameter("lit_color", lit_col)
		m.set_shader_parameter("shadow_color", shadow_col)
		m.set_shader_parameter("rim_color", rim_col)
		m.set_shader_parameter("rim_strength", rim_str)
		m.set_shader_parameter("min_emission", min_emit)
		m.set_shader_parameter("spiral_strength", spiral_str)
		m.set_shader_parameter("spiral_color", spiral_col)
		if outline_width > 0.0005:
			m.next_pass = get_outline_mat(outline_width, outline_col)
		_mat_template_cache[key] = m
	return m if _shared_mat_mode else (m.duplicate(false) as ShaderMaterial)


# ==============================================================================
# SCULPTED GEOMETRY BUILDERS FOR ARMOR PLATES, DOMES, RIBBONS & FLAME BLADES
# ==============================================================================

# Closed volumetric curved armor plate (Susanoo O-yoroi / sode / kusazuri, Yasuo armor)
static func build_curved_plate(
	rad_x: float,
	rad_z: float,
	arc_deg: float,
	height: float,
	thickness: float,
	segs_u: int = 8,
	segs_v: int = 4,
	flare: float = 0.03,
	heat_color: Color = Color(1.0, 1.0, 1.0, 1.0)
) -> ArrayMesh:
	var ckey := "plate:%.4f:%.4f:%.2f:%.4f:%.4f:%d:%d:%.4f:%s" % [rad_x, rad_z, arc_deg, height, thickness, segs_u, segs_v, flare, heat_color.to_html()]
	if _proc_mesh_cache.has(ckey):
		return _proc_mesh_cache[ckey]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half_arc: float = deg_to_rad(arc_deg * 0.5)
	var out_grid: Array = []
	var in_grid: Array = []
	for iv in segs_v + 1:
		var tv: float = float(iv) / float(segs_v)
		var y: float = (0.5 - tv) * height
		var f: float = tv * flare
		var o_row := PackedVector3Array()
		var i_row := PackedVector3Array()
		for iu in segs_u + 1:
			var tu: float = float(iu) / float(segs_u)
			var a: float = lerpf(-half_arc, half_arc, tu)
			var sx: float = sin(a)
			var cz: float = cos(a)
			o_row.append(Vector3(sx * (rad_x + thickness + f), y, cz * (rad_z + thickness + f)))
			i_row.append(Vector3(sx * (rad_x + f), y, cz * (rad_z + f)))
		out_grid.append(o_row)
		in_grid.append(i_row)

	st.set_color(heat_color)
	for iv in segs_v:
		var v0: float = float(iv) / float(segs_v)
		var v1: float = float(iv + 1) / float(segs_v)
		for iu in segs_u:
			var u0: float = float(iu) / float(segs_u)
			var u1: float = float(iu + 1) / float(segs_u)
			var a: Vector3 = out_grid[iv][iu]
			var b: Vector3 = out_grid[iv][iu + 1]
			var c: Vector3 = out_grid[iv + 1][iu + 1]
			var d: Vector3 = out_grid[iv + 1][iu]
			st.set_uv(Vector2(u0, v0)); st.add_vertex(a)
			st.set_uv(Vector2(u1, v0)); st.add_vertex(b)
			st.set_uv(Vector2(u1, v1)); st.add_vertex(c)
			st.set_uv(Vector2(u0, v0)); st.add_vertex(a)
			st.set_uv(Vector2(u1, v1)); st.add_vertex(c)
			st.set_uv(Vector2(u0, v1)); st.add_vertex(d)

			var ia: Vector3 = in_grid[iv][iu]
			var ib: Vector3 = in_grid[iv][iu + 1]
			var ic: Vector3 = in_grid[iv + 1][iu + 1]
			var id_: Vector3 = in_grid[iv + 1][iu]
			st.set_uv(Vector2(u0, v0)); st.add_vertex(ia)
			st.set_uv(Vector2(u1, v1)); st.add_vertex(ic)
			st.set_uv(Vector2(u1, v0)); st.add_vertex(ib)
			st.set_uv(Vector2(u0, v0)); st.add_vertex(ia)
			st.set_uv(Vector2(u0, v1)); st.add_vertex(id_)
			st.set_uv(Vector2(u1, v1)); st.add_vertex(ic)
	st.generate_normals()
	var mesh_res := st.commit()
	_proc_mesh_cache[ckey] = mesh_res
	return mesh_res


# Smooth hemispherical energy dome (Yata Mirror Shield) facing +Z with UV.y = 0 (apex) -> 1 (rim)
static func build_hemisphere_dome(
	radius: float = 0.50,
	depth: float = 0.24,
	segs_u: int = 24,
	segs_v: int = 10
) -> ArrayMesh:
	var ckey := "dome:%.4f:%.4f:%d:%d" % [radius, depth, segs_u, segs_v]
	if _proc_mesh_cache.has(ckey):
		return _proc_mesh_cache[ckey]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array = []
	for iv in segs_v + 1:
		var tv: float = float(iv) / float(segs_v)
		var phi: float = tv * (PI * 0.5)
		var rr: float = sin(phi) * radius
		var zz: float = cos(phi) * depth
		var row := PackedVector3Array()
		for iu in segs_u + 1:
			var ang: float = (float(iu) / float(segs_u)) * TAU
			row.append(Vector3(cos(ang) * rr, sin(ang) * rr, zz))
		rings.append(row)

	for iv in segs_v:
		var v0: float = float(iv) / float(segs_v)
		var v1: float = float(iv + 1) / float(segs_v)
		for iu in segs_u:
			var u0: float = float(iu) / float(segs_u)
			var u1: float = float(iu + 1) / float(segs_u)
			var a: Vector3 = rings[iv][iu]
			var b: Vector3 = rings[iv][iu + 1]
			var c: Vector3 = rings[iv + 1][iu + 1]
			var d: Vector3 = rings[iv + 1][iu]
			st.set_uv(Vector2(u0, v0)); st.add_vertex(a)
			st.set_uv(Vector2(u1, v0)); st.add_vertex(b)
			st.set_uv(Vector2(u1, v1)); st.add_vertex(c)
			st.set_uv(Vector2(u0, v0)); st.add_vertex(a)
			st.set_uv(Vector2(u1, v1)); st.add_vertex(c)
			st.set_uv(Vector2(u0, v1)); st.add_vertex(d)
	st.generate_normals()
	var mesh_res := st.commit()
	_proc_mesh_cache[ckey] = mesh_res
	return mesh_res


# Double-crossed 3D ribbon strip along arbitrary 3D points (never disappears edge-on!)
# UV.x runs 0..1 along polyline length, UV.y runs 0..1 across width (for black-core lightning / flame trails)
static func build_ribbon_strip(
	points: PackedVector3Array,
	widths: PackedFloat32Array,
	crossed: bool = true,
	uv_along_y: bool = false
) -> ArrayMesh:
	var n := points.size()
	if n < 2 or widths.size() < n:
		return ArrayMesh.new()
	var ckey := _v3_f32_key("rib", points, widths, "%d:%d" % [int(crossed), int(uv_along_y)])
	if _proc_mesh_cache.has(ckey):
		return _proc_mesh_cache[ckey]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var planes: int = 2 if crossed else 1
	var prev_up := Vector3.UP
	var axes_a: Array[Vector3] = []
	var axes_b: Array[Vector3] = []
	for i in n:
		var tang: Vector3
		if i == 0:
			tang = (points[1] - points[0]).normalized()
		elif i == n - 1:
			tang = (points[n - 1] - points[n - 2]).normalized()
		else:
			tang = (points[i + 1] - points[i - 1]).normalized()
		if tang.length_squared() < 0.0001:
			tang = Vector3.FORWARD
		var right := tang.cross(prev_up)
		if right.length_squared() < 0.0001:
			right = tang.cross(Vector3.RIGHT)
		if right.length_squared() < 0.0001:
			right = tang.cross(Vector3.FORWARD)
		right = right.normalized()
		var up := right.cross(tang).normalized()
		prev_up = up
		axes_a.append(right)
		axes_b.append(up)

	for p_idx in planes:
		var ortho_list: Array[Vector3] = axes_a if p_idx == 0 else axes_b
		for i in n - 1:
			var t0 := float(i) / float(n - 1)
			var t1 := float(i + 1) / float(n - 1)
			var hw0 := widths[i] * 0.5
			var hw1 := widths[i + 1] * 0.5
			var o0: Vector3 = ortho_list[i] * hw0
			var o1: Vector3 = ortho_list[i + 1] * hw1
			var a := points[i] - o0
			var b := points[i] + o0
			var c := points[i + 1] + o1
			var d := points[i + 1] - o1
			var uva := Vector2(0.0, t0) if uv_along_y else Vector2(t0, 0.0)
			var uvb := Vector2(1.0, t0) if uv_along_y else Vector2(t0, 1.0)
			var uvc := Vector2(1.0, t1) if uv_along_y else Vector2(t1, 1.0)
			var uvd := Vector2(0.0, t1) if uv_along_y else Vector2(t1, 0.0)
			st.set_uv(uva); st.add_vertex(a)
			st.set_uv(uvb); st.add_vertex(b)
			st.set_uv(uvc); st.add_vertex(c)
			st.set_uv(uva); st.add_vertex(a)
			st.set_uv(uvc); st.add_vertex(c)
			st.set_uv(uvd); st.add_vertex(d)

	st.generate_normals()
	var mesh_res := st.commit()
	_proc_mesh_cache[ckey] = mesh_res
	return mesh_res


# Tapered curved flame-blade sheet extending along +Z (UV.y = 0 root -> 1 tip, UV.x = 0..1 across width)
static func build_flame_blade_sheet(
	length: float = 2.0,
	width: float = 0.42,
	curve_y: float = 0.14,
	segs: int = 14
) -> ArrayMesh:
	var ckey := "fbs:%.4f:%.4f:%.4f:%d" % [length, width, curve_y, segs]
	if _proc_mesh_cache.has(ckey):
		return _proc_mesh_cache[ckey]
	var pts := PackedVector3Array()
	var wids := PackedFloat32Array()
	for i in segs + 1:
		var t := float(i) / float(segs)
		var z := t * length
		var y := curve_y * t * t
		pts.append(Vector3(0.0, y, z))
		var w_env := sin(clampf(t, 0.04, 0.99) * PI * 0.88 + 0.12)
		wids.append(maxf(0.02, width * (0.42 + 0.72 * w_env) * (1.0 - pow(t, 1.8) * 0.88)))
	var mesh_res := build_ribbon_strip(pts, wids, true, true)
	_proc_mesh_cache[ckey] = mesh_res
	return mesh_res


# Broad curved wing feather blade lying in the XY plane extending toward -Y (so wide face points +Z!),
# with central spine camber and tapered pointed tip for lush overlapping Tengu/Seraph wings!
static func build_hanging_feather(
	length: float = 1.4,
	width: float = 0.28,
	thickness: float = 0.022,
	arch_x: float = 0.08,
	camber_z: float = 0.05,
	segs: int = 10
) -> ArrayMesh:
	var ckey := "feather:%.4f:%.4f:%.4f:%.4f:%.4f:%d" % [length, width, thickness, arch_x, camber_z, segs]
	if _proc_mesh_cache.has(ckey):
		return _proc_mesh_cache[ckey]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array = []
	for i in segs + 1:
		var t := float(i) / float(segs)
		var y := -t * length
		var x_off := arch_x * sin(t * PI * 0.75)
		var z_off := camber_z * sin(t * PI)
		var w_prof := sin(clampf(t, 0.06, 0.98) * PI * 0.85 + 0.15) * (1.0 - pow(t, 2.4) * 0.92)
		if i == segs:
			w_prof = 0.02
		var hw := maxf(0.004, width * 0.5 * w_prof)
		var ht := maxf(0.003, thickness * 0.5 * (1.0 - t * 0.6))
		rings.append(PackedVector3Array([
			Vector3(x_off, y, z_off + ht),      # 0: front spine (+Z)
			Vector3(x_off + hw, y, z_off),      # 1: right barb (+X)
			Vector3(x_off, y, z_off - ht),      # 2: back spine (-Z)
			Vector3(x_off - hw, y, z_off),      # 3: left barb (-X)
		]))

	for i in segs:
		var v0 := float(i) / float(segs)
		var v1 := float(i + 1) / float(segs)
		var r0: PackedVector3Array = rings[i]
		var r1: PackedVector3Array = rings[i + 1]
		for s in 4:
			var sn := (s + 1) % 4
			var u0 := float(s) * 0.25
			var u1 := float(s + 1) * 0.25
			st.set_uv(Vector2(u0, v0)); st.add_vertex(r0[s])
			st.set_uv(Vector2(u1, v0)); st.add_vertex(r0[sn])
			st.set_uv(Vector2(u1, v1)); st.add_vertex(r1[sn])
			st.set_uv(Vector2(u0, v0)); st.add_vertex(r0[s])
			st.set_uv(Vector2(u1, v1)); st.add_vertex(r1[sn])
			st.set_uv(Vector2(u0, v1)); st.add_vertex(r1[s])

	st.generate_normals()
	var mesh_res := st.commit()
	_proc_mesh_cache[ckey] = mesh_res
	return mesh_res


# Authentic flat-shaded 8-sided (octagonal) Kanabo war club with spikes along +Y
static func build_kanabo_club(
	total_len: float = 2.15,
	max_rad: float = 0.115,
	shaft_mat: Material = null,
	spike_mat: Material = null,
	parent: Node3D = null
) -> Node3D:
	var club := Node3D.new()
	club.name = "KanaboClub"
	if parent != null:
		parent.add_child(club)

	# Pommel ring + handle + heavy octagonal tapered striking head (all along +Y from -0.25 to +total_len)
	add_torus(club, 0.045, 0.068, Vector3(0.0, -0.28, 0.0), shaft_mat, Vector3(0.0, 90.0, 0.0))
	add_cyl(club, 0.036, 0.032, 0.56, Vector3(0.0, 0.02, 0.0), shaft_mat, Vector3.ZERO, 8)

	# Octagonal tapered striking barrel (flat-shaded look via 8 segments!)
	var barrel_len: float = total_len - 0.30
	var barrel_y: float = 0.30 + barrel_len * 0.5
	add_cyl(club, max_rad * 0.92, 0.046, barrel_len, Vector3(0.0, barrel_y, 0.0), shaft_mat, Vector3.ZERO, 8)
	# Rounded metal cap at top
	add_sphere(club, max_rad * 0.90, Vector3(0.0, 0.30 + barrel_len, 0.0), shaft_mat, Vector3(1.0, 0.65, 1.0))
	# Reinforced collar rings
	add_torus(club, 0.044, 0.062, Vector3(0.0, 0.32, 0.0), spike_mat, Vector3(90.0, 0.0, 0.0))
	add_torus(club, max_rad * 0.82, max_rad * 1.02, Vector3(0.0, 0.28 + barrel_len * 0.88, 0.0), spike_mat, Vector3(90.0, 0.0, 0.0))

	# 5 staggered rows x 4 conical metallic studs around octagonal faces
	var spike_mesh := build_faceted_shard(0.088, 0.024, 6, 0.16)
	for row in 5:
		var rt: float = float(row) / 4.0
		var sy: float = 0.52 + rt * (barrel_len - 0.34)
		var sr: float = lerpf(0.064, max_rad * 0.92, rt)
		var phase_deg: float = 45.0 if (row % 2 == 1) else 0.0
		for si in 4:
			var ang := deg_to_rad(phase_deg + float(si) * 90.0)
			var pos := Vector3(cos(ang) * sr, sy, sin(ang) * sr)
			var sp_mi := add_mesh(club, spike_mesh, spike_mat, pos)
			sp_mi.look_at_from_position(pos, pos + Vector3(cos(ang), 0.12, sin(ang)), Vector3.UP)
			sp_mi.rotate_object_local(Vector3.RIGHT, deg_to_rad(90.0))

	return club


## Builds and caches a conformal curved facial patch mesh calibrated to DEF-head (+Z front).
static func build_curved_face_patch_mesh(
	y_bot: float = 0.012,
	y_top: float = 0.200,
	rx: float = 0.088,
	rz: float = 0.112,
	normal_offset: float = 0.0055,
	max_lon: float = 1.24,
	segs_x: int = 12,
	segs_y: int = 12
) -> ArrayMesh:
	var key := "face_patch:%.4f:%.4f:%.4f:%.4f:%.4f:%.3f:%d:%d" % [y_bot, y_top, rx, rz, normal_offset, max_lon, segs_x, segs_y]
	if _proc_mesh_cache.has(key):
		return _proc_mesh_cache[key] as ArrayMesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := segs_y + 1
	var cols := segs_x + 1
	var pts := PackedVector3Array()
	var nrms := PackedVector3Array()
	var uvs := PackedVector2Array()
	pts.resize(rows * cols)
	nrms.resize(rows * cols)
	uvs.resize(rows * cols)

	for iy in rows:
		var v: float = float(iy) / float(segs_y) # 0 top -> 1 bottom
		var y: float = lerpf(y_top, y_bot, v)
		var cos_y: float
		if y >= 0.106:
			var t_up: float = clampf((y - 0.106) / 0.098, 0.0, 1.0)
			cos_y = sqrt(maxf(0.25, 1.0 - 0.31 * t_up * t_up))
		else:
			var t_dn: float = clampf((0.106 - y) / 0.095, 0.0, 1.0)
			cos_y = sqrt(maxf(0.25, 1.0 - 0.17 * t_dn * t_dn))
		var z_rad: float = rz * cos_y
		var ny: float = clampf((y - 0.106) / 0.098, -1.0, 1.0)
		for ix in cols:
			var u: float = float(ix) / float(segs_x) # 0 left (-X) -> 1 right (+X)
			var lon: float = lerpf(-max_lon, max_lon, u)
			var s_lon: float = sin(lon)
			var c_lon: float = cos(lon)
			var surf_p := Vector3(rx * cos_y * s_lon, y, z_rad * c_lon)
			var surf_n := Vector3(s_lon * cos_y, ny * 0.22, c_lon * cos_y).normalized()
			var idx: int = iy * cols + ix
			pts[idx] = surf_p + surf_n * normal_offset
			nrms[idx] = surf_n
			uvs[idx] = Vector2(u, v)

	for iy in segs_y:
		for ix in segs_x:
			var i00: int = iy * cols + ix
			var i10: int = i00 + 1
			var i01: int = i00 + cols
			var i11: int = i01 + 1
			# Godot front-face CW winding facing +Z (matches build_curved_cape / build_curved_plate)
			st.set_normal(nrms[i00]); st.set_uv(uvs[i00]); st.add_vertex(pts[i00])
			st.set_normal(nrms[i10]); st.set_uv(uvs[i10]); st.add_vertex(pts[i10])
			st.set_normal(nrms[i11]); st.set_uv(uvs[i11]); st.add_vertex(pts[i11])
			st.set_normal(nrms[i00]); st.set_uv(uvs[i00]); st.add_vertex(pts[i00])
			st.set_normal(nrms[i11]); st.set_uv(uvs[i11]); st.add_vertex(pts[i11])
			st.set_normal(nrms[i01]); st.set_uv(uvs[i01]); st.add_vertex(pts[i01])

	var mesh_res := st.commit()
	_proc_mesh_cache[key] = mesh_res
	return mesh_res


static func get_all_rig_shaders() -> Array[Shader]:
	return [
		TOON_SHADER,
		OUTLINE_SHADER,
		SCALES_SHADER,
		AURA_SHADER,
		CHAKRA_CORE_SHADER,
		FLAME_BLADE_SHADER,
		DOME_SHIELD_SHADER,
		HOMURAGUMO_SHADER,
		OBSIDIAN_LAVA_SHADER,
		BLACK_LIGHTNING_SHADER,
		KURAMA_CHAKRA_SHADER,
		CEL_HUE_SHADER,
		SUSANOO_SPIRIT_SHADER,
	]


static func prewarm_core() -> void:
	var _o := get_outline_mat()
	var _o2 := get_outline_mat(0.022, Color(0.03, 0.04, 0.08, 1.0))
	var _m := get_sphere_mesh(0.1)


