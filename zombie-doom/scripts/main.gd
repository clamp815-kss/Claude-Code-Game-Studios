extends Node3D
## 게임 루트: 폐허 도시 구역 맵을 코드로 구성하고(PBR 텍스처 + 실사 소품),
## 조명/안개/HDRI 환경, 내비게이션 베이크, 웨이브 스폰, 게임 상태를 관리한다.

const TEX := "res://assets/polyhaven/textures/%s/%s.jpg"
const MODELS := "res://assets/polyhaven/models/%s/%s_1k.gltf"
const HDRI := "res://assets/polyhaven/hdri/kloppenheim_02_puresky.hdr"
const HALF := 32.0   # 아레나 반경(m)

var player: Player
var hud: Hud
var _nav: NavigationRegion3D
var _mats := {}
var _flicker_lights: Array[OmniLight3D] = []
var _spawn_points: Array[Vector3] = []
var _supply_points: Array[Vector3] = []
var half := HALF
## 미니맵용 데이터: 지형 윤곽(월드 XZ 다각형)과 광원 위치
var map_shapes: Array = []
var map_lights: Array = []

var _playing := false
var _wave := 0
var _to_spawn := 0
var _alive := 0
var _max_alive := 8
var _spawn_timer := 0.0
var _intermission := -1.0
var _kills := 0
var _score := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	randomize()
	_build_environment()
	_nav = NavigationRegion3D.new()
	add_child(_nav)
	_build_level()
	_bake_navigation()

	player = Player.new()
	player.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(player)
	player.global_position = Vector3(0, 0.1, 3)

	hud = Hud.new()
	hud.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(hud)
	player.health_changed.connect(hud.set_health)
	player.ammo_changed.connect(hud.set_ammo)
	player.hit_confirmed.connect(hud.hitmarker)
	player.damaged.connect(func(_d): hud.flash_damage())
	player.died.connect(_on_player_died)
	hud.start_requested.connect(_on_start)
	hud.setup(self)
	player.weapon_switched.connect(hud.show_weapon_slots)
	hud.restart_requested.connect(_restart)
	player._emit_ammo()

	for p in _supply_points.slice(0, 3):
		_spawn_pickup(p, Pickup.Kind.AMMO if p != _supply_points[2] else Pickup.Kind.HEALTH)

	var amb := AudioStreamPlayer.new()
	var wind: AudioStreamWAV = load("res://audio/ambient_wind.wav")
	wind.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wind.loop_end = int(wind.get_length() * wind.mix_rate)
	amb.stream = wind
	amb.volume_db = -14.0
	amb.autoplay = true
	add_child(amb)


# ------------------------------------------------------------------ 환경/조명

func _build_environment() -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var pano := PanoramaSkyMaterial.new()
	pano.panorama = load(HDRI)
	pano.energy_multiplier = 0.3
	sky.sky_material = pano
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.85
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.1
	# 웹(Compatibility 렌더러)은 SSAO/SSIL/SSR/볼류메트릭 안개를 지원하지 않는다.
	var full := RenderingServer.get_current_rendering_method() == "forward_plus"
	env.ssao_enabled = full
	env.ssao_radius = 1.4
	env.ssao_intensity = 2.2
	env.ssil_enabled = full
	env.ssr_enabled = full
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.06
	env.glow_hdr_threshold = 0.9
	env.fog_enabled = true
	env.fog_light_color = Color(0.13, 0.15, 0.2)
	env.fog_density = 0.018 if full else 0.032   # 볼류메트릭 안개가 없으면 일반 안개를 진하게
	env.fog_sky_affect = 0.6
	env.volumetric_fog_enabled = full
	env.volumetric_fog_density = 0.03
	env.volumetric_fog_albedo = Color(0.7, 0.72, 0.78)
	env.volumetric_fog_length = 80.0
	env.volumetric_fog_anisotropy = 0.5
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.12
	env.adjustment_saturation = 0.82
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-38, 35, 0)
	moon.light_color = Color(0.58, 0.68, 0.95)
	moon.light_energy = 0.6
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 90.0
	moon.light_volumetric_fog_energy = 0.4
	add_child(moon)


func _pbr(tex_id: String, uv_scale: float) -> StandardMaterial3D:
	var key := "%s@%f" % [tex_id, uv_scale]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(TEX % [tex_id, "albedo"])
	m.normal_enabled = true
	m.normal_texture = load(TEX % [tex_id, "normal"])
	m.normal_scale = 1.3
	var arm: Texture2D = load(TEX % [tex_id, "arm"])
	m.ao_enabled = true
	m.ao_texture = arm
	m.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	m.roughness_texture = arm
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	m.metallic_texture = arm
	m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	m.metallic = 1.0
	m.roughness = 1.0
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * uv_scale
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_mats[key] = m
	return m


# ------------------------------------------------------------------ 레벨

func _build_level() -> void:
	var asphalt := _pbr("worn_asphalt", 0.22)
	var brick := _pbr("dark_brick_wall", 0.3)
	var concrete := _pbr("concrete_wall_008", 0.25).duplicate()
	concrete.albedo_color = Color(0.5, 0.48, 0.45)  # 밝은 원본 텍스처를 낡은 톤으로
	var rust := _pbr("rusty_metal_sheet", 0.35)
	var slab := _pbr("damaged_concrete_floor", 0.25)

	# 바닥
	_box(Vector3(140, 1, 140), Vector3(0, -0.5, 0), asphalt)
	# 외곽 벽
	for s in [-1.0, 1.0]:
		_box(Vector3(HALF * 2 + 2, 7, 1), Vector3(0, 3.5, s * (HALF + 0.5)), brick)
		_box(Vector3(1, 7, HALF * 2 + 2), Vector3(s * (HALF + 0.5), 3.5, 0), brick)
	# 건물 블록 (모서리)
	_box(Vector3(10, 9, 10), Vector3(-22, 4.5, -22), concrete)
	_box(Vector3(11, 6, 8), Vector3(21, 3, -23), concrete)
	_box(Vector3(8, 7.5, 11), Vector3(-23, 3.75, 21), concrete)
	_box(Vector3(10, 11, 10), Vector3(22, 5.5, 22), concrete)
	# 콘크리트 슬래브 위 단상 (중앙)
	_box(Vector3(7, 0.4, 7), Vector3(0, 0.2, -1), slab)
	# 엄폐용 벽
	_box(Vector3(9, 2.6, 0.8), Vector3(-2, 1.3, -12), brick)
	_box(Vector3(9, 2.6, 0.8), Vector3(3, 1.3, 12), brick)
	_box(Vector3(0.8, 2.6, 7), Vector3(-12, 1.3, -1), brick)
	_box(Vector3(0.8, 2.6, 7), Vector3(12, 1.3, 2), brick)
	_box(Vector3(5, 3.2, 0.8), Vector3(-16, 1.6, 11), brick, 25)
	_box(Vector3(5, 3.2, 0.8), Vector3(16, 1.6, -9), brick, -30)
	# 녹슨 컨테이너
	_box(Vector3(2.5, 2.7, 6.2), Vector3(-7, 1.35, -24), rust, 90)
	_box(Vector3(2.5, 2.7, 6.2), Vector3(9, 1.35, 25), rust, 80)
	_box(Vector3(2.5, 2.7, 6.2), Vector3(27, 1.35, 1), rust, 8)
	_box(Vector3(2.5, 2.7, 6.2), Vector3(-27, 1.35, -4), rust, -5)
	_box(Vector3(2.5, 2.7, 6.2), Vector3(-27, 4.05, -4), rust, 3)

	# 실사 소품 (Poly Haven)
	_prop("covered_car", Vector3(5, 0, -5), 35)
	_prop("covered_car", Vector3(-15, 0, 4), -75)
	_prop("covered_car", Vector3(6, 0, 18), 100)
	for b in [[Vector3(-3, 0, 5), 0], [Vector3(-0.9, 0, 6.2), 30], [Vector3(14, 0, 9), 90], [Vector3(-9, 0, 16), 15],
			[Vector3(7, 0, -16), -20], [Vector3(-20, 0, -9), 60]]:
		_prop("concrete_road_barrier", b[0], b[1], 1.3)
	for p in [Vector3(-4, 0, -14), Vector3(-5, 0, -14.6), Vector3(17, 0, 14), Vector3(-18, 0, -14), Vector3(10, 0, -27), Vector3(28, 0, 10)]:
		_prop("Barrel_01", p, randf() * 360)
	for p in [Vector3(9, 0, -12), Vector3(-25, 0, 9), Vector3(14, 0, 27)]:
		_prop("metal_trash_can", p, randf_range(-20, 20))
	for c in [[Vector3(3, 0.4, -3), 20, 1.5], [Vector3(-1.5, 0.4, 1), -10, 1.5], [Vector3(-11, 0, -18), 45, 1.6], [Vector3(25, 0, -14), 0, 1.6]]:
		_prop("wooden_crate_01", c[0], c[1], c[2])
	_prop("old_military_crate", Vector3(-10, 0, 25), 10)
	_prop("old_military_crate", Vector3(19, 0, 6), -40)
	_prop("dead_tree_trunk", Vector3(-6, 0, 22), 30, 1.4)
	_prop("dead_tree_trunk", Vector3(24, 0, -4), 120, 1.2)
	for p in [Vector3(-14, 0, -6), Vector3(10, 0, 8), Vector3(-26, 0, 27), Vector3(1, 0, -27)]:
		_prop("old_tyre", p + Vector3(0, 0.08, 0), 0, 1.0, false, Vector3(90, randf() * 360, 0))
	for p in [Vector3(-13, 0, 9.5), Vector3(-12.3, 0, 9), Vector3(20, 0, 15), Vector3(-5, 0, -26), Vector3(26, 0, -20)]:
		_prop("trashbag", p, randf() * 360, 1.0, false)
	for p in [Vector3(4, 0, -4), Vector3(-19, 0, -18), Vector3(17, 0, -20)]:
		_prop("metal_jerrycan", p, randf() * 360, 1.0, false)

	# 가로등 (나트륨 등 + 일부 깜빡임)
	var lamps := [Vector3(-10, 0, -7), Vector3(10, 0, -7), Vector3(-10, 0, 7), Vector3(10, 0, 7),
		Vector3(0, 0, -20), Vector3(0, 0, 21), Vector3(-29, 0, 13), Vector3(29, 0, -12)]
	for i in lamps.size():
		_prop("street_lamp_01", lamps[i], 0, 1.0, true)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.6, 0.28)
		l.light_energy = 3.2
		l.omni_range = 15.0
		l.omni_attenuation = 1.4
		l.shadow_enabled = i < 6
		l.light_volumetric_fog_energy = 1.4
		l.position = lamps[i] + Vector3(0, 3.55, 0)
		map_lights.append({"pos": lamps[i], "fire": false})
		add_child(l)
		if i % 3 == 1:
			_flicker_lights.append(l)

	# 불타는 드럼통
	for p in [Vector3(-6, 0, -9), Vector3(15, 0, 18), Vector3(-21, 0, 1)]:
		_fire_barrel(p)

	# 바닥 혈흔 장식
	for i in 18:
		var p := Vector3(randf_range(-HALF + 3, HALF - 3), 0.05, randf_range(-HALF + 3, HALF - 3))
		_deco_blood(p)

	# 스폰 지점(외곽 근처)과 보급 지점
	# 건물/컨테이너와 겹치지 않는 외곽의 빈 공간만 사용 (겹치면 좀비가 갇힌다)
	_spawn_points = [Vector3(0, 0, -29), Vector3(-12, 0, -29), Vector3(12, 0, -29), Vector3(29, 0, -29),
		Vector3(-29, 0, -29), Vector3(0, 0, 29), Vector3(-12, 0, 29), Vector3(14, 0, 29), Vector3(29, 0, 29),
		Vector3(-29, 0, 29), Vector3(-29, 0, 6), Vector3(-29, 0, -12), Vector3(29, 0, 8), Vector3(29, 0, -9)]
	_supply_points = [Vector3(-8, 0, 3), Vector3(8, 0, -2), Vector3(0, 0, 14), Vector3(-15, 0, -12),
		Vector3(16, 0, 12), Vector3(3, 0, -22), Vector3(-22, 0, 14), Vector3(22, 0, -5)]


func _box(size: Vector3, pos: Vector3, mat: Material, rot_y := 0.0) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = mat
	body.add_child(mi)
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	_nav.add_child(body)
	body.position = pos
	body.rotation_degrees.y = rot_y
	if size.x < 100.0:
		var tex := (mat as BaseMaterial3D).albedo_texture.resource_path
		var kind := "wall"
		if "rusty" in tex: kind = "container"
		elif "concrete_wall" in tex: kind = "building"
		elif "floor" in tex: kind = "slab"
		_add_footprint(pos, Vector2(size.x, size.z), Vector2.ZERO, rot_y, kind)
	return body


func _prop(id: String, pos: Vector3, rot_y := 0.0, scale := 1.0, collide := true, rot := Vector3.INF) -> Node3D:
	var inst: Node3D = load(MODELS % [id, id]).instantiate()
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.add_child(inst)
	inst.scale = Vector3.ONE * scale
	if rot != Vector3.INF:
		inst.rotation_degrees = rot
	if collide:
		var aabb := _aabb(inst, inst.transform)
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = aabb.size.max(Vector3.ONE * 0.1)
		cs.shape = shape
		cs.position = aabb.get_center()
		body.add_child(cs)
		var c := aabb.get_center()
		_add_footprint(pos, Vector2(aabb.size.x, aabb.size.z), Vector2(c.x, c.z), rot_y, "prop")
		_nav.add_child(body)
	else:
		add_child(body)
	body.position = pos
	body.rotation_degrees.y = rot_y
	return body


## 회전된 사각형 바닥 윤곽을 미니맵 데이터에 추가
func _add_footprint(pos: Vector3, size: Vector2, local_center: Vector2, rot_y_deg: float, kind: String) -> void:
	var poly := PackedVector2Array()
	var a := -deg_to_rad(rot_y_deg)   # Y축 회전은 XZ 평면에서 반대 방향
	for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var local: Vector2 = local_center + corner * size * 0.5
		poly.append(Vector2(pos.x, pos.z) + local.rotated(a))
	map_shapes.append({"poly": poly, "kind": kind})


func _aabb(n: Node, xf: Transform3D) -> AABB:
	var out := AABB()
	var first := true
	if n is MeshInstance3D:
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


func _fire_barrel(pos: Vector3) -> void:
	_prop("Barrel_01", pos, randf() * 360)
	var fire := GPUParticles3D.new()
	fire.amount = 48
	fire.lifetime = 0.9
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.2
	pm.direction = Vector3.UP
	pm.spread = 12.0
	pm.initial_velocity_min = 0.8
	pm.initial_velocity_max = 1.6
	pm.gravity = Vector3(0, 0.6, 0)
	pm.scale_min = 0.6
	pm.scale_max = 1.2
	var sc := Curve.new()
	sc.add_point(Vector2(0, 0.6))
	sc.add_point(Vector2(0.3, 1.0))
	sc.add_point(Vector2(1, 0.0))
	var sct := CurveTexture.new()
	sct.curve = sc
	pm.scale_curve = sct
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.85, 0.4, 1.0))
	g.set_color(1, Color(0.6, 0.1, 0.02, 0.0))
	g.add_point(0.4, Color(1.0, 0.45, 0.1, 0.9))
	var gt := GradientTexture1D.new()
	gt.gradient = g
	pm.color_ramp = gt
	fire.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.55, 0.55)
	var fm := StandardMaterial3D.new()
	fm.albedo_texture = Fx.radial_texture()
	fm.vertex_color_use_as_albedo = true
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	q.material = fm
	fire.draw_pass_1 = q
	add_child(fire)
	fire.position = pos + Vector3(0, 0.9, 0)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.5, 0.18)
	l.light_energy = 2.5
	l.omni_range = 9.0
	l.shadow_enabled = true
	l.light_volumetric_fog_energy = 2.0
	l.position = pos + Vector3(0, 1.4, 0)
	map_lights.append({"pos": pos, "fire": true})
	add_child(l)
	_flicker_lights.append(l)
	l.set_meta("fire", true)


func _deco_blood(p: Vector3) -> void:
	var d := Decal.new()
	var t := Fx.radial_texture()
	d.texture_albedo = t
	d.modulate = Color(0.25, 0.01, 0.0, 0.85)
	var s := randf_range(1.0, 3.0)
	d.size = Vector3(s, 0.5, s * randf_range(0.6, 1.4))
	d.cull_mask = 1
	add_child(d)
	d.position = p
	d.rotation.y = randf() * TAU


func _bake_navigation() -> void:
	var nm := NavigationMesh.new()
	nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	# 셀 크기(0.25)의 배수로 맞춰야 정밀도 경고가 나지 않는다
	nm.agent_radius = 0.5
	nm.agent_height = 2.0
	nm.agent_max_climb = 0.5
	nm.cell_size = 0.25
	nm.cell_height = 0.25
	nm.filter_baking_aabb = AABB(Vector3(-HALF - 1, -2, -HALF - 1), Vector3(HALF * 2 + 2, 14, HALF * 2 + 2))
	_nav.navigation_mesh = nm
	_nav.bake_navigation_mesh(false)


# ------------------------------------------------------------------ 게임 루프

func _process(delta: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	for l in _flicker_lights:
		if l.has_meta("fire"):
			l.light_energy = 2.2 + sin(t * 13.0 + l.position.x) * 0.35 + randf() * 0.4
		else:
			l.light_energy = 0.15 if fmod(t * 1.7 + l.position.z, 5.0) < 0.25 and randf() < 0.6 else 3.2

	if not _playing or get_tree().paused:
		return

	if _intermission >= 0.0:
		_intermission -= delta
		if _intermission < 0.0:
			_start_wave()
		return

	_spawn_timer -= delta
	if _to_spawn > 0 and _alive < _max_alive and _spawn_timer <= 0.0:
		_spawn_timer = maxf(0.35, 1.4 - _wave * 0.08)
		_spawn_zombie()
	if _to_spawn == 0 and _alive == 0:
		hud.banner("WAVE %d CLEAR" % _wave)
		_score += _wave * 250
		hud.set_score(_score, _kills)
		_drop_supplies()
		_intermission = 7.0


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and _playing and player.alive:
		if get_tree().paused:
			_resume()
		else:
			get_tree().paused = true
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			hud.show_pause()
	elif event.is_action_pressed("ui_accept") and _playing and not player.alive:
		_restart()


func _on_start() -> void:
	if not _playing:
		_playing = true
		_intermission = 2.0
	_resume()


func _resume() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	hud.hide_overlay()
	player.input_enabled = true


func _restart() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func _start_wave() -> void:
	_wave += 1
	_to_spawn = 6 + _wave * 4
	_max_alive = mini(8 + _wave * 2, 22)
	_spawn_timer = 0.5
	hud.banner("WAVE %d" % _wave)
	hud.set_wave(_wave, _to_spawn + _alive)


func _spawn_zombie() -> void:
	var candidates := _spawn_points.filter(func(p): return p.distance_to(player.global_position) > 16.0)
	if candidates.is_empty():
		candidates = _spawn_points
	var pos: Vector3 = candidates.pick_random()
	pos += Vector3(randf_range(-1.5, 1.5), 0, randf_range(-1.5, 1.5))
	var z := Zombie.new()
	z.player = player
	z.max_health = 80.0 + _wave * 15.0
	z.health = z.max_health
	z.runner = randf() < clampf((_wave - 2) * 0.12, 0.0, 0.6)
	z.move_speed = randf_range(3.6, 4.4) if z.runner else randf_range(1.3, 1.9) + _wave * 0.05
	z.damage = 12.0 + _wave
	z.position = pos
	z.rotation.y = randf() * TAU
	z.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(z)
	z.died.connect(_on_zombie_died)
	_to_spawn -= 1
	_alive += 1
	hud.set_wave(_wave, _to_spawn + _alive)


func _on_zombie_died(z: Zombie, headshot: bool) -> void:
	_alive -= 1
	_kills += 1
	_score += 100 + (50 if headshot else 0) + _wave * 10
	hud.set_score(_score, _kills)
	hud.set_wave(_wave, _to_spawn + _alive)
	if headshot:
		hud.banner("HEADSHOT")
	var r := randf()
	if r < 0.22:
		_spawn_pickup(z.global_position, Pickup.Kind.AMMO)
	elif r < 0.32:
		_spawn_pickup(z.global_position, Pickup.Kind.HEALTH)


func _drop_supplies() -> void:
	var pts := _supply_points.duplicate()
	pts.shuffle()
	_spawn_pickup(pts[0], Pickup.Kind.AMMO)
	_spawn_pickup(pts[1], Pickup.Kind.AMMO)
	_spawn_pickup(pts[2], Pickup.Kind.HEALTH)


func _spawn_pickup(pos: Vector3, kind: Pickup.Kind) -> void:
	var p := Pickup.new()
	p.kind = kind
	p.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(p)
	p.global_position = Vector3(pos.x, 0.0, pos.z)


func _on_player_died() -> void:
	get_tree().create_timer(1.6).timeout.connect(func():
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		hud.show_game_over(_wave, _kills, _score))
