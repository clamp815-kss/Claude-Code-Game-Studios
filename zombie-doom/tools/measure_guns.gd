extends SceneTree
## 개발용: 총기 모델의 크기/노드 구조 출력.  godot --headless --path . -s tools/measure_guns.gd
func _init() -> void:
	for f in DirAccess.get_files_at("res://assets/quaternius_guns"):
		if not f.ends_with(".fbx"):
			continue
		var inst: Node3D = load("res://assets/quaternius_guns/" + f).instantiate()
		print(f, " aabb=", _aabb(inst, Transform3D.IDENTITY))
		for m in inst.find_children("*", "MeshInstance3D", true, false):
			var mi := m as MeshInstance3D
			var mats := []
			for s in mi.mesh.get_surface_count():
				var mat := mi.mesh.surface_get_material(s)
				mats.append(mat.resource_name if mat else "none")
			print("   ", mi.name, " surfaces=", mats)
		inst.free()
	quit()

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
