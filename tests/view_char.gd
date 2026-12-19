extends SceneTree
## Kijkscene voor het karakter: vier poses naast elkaar. Schrijft /tmp/char.png

func _init() -> void:
	var r := Node3D.new()
	root.add_child(r)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.62, 0.7)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.6, 0.62, 0.66)
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	var we := WorldEnvironment.new()
	we.environment = env
	r.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-40), deg_to_rad(30), 0)
	sun.shadow_enabled = true
	r.add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(40, 40)
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.3, 0.34, 0.16)
	pm.material = gm
	ground.mesh = pm
	r.add_child(ground)
	var scene := load("res://assets/models_game/human.glb") as PackedScene
	var shots := [["idle", 0.5], ["walk", 0.12], ["run", 0.1], ["jump", 0.45]]
	var x := -2.4
	for s in shots:
		var h := scene.instantiate()
		HeroLook.apply(h)
		h.position = Vector3(x, 0, 0)
		h.rotation.y = PI
		r.add_child(h)
		var ap := _find_ap(h)
		if ap:
			print("CHAR anims: ", ap.get_animation_list())
			ap.play(s[0])
			ap.seek(s[1], true)
			ap.pause()
		x += 1.6
	var cam := Camera3D.new()
	r.add_child(cam)
	cam.look_at_from_position(Vector3(0.0, 1.1, 3.9), Vector3(0, 0.95, 0))
	for i in 6:
		await process_frame
	await create_timer(1.0).timeout
	root.get_texture().get_image().save_png("/tmp/char.png")
	quit()

func _find_ap(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n
	for c in n.get_children():
		var f := _find_ap(c)
		if f:
			return f
	return null
