class_name Character
extends RefCounted
## Speler of NPC: race, class en use-based skills.

signal level_up(skill_id: String, new_level: int)

var char_name := "Wanderer"
var race_id := "marcher"
var class_id := "vanguard"
var xp: Dictionary = {}            # skill_id -> float
var level_mods: Dictionary = {}    # skill_id -> int (rassenbonus en -zwakte)
var mods: Dictionary = {}          # overige multipliers, bv. carry_capacity_mult

## "skill_fire_magic" -> ["fire_magic"]; "skill_magic" -> alle skills in de magie-familie.
static func resolve_skill_key(key: String, data: Node) -> Array:
	var id := key.trim_prefix("skill_")
	if data.skills.has(id):
		return [id]
	if data.families.has(id):
		return data.families[id]
	return []

func setup(race: String, cls: String, data: Node) -> void:
	race_id = race
	class_id = cls
	xp.clear(); level_mods.clear(); mods.clear()
	for sid in data.skills:
		xp[sid] = 0.0
	for sid in data.classes[cls].start_skills:
		xp[sid] = float(Xp.xp_for_level(data.classes[cls].start_skills[sid]))
	var r: Dictionary = data.races[race]
	for part in ["bonuses", "weakness"]:
		var d: Variant = r.get(part)
		if d is Dictionary:
			for k in d:
				var key := String(k)
				if key.begins_with("skill_") and key != "skill_xp_mult":
					for sid in resolve_skill_key(key, data):
						level_mods[sid] = int(level_mods.get(sid, 0)) + int(d[k])
				else:
					mods[key] = d[k]

func base_level(skill_id: String) -> int:
	return Xp.level_for_xp(float(xp.get(skill_id, 0.0)))

func level(skill_id: String) -> int:
	return clampi(base_level(skill_id) + int(level_mods.get(skill_id, 0)), 1, Xp.MAX_LEVEL)

func total_level() -> int:
	var t := 0
	for sid in xp:
		t += level(sid)
	return t

func add_xp(skill_id: String, amount: float) -> void:
	var before := base_level(skill_id)
	xp[skill_id] = float(xp.get(skill_id, 0.0)) + amount * float(mods.get("skill_xp_mult", 1.0))
	var after := base_level(skill_id)
	if after > before:
		level_up.emit(skill_id, level(skill_id))

func knows_ability(ability: Dictionary) -> bool:
	return level(ability.skill) >= int(ability.lvl)
