class_name Paths
## Padennetwerk: A* over een grid kiest routes met weinig helling en omzeilt water. De routes worden
## glad gemaakt en in een maskertextuur (R = dekking, G = afstand tot het midden) geschilderd.
## De terreinshader tekent daar aarde met wielsporen; gras, bomen en struiken blijven eraf.

const CELL := 8.0
const BRUSH := 3.4

var mask: Image
var texture: ImageTexture
var half := 256.0
var lines: Array[PackedVector2Array] = []
var _w: Node3D
var _grid: AStarGrid2D
var _n: int

func build(w: Node3D) -> void:
	_w = w
	half = w.SIZE * 0.5
	_n = int(w.SIZE / CELL)
	_make_grid()
	var spawn: Vector2 = w.call("_dry_spawn")
	var gate: Vector2 = w.call("gate_outside_point")
	var east := Vector2(150, 95)
	var shore: Vector2 = w.LAKE_C + Vector2(-10, w.LAKE_R * 1.12)
	var north := Vector2(-175, -195)
	_route(spawn, gate)
	_route(spawn, east)
	_route(east, shore)
	_route(gate, north)
	_paint()

func coverage(x: float, z: float) -> float:
	var px := int(x + half)
	var pz := int(z + half)
	if px < 0 or pz < 0 or px >= mask.get_width() or pz >= mask.get_height():
		return 0.0
	return mask.get_pixel(px, pz).r

func _cell_of(p: Vector2) -> Vector2i:
	return Vector2i(clampi(int((p.x + half) / CELL), 0, _n - 1), clampi(int((p.y + half) / CELL), 0, _n - 1))

func _world_of(c: Vector2i) -> Vector2:
	return Vector2(-half + (c.x + 0.5) * CELL, -half + (c.y + 0.5) * CELL)

func _make_grid() -> void:
	_grid = AStarGrid2D.new()
	_grid.region = Rect2i(0, 0, _n, _n)
	_grid.cell_size = Vector2(CELL, CELL)
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ALWAYS
	_grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_EUCLIDEAN
	_grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_EUCLIDEAN
	_grid.update()
	for j in _n:
		for i in _n:
			var c := Vector2i(i, j)
			var p := _world_of(c)
			var h: float = _w.height_at(p.x, p.y)
			var slope: float = _w.call("_slope_at", p.x, p.y)
			var wet: bool = h < _w.WATER_Y + 0.8 or p.distance_to(_w.LAKE_C) < _w.LAKE_R * 1.06
			if wet or slope > 0.75 or h > _w.HEIGHT * 0.72:
				_grid.set_point_solid(c, true)
			else:
				_grid.set_point_weight_scale(c, 1.0 + slope * 7.0)

func _free_near(c: Vector2i) -> Vector2i:
	for r in 12:
		for dj in range(-r, r + 1):
			for di in range(-r, r + 1):
				var q := Vector2i(c.x + di, c.y + dj)
				if q.x >= 0 and q.y >= 0 and q.x < _n and q.y < _n and not _grid.is_point_solid(q):
					return q
	return c

func _route(a: Vector2, b: Vector2) -> void:
	var ids := _grid.get_id_path(_free_near(_cell_of(a)), _free_near(_cell_of(b)))
	if ids.size() < 2:
		return
	var pts := PackedVector2Array()
	pts.append(a)
	for c in ids:
		pts.append(_world_of(c))
	pts.append(b)
	lines.append(_smooth(pts))

func _smooth(pts: PackedVector2Array) -> PackedVector2Array:
	# lichte relaxatie tegen het grid-hoekige, daarna Catmull-Rom
	var r := pts.duplicate()
	for _it in 3:
		for i in range(1, r.size() - 1):
			r[i] = r[i].lerp((r[i - 1] + r[i + 1]) * 0.5, 0.5)
	var out := PackedVector2Array()
	for i in range(r.size() - 1):
		var p0 := r[maxi(i - 1, 0)]
		var p1 := r[i]
		var p2 := r[i + 1]
		var p3 := r[mini(i + 2, r.size() - 1)]
		var steps := maxi(int(p1.distance_to(p2) / 1.0), 1)
		for s in steps:
			var t := float(s) / steps
			out.append(0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t * t + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t * t * t))
	out.append(r[r.size() - 1])
	return out

func _paint() -> void:
	var size := int(half * 2.0)
	mask = Image.create(size, size, false, Image.FORMAT_RG8)
	var rad := int(ceil(BRUSH)) + 1
	for line in lines:
		for p in line:
			var cx := int(p.x + half)
			var cy := int(p.y + half)
			for dy in range(-rad, rad + 1):
				for dx in range(-rad, rad + 1):
					var x := cx + dx
					var y := cy + dy
					if x < 0 or y < 0 or x >= size or y >= size:
						continue
					var d := Vector2(x + 0.5 - (p.x + half), y + 0.5 - (p.y + half)).length()
					var cov := 1.0 - smoothstep(BRUSH * 0.45, BRUSH, d)
					if cov <= 0.0:
						continue
					var old := mask.get_pixel(x, y)
					if cov >= old.r:
						mask.set_pixel(x, y, Color(cov, clampf(d / BRUSH, 0.0, 1.0), 0.0))
	texture = ImageTexture.create_from_image(mask)
