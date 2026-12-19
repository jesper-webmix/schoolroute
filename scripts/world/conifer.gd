class_name Conifer
## Goedkope procedurele den (~1500 driehoeken): stam plus gelaagde, spitse naaldlagen met een
## naaldtexture. Veel lichter dan een scanmodel.

static var _fmat: StandardMaterial3D
static var _tmat: StandardMaterial3D

static func _materials() -> void:
	if _fmat != null:
		return
	_fmat = StandardMaterial3D.new()
	_fmat.vertex_color_use_as_albedo = true
	_fmat.vertex_color_is_srgb = true
	_fmat.albedo_texture = load("res://assets/textures/needles_diff.png")
	_fmat.normal_enabled = true
	_fmat.normal_texture = load("res://assets/textures/needles_nor.png")
	_fmat.normal_scale = 1.2
	_fmat.uv1_scale = Vector3(3, 1, 1)
	_fmat.backlight_enabled = true
	_fmat.backlight = Color(0.16, 0.24, 0.10)
	_fmat.roughness = 0.92
	_fmat.metallic_specular = 0.0
	_fmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_tmat = StandardMaterial3D.new()
	_tmat.albedo_color = Color(0.20, 0.13, 0.08)
	_tmat.roughness = 1.0

static func make(seed_value: int, height := 14.0) -> ArrayMesh:
	_materials()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var mesh := ArrayMesh.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 7
	var trunk_h := height * 0.66
	for i in seg:
		var a0 := TAU * i / seg
		var a1 := TAU * (i + 1) / seg
		var r0 := 0.36
		var r1 := 0.06
		var p00 := Vector3(cos(a0) * r0, 0, sin(a0) * r0)
		var p01 := Vector3(cos(a1) * r0, 0, sin(a1) * r0)
		var p10 := Vector3(cos(a0) * r1, trunk_h, sin(a0) * r1)
		var p11 := Vector3(cos(a1) * r1, trunk_h, sin(a1) * r1)
		for p in [p00, p10, p01, p01, p10, p11]:
			st.add_vertex(p)
	st.generate_normals()
	st.set_material(_tmat)
	mesh = st.commit()
	var fs := SurfaceTool.new()
	fs.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tiers := 12
	var base_y := height * 0.12
	var span := height - base_y
	var big_r := height * 0.27
	var ring_n := 16
	for k in tiers:
		var f := float(k) / tiers
		var y0 := base_y + span * f * 0.93
		var tier_h := span * 0.20
		var r := big_r * pow(1.0 - f, 0.8) + 0.3
		var droop := tier_h * 0.55
		var twist := rng.randf() * TAU
		var ring: Array[Vector3] = []
		for i in ring_n:
			var a := twist + TAU * i / ring_n
			var long := i % 2 == 0
			var rr := r * (rng.randf_range(0.92, 1.1) if long else rng.randf_range(0.5, 0.75))
			var yy := y0 - droop * (rng.randf_range(0.8, 1.15) if long else rng.randf_range(0.2, 0.5))
			ring.append(Vector3(cos(a) * rr, yy, sin(a) * rr))
		var apex := Vector3(0, y0 + tier_h, 0)
		var inner := Vector3(0, y0 - droop * 0.1, 0)
		var dark := Color(0.50, 0.60, 0.46).lerp(Color(0.70, 0.82, 0.58), f)
		var light := dark.lightened(0.25)
		for i in ring_n:
			var p0 := ring[i]
			var p1 := ring[(i + 1) % ring_n]
			var u0 := float(i) / ring_n
			var u1 := float(i + 1) / ring_n
			_tri(fs, apex, Vector2((u0 + u1) * 0.5, 0.0), light, p1, Vector2(u1, 1.0), dark, p0, Vector2(u0, 1.0), dark)
			_tri(fs, inner, Vector2((u0 + u1) * 0.5, 0.0), dark.darkened(0.55), p0, Vector2(u0, 1.0), dark.darkened(0.25), p1, Vector2(u1, 1.0), dark.darkened(0.25))
	fs.generate_normals()
	fs.generate_tangents()
	fs.set_material(_fmat)
	fs.commit(mesh)
	return mesh

static func _tri(fs: SurfaceTool, a: Vector3, ua: Vector2, ca: Color, b: Vector3, ub: Vector2, cb: Color, c: Vector3, uc: Vector2, cc: Color) -> void:
	fs.set_color(ca); fs.set_uv(ua); fs.add_vertex(a)
	fs.set_color(cb); fs.set_uv(ub); fs.add_vertex(b)
	fs.set_color(cc); fs.set_uv(uc); fs.add_vertex(c)
