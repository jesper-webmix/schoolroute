class_name Xp
## RuneScape-achtige XP-curve. Level 1-99.

const MAX_LEVEL := 99
static var _table: PackedInt32Array = _build()

static func _build() -> PackedInt32Array:
	var t := PackedInt32Array([0, 0])
	var points := 0.0
	for lvl in range(1, MAX_LEVEL):
		points += floorf(lvl + 300.0 * pow(2.0, lvl / 7.0))
		t.append(int(floorf(points / 4.0)))
	return t

static func xp_for_level(level: int) -> int:
	return _table[clampi(level, 1, MAX_LEVEL)]

static func level_for_xp(xp: float) -> int:
	var lvl := 1
	while lvl < MAX_LEVEL and xp >= _table[lvl + 1]:
		lvl += 1
	return lvl
