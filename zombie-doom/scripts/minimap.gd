class_name Minimap
extends Control
## 우측 상단 미니맵: 아레나 전체를 북쪽(-Z)이 위인 탑뷰로 그린다.
## 건물/벽/소품 윤곽, 좀비(빨강), 탄약(노랑)·구급상자(초록), 플레이어 화살표와 시야 부채꼴.

const SIZE := 270.0

var main: Node            # main.gd (map_shapes, map_lights, HALF, player 제공)
var _redraw_t := 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(SIZE, SIZE)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true


func _process(delta: float) -> void:
	_redraw_t -= delta
	if _redraw_t <= 0.0:
		_redraw_t = 1.0 / 30.0
		queue_redraw()


func _radius() -> float:
	return float(main.half) + 1.5


func _to_map(p: Vector3) -> Vector2:
	var r := _radius()
	var k := SIZE / (2.0 * r)
	return Vector2((p.x + r) * k, (p.z + r) * k)


func _to_map2(p: Vector2) -> Vector2:
	return _to_map(Vector3(p.x, 0, p.y))


func _draw() -> void:
	if main == null or main.player == null:
		return
	var rect := Rect2(Vector2.ZERO, Vector2(SIZE, SIZE))
	draw_rect(rect, Color(0.04, 0.035, 0.03, 0.78))
	# 바닥 격자 (8m 간격)
	var r := _radius()
	var g := -32.0
	while g <= 32.0:
		var a := _to_map(Vector3(g, 0, -r))
		var b := _to_map(Vector3(g, 0, r))
		draw_line(a, b, Color(1, 1, 1, 0.04), 1.0)
		a = _to_map(Vector3(-r, 0, g))
		b = _to_map(Vector3(r, 0, g))
		draw_line(a, b, Color(1, 1, 1, 0.04), 1.0)
		g += 8.0

	# 지형 윤곽
	for s in main.map_shapes:
		var pts := PackedVector2Array()
		for p in s["poly"]:
			pts.append(_to_map2(p))
		var col: Color
		match s["kind"]:
			"building": col = Color(0.42, 0.4, 0.37, 0.95)
			"wall": col = Color(0.55, 0.25, 0.18, 0.95)
			"container": col = Color(0.5, 0.3, 0.15, 0.95)
			_: col = Color(0.33, 0.32, 0.3, 0.9)
		draw_colored_polygon(pts, col)
		pts.append(pts[0])
		draw_polyline(pts, col.lightened(0.25), 1.0)

	# 가로등 / 불
	for l in main.map_lights:
		draw_circle(_to_map(l["pos"]), 3.0 if l["fire"] else 2.0,
			Color(1.0, 0.45, 0.1, 0.95) if l["fire"] else Color(1.0, 0.75, 0.35, 0.7))

	# 아이템 / 좀비
	var t := Time.get_ticks_msec() / 1000.0
	for n in main.get_children():
		if n is Pickup:
			var c := Color(1.0, 0.85, 0.2) if n.kind == Pickup.Kind.AMMO else Color(0.3, 1.0, 0.45)
			draw_circle(_to_map(n.global_position), 3.5, c)
		elif n is Zombie and not n.is_dead():
			var zp := _to_map(n.global_position)
			var pulse := 0.6 + 0.4 * sin(t * 6.0 + n.global_position.x)
			draw_circle(zp, 6.0, Color(1, 0, 0, 0.18 * pulse))
			draw_circle(zp, 3.5 if n.runner else 3.0, Color(1.0, 0.12, 0.08) if n.runner else Color(0.85, 0.1, 0.08))

	# 플레이어: 시야 부채꼴 + 화살표
	var p: Node3D = main.player
	var pp := _to_map(p.global_position)
	var fwd3 := -p.global_basis.z
	var fwd := Vector2(fwd3.x, fwd3.z).normalized()
	var cone := PackedVector2Array([pp])
	for i in 9:
		cone.append(pp + fwd.rotated(deg_to_rad(-38 + i * 9.5)) * 46.0)
	draw_colored_polygon(cone, Color(1, 1, 0.85, 0.09))
	var side := fwd.orthogonal()
	draw_colored_polygon(PackedVector2Array([pp + fwd * 9.0, pp - fwd * 5.0 + side * 5.5, pp - fwd * 2.5, pp - fwd * 5.0 - side * 5.5]),
		Color(1, 1, 1))

	# 테두리 / 방위
	draw_rect(rect, Color(0.55, 0.12, 0.06), false, 3.0)
	var font := get_theme_default_font()
	draw_string(font, Vector2(SIZE * 0.5 - 5, 16), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.95, 0.85, 0.7))
	draw_string(font, Vector2(8, SIZE - 8), "MAP", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.8, 0.75, 0.65, 0.7))
