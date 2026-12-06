extends SceneTree
## 개발용 자동 캡처: 메인 씬을 띄우고 무기 6종(허리/정조준)과 미니맵을 PNG로 저장한다.
## 실행(창 모드 필요): godot --path . --windowed -s tools/shot.gd -- <출력폴더>

var _main: Node
var _frame := 0
var _out := "user://"
var _plan := []   # [프레임, 동작, 인자]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	current_scene = _main
	var f := 120
	for i in 6:
		_plan.append([f, "equip", i])
		_plan.append([f + 45, "save", "w%d_hip" % (i + 1)])
		_plan.append([f + 46, "aim_on", 0])
		_plan.append([f + 80, "save", "w%d_ads" % (i + 1)])
		_plan.append([f + 81, "aim_off", 0])
		f += 110
	_plan.append([f, "equip", 2])
	_plan.append([f + 8, "save", "switching"])
	_plan.append([f + 60, "fire", 0])
	_plan.append([f + 62, "save", "shotgun_fire"])
	_plan.append([f + 63, "quit", 0])


func _process(_delta: float) -> bool:
	_frame += 1
	var p: Player = _main.player
	if _frame == 20:
		_main._on_start()
		_main.player.health = 100000.0
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for step in _plan:
		if step[0] != _frame:
			continue
		match step[1]:
			"equip": p._equip(step[2])
			"save": _save(step[2])
			"aim_on": Input.action_press("aim")
			"aim_off": Input.action_release("aim")
			"fire": p._try_fire()
			"quit": return true
	return false


func _save(name: String) -> void:
	root.get_texture().get_image().save_png(_out.path_join(name + ".png"))
	print("saved ", name)
