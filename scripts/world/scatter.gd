class_name Scatter
## Zet GLB-modellen als MultiMesh in de wereld: veel bomen en rotsen, weinig draw calls.

static func meshes_of(path: String) -> Array[Mesh]:
	var out: Array[Mesh] = []
	var scene := load(path) as PackedScene
	if scene == null:
		push_warning("Model niet gevonden: " + path)
		return out
	var root := scene.instantiate()
	_collect(root, out)
	root.free()
	return out

## Zoals meshes_of, maar zonder oppervlakken waarvan de materiaalnaam een van de woorden bevat
## (bijv. "twig": naaldrestanten die zonder alpha-kanaal vreemd renderen).
static func meshes_without(path: String, words: Array) -> Array[Mesh]:
	var out: Array[Mesh] = []
	for m in meshes_of(path):
		var nm := ArrayMesh.new()
		for i in m.get_surface_count():
			var mat := m.surface_get_material(i)
			var skip := false
			for wd in words:
				if mat != null and String(mat.resource_name).contains(wd):
					skip = true
			if skip:
				continue
			nm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, m.surface_get_arrays(i))
			nm.surface_set_material(nm.get_surface_count() - 1, mat)
		if nm.get_surface_count() > 0:
			out.append(nm)
	return out

static func _collect(n: Node, out: Array[Mesh]) -> void:
	if n is MeshInstance3D and n.mesh:
		out.append(n.mesh)
	for c in n.get_children():
		_collect(c, out)

## placements: Array[Transform3D]; ze worden willekeurig over de varianten verdeeld.
## collide: "" (geen), "trunk" (dunne cilinder), "rock" (convex rond de mesh).
## tint: variatie in kleur per instantie (alleen zichtbaar bij materialen met vertexkleur).
static func place(parent: Node3D, meshes: Array[Mesh], placements: Array[Transform3D], rng: RandomNumberGenerator, shadows := true, range_end := 0.0, collide := "", tint := 0.0, trunk_radius := 0.4) -> void:
	if meshes.is_empty() or placements.is_empty():
		return
	var buckets: Array = []
	for i in meshes.size():
		buckets.append([] as Array[Transform3D])
	for t in placements:
		buckets[rng.randi() % meshes.size()].append(t)
	for i in meshes.size():
		var xfs: Array = buckets[i]
		if xfs.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = tint > 0.0
		mm.mesh = meshes[i]
		mm.instance_count = xfs.size()
		for j in xfs.size():
			mm.set_instance_transform(j, xfs[j])
			if tint > 0.0:
				var v := rng.randf_range(1.0 - tint, 1.0 + tint)
				mm.set_instance_color(j, Color(v * rng.randf_range(0.94, 1.06), v, v * rng.randf_range(0.9, 1.04)))
		if collide != "":
			_colliders(parent, meshes[i], xfs, collide, trunk_radius)
		var inst := MultiMeshInstance3D.new()
		inst.multimesh = mm
		inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if range_end > 0.0:
			inst.visibility_range_end = range_end
		parent.add_child(inst)

static func _colliders(parent: Node3D, mesh: Mesh, xfs: Array, mode: String, trunk_radius: float) -> void:
	var convex: Shape3D = null
	if mode == "rock":
		convex = mesh.create_convex_shape(true, true)
	for t: Transform3D in xfs:
		var body := StaticBody3D.new()
		var col := CollisionShape3D.new()
		var sc := t.basis.get_scale().x
		if mode == "rock":
			body.transform = Transform3D(t.basis.orthonormalized(), t.origin)
			col.shape = convex
			col.scale = Vector3.ONE * sc
		else:
			body.position = t.origin
			var cyl := CylinderShape3D.new()
			cyl.radius = trunk_radius * sc
			cyl.height = 7.0 * sc
			col.shape = cyl
			col.position.y = 3.5 * sc
		body.add_child(col)
		parent.add_child(body)
