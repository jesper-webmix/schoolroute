class_name Scenery
## Grote, goedkope blikvangers: verre bergen, een meer en een fort. Alles met weinig driehoeken.

static func build(w: Node3D, collide: bool) -> void:
	_mountains(w)
	_lake(w)
	_fort(w, collide)

static func _mountains(w: Node3D) -> void:
	var n := 180
	var ext := 4200.0
	var step := ext * 2.0 / n
	var half: float = w.SIZE * 0.5
	var rn := FastNoiseLite.new()
	rn.seed = 21
	rn.frequency = 0.0011
	rn.fractal_octaves = 4
	rn.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	var verts := PackedVector3Array()
	for zi in n + 1:
		for xi in n + 1:
			var x := -ext + xi * step
			var z := -ext + zi * step
			var ex := clampf(x, -half, half)
			var ez := clampf(z, -half, half)
			var base: float = w.height_at(ex, ez)
			var d := Vector2(x - ex, z - ez).length()
			var t := smoothstep(30.0, 1200.0, d)
			var r := clampf(rn.get_noise_2d(x, z) * 0.5 + 0.55, 0.0, 1.0)
			verts.append(Vector3(x, base - 0.4 + pow(r, 1.7) * 1250.0 * t, z))
	var idx := PackedInt32Array()
	for zi in n:
		for xi in n:
			var cx := -ext + (xi + 0.5) * step
			var cz := -ext + (zi + 0.5) * step
			if maxf(absf(cx), absf(cz)) < half - 2.0:
				continue
			var i := zi * (n + 1) + xi
			idx.append_array([i, i + 1, i + n + 1, i + 1, i + n + 2, i + n + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var st := SurfaceTool.new()
	st.create_from(mesh, 0)
	st.generate_normals()
	mesh = st.commit()
	var mat: ShaderMaterial = w.make_terrain_material()
	mat.set_shader_parameter("tile", 60.0)
	mat.set_shader_parameter("rock_scale", 55.0)
	mat.set_shader_parameter("snow_height", 520.0)
	mesh.surface_set_material(0, mat)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.add_child(mi)

static func _lake(w: Node3D) -> void:
	var cyl := CylinderMesh.new()
	cyl.top_radius = w.LAKE_R
	cyl.bottom_radius = w.LAKE_R
	cyl.height = 0.1
	cyl.radial_segments = 64
	cyl.rings = 1
	var nt := NoiseTexture2D.new()
	nt.width = 512
	nt.height = 512
	nt.seamless = true
	nt.as_normal_map = true
	nt.bump_strength = 5.0
	var fn := FastNoiseLite.new()
	fn.frequency = 0.02
	fn.fractal_octaves = 3
	nt.noise = fn
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/water.gdshader")
	mat.set_shader_parameter("nrm", nt)
	cyl.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = cyl
	mi.position = Vector3(w.LAKE_C.x, w.WATER_Y, w.LAKE_C.y)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.add_child(mi)

## [naam, positie, yaw in graden]. Stukken hebben hun oorsprong in een hoek (muren) of in het midden (toren).
const FORT_LAYOUT := [
	["tower_round", Vector3(0, 0, 0), 0.0],
	["wall_thick_straight_01", Vector3(8, 0, 2), -90.0],
	["wall_thick_straight_02", Vector3(22.6, 0, 2), -90.0],
	["wall_thick_end_01", Vector3(37.2, 0, 2), -90.0],
	["wall_thin_straight_01", Vector3(-1.3, 0, 8), 0.0],
	["wall_thin_straight_02", Vector3(-1.3, 0, 22.8), 0.0],
	["wall_thin_gate_01", Vector3(-1.4, 0, 37.6), 0.0],
	["tower_round", Vector3(0, 0, 53), 0.0],
]

## Het zwaartepunt van de bouwwerken in lokale coordinaten; FORT_C is het zwaartepunt in de wereld.
const FORT_CENTROID := Vector3(20, 0, 26)

static func _fort(w: Node3D, collide: bool) -> void:
	var scene := load("res://assets/models_game/modular_fort_01.glb") as PackedScene
	if scene == null:
		return
	var kit := scene.instantiate()
	var root := Node3D.new()
	root.name = "Fort"
	root.rotation.y = deg_to_rad(w.FORT_YAW)
	var off := Basis(Vector3.UP, deg_to_rad(w.FORT_YAW)) * FORT_CENTROID
	root.position = Vector3(w.FORT_C.x - off.x, w.FORT_H - 0.4, w.FORT_C.y - off.z)
	for e in FORT_LAYOUT:
		var src := kit.get_node_or_null("modular_fort_01_" + String(e[0])) as MeshInstance3D
		if src == null:
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = src.mesh
		mi.position = e[1]
		mi.rotation.y = deg_to_rad(float(e[2]))
		root.add_child(mi)
		if collide:
			mi.create_trimesh_collision()
	kit.free()
	w.add_child(root)
