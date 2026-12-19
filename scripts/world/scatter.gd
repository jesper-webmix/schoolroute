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

static func _collect(n: Node, out: Array[Mesh]) -> void:
	if n is MeshInstance3D and n.mesh:
		out.append(n.mesh)
	for c in n.get_children():
		_collect(c, out)

## placements: Array[Transform3D]; ze worden willekeurig over de varianten verdeeld.
static func place(parent: Node3D, meshes: Array[Mesh], placements: Array[Transform3D], rng: RandomNumberGenerator, shadows := true, range_end := 0.0) -> void:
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
		mm.mesh = meshes[i]
		mm.instance_count = xfs.size()
		for j in xfs.size():
			mm.set_instance_transform(j, xfs[j])
		var inst := MultiMeshInstance3D.new()
		inst.multimesh = mm
		inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if range_end > 0.0:
			inst.visibility_range_end = range_end
		parent.add_child(inst)
