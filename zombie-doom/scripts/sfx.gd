class_name Sfx
extends RefCounted
## 효과음 재생 헬퍼. 일회성 플레이어 노드를 만들고 재생이 끝나면 스스로 제거한다.

const STREAMS := {
	"pistol_shot": preload("res://audio/pistol_shot.wav"),
	"rifle_shot": preload("res://audio/rifle_shot.wav"),
	"bolt_cycle": preload("res://audio/bolt_cycle.wav"),
	"revolver_shot": preload("res://audio/revolver_shot.wav"),
	"shotgun_shot": preload("res://audio/shotgun_shot.wav"),
	"shotgun_pump": preload("res://audio/shotgun_pump.wav"),
	"smg_shot": preload("res://audio/smg_shot.wav"),
	"ar_shot": preload("res://audio/ar_shot.wav"),
	"reload": preload("res://audio/reload.wav"),
	"dry_fire": preload("res://audio/dry_fire.wav"),
	"zombie_groan_0": preload("res://audio/zombie_groan_0.wav"),
	"zombie_groan_1": preload("res://audio/zombie_groan_1.wav"),
	"zombie_groan_2": preload("res://audio/zombie_groan_2.wav"),
	"zombie_attack": preload("res://audio/zombie_attack.wav"),
	"zombie_death": preload("res://audio/zombie_death.wav"),
	"flesh_hit": preload("res://audio/flesh_hit.wav"),
	"player_hurt": preload("res://audio/player_hurt.wav"),
	"pickup": preload("res://audio/pickup.wav"),
}


static func play_2d(tree: SceneTree, sound: String, volume_db := 0.0, pitch := 1.0) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = STREAMS[sound]
	p.volume_db = volume_db
	p.pitch_scale = pitch
	tree.current_scene.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


static func play_3d(tree: SceneTree, sound: String, pos: Vector3, volume_db := 0.0, pitch := 1.0) -> void:
	var p := AudioStreamPlayer3D.new()
	p.stream = STREAMS[sound]
	p.volume_db = volume_db
	p.pitch_scale = pitch
	p.unit_size = 6.0
	p.max_distance = 60.0
	tree.current_scene.add_child(p)
	p.global_position = pos
	p.finished.connect(p.queue_free)
	p.play()
