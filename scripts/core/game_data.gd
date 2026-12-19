extends Node
## Laadt alle engine-onafhankelijke JSON uit res://data. Autoload "GameData".

var races: Dictionary = {}
var classes: Dictionary = {}
var skills: Dictionary = {}
var families: Dictionary = {}
var abilities: Dictionary = {}
var items: Dictionary = {}
var current: Character = null

func _ready() -> void:
	load_all()

func load_all(dir := "res://data") -> void:
	for r in _read(dir + "/races.json"):
		races[r.id] = r
	for c in _read(dir + "/classes.json"):
		classes[c.id] = c
	var sk: Dictionary = _read(dir + "/skills.json")
	for s in sk.skills:
		skills[s.id] = s
	families = sk.families
	for a in sk.abilities_from_wanderfell:
		abilities[a.id] = a
	for i in _read(dir + "/items.json"):
		items[i.id] = i

func _read(path: String) -> Variant:
	var f := FileAccess.open(path, FileAccess.READ)
	assert(f != null, "Kan %s niet openen" % path)
	var data: Variant = JSON.parse_string(f.get_as_text())
	assert(data != null, "Ongeldige JSON in %s" % path)
	return data

## Geeft een lijst met fouten terug (leeg = alles klopt).
func validate() -> Array[String]:
	var errs: Array[String] = []
	for c in classes.values():
		for sid in c.start_skills:
			if not skills.has(sid):
				errs.append("class %s: onbekende skill %s" % [c.id, sid])
	for a in abilities.values():
		if not skills.has(a.skill):
			errs.append("ability %s: onbekende skill %s" % [a.id, a.skill])
	for fam in families:
		for sid in families[fam]:
			if not skills.has(sid):
				errs.append("familie %s: onbekende skill %s" % [fam, sid])
	for r in races.values():
		for part in ["bonuses", "weakness"]:
			var d: Variant = r.get(part)
			if d is Dictionary:
				for k in d:
					if String(k).begins_with("skill_") and String(k) != "skill_xp_mult" and Character.resolve_skill_key(String(k), self).is_empty():
						errs.append("race %s: onbekende skill-sleutel %s" % [r.id, k])
	return errs
