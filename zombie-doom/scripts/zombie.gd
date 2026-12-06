class_name Zombie
extends CharacterBody3D
## 좀비 AI: 땅에서 기어나옴(SPAWN) → 플레이어 추적(내비게이션) → 근접 공격 → 피격/사망.

signal died(zombie: Zombie, headshot: bool)

const MODEL := preload("res://assets/zombie/scene.gltf")
const TARGET_HEIGHT := 1.8          # 머리 끝 기준 월드 키(m)
const ATTACK_RANGE := 1.7
const ATTACK_HIT_TIME := 0.85       # ATK 애니메이션 중 타격 판정 시점(초)
const REACH_HEIGHT := 1.2           # 근접 공격 가림 판정 레이 높이(가슴, 발 기준)

enum State { SPAWNING, CHASE, ATTACK, STAGGER, DEAD }

var max_health := 100.0
var health := 100.0
var move_speed := 1.5
var runner := false
var damage := 15.0
var player: Node3D

var _state := State.SPAWNING
var _model: Node3D
var _anim: AnimationPlayer
var _agent: NavigationAgent3D
var _repath_timer := 0.0
var _groan_timer := 0.0
var _attack_timer := 0.0
var _attack_dealt := false
var _head_height := TARGET_HEIGHT
static var _anims_prepared := false


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1 | 4
	floor_snap_length = 0.4

	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.36
	cap.height = 1.8
	shape.shape = cap
	shape.position.y = 0.9
	add_child(shape)

	_model = MODEL.instantiate()
	add_child(_model)
	_anim = _model.find_children("*", "AnimationPlayer", true, false)[0]
	_prepare_animations()
	_fit_model_height()
	# 개체마다 살짝 다른 체격/색조
	var s := randf_range(0.92, 1.08)
	_model.scale *= s
	_head_height *= s

	_agent = NavigationAgent3D.new()
	_agent.path_desired_distance = 0.6
	_agent.target_desired_distance = 1.2
	_agent.radius = 0.4
	_agent.avoidance_enabled = false
	add_child(_agent)

	_groan_timer = randf_range(1.0, 5.0)
	_anim.play("SPAWN")
	_anim.speed_scale = 1.3
	_anim.animation_finished.connect(_on_anim_finished)


## 공유 애니메이션 리소스 설정(한 번만): 이동 루프, README 권장대로 ATK/HIT는 nearest 보간.
func _prepare_animations() -> void:
	if _anims_prepared:
		return
	_anims_prepared = true
	for n in ["WALK", "RUN", "IDLE"]:
		_anim.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	for n in ["ATK", "ATK_HEAD", "HIT"]:
		var a := _anim.get_animation(n)
		for t in a.get_track_count():
			a.track_set_interpolation_type(t, Animation.INTERPOLATION_NEAREST)


## 스켈레톤 머리 뼈 높이를 재서 모델을 사람 크기로 맞춘다.
func _fit_model_height() -> void:
	var sk: Skeleton3D = _model.find_children("*", "Skeleton3D", true, false)[0]
	var eyes := sk.find_bone("Eyes_00")
	if eyes < 0:
		return
	var top_local := (sk.global_transform * sk.get_bone_global_rest(eyes).origin).y - global_position.y
	if top_local > 0.01:
		_model.scale *= TARGET_HEIGHT / top_local


func take_damage(amount: float, hit_pos: Vector3, dir: Vector3) -> bool:
	## 반환값: 헤드샷 여부
	if _state == State.DEAD:
		return false
	var headshot := hit_pos.y - global_position.y > _head_height * 0.82
	if headshot:
		amount *= 2.5
	health -= amount
	Fx.blood(get_tree(), hit_pos, -dir + Vector3.UP * 0.3, headshot)
	Sfx.play_3d(get_tree(), "flesh_hit", hit_pos, 2.0, randf_range(0.85, 1.15))
	if health <= 0.0:
		_die(headshot, dir)
	elif amount >= 40.0 or randf() < 0.25:
		_state = State.STAGGER
		_anim.speed_scale = 1.4
		_anim.play("HIT", 0.05)
	elif _state == State.SPAWNING:
		pass
	return headshot


func _die(headshot: bool, dir: Vector3) -> void:
	_state = State.DEAD
	collision_layer = 0
	collision_mask = 1
	velocity = Vector3.ZERO
	_anim.speed_scale = 1.0
	_anim.play("DEAD", 0.1)
	Sfx.play_3d(get_tree(), "zombie_death", global_position + Vector3.UP, 0.0, randf_range(0.9, 1.1))
	# 바닥 혈흔
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP, global_position + Vector3.DOWN * 2, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit:
		Fx.decal(get_tree(), hit.position + dir.normalized() * 0.4, hit.normal, true, randf_range(1.6, 2.4))
	died.emit(self, headshot)
	# 시체는 잠시 남았다가 땅속으로 가라앉으며 제거
	var tw := create_tween()
	tw.tween_interval(6.0)
	tw.tween_property(self, "global_position:y", global_position.y - 1.2, 3.0)
	tw.tween_callback(queue_free)


func _on_anim_finished(anim_name: StringName) -> void:
	if _state == State.DEAD:
		return
	match anim_name:
		&"SPAWN", &"HIT", &"ATK", &"ATK_HEAD":
			_state = State.CHASE
			_play_move()


func _play_move() -> void:
	_anim.speed_scale = 1.0 if runner else move_speed / 1.4
	_anim.play("RUN" if runner else "WALK", 0.2)


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= 14.0 * delta
	else:
		velocity.y = -0.5

	if _state == State.DEAD or player == null or not is_instance_valid(player):
		velocity.x = 0.0
		velocity.z = 0.0
		if _state != State.DEAD:
			move_and_slide()
		return

	var to_player := player.global_position - global_position
	to_player.y = 0.0
	var dist := to_player.length()

	_groan_timer -= delta
	if _groan_timer <= 0.0:
		_groan_timer = randf_range(3.5, 8.0)
		Sfx.play_3d(get_tree(), "zombie_groan_%d" % randi_range(0, 2), global_position + Vector3.UP * 1.6, -2.0, randf_range(0.8, 1.2))

	match _state:
		State.SPAWNING, State.STAGGER:
			velocity.x = 0.0
			velocity.z = 0.0
		State.CHASE:
			if dist < ATTACK_RANGE and player.get("health") > 0 and _can_reach_player():
				_start_attack()
			else:
				_chase(delta, to_player)
		State.ATTACK:
			velocity.x = 0.0
			velocity.z = 0.0
			_face(to_player, delta * 8.0)
			_attack_timer += delta * _anim.speed_scale
			if not _attack_dealt and _attack_timer >= ATTACK_HIT_TIME:
				_attack_dealt = true
				if dist < ATTACK_RANGE + 0.5 and player.has_method("take_damage") and _can_reach_player():
					player.take_damage(damage, global_position)
	move_and_slide()


## 가슴 높이에서 플레이어까지 월드(레이어 1) 지오메트리가 가로막지 않는지 확인한다.
## 거리만 보면 얇은 엄폐벽 너머에서도 공격이 들어가므로 시작·타격 시점 모두 검사한다.
func _can_reach_player() -> bool:
	var from := global_position + Vector3.UP * REACH_HEIGHT
	var to := player.global_position + Vector3.UP * REACH_HEIGHT
	var q := PhysicsRayQueryParameters3D.create(from, to, 1, [get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _start_attack() -> void:
	_state = State.ATTACK
	_attack_timer = 0.0
	_attack_dealt = false
	_anim.speed_scale = 1.6
	_anim.play("ATK" if randf() < 0.6 else "ATK_HEAD", 0.15)
	Sfx.play_3d(get_tree(), "zombie_attack", global_position + Vector3.UP * 1.6, 0.0, randf_range(0.9, 1.2))


func _chase(delta: float, to_player: Vector3) -> void:
	_repath_timer -= delta
	if _repath_timer <= 0.0:
		_repath_timer = 0.3
		_agent.target_position = player.global_position
	var dir := to_player.normalized()
	if not _agent.is_navigation_finished():
		var nxt := _agent.get_next_path_position() - global_position
		nxt.y = 0.0
		if nxt.length() > 0.05:
			dir = nxt.normalized()
	velocity.x = dir.x * move_speed
	velocity.z = dir.z * move_speed
	_face(dir, delta * 6.0)


func _face(dir: Vector3, weight: float) -> void:
	if dir.length_squared() < 0.0001:
		return
	var target_yaw := atan2(dir.x, dir.z)
	rotation.y = lerp_angle(rotation.y, target_yaw, clampf(weight, 0.0, 1.0))


func is_dead() -> bool:
	return _state == State.DEAD
