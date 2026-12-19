extends Node3D
## Tech-test wereld: procedureel terrein, dag/nacht, mist, bomen, speler.

const SIZE := 512.0
const RES := 192
const HEIGHT := 38.0
const LAKE_C := Vector2(55, -20)
const LAKE_R := 80.0
const LAKE_FLOOR := -4.0
const WATER_Y := 2.2
const FORT_C := Vector2(-45, -105)
const FORT_R := 90.0
const FORT_H := 13.0
const FORT_YAW := 15.0
const SPAWN := Vector2(-95, 55)
# Zon in de HDRI (belfast_sunset): u=0.6045, v=0.488
const SKY_SUN_U := 0.6045
const SKY_SUN_V := 0.488

var noise := FastNoiseLite.new()
var sun: DirectionalLight3D
var env: Environment
var time_of_day := 0.38 # 0..1, 0.25=zonsopgang, 0.5=middag
@export var day_length_seconds := 300.0
var menu_mode := false
## 1.0 = volledig; lager = minder bomen en rotsen. HOLLOWMARCH_DENSITY=0.2 voor trage machines.
var density := float(OS.get_environment("HOLLOWMARCH_DENSITY")) if OS.get_environment("HOLLOWMARCH_DENSITY") != "" else 1.0
var ambient_scale := 1.0
var paths: Paths
var menu_cam: Camera3D
var menu_angle := 0.0

func _ready() -> void:
	var _t0 := Time.get_ticks_msec()
	noise.seed = 1337
	noise.frequency = 0.0035
	noise.fractal_octaves = 5
	_setup_environment()
	paths = Paths.new()
	paths.build(self)
	_build_terrain()
	_scatter_trees()
	Scenery.build(self, not menu_mode)
	print("[world] terrein+bomen klaar na %d ms" % (Time.get_ticks_msec() - _t0))
	if not menu_mode:
		var grng := RandomNumberGenerator.new()
		grng.seed = 4242
		Grass.build(self, density, grng)
		print("[world] gras klaar na %d ms" % (Time.get_ticks_msec() - _t0))
	if menu_mode:
		env.fog_density = 0.0005
		env.fog_light_color = Color(0.95, 0.74, 0.52)
		env.fog_aerial_perspective = 0.6
		env.volumetric_fog_enabled = false
		env.sdfgi_enabled = false
		env.ssil_enabled = false
		env.tonemap_exposure = 1.0
		ambient_scale = 1.0
		env.ambient_light_energy = 0.9
		var az := SKY_SUN_U * TAU
		if az > PI:
			az -= TAU
		var el := deg_to_rad(9.0)
		var dir := Vector3(sin(az) * cos(el), sin(el), cos(az) * cos(el))
		sun.transform = Transform3D(Basis.looking_at(-dir, Vector3.UP), Vector3.ZERO)
		sun.light_energy = 2.2
		sun.light_color = Color(1.0, 0.74, 0.48)
		sun.directional_shadow_max_distance = 600.0
		menu_cam = Camera3D.new()
		menu_cam.far = 9000.0
		menu_cam.fov = 58.0
		add_child(menu_cam)
		_orbit(0.0)
		return
	var player := preload("res://scripts/player/player.gd").new()
	player.name = "Player"
	var sp := _dry_spawn()
	var start := Vector3(sp.x, height_at(sp.x, sp.y) + 2.0, sp.y)
	if Saves.has_pos:
		start = Saves.active_pos
	player.position = start
	add_child(player)
	var amb := Ambience.new()
	amb.name = "Ambience"
	add_child(amb)
	amb.setup(self, player)
	add_child(preload("res://scripts/ui/hud.gd").new())
	add_child(preload("res://scripts/ui/pause_menu.gd").new())

func height_at(x: float, z: float) -> float:
	var h := noise.get_noise_2d(x, z) * 0.5 + 0.5
	h = pow(h, 1.6) * HEIGHT
	var p := Vector2(x, z)
	h = lerpf(h, LAKE_FLOOR, 1.0 - smoothstep(LAKE_R * 0.55, LAKE_R, p.distance_to(LAKE_C)))
	h = lerpf(h, FORT_H, 1.0 - smoothstep(FORT_R * 0.6, FORT_R, p.distance_to(FORT_C)))
	return h

## Eerste droge plek rond SPAWN (spiraal naar buiten), nooit in het water of op het fort.
func _dry_spawn() -> Vector2:
	for i in 60:
		var a := i * 2.4
		var r := i * 3.0
		var p := SPAWN + Vector2(cos(a), sin(a)) * r
		if height_at(p.x, p.y) > WATER_Y + 1.0 and height_at(p.x, p.y) < HEIGHT * 0.6:
			return p
	return SPAWN

func make_terrain_material() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/terrain.gdshader")
	mat.set_shader_parameter("grass", load("res://assets/textures/aerial_grass_rock/Diffuse_1k.jpg"))
	mat.set_shader_parameter("forest", load("res://assets/textures/forrest_ground_01/Diffuse_1k.jpg"))
	mat.set_shader_parameter("rock", load("res://assets/textures/rocky_terrain_02/Diffuse_1k.jpg"))
	mat.set_shader_parameter("snow_height", HEIGHT * 0.95)
	if paths != null and paths.texture != null:
		mat.set_shader_parameter("path_mask", paths.texture)
		mat.set_shader_parameter("path_dirt", load("res://assets/textures/brown_mud_leaves_01/Diffuse_1k.jpg"))
		mat.set_shader_parameter("world_half", SIZE * 0.5)
	return mat

func path_cov(x: float, z: float) -> float:
	return paths.coverage(x, z) if paths != null and paths.mask != null else 0.0

## Punt net buiten de poort van het fort, voor het eindpunt van een pad.
func gate_outside_point() -> Vector2:
	var b := Basis(Vector3.UP, deg_to_rad(FORT_YAW))
	var v := b * (Vector3(-9.0, 0, 41.3) - Vector3(20, 0, 26))
	return Vector2(FORT_C.x + v.x, FORT_C.y + v.z)

func _blocked(x: float, z: float) -> bool:
	var p := Vector2(x, z)
	if path_cov(x, z) > 0.01:
		return true
	return p.distance_to(LAKE_C) < LAKE_R * 1.15 or p.distance_to(FORT_C) < FORT_R * 0.9 or p.distance_to(SPAWN) < 40.0

func _setup_environment() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.22, 0.40, 0.70)
	sky_mat.sky_horizon_color = Color(0.70, 0.76, 0.82)
	sky_mat.ground_horizon_color = Color(0.55, 0.58, 0.60)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	if menu_mode:
		var pano := PanoramaSkyMaterial.new()
		pano.panorama = load("res://assets/sky/belfast_sunset_puresky/belfast_sunset_puresky_2k.hdr")
		sky.sky_material = pano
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
	if menu_mode:
		return
	var sky_mat := env.sky.sky_material as ProceduralSkyMaterial
	sky_mat.sky_top_color = Color(0.02, 0.03, 0.08).lerp(Color(0.22, 0.40, 0.70), day)
	sky_mat.sky_horizon_color = Color(0.05, 0.06, 0.10).lerp(Color(0.70, 0.76, 0.82), day)

func _orbit(delta: float) -> void:
	menu_angle += delta * 0.12
	var p := Vector3(-95.0 + sin(menu_angle) * 14.0, 0, 55.0 + cos(menu_angle * 0.7) * 6.0)
	p.y = height_at(p.x, p.z) + 7.5
	menu_cam.position = p
	menu_cam.look_at(Vector3(FORT_C.x, FORT_H + 9.0, FORT_C.y))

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
	var mat := make_terrain_material()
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
	var dead: Array[Transform3D] = []
	var stumps: Array[Transform3D] = []
	var rocks: Array[Transform3D] = []
	var bushes: Array[Transform3D] = []
	var half := SIZE * 0.5
	var max_firs := int(520 * density)
	var max_dead := int(90 * density)
	var max_rocks := int(150 * density)
	for i in 4200:
		var x := rng.randf_range(-half, half)
		var z := rng.randf_range(-half, half)
		if Vector2(x, z).length() < 6.0 or _blocked(x, z):
			continue
		var h := height_at(x, z)
		if h < WATER_Y + 0.6:
			continue
		var slope := _slope_at(x, z)
		var fn := forest_noise.get_noise_2d(x, z)
		var yaw := rng.randf() * TAU
		if h < HEIGHT * 0.62 and slope < 0.55 and fn > -0.05 and firs.size() < max_firs:
			var sc := rng.randf_range(0.6, 1.15)
			var b := Basis(Vector3.UP, yaw).rotated(Vector3.RIGHT, rng.randf_range(-0.03, 0.03)).scaled(Vector3.ONE * sc)
			firs.append(Transform3D(b, Vector3(x, h - 0.25, z)))
		elif h < HEIGHT * 0.7 and slope < 0.6 and fn > -0.3 and dead.size() < max_dead and rng.randf() < 0.5:
			var sc3 := rng.randf_range(0.5, 0.9)
			dead.append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * sc3), Vector3(x, h - 0.2, z)))
		elif slope < 0.4 and stumps.size() < int(40 * density) and rng.randf() < 0.2:
			stumps.append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * rng.randf_range(1.0, 1.8)), Vector3(x, h - 0.05, z)))
		elif slope > 0.3 and rocks.size() < max_rocks:
			var sc2 := rng.randf_range(1.2, 3.4)
			var b2 := Basis(Vector3.UP, yaw).scaled(Vector3.ONE * sc2)
			rocks.append(Transform3D(b2, Vector3(x, h - 0.15 * sc2, z)))
	# struiken in groepjes, vooral aan bosranden en langs open plekken, niet gelijkmatig verspreid
	var bush_noise := FastNoiseLite.new()
	bush_noise.seed = 31
	bush_noise.frequency = 0.018
	var want := int(260 * density)
	var tries := 0
	while bushes.size() < want and tries < 6000:
		tries += 1
		var cx := rng.randf_range(-half, half)
		var cz := rng.randf_range(-half, half)
		if _blocked(cx, cz):
			continue
		var edge := absf(forest_noise.get_noise_2d(cx, cz) - 0.05)  # klein = bosrand
		if edge > 0.24 or bush_noise.get_noise_2d(cx, cz) < -0.2:
			continue
		var ch := height_at(cx, cz)
		if ch < WATER_Y + 0.8 or ch > HEIGHT * 0.6 or _slope_at(cx, cz) > 0.45:
			continue
		for k in rng.randi_range(2, 6):
			var bx := cx + rng.randf_range(-4.5, 4.5)
			var bz := cz + rng.randf_range(-4.5, 4.5)
			if _blocked(bx, bz):
				continue
			var bh := height_at(bx, bz)
			if bh < WATER_Y + 0.6:
				continue
			var sc4 := rng.randf_range(0.7, 1.6)
			bushes.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * sc4), Vector3(bx, bh - 0.1, bz)))
	if OS.get_environment("HOLLOWMARCH_DEBUG") != "":
		var grid: Array = []
		for i in 64:
			grid.append(0)
		for t in bushes:
			grid[clampi(int((t.origin.z + half) / SIZE * 8.0), 0, 7) * 8 + clampi(int((t.origin.x + half) / SIZE * 8.0), 0, 7)] += 1
		print("[debug] struiken: ", bushes.size(), " bomen: ", firs.size(), " dood: ", dead.size())
		for r in 8:
			print("[debug] ", grid.slice(r * 8, r * 8 + 8))
	var col := "" if menu_mode else "trunk"
	var fir_meshes: Array[Mesh] = []
	for i in 5:
		fir_meshes.append(Conifer.make(100 + i, 13.0 + i * 2.2))
	Scatter.place(self, fir_meshes, firs, rng, true, 800.0, col, 0.16, 0.45)
	Scatter.place(self, Scatter.meshes_without("res://assets/models_game/fir_tree_01.glb", ["twig"]), dead, rng, true, 600.0, col, 0.0, 0.5)
	Scatter.place(self, Scatter.meshes_of("res://assets/models_game/tree_stump_01.glb"), stumps, rng, true, 300.0, "" if menu_mode else "rock")
	var bush_meshes: Array[Mesh] = []
	for i in 4:
		bush_meshes.append(Bush.make(300 + i, 1.0 + i * 0.15))
	Scatter.place(self, bush_meshes, bushes, rng, true, 250.0, "", 0.18)
	var rock_meshes := Scatter.meshes_of("res://assets/models_game/boulder_01.glb")
	rock_meshes.append_array(Scatter.meshes_of("res://assets/models_game/rock_moss_set_01.glb"))
	Scatter.place(self, rock_meshes, rocks, rng, true, 500.0, "" if menu_mode else "rock")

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
