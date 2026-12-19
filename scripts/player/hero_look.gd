class_name HeroLook
## Geeft het basismodel echte stof- en leertexturen (triplanar, dus zonder UV's) en betere huid.

static var _cache: Dictionary = {}

static func _tex_mat(folder: String, scale: float, tint: Color, rough := 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/textures/%s/Diffuse_1k.jpg" % folder)
	m.normal_enabled = true
	m.normal_texture = load("res://assets/textures/%s/nor_gl_1k.jpg" % folder)
	m.albedo_color = tint
	m.roughness = rough
	m.metallic_specular = 0.25
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * scale
	return m

static func _plain(c: Color, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m

static func _metal() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.45, 0.46, 0.48)
	m.metallic = 0.85
	m.roughness = 0.38
	return m

static func materials(tunic_tint := Color(1.0, 1.0, 1.0)) -> Dictionary:
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color(0.70, 0.47, 0.34)
	skin.roughness = 0.62
	skin.metallic_specular = 0.35
	skin.rim_enabled = true
	skin.rim = 0.25
	skin.rim_tint = 0.6
	var eye := StandardMaterial3D.new()
	eye.albedo_color = Color(0.03, 0.03, 0.03)
	eye.roughness = 0.2
	var hair := StandardMaterial3D.new()
	hair.albedo_color = Color(0.09, 0.06, 0.04)
	hair.roughness = 0.5
	return {
		"tunic": _tex_mat("book_pattern", 0.9, tunic_tint * Color(0.95, 0.98, 0.85)),
		"trousers": _tex_mat("book_pattern", 1.0, Color(0.42, 0.34, 0.26)),
		"boots": _tex_mat("brown_leather", 1.6, Color(0.50, 0.42, 0.36), 0.7),
		"leather": _tex_mat("brown_leather", 2.0, Color(0.60, 0.46, 0.34), 0.65),
		"metal": _metal(), "skin": skin, "hair": hair, "eye": eye, "sclera": _plain(Color(0.85, 0.83, 0.78), 0.4),
	}

static func apply(model: Node, tunic_tint := Color(1.0, 1.0, 1.0)) -> void:
	var mats := materials(tunic_tint)
	_walk(model, mats)

static func _walk(n: Node, mats: Dictionary) -> void:
	if n is MeshInstance3D and n.mesh:
		for i in n.mesh.get_surface_count():
			var old: Material = n.mesh.surface_get_material(i)
			var key := String(old.resource_name) if old else ""
			if mats.has(key):
				n.set_surface_override_material(i, mats[key])
	for c in n.get_children():
		_walk(c, mats)
