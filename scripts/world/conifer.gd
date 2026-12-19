class_name Conifer
## Goedkope procedurele den (~900 driehoeken): stam plus gelaagde, gerafelde naaldlagen.
## Veel lichter dan een scanmodel en ziet er op afstand goed uit.

static func make(seed_value: int, height := 14.0) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var mesh := ArrayMesh.new()
	# stam
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 7
	var trunk_h := height * 0.62
	for i in seg:
		var a0 := TAU * i / seg
		var a1 := TAU * (i + 1) / seg
		var r0 := 0.34
		var r1 := 0.07
		var p00 := Vector3(cos(a0) * r0, 0, sin(a0) * r0)
		var p01 := Vector3(cos(a1) * r0, 0, sin(a1) * r0)
		var p10 := Vector3(cos(a0) * r1, trunk_h, sin(a0) * r1)
		var p11 := Vector3(cos(a1) * r1, trunk_h, sin(a1) * r1)
		for p in [p00, p10, p01, p01, p10, p11]:
			st.add_vertex(p)
	st.generate_normals()
	var tmat := StandardMaterial3D.new()
	tmat.albedo_color = Color(0.20, 0.13, 0.08)
	tmat.roughness = 1.0
	st.set_material(tmat)
	mesh = st.commit()
	# naaldlagen
	var fs := SurfaceTool.new()
	fs.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tiers := 8
	var base_y := height * 0.14
	var span := height - base_y
	var big_r := height * 0.30
	var ring_n := 12
	for k in tiers:
		var f := float(k) / tiers
		var y0 := base_y + span * f * 0.92
		var tier_h := span * 0.26
		var r := big_r * pow(1.0 - f, 0.85) + 0.35
		var droop := tier_h * 0.35
		var twist := rng.randf() * TAU
		var ring: Array[Vector3] = []
		for i in ring_n:
			var a := twist + TAU * i / ring_n
			var rr := r * (1.0 if i % 2 == 0 else rng.randf_range(0.55, 0.8)) * rng.randf_range(0.9, 1.1)
			ring.append(Vector3(cos(a) * rr, y0 - droop * (1.0 if i % 2 == 0 else 0.4), sin(a) * rr))
		var apex := Vector3(0, y0 + tier_h, 0)
		var inner := Vector3(0, y0 - droop * 0.2, 0)
		var dark := Color(0.05, 0.15, 0.07).lerp(Color(0.10, 0.26, 0.11), f)
		var light := dark.lightened(0.18)
		for i in ring_n:
			var p0 := ring[i]
			var p1 := ring[(i + 1) % ring_n]
			fs.set_color(light)
			fs.add_vertex(apex)
			fs.set_color(dark)
			fs.add_vertex(p1)
			fs.set_color(dark)
			fs.add_vertex(p0)
			fs.set_color(dark.darkened(0.45))
			fs.add_vertex(inner)
			fs.set_color(dark.darkened(0.2))
			fs.add_vertex(p0)
			fs.set_color(dark.darkened(0.2))
			fs.add_vertex(p1)
	fs.generate_normals()
	var fmat := StandardMaterial3D.new()
	fmat.vertex_color_use_as_albedo = true
	fmat.vertex_color_is_srgb = true
	fmat.roughness = 0.92
	fmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	fmat.metallic_specular = 0.0
	fs.set_material(fmat)
	fs.commit(mesh)
	return mesh
