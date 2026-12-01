class_name RigMeshBuilder
extends RefCounted

# Shared organic 3D sculpting & cel-shaded material builder for EMPED rigs,
# crossover accessories (19x), and multi-stage awakening transformations.
# WebGL2 (gl_compatibility) 100% safe: uses SurfaceTool ArrayMesh + toon/outline shaders.

const TOON_SHADER := preload("res://shaders/toon_character.gdshader")
const OUTLINE_SHADER := preload("res://shaders/toon_outline.gdshader")
const SCALES_SHADER := preload("res://shaders/rig_toon_scales.gdshader")
const AURA_SHADER := preload("res://shaders/rig_toon_aura.gdshader")

static var _outline_cache: Dictionary = {}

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
	var m := ShaderMaterial.new()
	m.shader = TOON_SHADER
	m.set_shader_parameter("albedo_color", col)
	var rc: Color = col.lightened(0.42) if rim_col.r < 0.0 else rim_col
	m.set_shader_parameter("rim_color", rc)
	m.set_shader_parameter("rim_strength", rim_strength)
	if outline_width > 0.0005:
		m.next_pass = get_outline_mat(outline_width, outline_col)
	return m

static func make_scale_mat(
	col: Color,
	dark_col: Color,
	rim_col: Color,
	density: float = 12.0,
	outline_width: float = 0.018,
	outline_col: Color = Color(0.02, 0.04, 0.09, 1.0)
) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SCALES_SHADER
	m.set_shader_parameter("albedo_color", col)
	m.set_shader_parameter("scale_dark_color", dark_col)
	m.set_shader_parameter("rim_color", rim_col)
	m.set_shader_parameter("scale_density", density)
	if outline_width > 0.0005:
		m.next_pass = get_outline_mat(outline_width, outline_col)
	return m

static func make_metal_mat(
	col: Color,
	metallic: float = 0.85,
	roughness: float = 0.20,
	emit_col: Color = Color(-1.0, 0.0, 0.0),
	emit_energy: float = 0.0,
	outline_width: float = 0.012
) -> StandardMaterial3D:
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
	return m

static func make_aura_mat(
	core_col: Color,
	rim_col: Color = Color(-1.0, 0.0, 0.0),
	alpha: float = 0.72,
	boost: float = 1.65,
	scroll: float = 1.8,
	pulse: float = 3.8
) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = AURA_SHADER
	m.set_shader_parameter("core_color", core_col)
	m.set_shader_parameter("rim_color", core_col.lightened(0.55) if rim_col.r < 0.0 else rim_col)
	m.set_shader_parameter("base_alpha", alpha)
	m.set_shader_parameter("emission_boost", boost)
	m.set_shader_parameter("scroll_speed", scroll)
	m.set_shader_parameter("pulse_speed", pulse)
	return m

static func make_glow_mat(
	col: Color,
	energy: float = 2.0,
	alpha: float = 1.0,
	outline_width: float = 0.0
) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = energy
	if alpha < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if outline_width > 0.0005 and alpha >= 0.99:
		m.next_pass = get_outline_mat(outline_width)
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
			st.set_uv(Vector2(u1, v1)); st.add_vertex(c)
			st.set_uv(Vector2(u1, v0)); st.add_vertex(b)
			st.set_uv(Vector2(u0, v0)); st.add_vertex(a)
			st.set_uv(Vector2(u0, v1)); st.add_vertex(d)
			st.set_uv(Vector2(u1, v1)); st.add_vertex(c)

	if cap_start:
		var center0 := points[0]
		var r0: PackedVector3Array = rings[0]
		for j in radial_segs:
			st.set_uv(Vector2(0.5, 0.0)); st.add_vertex(center0)
			st.set_uv(Vector2(float(j) / float(radial_segs), 0.0)); st.add_vertex(r0[j])
			st.set_uv(Vector2(float(j + 1) / float(radial_segs), 0.0)); st.add_vertex(r0[j + 1])
	if cap_end:
		var center1 := points[n - 1]
		var r1: PackedVector3Array = rings[n - 1]
		for j in radial_segs:
			st.set_uv(Vector2(0.5, 1.0)); st.add_vertex(center1)
			st.set_uv(Vector2(float(j + 1) / float(radial_segs), 1.0)); st.add_vertex(r1[j + 1])
			st.set_uv(Vector2(float(j) / float(radial_segs), 1.0)); st.add_vertex(r1[j])

	st.generate_normals()
	return st.commit()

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
	return st.commit()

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
	return st.commit()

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
	return build_lofted_tube(pts, rads, radial_segs, true, true)

# Fitted circular headband / crown / collar band (replaces ugly square BoxMesh headbands!).
static func build_band_ring(
	radius_x: float = 0.255,
	radius_z: float = 0.250,
	height: float = 0.095,
	thickness: float = 0.022,
	segs: int = 24
) -> ArrayMesh:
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
	return st.commit()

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
	var sp := SphereMesh.new()
	sp.radius = base_radius
	sp.height = base_radius * 1.68
	sp.radial_segments = 14
	sp.rings = 8
	add_mesh(root, sp, mat, Vector3.ZERO, Vector3.ZERO, Vector3(1.15, 0.85, 1.05))
	for i in lobes:
		var ang := seed_offset + (float(i) / float(lobes)) * TAU
		var r_off := base_radius * 0.74
		var l_rad := base_radius * (0.58 + 0.16 * sin(float(i) * 2.3 + seed_offset))
		var lsp := SphereMesh.new()
		lsp.radius = l_rad
		lsp.height = l_rad * 1.7
		lsp.radial_segments = 12
		lsp.rings = 7
		add_mesh(root, lsp, mat, Vector3(cos(ang) * r_off, sin(ang * 1.7) * base_radius * 0.25, sin(ang) * r_off * 0.85))
	return root

# Faceted crystal / energy prism shard (Aokiji ice, Lux prism, Cyber crystal, Dragon dorsal spine)
static func build_faceted_shard(
	length: float = 0.45,
	radius: float = 0.08,
	sides: int = 6,
	mid_ratio: float = 0.30
) -> ArrayMesh:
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
	return st.commit()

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
	var sm := SphereMesh.new()
	sm.radius = rad
	sm.height = rad * 2.0
	sm.radial_segments = 16
	sm.rings = 10
	return add_mesh(parent, sm, mat, pos, Vector3.ZERO, scl)

static func add_capsule(parent: Node3D, rad: float, height: float, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var cm := CapsuleMesh.new()
	cm.radius = rad
	cm.height = height
	cm.radial_segments = 14
	return add_mesh(parent, cm, mat, pos, rot_deg)

static func add_cyl(parent: Node3D, top_r: float, bot_r: float, height: float, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, radial_segs: int = 16) -> MeshInstance3D:
	var cm := CylinderMesh.new()
	cm.top_radius = top_r
	cm.bottom_radius = bot_r
	cm.height = height
	cm.radial_segments = radial_segs
	return add_mesh(parent, cm, mat, pos, rot_deg)

static func add_torus(parent: Node3D, inner_r: float, outer_r: float, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var tm := TorusMesh.new()
	tm.inner_radius = inner_r
	tm.outer_radius = outer_r
	tm.rings = 24
	tm.ring_segments = 12
	return add_mesh(parent, tm, mat, pos, rot_deg)
