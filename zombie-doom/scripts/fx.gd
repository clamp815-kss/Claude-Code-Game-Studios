class_name Fx
extends RefCounted
## 시각 효과 팩토리: 피 튀김, 탄착 스파크, 바닥 혈흔/탄흔 데칼, 머즐 플래시 텍스처.

static var _radial: GradientTexture2D
static var _blood_mat: StandardMaterial3D
static var _spark_mat: StandardMaterial3D
static var _dust_mat: StandardMaterial3D
static var _blood_decal: GradientTexture2D
static var _hole_decal: GradientTexture2D


static func radial_texture() -> GradientTexture2D:
	if _radial == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.25, Color(1, 0.9, 0.7, 0.85))
		_radial = GradientTexture2D.new()
		_radial.gradient = g
		_radial.fill = GradientTexture2D.FILL_RADIAL
		_radial.fill_from = Vector2(0.5, 0.5)
		_radial.fill_to = Vector2(1.0, 0.5)
		_radial.width = 128
		_radial.height = 128
	return _radial


static func _particle_mat(color: Color, emission: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = radial_texture()
	m.albedo_color = color
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if emission > 0.0 else BaseMaterial3D.SHADING_MODE_PER_PIXEL
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emission
	return m


static func _burst(tree: SceneTree, pos: Vector3, normal: Vector3, mat: Material, amount: int,
		speed: float, size: float, life: float, gravity: float, spread: float) -> void:
	var p := CPUParticles3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	quad.material = mat
	p.mesh = quad
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = amount
	p.lifetime = life
	p.direction = normal
	p.spread = spread
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, -gravity, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.4
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(1, 0.2))
	p.scale_amount_curve = curve
	tree.current_scene.add_child(p)
	p.global_position = pos
	p.emitting = true
	tree.create_timer(life + 0.3).timeout.connect(p.queue_free)


static func blood(tree: SceneTree, pos: Vector3, dir: Vector3, heavy := false) -> void:
	if _blood_mat == null:
		_blood_mat = _particle_mat(Color(0.32, 0.02, 0.01, 0.95), 0.0)
		_blood_mat.roughness = 0.2
	_burst(tree, pos, dir, _blood_mat, 40 if heavy else 18, 4.5 if heavy else 3.0, 0.09, 0.7, 9.8, 35.0)


static func sparks(tree: SceneTree, pos: Vector3, normal: Vector3) -> void:
	if _spark_mat == null:
		_spark_mat = _particle_mat(Color(1.0, 0.65, 0.25), 6.0)
		_dust_mat = _particle_mat(Color(0.45, 0.42, 0.38, 0.5), 0.0)
	_burst(tree, pos, normal, _spark_mat, 10, 6.0, 0.03, 0.25, 9.8, 50.0)
	_burst(tree, pos, normal, _dust_mat, 6, 1.2, 0.22, 0.9, 0.5, 30.0)


static func _decal_tex(core: Color, edge: Color) -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, core)
	g.set_color(1, Color(edge.r, edge.g, edge.b, 0.0))
	g.add_point(0.55, edge)
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 128
	t.height = 128
	return t


## 표면에 데칼을 붙인다. normal 방향으로 투영된다.
static func decal(tree: SceneTree, pos: Vector3, normal: Vector3, is_blood: bool, size: float) -> void:
	if _blood_decal == null:
		_blood_decal = _decal_tex(Color(0.22, 0.0, 0.0, 0.95), Color(0.3, 0.02, 0.01, 0.7))
		_hole_decal = _decal_tex(Color(0.02, 0.02, 0.02, 1.0), Color(0.1, 0.09, 0.08, 0.5))
	var d := Decal.new()
	d.texture_albedo = _blood_decal if is_blood else _hole_decal
	d.size = Vector3(size, 0.3, size)
	d.cull_mask = 1
	tree.current_scene.add_child(d)
	d.global_position = pos
	var up := normal.normalized()
	var ref := Vector3.FORWARD if absf(up.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT
	var x := ref.cross(up).normalized()
	d.global_basis = Basis(x, up, x.cross(up)).rotated(up, randf() * TAU)
	# 오래된 데칼은 정리 (성능)
	tree.create_timer(45.0 if is_blood else 20.0).timeout.connect(d.queue_free)
