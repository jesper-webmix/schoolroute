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
var body: MeshInstance3D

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
	body = MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.height = 1.8
	cm.radius = 0.35
	body.mesh = cm
	body.position.y = 0.9
	add_child(body)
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
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed:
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
	move_and_slide()
