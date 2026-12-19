extends CharacterBody3D
## Speler: WASD, spring, sprint. V wisselt eerste/derde persoon. Esc geeft de muis vrij.

const WALK := 5.0
const SPRINT := 9.0
const JUMP := 6.0
const SENS := 0.0025

var first_person := false
var yaw := 0.0
var pitch := -0.2
var cam_pivot: Node3D
var arm: SpringArm3D
var cam: Camera3D
var body: Node3D
var anim: AnimationPlayer
var was_on_floor := true
var land_t := 0.0
var step_dist := 0.0
var sfx_step: AudioStreamPlayer3D
var step_cache := {}

func _ready() -> void:
	_bind("move_forward", KEY_W); _bind("move_back", KEY_S)
	_bind("move_left", KEY_A); _bind("move_right", KEY_D)
	_bind("jump", KEY_SPACE); _bind("sprint", KEY_SHIFT)
	_bind("toggle_view", KEY_V)
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.height = 1.8
	cap.radius = 0.35
	col.shape = cap
	col.position.y = 0.9
	add_child(col)
	var human := load("res://assets/models_game/human.glb") as PackedScene
	body = human.instantiate()
	add_child(body)
	HeroLook.apply(body)
	anim = _find_anim(body)
	if anim:
		anim.play("idle")
	sfx_step = AudioStreamPlayer3D.new()
	sfx_step.unit_size = 8.0
	sfx_step.volume_db = -4.0
	add_child(sfx_step)
	cam_pivot = Node3D.new()
	cam_pivot.position.y = 1.6
	add_child(cam_pivot)
	arm = SpringArm3D.new()
	arm.shape = SphereShape3D.new()
	(arm.shape as SphereShape3D).radius = 0.2
	arm.spring_length = 4.0
	arm.add_excluded_object(get_rid())
	cam_pivot.add_child(arm)
	cam = Camera3D.new()
	cam.far = 1500.0
	arm.add_child(cam)
	_apply_view()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _find_anim(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n
	for c in n.get_children():
		var f := _find_anim(c)
		if f:
			return f
	return null

func _play(name: String, blend := 0.15, speed := 1.0) -> void:
	if anim == null or not anim.has_animation(name):
		return
	anim.speed_scale = speed
	if anim.assigned_animation != name:
		anim.play(name, blend)

func _update_animation(delta: float) -> void:
	var hspeed := Vector2(velocity.x, velocity.z).length()
	var floor_now := is_on_floor()
	if floor_now and not was_on_floor:
		land_t = 0.45
	was_on_floor = floor_now
	land_t = maxf(land_t - delta, 0.0)
	if not floor_now:
		if velocity.y > 0.5:
			_play("jump", 0.08)
		else:
			_play("fall", 0.2)
	elif land_t > 0.0:
		_play("land", 0.05)
	elif hspeed > 6.5:
		_play("run", 0.15, clampf(hspeed / 9.0, 0.8, 1.2))
	elif hspeed > 0.5:
		_play("walk", 0.15, clampf(hspeed / 5.0, 0.7, 1.3))
	else:
		_play("idle", 0.25)

func _bind(action: String, key: Key) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
		var e := InputEventKey.new()
		e.physical_keycode = key
		InputMap.action_add_event(action, e)

func _apply_view() -> void:
	arm.spring_length = 0.0 if first_person else 4.0
	body.visible = not first_person

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= event.relative.x * SENS
		pitch = clampf(pitch - event.relative.y * SENS, -1.4, 1.2)
	elif event.is_action_pressed("toggle_view"):
		first_person = not first_person
		_apply_view()
	elif event is InputEventMouseButton and event.pressed and not get_tree().paused:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _physics_process(delta: float) -> void:
	cam_pivot.rotation = Vector3(pitch, yaw, 0)
	var dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var move := (Basis(Vector3.UP, yaw) * Vector3(dir.x, 0, dir.y))
	var speed := SPRINT if Input.is_action_pressed("sprint") else WALK
	velocity.x = move.x * speed
	velocity.z = move.z * speed
	if not is_on_floor():
		velocity.y -= 20.0 * delta
	elif Input.is_action_just_pressed("jump"):
		velocity.y = JUMP
	if move.length() > 0.1:
		body.rotation.y = lerp_angle(body.rotation.y, atan2(-move.x, -move.z), 12.0 * delta)
	var was_air := not is_on_floor()
	var vy_before := velocity.y
	var jumped := is_on_floor() and Input.is_action_just_pressed("jump")
	move_and_slide()
	_update_sounds(delta, jumped, was_air and is_on_floor(), vy_before)
	_update_animation(delta)

func _surface() -> String:
	var w := get_parent()
	if w and w.has_method("path_cov") and w.path_cov(global_position.x, global_position.z) > 0.5:
		return "dirt"
	return "grass"

func _sfx(name: String) -> AudioStream:
	if not step_cache.has(name):
		step_cache[name] = load("res://assets/audio/sfx/%s.ogg" % name)
	return step_cache[name]

func _play_sfx(name: String, db: float, pitch: float) -> void:
	var s := _sfx(name)
	if s == null:
		return
	sfx_step.stream = s
	sfx_step.volume_db = db
	sfx_step.pitch_scale = pitch
	sfx_step.play()

func _update_sounds(delta: float, jumped: bool, landed: bool, vy: float) -> void:
	if jumped:
		_play_sfx("jump", -8.0, randf_range(0.95, 1.05))
		return
	if landed and vy < -4.0:
		_play_sfx("land_" + _surface(), -2.0, randf_range(0.95, 1.05))
		step_dist = 0.0
		return
	var hspeed := Vector2(velocity.x, velocity.z).length()
	if is_on_floor() and hspeed > 0.5:
		step_dist += hspeed * delta
		var stride := 1.9 if hspeed > 6.5 else 1.5
		if step_dist >= stride:
			step_dist = 0.0
			var loud := -2.0 if hspeed > 6.5 else -6.0
			_play_sfx("step_%s_%d" % [_surface(), randi_range(1, 4)], loud, randf_range(0.92, 1.08))
	elif not is_on_floor():
		step_dist = 0.0
