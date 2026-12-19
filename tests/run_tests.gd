extends SceneTree
## Draaien: godot --headless -s tests/run_tests.gd

var fails := 0

func check(cond: bool, msg: String) -> void:
	if cond:
		print("ok   ", msg)
	else:
		fails += 1
		print("FAIL ", msg)

func _init() -> void:
	var data: Node = load("res://scripts/core/game_data.gd").new()
	data.load_all()
	check(data.races.size() == 6, "6 races")
	check(data.classes.size() == 6, "6 classes")
	check(data.skills.size() == 37, "37 skills")
	check(data.abilities.size() == 19, "19 abilities")
	var errs: Array[String] = data.validate()
	check(errs.is_empty(), "data consistent %s" % str(errs))
	check(Xp.xp_for_level(2) == 83, "level 2 = 83 xp")
	check(Xp.xp_for_level(99) == 13034431, "level 99 = 13.034.431 xp")
	check(Xp.level_for_xp(82) == 1 and Xp.level_for_xp(83) == 2, "level grens 82/83")
	var c := Character.new()
	c.setup("velder", "ranger", data)
	check(c.base_level("archery") == 10, "ranger start archery 10")
	check(c.level("archery") == 15, "velder +5 archery = 15")
	c.setup("gruun", "arcanist", data)
	check(c.level("fire_magic") == 3, "gruun -5 magic op fire 8 = 3")
	c.setup("marcher", "vanguard", data)
	var got: Array = []
	c.level_up.connect(func(s, l): got.append([s, l]))
	c.add_xp("melee", 1000.0)
	check(c.xp["melee"] > 1000.0, "marcher +10% xp")
	check(got.size() >= 1 and got[0][0] == "melee", "level-up signaal")
	check(data.abilities.has("power") and c.knows_ability(data.abilities["power"]), "vanguard kent krachtslag")
	var fresh := Character.new()
	fresh.setup("marcher", "shadeblade", data)
	check(not fresh.knows_ability(data.abilities["warcry"]), "warcry nog niet bekend voor shadeblade")
	data.free()
	print("\n%s" % ("ALLES OK" if fails == 0 else "%d FOUTEN" % fails))
	quit(fails)
