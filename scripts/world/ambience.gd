class_name Ambience
extends Node
## Omgevingsgeluid in de game: wind, vogels (dag), krekels (nacht), meer (positioneel) en
## de rustige verkenningsmuziek. Volumes volgen de tijd van de dag.

const SFX := "res://assets/audio/sfx/"

var world: Node3D
var player: Node3D
var wind: AudioStreamPlayer
var crickets: AudioStreamPlayer
var music: AudioStreamPlayer
var water: AudioStreamPlayer3D
var bird: AudioStreamPlayer3D
var bird_timer := 4.0
var rng := RandomNumberGenerator.new()

func _loop(path: String) -> AudioStream:
	var s := load(path) as AudioStreamOggVorbis
	if s:
		s.loop = true
	return s

func _flat(path: String, db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = _loop(path)
	p.volume_db = db
	add_child(p)
	if p.stream:
		p.play()
	return p

func setup(w: Node3D, pl: Node3D) -> void:
	world = w
	player = pl
	rng.randomize()
	wind = _flat(SFX + "wind_loop.ogg", -80.0)
	crickets = _flat(SFX + "crickets_loop.ogg", -80.0)
	music = _flat("res://assets/audio/explore.ogg", -80.0)
	create_tween().tween_property(music, "volume_db", -9.0, 6.0)
	water = AudioStreamPlayer3D.new()
	water.stream = _loop(SFX + "water_loop.ogg")
	water.unit_size = 25.0
	water.max_distance = 220.0
	water.volume_db = 2.0
	add_child(water)
	if water.stream:
		water.play()
	bird = AudioStreamPlayer3D.new()
	bird.unit_size = 12.0
	bird.max_distance = 120.0
	bird.volume_db = -4.0
	add_child(bird)

func _daylight() -> float:
	var t: float = world.time_of_day
	return clampf(sin((t - 0.25) * TAU) * 2.0 + 0.3, 0.0, 1.0)

func _process(delta: float) -> void:
	if world == null or player == null:
		return
	var day := _daylight()
	wind.volume_db = lerpf(wind.volume_db, linear_to_db(0.25 + 0.15 * day), minf(delta * 2.0, 1.0))
	crickets.volume_db = lerpf(crickets.volume_db, linear_to_db(maxf((1.0 - day) * 0.22, 0.0001)), minf(delta * 2.0, 1.0))
	# meer: geluid komt van het dichtstbijzijnde punt van de oever
	var c: Vector2 = world.LAKE_C
	var pp := Vector2(player.global_position.x, player.global_position.z)
	var dir := (pp - c)
	var shore := c + dir.normalized() * minf(dir.length(), world.LAKE_R * 0.9) if dir.length() > 0.1 else c
	water.global_position = Vector3(shore.x, world.WATER_Y + 1.0, shore.y)
	bird_timer -= delta
	if bird_timer <= 0.0:
		bird_timer = rng.randf_range(5.0, 14.0)
		if day > 0.5 and not bird.playing:
			var ang := rng.randf() * TAU
			var d := rng.randf_range(15.0, 50.0)
			bird.global_position = player.global_position + Vector3(cos(ang) * d, rng.randf_range(4.0, 12.0), sin(ang) * d)
			bird.stream = load(SFX + "bird_%d.ogg" % rng.randi_range(1, 5))
			bird.pitch_scale = rng.randf_range(0.9, 1.15)
			bird.play()
