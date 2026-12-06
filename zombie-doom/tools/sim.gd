extends SceneTree
## 개발용 헤드리스 시뮬레이션: 웨이브 시작 → 좀비 스폰/추적 → 처치 → 다음 웨이브 전환을 검증한다.
## 실행: godot --headless --path . -s tools/sim.gd

var _main: Node
var _t := 0.0
var _first_dist := {}
var _log_t := 0.0

func _initialize() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	current_scene = _main

func _process(delta: float) -> bool:
	_t += delta
	if _t > 0.5 and not _main._playing:
		_main._on_start()
		_main.player.health = 100000.0   # 시뮬레이션 동안 무적
	var zs: Array = _main.get_children().filter(func(n): return n is Zombie and not n.is_dead())
	for z in zs:
		var d: float = z.global_position.distance_to(_main.player.global_position)
		if not _first_dist.has(z):
			_first_dist[z] = d
		# 6초 이상 살아있던 좀비는 처치 (추적 거리 확인 후)
		if z.get_meta("age", 0.0) > 6.0:
			print("  zombie moved %.1fm -> %.1fm (closer=%s)" % [_first_dist[z], d, d < _first_dist[z] - 1.0])
			z.take_damage(9999.0, z.global_position + Vector3.UP, Vector3.FORWARD)
		z.set_meta("age", z.get_meta("age", 0.0) + delta)
	_log_t -= delta
	if _log_t <= 0.0:
		_log_t = 3.0
		print("t=%.0fs wave=%d alive=%d to_spawn=%d kills=%d score=%d" % [_t, _main._wave, _main._alive, _main._to_spawn, _main._kills, _main._score])
	if _main._wave >= 2 and _main._alive > 0:
		print("PASS: wave 2 reached, zombies spawning")
		return true
	if _t > 120.0:
		print("FAIL: timeout")
		return true
	return false
