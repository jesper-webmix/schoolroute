class_name Grass
## Goedkoop gras: een bosje van 7 bladen als mesh, in vakken (chunks) met een zichtafstand.
## De wind zit in de shader. Alles verdwijnt voorbij RANGE meter.

const CHUNK := 32.0
const RANGE := 70.0

static func tuft_mesh() -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b in 8:
		var yaw := rng.randf() * TAU
		var off := Vector3(rng.randf_range(-0.2, 0.2), 0, rng.randf_range(-0.2, 0.2))
		var hgt := rng.randf_range(0.16, 0.42)
		var wd := rng.randf_range(0.016, 0.03)
		var lean := rng.randf_range(0.03, 0.16)
		var dir := Vector3(cos(yaw), 0, sin(yaw))
		var side := Vector3(-dir.z, 0, dir.x)
		var mid := off + dir * lean * 0.35 + Vector3(0, hgt * 0.5, 0)
		var tip := off + dir * lean + Vector3(0, hgt, 0)
		var p0l := off - side * wd
		var p0r := off + side * wd
		var pml := mid - side * wd * 0.65
		var pmr := mid + side * wd * 0.65
		for v in [[p0l, 0.0], [p0r, 0.0], [pml, 0.5], [p0r, 0.0], [pmr, 0.5], [pml, 0.5], [pml, 0.5], [pmr, 0.5], [tip, 1.0]]:
			st.set_uv(Vector2(0, v[1]))
			st.add_vertex(v[0])
	return st.commit()

static func build(w: Node3D, density: float, rng: RandomNumberGenerator) -> void:
	var mesh := tuft_mesh()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/grass.gdshader")
	mesh.surface_set_material(0, mat)
	var half: float = w.SIZE * 0.5
	var spacing := 0.95 / sqrt(maxf(density, 0.05))
	var patch := FastNoiseLite.new()
	patch.seed = 3
	patch.frequency = 0.02
	var chunks := int(w.SIZE / CHUNK)
	for cz in chunks:
		for cx in chunks:
			var x0 := -half + cx * CHUNK
			var z0 := -half + cz * CHUNK
			var xfs: Array[Transform3D] = []
			var cols: Array[Color] = []
			var z := z0
			while z < z0 + CHUNK:
				var x := x0
				while x < x0 + CHUNK:
					var px := x + rng.randf_range(0.0, spacing)
					var pz := z + rng.randf_range(0.0, spacing)
					x += spacing
					var h: float = w.height_at(px, pz)
					if h < w.WATER_Y + 0.5 or h > w.HEIGHT * 0.6:
						continue
					if w.call("path_cov", px, pz) > 0.02:
						continue
					if patch.get_noise_2d(px, pz) < -0.35:
						continue
					if w.call("_slope_at", px, pz) > 0.5:
						continue
					var s := rng.randf_range(0.8, 1.4)
					var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.8, 1.3), s))
					xfs.append(Transform3D(b, Vector3(px, h - 0.03, pz)))
					var v := rng.randf_range(0.8, 1.2)
					cols.append(Color(v * rng.randf_range(0.95, 1.1), v, v * rng.randf_range(0.8, 1.0)))
				z += spacing
			if xfs.is_empty():
				continue
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.mesh = mesh
			mm.instance_count = xfs.size()
			for i in xfs.size():
				mm.set_instance_transform(i, xfs[i])
				mm.set_instance_color(i, cols[i])
			var inst := MultiMeshInstance3D.new()
			inst.multimesh = mm
			inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			inst.visibility_range_end = RANGE
			inst.visibility_range_end_margin = 10.0
			inst.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
			w.add_child(inst)
