class_name Pickup
extends Area3D
## 탄약 상자 / 구급 상자. 회전하며 떠 있고 플레이어가 닿으면 획득.

enum Kind { AMMO, HEALTH }

const SCENES := {
	Kind.AMMO: "res://assets/polyhaven/models/ammo_box/ammo_box_1k.gltf",
	Kind.HEALTH: "res://assets/polyhaven/models/medical_box/medical_box_1k.gltf",
}

var kind := Kind.AMMO
var _model: Node3D
var _t := 0.0


func _ready() -> void:
	collision_layer = 8
	collision_mask = 2
	monitoring = true
	var cs := CollisionShape3D.new()
	var sp := SphereShape3D.new()
	sp.radius = 0.9
	cs.shape = sp
	cs.position.y = 0.5
	add_child(cs)

	_model = load(SCENES[kind]).instantiate()
	_model.scale = Vector3.ONE * (2.2 if kind == Kind.AMMO else 1.4)
	add_child(_model)

	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.8, 0.3) if kind == Kind.AMMO else Color(0.4, 1.0, 0.5)
	light.light_energy = 1.2
	light.omni_range = 2.5
	light.position.y = 0.6
	add_child(light)
	body_entered.connect(_on_body)
	_t = randf() * TAU


func _process(delta: float) -> void:
	_t += delta
	_model.rotation.y += delta * 1.5
	_model.position.y = 0.35 + sin(_t * 2.5) * 0.08


func _on_body(body: Node3D) -> void:
	if not body is Player:
		return
	var p := body as Player
	if kind == Kind.HEALTH:
		if not p.heal(35.0):
			return
	else:
		p.add_ammo()
	Sfx.play_2d(get_tree(), "pickup", -4.0, 1.0 if kind == Kind.AMMO else 1.3)
	queue_free()
