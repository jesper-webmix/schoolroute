extends Node
## Autoload "Saves": karakters opslaan, laden, verwijderen. Elk karakter = 1 JSON in user://saves.
## "profile_id" staat al in elke save, zodat een online account er later aan gekoppeld kan worden.

const DIR := "user://saves"

var active_id := ""
var session_start_msec := 0
var active_playtime_base := 0.0
var active_pos := Vector3.ZERO
var has_pos := false

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)

func list_slots() -> Array:
	var out: Array = []
	var d := DirAccess.open(DIR)
	if d == null:
		return out
	for f in d.get_files():
		if f.ends_with(".json"):
			var data: Variant = JSON.parse_string(FileAccess.get_file_as_string("%s/%s" % [DIR, f]))
			if data is Dictionary:
				out.append(data)
	out.sort_custom(func(a, b): return float(a.get("saved_at", 0)) > float(b.get("saved_at", 0)))
	return out

func create_slot(c: Character) -> String:
	active_id = "%d_%d" % [Time.get_unix_time_from_system(), randi() % 10000]
	active_playtime_base = 0.0
	has_pos = false
	save_character(c, Vector3.ZERO, false)
	begin_session()
	return active_id

func begin_session() -> void:
	session_start_msec = Time.get_ticks_msec()

func playtime() -> float:
	return active_playtime_base + (Time.get_ticks_msec() - session_start_msec) / 1000.0

func save_character(c: Character, pos: Vector3, with_pos := true) -> void:
	var data := {
		"id": active_id, "profile_id": _profile_id(), "name": c.char_name,
		"race": c.race_id, "class": c.class_id, "xp": c.xp,
		"playtime": playtime() if session_start_msec > 0 else 0.0,
		"saved_at": Time.get_unix_time_from_system(), "version": 1,
	}
	if with_pos:
		data["pos"] = [pos.x, pos.y, pos.z]
	var f := FileAccess.open("%s/%s.json" % [DIR, active_id], FileAccess.WRITE)
	f.store_string(JSON.stringify(data, "  "))

func load_slot(slot: Dictionary) -> Character:
	var c := Character.new()
	c.setup(slot.race, slot["class"], GameData)
	c.char_name = slot.name
	for sid in slot.xp:
		if GameData.skills.has(sid):
			c.xp[sid] = float(slot.xp[sid])
	active_id = slot.id
	active_playtime_base = float(slot.get("playtime", 0.0))
	has_pos = slot.has("pos")
	if has_pos:
		active_pos = Vector3(slot.pos[0], slot.pos[1], slot.pos[2])
	begin_session()
	return c

func delete_slot(id: String) -> void:
	DirAccess.remove_absolute("%s/%s.json" % [DIR, id])

func _profile_id() -> String:
	var path := "user://profile.json"
	if FileAccess.file_exists(path):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if d is Dictionary and d.has("id"):
			return d.id
	var id := "%08x%08x" % [randi(), randi()]
	FileAccess.open(path, FileAccess.WRITE).store_string(JSON.stringify({"id": id}))
	return id

func format_time(sec: float) -> String:
	return "%du %02dm" % [int(sec) / 3600, (int(sec) % 3600) / 60]
