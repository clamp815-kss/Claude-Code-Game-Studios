class_name Player
extends CharacterBody3D
## 1인칭 플레이어: 이동/점프/질주, 마우스 시점, 히트스캔 무기 6종(교체 애니메이션 포함),
## 손전등, 피격 처리.

signal health_changed(value: float)
signal ammo_changed(mag: int, reserve: int, weapon_name: String)
signal weapon_switched(index: int)
signal hit_confirmed(killed: bool, headshot: bool)
signal damaged(from_dir: Vector3)
signal died

const WALK_SPEED := 6.0
const SPRINT_SPEED := 9.5
const JUMP_VELOCITY := 5.0
const GRAVITY := 14.0
const MOUSE_SENS := 0.0022
const EYE_HEIGHT := 1.62
const SWITCH_TIME := 0.32
const QG := "res://assets/quaternius_guns/%s.fbx"

## 무기 정의 (숫자키 1~6 순서).
## - 수동 배치: offset/ads_offset/muzzle 을 직접 지정 (Poly Haven 실사 모델)
## - 자동 배치("auto"): 모델 AABB로 손잡이 위치·조준선·총구를 계산 (Quaternius 모델)
##   length = 실제 총 길이(m), rear = 개머리판 끝이 놓일 카메라 기준 z
const WEAPONS := [
	{
		"name": "SERVICE PISTOL", "short": "PISTOL",
		"scene": "res://assets/polyhaven/models/service_pistol/service_pistol_2k.gltf",
		"sound": "pistol_shot", "damage": 34.0, "pellets": 1, "spread": 0.012, "pierce": 1,
		"fire_rate": 0.17, "mag": 12, "reserve": 72, "reload_time": 1.3,
		"recoil": 0.035, "kick": 0.05, "zoom_fov": 58.0,
		"model_scale": 1.0, "model_rot": Vector3(0, 90, 0),
		"offset": Vector3(0.15, -0.14, -0.34), "ads_offset": Vector3(0.0, -0.088, -0.3),
		"muzzle": Vector3(0.18, 0.065, 0.0),
		# 쇼케이스용으로 함께 들어있는 예비 부품(b 세트, 탄창, 탄환)은 숨긴다
		"hide": ["_b", "magazine", "bullet"],
	},
	{
		"name": ".44 REVOLVER", "short": "REVOLVER", "auto": true, "file": "Revolver_1",
		"length": 0.33, "rear": -0.24, "offset": Vector3(0.15, -0.13, 0.0),
		"sound": "revolver_shot", "damage": 80.0, "pellets": 1, "spread": 0.006, "pierce": 2,
		"fire_rate": 0.5, "mag": 6, "reserve": 36, "reload_time": 2.0,
		"recoil": 0.09, "kick": 0.12, "zoom_fov": 55.0,
	},
	{
		"name": "PUMP SHOTGUN", "short": "SHOTGUN", "auto": true, "file": "Shotgun_1",
		"length": 0.95, "rear": 0.02, "offset": Vector3(0.15, -0.15, 0.0),
		"sound": "shotgun_shot", "damage": 16.0, "pellets": 10, "spread": 0.055, "pierce": 1,
		"fire_rate": 0.85, "mag": 6, "reserve": 30, "reload_time": 2.4,
		"recoil": 0.12, "kick": 0.16, "zoom_fov": 65.0, "cycle_sound": "shotgun_pump",
	},
	{
		"name": "SMG", "short": "SMG", "auto": true, "file": "SubmachineGun_2",
		"length": 0.6, "rear": -0.1, "offset": Vector3(0.15, -0.14, 0.0),
		"sound": "smg_shot", "damage": 20.0, "pellets": 1, "spread": 0.028, "pierce": 1,
		"fire_rate": 0.065, "mag": 32, "reserve": 192, "reload_time": 1.6,
		"recoil": 0.012, "kick": 0.02, "zoom_fov": 62.0,
	},
	{
		"name": "ASSAULT RIFLE", "short": "RIFLE", "auto": true, "file": "AssaultRifle_1",
		"length": 0.88, "rear": -0.06, "offset": Vector3(0.16, -0.16, 0.0),
		"sound": "ar_shot", "damage": 32.0, "pellets": 1, "spread": 0.014, "pierce": 2,
		"fire_rate": 0.1, "mag": 30, "reserve": 150, "reload_time": 1.9,
		"recoil": 0.018, "kick": 0.03, "zoom_fov": 50.0,
	},
	{
		"name": "BOLT-ACTION RIFLE", "short": "SNIPER",
		"scene": "res://assets/polyhaven/models/bolt_action_rifle_7_62/bolt_action_rifle_7_62_2k.gltf",
		"sound": "rifle_shot", "damage": 150.0, "pellets": 1, "spread": 0.002, "pierce": 4,
		"fire_rate": 1.0, "mag": 5, "reserve": 30, "reload_time": 2.2,
		"recoil": 0.11, "kick": 0.14, "cycle_sound": "bolt_cycle", "zoom_fov": 32.0,
		"model_scale": 0.85, "model_rot": Vector3(0, 90, 0),
		"offset": Vector3(0.15, -0.155, -0.3), "ads_offset": Vector3(0.0, -0.09, -0.44),
		"muzzle": Vector3(0.6, 0.02, 0.0),
		"hide": ["bolt_b", "bullet"],
	},
]

var health := 100.0
var alive := true
var input_enabled := false

var _mags: Array[int] = []
var _reserves: Array[int] = []
var _offsets: Array[Vector3] = []      # 무기별 허리 사격 위치
var _ads: Array[Vector3] = []          # 무기별 정조준 위치
var _muzzles: Array[Vector3] = []      # 무기별 총구(모델 로컬)
var _current := 0
var _previous := 0
var _cooldown := 0.0
var _reloading := 0.0
var _switching := 0.0                  # >0 이면 교체 애니메이션 진행 중
var _pending := -1                     # 내려놓은 뒤 꺼낼 무기

var _camera: Camera3D
var _holder: Node3D
var _views: Array[Node3D] = []
var _muzzle_light: OmniLight3D
var _muzzle_flash: MeshInstance3D
var _flashlight: SpotLight3D

var _pitch := 0.0
var _recoil := 0.0
var _kick := 0.0
var _bob_t := 0.0
var _sway := Vector2.ZERO
var _shake := 0.0
var _aim := 0.0
var _lower := 0.0                      # 0=들고 있음, 1=완전히 내림


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1 | 4
	floor_snap_length = 0.3

	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.4
	cap.height = 1.8
	shape.shape = cap
	shape.position.y = 0.9
	add_child(shape)

	_camera = Camera3D.new()
	_camera.position.y = EYE_HEIGHT
	_camera.fov = 78.0
	_camera.near = 0.02
	_camera.far = 400.0
	add_child(_camera)
	_camera.make_current()

	_flashlight = SpotLight3D.new()
	_flashlight.light_color = Color(1.0, 0.95, 0.85)
	_flashlight.light_energy = 6.0
	_flashlight.spot_range = 32.0
	_flashlight.spot_angle = 24.0
	_flashlight.spot_attenuation = 0.8
	_flashlight.shadow_enabled = true
	_flashlight.light_volumetric_fog_energy = 0.6
	_flashlight.position = Vector3(-0.12, 0.02, 0.05)  # 총 모델에 직접 닿지 않도록 좌상단
	_camera.add_child(_flashlight)

	_holder = Node3D.new()
	_camera.add_child(_holder)

	# 무기만 비추는 약한 보조광: 무기 메시는 렌더 레이어 2에 두고 이 빛은 레이어 2만 비춘다
	var fill := OmniLight3D.new()
	fill.light_cull_mask = 2
	fill.light_energy = 0.35
	fill.light_color = Color(0.85, 0.88, 1.0)
	fill.omni_range = 1.6
	fill.position = Vector3(0.35, 0.25, 0.15)
	fill.shadow_enabled = false
	_camera.add_child(fill)

	for w in WEAPONS:
		_add_weapon_view(w)

	_muzzle_light = OmniLight3D.new()
	_muzzle_light.light_color = Color(1.0, 0.7, 0.35)
	_muzzle_light.light_energy = 0.0
	_muzzle_light.omni_range = 9.0
	_holder.add_child(_muzzle_light)

	_muzzle_flash = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.22, 0.22)
	var fm := StandardMaterial3D.new()
	fm.albedo_texture = Fx.radial_texture()
	fm.albedo_color = Color(1.0, 0.75, 0.35)
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	q.material = fm
	_muzzle_flash.mesh = q
	_muzzle_flash.visible = false
	_muzzle_flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_holder.add_child(_muzzle_flash)

	_equip(0, true)


func _add_weapon_view(w: Dictionary) -> void:
	var path: String = QG % w["file"] if w.get("auto", false) else w["scene"]
	var root := Node3D.new()                 # 배치용 피벗 (모델 자체 변환과 분리)
	var model: Node3D = load(path).instantiate()
	root.add_child(model)
	for part in model.find_children("*", "MeshInstance3D", true, false):
		for key in w.get("hide", []):
			if (key as String) in part.name:
				part.visible = false
	_set_no_shadow(model)

	if w.get("auto", false):
		_upgrade_materials(model)
		var box := _aabb(model, Transform3D.IDENTITY)      # 모델 로컬, 총열은 +X
		var s: float = w["length"] / box.size.x
		var barrel_y := box.position.y + box.size.y * 0.72  # 총열/조준선 높이 (위쪽)
		model.scale = Vector3.ONE * s
		model.rotation_degrees = Vector3(0, 90, 0)          # +X(총구) → -Z(화면 안쪽)
		# 개머리판 끝(min.x)이 rear 위치에, 조준선이 피벗 높이(0)에 오도록 이동
		model.position = Vector3(-box.get_center().z * s, -barrel_y * s, w["rear"] + box.position.x * s)
		var sight_top := (box.end.y - barrel_y) * s
		_offsets.append(w["offset"])
		_ads.append(Vector3(0.0, -sight_top - 0.012, -0.09))
		_muzzles.append(model.transform * Vector3(box.end.x, barrel_y, box.get_center().z))
	else:
		model.scale = Vector3.ONE * w["model_scale"]
		model.rotation_degrees = w["model_rot"]
		_offsets.append(w["offset"])
		_ads.append(w["ads_offset"])
		_muzzles.append(model.transform * (w["muzzle"] as Vector3))

	root.visible = false
	_holder.add_child(root)
	_views.append(root)
	_mags.append(w["mag"])
	_reserves.append(w["reserve"])


## 단색 로우폴리 재질에 금속/나무 질감 파라미터를 입혀 실사 소품과 톤을 맞춘다.
func _upgrade_materials(n: Node) -> void:
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i)
			var mat := StandardMaterial3D.new()
			var base := Color(0.3, 0.3, 0.3)
			if src is BaseMaterial3D:
				base = (src as BaseMaterial3D).albedo_color
			var nm := src.resource_name.to_lower() if src else ""
			mat.albedo_color = base.lightened(0.18)
			if "wood" in nm:
				mat.roughness = 0.62
				mat.metallic = 0.0
				mat.albedo_color = base.darkened(0.15)
			elif "black" in nm or "grey" in nm:
				mat.roughness = 0.55
				mat.metallic = 0.25
			else:
				mat.metallic = 0.6
				mat.roughness = 0.35 if "light" in nm else 0.45
			mat.rim_enabled = true
			mat.rim = 0.15
			mi.set_surface_override_material(i, mat)


func _aabb(n: Node, xf: Transform3D) -> AABB:
	var out := AABB()
	var first := true
	if n is MeshInstance3D and (n as MeshInstance3D).visible:
		out = xf * (n as MeshInstance3D).get_aabb()
		first = false
	for c in n.get_children():
		if not c is Node3D:
			continue
		var a := _aabb(c, xf * (c as Node3D).transform)
		if a.size == Vector3.ZERO:
			continue
		out = a if first else out.merge(a)
		first = false
	return out


func _set_no_shadow(n: Node) -> void:
	if n is GeometryInstance3D:
		(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(n as VisualInstance3D).layers = 1 | 2
	for c in n.get_children():
		_set_no_shadow(c)


func _unhandled_input(event: InputEvent) -> void:
	if not alive or not input_enabled:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var m := event as InputEventMouseMotion
		var sens := MOUSE_SENS * lerpf(1.0, 0.55, _aim)
		rotation.y -= m.relative.x * sens
		_pitch = clampf(_pitch - m.relative.y * sens, deg_to_rad(-88), deg_to_rad(88))
		_sway += m.relative * 0.0004
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var k := (event as InputEventKey).physical_keycode
		if k >= KEY_1 and k < KEY_1 + WEAPONS.size():
			_equip(k - KEY_1)
			return
		if k == KEY_Q:
			_equip(_previous)
			return
	if event.is_action_pressed("reload"):
		_start_reload()
	elif event.is_action_pressed("flashlight"):
		_flashlight.visible = not _flashlight.visible
	elif event is InputEventMouseButton and event.pressed:
		var mb := event as InputEventMouseButton
		var target := _pending if _pending >= 0 else _current
		if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_equip((target + 1) % WEAPONS.size())
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			_equip((target - 1 + WEAPONS.size()) % WEAPONS.size())


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= GRAVITY * delta

	var input := Vector2.ZERO
	var sprinting := false
	if alive and input_enabled:
		input = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		sprinting = Input.is_action_pressed("sprint") and input.y < 0 and _aim < 0.5
		if Input.is_action_just_pressed("jump") and is_on_floor():
			velocity.y = JUMP_VELOCITY

	var speed := SPRINT_SPEED if sprinting else WALK_SPEED * lerpf(1.0, 0.6, _aim)
	var dir := (transform.basis * Vector3(input.x, 0, input.y)).normalized()
	var accel := 14.0 if is_on_floor() else 3.0
	velocity.x = move_toward(velocity.x, dir.x * speed, accel * speed * delta)
	velocity.z = move_toward(velocity.z, dir.z * speed, accel * speed * delta)
	move_and_slide()

	_update_weapon(delta, sprinting)
	_update_camera(delta)


func _process(delta: float) -> void:
	_update_switch(delta)
	if not alive or not input_enabled:
		return
	_cooldown -= delta
	if _reloading > 0.0:
		_reloading -= delta
		if _reloading <= 0.0:
			_finish_reload()
	# 누르고 있으면 무기별 연사 간격(fire_rate)에 맞춰 계속 발사
	if Input.is_action_pressed("fire"):
		_try_fire()


## 교체: 현재 무기를 내리고(전반) → 모델 교체 → 새 무기를 올린다(후반).
func _update_switch(delta: float) -> void:
	if _switching <= 0.0:
		_lower = move_toward(_lower, 0.0, delta * 6.0)
		return
	_switching -= delta
	var half := SWITCH_TIME * 0.5
	if _pending >= 0 and _switching <= half:
		_views[_current].visible = false
		_current = _pending
		_pending = -1
		_views[_current].visible = true
		_emit_ammo()
	if _switching > half:
		_lower = 1.0 - (_switching - half) / half
	else:
		_lower = maxf(0.0, _switching / half)


func _try_fire() -> void:
	if _cooldown > 0.0 or _reloading > 0.0 or _switching > 0.0:
		return
	var w: Dictionary = WEAPONS[_current]
	if _mags[_current] <= 0:
		if Input.is_action_just_pressed("fire"):
			Sfx.play_2d(get_tree(), "dry_fire", -4.0)
		_start_reload()
		return
	_mags[_current] -= 1
	_cooldown = w["fire_rate"]
	Sfx.play_2d(get_tree(), w["sound"], -3.0, randf_range(0.94, 1.06))
	if w.has("cycle_sound") and _mags[_current] > 0:
		var idx := _current
		get_tree().create_timer(0.35).timeout.connect(func():
			if _current == idx:
				Sfx.play_2d(get_tree(), w["cycle_sound"], -6.0))

	_recoil += w["recoil"]
	_kick += w["kick"]
	_shake = maxf(_shake, w["recoil"] * 1.5)
	_flash()

	var space := get_world_3d().direct_space_state
	var origin := _camera.global_position
	var spread: float = w["spread"] * lerpf(1.0, 0.35 if w["pellets"] > 1 else 0.2, _aim)
	for _p in w["pellets"]:
		var fwd := -_camera.global_basis.z
		fwd = (fwd + _camera.global_basis.x * randfn(0, spread) + _camera.global_basis.y * randfn(0, spread)).normalized()
		_fire_ray(space, origin, fwd, w["damage"], w["pierce"])
	_emit_ammo()


func _fire_ray(space: PhysicsDirectSpaceState3D, origin: Vector3, dir: Vector3, dmg: float, pierce: int) -> void:
	var exclude: Array[RID] = [get_rid()]
	var remaining := pierce
	var from := origin
	while remaining > 0:
		var q := PhysicsRayQueryParameters3D.create(from, origin + dir * 200.0, 1 | 4, exclude)
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			return
		var col: Object = hit.collider
		if col is Zombie:
			var z := col as Zombie
			var hs := z.take_damage(dmg, hit.position, dir)
			hit_confirmed.emit(z.is_dead(), hs)
			exclude.append(z.get_rid())
			remaining -= 1
			dmg *= 0.75
			from = hit.position
		else:
			Fx.sparks(get_tree(), hit.position, hit.normal)
			Fx.decal(get_tree(), hit.position, hit.normal, false, 0.12)
			return


func _flash() -> void:
	var muzzle_pos: Vector3 = _views[_current].transform * _muzzles[_current]
	_muzzle_light.position = muzzle_pos
	_muzzle_flash.position = muzzle_pos
	_muzzle_flash.rotation.z = randf() * TAU
	var big: float = 1.0 + float(WEAPONS[_current]["recoil"]) * 6.0
	_muzzle_flash.scale = Vector3.ONE * randf_range(0.8, 1.3) * big
	_muzzle_light.light_energy = 5.0
	_muzzle_flash.visible = true
	get_tree().create_timer(0.045).timeout.connect(func():
		_muzzle_flash.visible = false
		_muzzle_light.light_energy = 0.0)


func _equip(index: int, instant := false) -> void:
	if index < 0 or index >= WEAPONS.size():
		return
	if instant:
		for i in _views.size():
			_views[i].visible = i == index
		_current = index
		_pending = -1
		_switching = 0.0
		_emit_ammo()
		weapon_switched.emit(index)
		return
	var target := _pending if _pending >= 0 else _current
	if index == target:
		return
	_reloading = 0.0
	if index != _current:
		_previous = _current
	# 이미 내리는 중이면 목표만 바꾸고, 올리는 중이면 처음부터 다시 내린다
	if _switching > SWITCH_TIME * 0.5 and _pending >= 0:
		_pending = index
	else:
		_pending = index
		_switching = SWITCH_TIME
	if index == _current:
		_pending = -1
		_switching = minf(_switching, SWITCH_TIME * 0.5)
	weapon_switched.emit(index)


func current_weapon() -> int:
	return _pending if _pending >= 0 else _current


func ammo_of(i: int) -> int:
	return _mags[i] + _reserves[i]


func _start_reload() -> void:
	var w: Dictionary = WEAPONS[_current]
	if _reloading > 0.0 or _switching > 0.0 or _mags[_current] >= w["mag"] or _reserves[_current] <= 0:
		return
	_reloading = w["reload_time"]
	Sfx.play_2d(get_tree(), "reload", -4.0)


func _finish_reload() -> void:
	var w: Dictionary = WEAPONS[_current]
	var need: int = w["mag"] - _mags[_current]
	var take := mini(need, _reserves[_current])
	_mags[_current] += take
	_reserves[_current] -= take
	_emit_ammo()


func _emit_ammo() -> void:
	ammo_changed.emit(_mags[_current], _reserves[_current], WEAPONS[_current]["name"])


func _update_weapon(delta: float, sprinting: bool) -> void:
	var w: Dictionary = WEAPONS[_current]
	var want_aim := 1.0 if (input_enabled and alive and Input.is_action_pressed("aim") and not sprinting and _switching <= 0.0) else 0.0
	_aim = move_toward(_aim, want_aim, delta * 6.0)

	var hspeed := Vector2(velocity.x, velocity.z).length()
	if is_on_floor():
		_bob_t += delta * hspeed * 1.15
	var bob_amt := 0.012 * minf(hspeed / WALK_SPEED, 1.6) * lerpf(1.0, 0.15, _aim)
	var bob := Vector3(sin(_bob_t) * bob_amt, -absf(cos(_bob_t)) * bob_amt, 0.0)

	_sway = _sway.lerp(Vector2.ZERO, delta * 8.0)
	_kick = move_toward(_kick, 0.0, delta * 1.2)

	var base: Vector3 = _offsets[_current].lerp(_ads[_current], _aim)
	var reload_dip := 0.0
	if _reloading > 0.0:
		reload_dip = sin(clampf(1.0 - _reloading / float(w["reload_time"]), 0.0, 1.0) * PI)
	var sprint_tilt := 0.6 if sprinting else 0.0
	var lower := _lower * _lower * (3.0 - 2.0 * _lower)   # smoothstep
	var target_pos := base + bob + Vector3(-_sway.x, _sway.y, _kick * 0.6) \
		+ Vector3(0, -0.12 * reload_dip - _kick * 0.15 - 0.38 * lower, 0.05 * lower)
	var target_rot := Vector3(_kick * 2.0 - reload_dip * 0.6 - sprint_tilt * 0.4 - 1.1 * lower,
		sprint_tilt + 0.5 * lower, -_sway.x * 4.0 + reload_dip * 0.4)
	_holder.position = _holder.position.lerp(target_pos, minf(1.0, delta * 18.0))
	_holder.rotation = _holder.rotation.lerp(target_rot, minf(1.0, delta * 14.0))
	_camera.fov = lerpf(78.0, float(w.get("zoom_fov", 58.0)), _aim)


func _update_camera(delta: float) -> void:
	_recoil = move_toward(_recoil, 0.0, delta * 0.5)
	_shake = move_toward(_shake, 0.0, delta * 1.5)
	var cam_bob := sin(_bob_t * 2.0) * 0.03 * minf(Vector2(velocity.x, velocity.z).length() / WALK_SPEED, 1.5)
	_camera.position = Vector3(randf_range(-1, 1) * _shake * 0.3, EYE_HEIGHT + cam_bob + randf_range(-1, 1) * _shake * 0.3, 0)
	_camera.rotation = Vector3(_pitch + _recoil, 0, randf_range(-1, 1) * _shake * 0.2)


func take_damage(amount: float, from_pos: Vector3) -> void:
	if not alive:
		return
	health = maxf(0.0, health - amount)
	_shake = 0.25
	Sfx.play_2d(get_tree(), "player_hurt", -3.0, randf_range(0.9, 1.1))
	health_changed.emit(health)
	damaged.emit((from_pos - global_position).normalized())
	if health <= 0.0:
		alive = false
		_flashlight.visible = false
		var tw := create_tween()
		tw.tween_property(_camera, "position:y", 0.35, 0.8).set_trans(Tween.TRANS_BOUNCE)
		died.emit()


func heal(amount: float) -> bool:
	if health >= 100.0:
		return false
	health = minf(100.0, health + amount)
	health_changed.emit(health)
	return true


## 탄약 상자: 모든 무기에 탄창 2개분(저격총은 1개분) 보충
func add_ammo() -> void:
	for i in WEAPONS.size():
		_reserves[i] += int(WEAPONS[i]["mag"]) * (1 if i == WEAPONS.size() - 1 else 2)
	_emit_ammo()
