extends Node3D
## Tech-test wereld: procedureel terrein, dag/nacht, mist, bomen, speler.

const SIZE := 512.0
const RES := 192
const HEIGHT := 38.0

var noise := FastNoiseLite.new()
var sun: DirectionalLight3D
var env: Environment
var time_of_day := 0.30 # 0..1, 0.25=zonsopgang, 0.5=middag
@export var day_length_seconds := 300.0
var menu_mode := false
## 1.0 = volledig; lager = minder bomen en rotsen. HOLLOWMARCH_DENSITY=0.2 voor trage machines.
var density := float(OS.get_environment("HOLLOWMARCH_DENSITY")) if OS.get_environment("HOLLOWMARCH_DENSITY") != "" else 1.0
var ambient_scale := 1.0
var menu_cam: Camera3D
var menu_angle := 0.0

func _ready() -> void:
	noise.seed = 1337
	noise.frequency = 0.0035
	noise.fractal_octaves = 5
	_setup_environment()
	_build_terrain()
	_scatter_trees()
	if menu_mode:
		time_of_day = 0.33
		env.fog_density = 0.0016
		env.volumetric_fog_density = 0.0006
		env.fog_light_color = Color(0.92, 0.80, 0.62)
		env.volumetric_fog_albedo = Color(1.0, 0.88, 0.70)
		env.tonemap_exposure = 0.85
		ambient_scale = 0.35
		env.volumetric_fog_enabled = false
		env.sdfgi_enabled = false
		env.ssil_enabled = false
		_update_sun()
		menu_cam = Camera3D.new()
		menu_cam.far = 1500.0
		menu_cam.fov = 55.0
		add_child(menu_cam)
		_orbit(0.0)
		return
	var player := preload("res://scripts/player/player.gd").new()
	player.name = "Player"
	var start := Vector3(0, height_at(0, 0) + 2.0, 0)
	if Saves.has_pos:
		start = Saves.active_pos
	player.position = start
	add_child(player)
	add_child(preload("res://scripts/ui/hud.gd").new())
	add_child(preload("res://scripts/ui/pause_menu.gd").new())

func height_at(x: float, z: float) -> float:
	var h := noise.get_noise_2d(x, z) * 0.5 + 0.5
	return pow(h, 1.6) * HEIGHT

func _setup_environment() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.22, 0.40, 0.70)
	sky_mat.sky_horizon_color = Color(0.70, 0.76, 0.82)
	sky_mat.ground_horizon_color = Color(0.55, 0.58, 0.60)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.ssao_enabled = true
	env.ssil_enabled = true
	env.sdfgi_enabled = true
	env.glow_enabled = true
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.05
	env.adjustment_contrast = 1.1
	env.fog_enabled = true
	env.fog_light_color = Color(0.68, 0.74, 0.80)
	env.fog_density = 0.0015
	env.volumetric_fog_enabled = bool(ProjectSettings.get_setting("hollowmarch/volumetric_fog", true))
	env.volumetric_fog_density = 0.012
	env.volumetric_fog_albedo = Color(0.85, 0.88, 0.92)
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 220.0
	add_child(sun)
	_update_sun()

func _update_sun() -> void:
	var angle := (time_of_day - 0.25) * TAU
	sun.rotation = Vector3(-angle, deg_to_rad(35), 0)
	var elevation := sin(angle)
	var day := clampf(elevation * 2.0 + 0.2, 0.0, 1.0)
	sun.light_energy = lerpf(0.0, 1.7, day)
	var warm := Color(1.0, 0.62, 0.38)
	sun.light_color = warm.lerp(Color(1, 0.96, 0.9), clampf(elevation * 3.0, 0.0, 1.0))
	env.ambient_light_energy = lerpf(0.08, 1.0, day) * ambient_scale
	var sky_mat := env.sky.sky_material as ProceduralSkyMaterial
	sky_mat.sky_top_color = Color(0.02, 0.03, 0.08).lerp(Color(0.22, 0.40, 0.70), day)
	sky_mat.sky_horizon_color = Color(0.05, 0.06, 0.10).lerp(Color(0.70, 0.76, 0.82), day)

func _orbit(delta: float) -> void:
	menu_angle += delta * 0.035
	var r := 120.0
	var p := Vector3(cos(menu_angle) * r, 0, sin(menu_angle) * r)
	p.y = maxf(height_at(p.x, p.z), 8.0) + 9.0
	menu_cam.position = p
	var look := Vector3(0, height_at(0, 0) + 2.0, 0)
	menu_cam.look_at(look)

func _process(delta: float) -> void:
	if menu_mode:
		_orbit(delta)
		return
	time_of_day = fposmod(time_of_day + delta / day_length_seconds, 1.0)
	_update_sun()

func _build_terrain() -> void:
	var step := SIZE / RES
	var half := SIZE * 0.5
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	for zi in RES + 1:
		for xi in RES + 1:
			var x := xi * step - half
			var z := zi * step - half
			var h := height_at(x, z)
			verts.append(Vector3(x, h, z))
			uvs.append(Vector2(xi, zi) * 0.25)
			var t := clampf(h / HEIGHT, 0.0, 1.0)
			var c := Color(0.24, 0.42, 0.13).lerp(Color(0.42, 0.36, 0.28), smoothstep(0.35, 0.6, t))
			c = c.lerp(Color(0.92, 0.94, 0.96), smoothstep(0.88, 0.97, t))
			cols.append(c)
	var idx := PackedInt32Array()
	for zi in RES:
		for xi in RES:
			var i := zi * (RES + 1) + xi
			idx.append_array([i, i + 1, i + RES + 1, i + 1, i + RES + 2, i + RES + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var st := SurfaceTool.new()
	st.create_from(mesh, 0)
	st.generate_normals()
	mesh = st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/terrain.gdshader")
	mat.set_shader_parameter("grass", load("res://assets/textures/aerial_grass_rock/Diffuse_1k.jpg"))
	mat.set_shader_parameter("forest", load("res://assets/textures/forrest_ground_01/Diffuse_1k.jpg"))
	mat.set_shader_parameter("rock", load("res://assets/textures/rocky_terrain_02/Diffuse_1k.jpg"))
	mat.set_shader_parameter("snow_height", HEIGHT * 0.95)
	mesh.surface_set_material(0, mat)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	add_child(mi)
	mi.create_trimesh_collision()

func _scatter_trees() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var forest_noise := FastNoiseLite.new()
	forest_noise.seed = 7
	forest_noise.frequency = 0.012
	var firs: Array[Transform3D] = []
	var rocks: Array[Transform3D] = []
	var half := SIZE * 0.5
	for i in 2600:
		var x := rng.randf_range(-half, half)
		var z := rng.randf_range(-half, half)
		if Vector2(x, z).length() < 10.0:
			continue
		var h := height_at(x, z)
		var slope := _slope_at(x, z)
		if h < HEIGHT * 0.62 and slope < 0.55 and forest_noise.get_noise_2d(x, z) > -0.05 and firs.size() < int(750 * density):
			var sc := rng.randf_range(0.55, 1.05)
			var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * sc)
			firs.append(Transform3D(basis, Vector3(x, h - 0.2, z)))
		elif slope > 0.3 and rocks.size() < int(160 * density):
			var sc2 := rng.randf_range(1.2, 3.4)
			var b2 := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc2, sc2 * rng.randf_range(0.8, 1.2), sc2))
			rocks.append(Transform3D(b2, Vector3(x, h - 0.15 * sc2, z)))
	Scatter.place(self, Scatter.meshes_of("res://assets/models_game/fir_tree_01.glb"), firs, rng, true, 420.0)
	var rock_meshes := Scatter.meshes_of("res://assets/models_game/boulder_01.glb")
	rock_meshes.append_array(Scatter.meshes_of("res://assets/models_game/rock_moss_set_01.glb"))
	Scatter.place(self, rock_meshes, rocks, rng, true, 380.0)

func _slope_at(x: float, z: float) -> float:
	var e := 2.0
	var dx := height_at(x + e, z) - height_at(x - e, z)
	var dz := height_at(x, z + e) - height_at(x, z - e)
	return Vector2(dx, dz).length() / (2.0 * e)

func _multimesh(mesh: Mesh, xfs: Array[Transform3D]) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
	var inst := MultiMeshInstance3D.new()
	inst.multimesh = mm
	add_child(inst)
