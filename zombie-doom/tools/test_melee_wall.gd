extends SceneTree
## 개발용 헤드리스 테스트: 좀비 근접 공격이 엄폐벽에 막히는지 검증한다.
## 벽 (-2, 1.3, -12) 크기 9x2.6x0.8 양쪽에 플레이어와 좀비를 1.6m 간격으로 세운다.
## 실행: godot --headless --path . -s tools/test_melee_wall.gd

var _main: Node
var _z: Zombie
var _t := 0.0
var _phase := 0
var _phase_t := 0.0
var _hp0 := 0.0
var _fail := false


func _initialize() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	current_scene = _main


func _place(player_pos: Vector3, zombie_pos: Vector3) -> void:
	_main.player.global_position = player_pos
	_main.player.velocity = Vector3.ZERO
	_z.global_position = zombie_pos
	_z.velocity = Vector3.ZERO
	_z._state = Zombie.State.CHASE
	_hp0 = _main.player.health


func _physics_process(delta: float) -> bool:
	_t += delta
	_phase_t += delta
	if _t > 0.5 and not _main._playing:
		_main._on_start()
		_main.player.health = 100000.0
	if _t > 60.0:
		print("FAIL: timeout (phase %d)" % _phase)
		return true
	match _phase:
		0:  # 추적 상태 좀비 하나를 잡고 나머지는 제거
			for n in _main.get_children():
				if n is Zombie and not n.is_dead() and n._state == Zombie.State.CHASE:
					_z = n
					break
			if _z:
				for n in _main.get_children():
					if n is Zombie and n != _z and not n.is_dead():
						n.take_damage(9999.0, n.global_position + Vector3.UP, Vector3.FORWARD)
				_main._to_spawn = 0
				_place(Vector3(-2, 0, -11.2), Vector3(-2, 0, -12.8))
				_phase = 1
				_phase_t = 0.0
		1:  # 벽 사이: 공격 시작도, 피해도 없어야 한다 (좀비는 벽을 돌아가려 움직인다)
			if _phase_t < 0.1:
				_place(Vector3(-2, 0, -11.2), Vector3(-2, 0, -12.8))
			if _phase_t > 0.1 and _phase_t < 0.15:
				var reach: bool = _z._can_reach_player()
				print("wall: dist=%.2f can_reach=%s" % [_flat_dist(), reach])
				if reach:
					_fail = true
			if _z._state == Zombie.State.ATTACK and _phase_t < 0.5:
				print("  wall: zombie started ATTACK through wall")
				_fail = true
			if _phase_t > 0.5:
				var dmg: float = _hp0 - _main.player.health
				print("wall: damage over 0.4s = %.0f" % dmg)
				if dmg > 0.0:
					_fail = true
				_phase = 2
				_phase_t = 0.0
		2:  # 트인 곳(벽 동쪽 끝 너머): 공격이 들어가야 한다
			if _phase_t < 0.1:
				_place(Vector3(6, 0, -11.2), Vector3(6, 0, -12.8))
			if _phase_t > 0.1 and _phase_t < 0.15:
				print("open: dist=%.2f can_reach=%s" % [_flat_dist(), _z._can_reach_player()])
			if _phase_t > 2.0:
				var dmg: float = _hp0 - _main.player.health
				print("open: damage over 1.9s = %.0f" % dmg)
				if dmg <= 0.0:
					_fail = true
				print("FAIL" if _fail else "PASS: melee blocked by wall, hits in the open")
				return true
	return false


func _flat_dist() -> float:
	var d: Vector3 = _main.player.global_position - _z.global_position
	d.y = 0.0
	return d.length()
