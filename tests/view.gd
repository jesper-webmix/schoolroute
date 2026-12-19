extends SceneTree
## Kijkscene voor losse assets. Gebruik: godot --path . -s tests/view.gd (met xvfb), schrijft /tmp/view.png

func _init() -> void:
	var root3 := Node3D.new()
	root.add_child(root3)
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sky.sky_material = sm
	env.sky = sky
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.ssao_enabled = true
	var we := WorldEnvironment.new()
	we.environment = env
	root3.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-42), deg_to_rad(35), 0)
	sun.shadow_enabled = true
	sun.light_energy = 1.4
	root3.add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.32, 0.36, 0.14)
	gm.roughness = 1.0
	pm.material = gm
	ground.mesh = pm
	root3.add_child(ground)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var fir_meshes: Array[Mesh] = []
	for i in 3:
		fir_meshes.append(Conifer.make(100 + i, 13.0 + i * 2.2))
	for i in 3:
		var m := MeshInstance3D.new()
		m.mesh = fir_meshes[i]
		m.position = Vector3(-6 + i * 5.5, 0, -3)
		root3.add_child(m)
	var dead := Scatter.meshes_without("res://assets/models_game/fir_tree_01.glb", ["twig"])
	for i in dead.size():
		var m := MeshInstance3D.new()
		m.mesh = dead[i]
		m.position = Vector3(-3 + i * 4.5, 0, 5)
		m.scale = Vector3.ONE * 0.7
		root3.add_child(m)
	for i in 4:
		var m := MeshInstance3D.new()
		m.mesh = Bush.make(300 + i, 1.0 + i * 0.15)
		m.position = Vector3(-5 + i * 2.6, 0, 1.5)
		root3.add_child(m)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 2.0, 11)
	cam.rotation = Vector3(deg_to_rad(-3), 0, 0)
	cam.far = 200
	root3.add_child(cam)
	for i in 8:
		await process_frame
	await create_timer(1.0).timeout
	root.get_texture().get_image().save_png("/tmp/view.png")
	quit()
