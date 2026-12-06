extends SceneTree
## 개발용: 메인 씬을 띄워 게임을 시작하고 5초간 평균 FPS를 출력한다.
## 웹과 같은 렌더러로 재려면: godot --path . --rendering-method gl_compatibility --windowed -s tools/fps_probe.gd

var _main: Node
var _frame := 0
var _t := 0.0
var _n := 0


func _initialize() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	current_scene = _main


func _process(delta: float) -> bool:
	_frame += 1
	if _frame == 20:
		_main._on_start()
		_main.player.health = 100000.0
	if _frame > 200:
		_t += delta
		_n += 1
		if _t >= 5.0:
			print("FPS_AVG ", snappedf(_n / _t, 0.1), "  renderer=", RenderingServer.get_current_rendering_method())
			return true
	return false
