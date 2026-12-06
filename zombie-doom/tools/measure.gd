extends SceneTree
## 개발용: 임포트된 모델의 AABB와 노드 구조를 출력한다.
## 실행: godot --headless --path . -s tools/measure.gd

func _init() -> void:
	var paths := []
	var d := DirAccess.open("res://assets/polyhaven/models")
	for m in d.get_directories():
		for f in DirAccess.get_files_at("res://assets/polyhaven/models/" + m):
			if f.ends_with(".gltf"):
				paths.append("res://assets/polyhaven/models/%s/%s" % [m, f])
	paths.append("res://assets/zombie/scene.gltf")
	for p in paths:
		var inst: Node3D = load(p).instantiate()
		root.add_child(inst)
		print(p.get_file(), "  aabb=", _aabb(inst, Transform3D.IDENTITY))
		if p.ends_with("scene.gltf"):
			_dump(inst, 0)
		inst.queue_free()
	quit()

func _aabb(n: Node, xf: Transform3D) -> AABB:
	var out := AABB()
	var first := true
	if n is Node3D:
		xf = xf * (n as Node3D).transform
	if n is MeshInstance3D:
		out = xf * (n as MeshInstance3D).get_aabb()
		first = false
	for c in n.get_children():
		var a := _aabb(c, xf)
		if a.size == Vector3.ZERO:
			continue
		out = a if first else out.merge(a)
		first = false
	return out

func _dump(n: Node, depth: int) -> void:
	if depth > 6:
		return
	var extra := ""
	if n is AnimationPlayer:
		extra = str((n as AnimationPlayer).get_animation_list())
		for a in (n as AnimationPlayer).get_animation_list():
			extra += " %s=%.2fs" % [a, (n as AnimationPlayer).get_animation(a).length]
	if n is Node3D and depth < 4:
		extra += " scale=%s" % (n as Node3D).scale
	print("  ".repeat(depth), n.name, " <", n.get_class(), "> ", extra)
	if n is Skeleton3D:
		return
	for c in n.get_children():
		_dump(c, depth + 1)
