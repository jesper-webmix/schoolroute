class_name Bush
## Struik: een paar vervormde bladerklompen (~300 driehoeken) met een bladtextuur.

static var _mat: StandardMaterial3D

static func make(seed_value: int, size := 1.0) -> ArrayMesh:
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.vertex_color_use_as_albedo = true
		_mat.vertex_color_is_srgb = true
		_mat.albedo_texture = load("res://assets/textures/leaves_diff.png")
		_mat.uv1_scale = Vector3(2, 2, 1)
		_mat.albedo_color = Color(0.92, 0.9, 0.78)
		_mat.roughness = 0.9
		_mat.metallic_specular = 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.frequency = 1.3
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for blob in rng.randi_range(4, 6):
		var r := rng.randf_range(0.35, 0.6) * size
		var c := Vector3(rng.randf_range(-0.45, 0.45), r * 0.7, rng.randf_range(-0.45, 0.45)) * size
		var sm := SphereMesh.new()
		sm.radius = r
		sm.height = r * 2.0
		sm.radial_segments = 9
		sm.rings = 5
		var arr := sm.get_mesh_arrays()
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var uvs: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var pts := PackedVector3Array()
		for v in vs:
			var n := noise.get_noise_3d(v.x * 4.0 + c.x, v.y * 4.0, v.z * 4.0 + c.z)
			pts.append(c + Vector3(v.x * 1.15, v.y * 0.8, v.z * 1.15) * (1.0 + n * 0.35))
		for i in idx:
			var p := pts[i]
			var shade := clampf(0.45 + p.y / (1.6 * size), 0.35, 1.0)
			st.set_color(Color(shade, shade, shade))
			st.set_uv(uvs[i])
			st.add_vertex(p)
	st.generate_normals()
	st.set_material(_mat)
	return st.commit()
