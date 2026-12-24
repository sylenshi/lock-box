extends Node
## 性能优化（2026-12-23）：运行时把房间里静止、不参与交互高亮、不被脚本改材质/显隐的静态网格，
## 按「同一父节点 + 同一材质 + 相同渲染属性」合并成少量 MeshInstance3D。
## 原节点保留在原位（名字、碰撞体、交互绑定都不变），只把原 MeshInstance3D 自身的可见性关掉
## （visibility_parent 机制不影响子节点，所以挂在它下面的 StaticBody3D 碰撞保持有效）。
## 不处理：可交互高亮涉及的网格、会被脚本改材质或显隐的网格（灯管、指示灯、荧光标记、钥匙、门禁卡、挂锁等）、
## 带骨骼的人物/手臂、A12 荧光标记及其光晕。

var merged_groups := 0
var hidden_sources := 0
var created := 0


func _ready() -> void:
	# 等主场景 _ready 完成（关卡实例化、交互绑定、材质覆写都已做完）
	call_deferred("_run")


func _run() -> void:
	var main := get_tree().current_scene
	if main == null:
		return
	var level: Node = main.get("level")
	if level == null:
		return
	merge_level(main, level)
	if "--perfstats" in OS.get_cmdline_user_args():
		print("[MERGE] groups=", merged_groups, " hidden_sources=", hidden_sources, " created=", created)


func merge_level(main: Node, level: Node) -> void:
	var excl := {}
	var inter = main.get("interactables")
	if inter is Dictionary:
		for k in inter:
			var b = inter[k]
			for m in b.get("highlight_meshes"):
				excl[m] = true
	for nm in ["A09_DutyLog_Pages", "A01_CeilingLamp_Tube", "A15_CorridorLamp_Tube", "EMERG_Light_Lens",
			"D15_AlarmBeacon_Lens", "A03_CardReader_LED", "A04_PowerBox_LED", "D01_CRT_Screen", "D01_CRT_PowerLED"]:
		var n := level.find_child(nm, true, false)
		if n:
			excl[n] = true
	for m in level.find_children("A12_*", "", true, false):
		excl[m] = true
	for prop in ["padlock_meshes", "key_nodes", "card_nodes", "fluorescent_meshes"]:
		var arr = main.get(prop)
		if arr is Array:
			for n in arr:
				excl[n] = true

	# 收集候选：(父节点, 材质, 渲染属性) -> [{mi, surf}]
	var groups := {}
	var order := []
	for m in level.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if excl.has(mi) or mi.skin != null or mi.mesh == null:
			continue
		if not (mi.mesh is ArrayMesh):
			continue
		if mi.mesh.get_blend_shape_count() > 0:
			continue
		if mi.material_override != null or mi.material_overlay != null:
			continue
		if not mi.visible:
			continue
		var parent := mi.get_parent() as Node3D
		if parent == null:
			continue
		var ok := true
		for s in mi.mesh.get_surface_count():
			if mi.mesh.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
				ok = false
		if not ok:
			continue
		for s in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(s)
			var key := "%d|%d|%d|%d|%d|%d" % [parent.get_instance_id(), mat.get_instance_id() if mat else 0,
				mi.cast_shadow, mi.layers, mi.gi_mode, mi.transparency_mode if "transparency_mode" in mi else 0]
			if not groups.has(key):
				groups[key] = {"parent": parent, "mat": mat, "src": mi, "items": []}
				order.append(key)
			groups[key]["items"].append([mi, s])

	var to_hide := {}
	for key in order:
		var g: Dictionary = groups[key]
		var items: Array = g["items"]
		var distinct := {}
		for it in items:
			distinct[it[0]] = true
		var has_multi := false
		for it in items:
			if (it[0] as MeshInstance3D).mesh.get_surface_count() > 1:
				has_multi = true
		# 多表面网格只要有一个表面被合并就会整体隐藏，所以它的单独表面也要复制出来
		if distinct.size() < 2 and not has_multi:
			continue
		var parent: Node3D = g["parent"]
		var inv := parent.global_transform.affine_inverse()
		var verts := PackedVector3Array()
		var norms := PackedVector3Array()
		var tans := PackedFloat32Array()
		var cols := PackedColorArray()
		var uvs := PackedVector2Array()
		var idx := PackedInt32Array()
		var any_color := false
		for it in items:
			var mi: MeshInstance3D = it[0]
			var s: int = it[1]
			var arrays: Array = mi.mesh.surface_get_arrays(s)
			var xf := inv * mi.global_transform
			var nb := xf.basis.inverse().transposed()
			var flip := xf.basis.determinant() < 0.0
			var base := verts.size()
			var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var n: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
			var t: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT] if arrays[Mesh.ARRAY_TANGENT] != null else PackedFloat32Array()
			var c: PackedColorArray = arrays[Mesh.ARRAY_COLOR] if arrays[Mesh.ARRAY_COLOR] != null else PackedColorArray()
			var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV] if arrays[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
			for i in v.size():
				verts.append(xf * v[i])
				var nn := (nb * n[i]).normalized() if n.size() == v.size() else Vector3.UP
				norms.append(nn)
				if t.size() == v.size() * 4:
					var tv := (xf.basis * Vector3(t[i * 4], t[i * 4 + 1], t[i * 4 + 2])).normalized()
					tans.append(tv.x); tans.append(tv.y); tans.append(tv.z)
					tans.append(-t[i * 4 + 3] if flip else t[i * 4 + 3])
				else:
					tans.append(1.0); tans.append(0.0); tans.append(0.0); tans.append(1.0)
				if c.size() == v.size():
					cols.append(c[i]); any_color = true
				else:
					cols.append(Color.WHITE)
				uvs.append(uv[i] if uv.size() == v.size() else Vector2.ZERO)
			var ind: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			if ind.size() > 0:
				var j := 0
				while j + 2 < ind.size():
					if flip:
						idx.append(base + ind[j]); idx.append(base + ind[j + 2]); idx.append(base + ind[j + 1])
					else:
						idx.append(base + ind[j]); idx.append(base + ind[j + 1]); idx.append(base + ind[j + 2])
					j += 3
			else:
				var j := 0
				while j + 2 < v.size():
					if flip:
						idx.append(base + j); idx.append(base + j + 2); idx.append(base + j + 1)
					else:
						idx.append(base + j); idx.append(base + j + 1); idx.append(base + j + 2)
					j += 3
		var out := []
		out.resize(Mesh.ARRAY_MAX)
		out[Mesh.ARRAY_VERTEX] = verts
		out[Mesh.ARRAY_NORMAL] = norms
		out[Mesh.ARRAY_TANGENT] = tans
		if any_color:
			out[Mesh.ARRAY_COLOR] = cols
		out[Mesh.ARRAY_TEX_UV] = uvs
		out[Mesh.ARRAY_INDEX] = idx
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
		am.surface_set_material(0, g["mat"])
		var src: MeshInstance3D = g["src"]
		var merged := MeshInstance3D.new()
		merged.name = "Merged_%d" % created
		merged.mesh = am
		merged.cast_shadow = src.cast_shadow
		merged.layers = src.layers
		merged.gi_mode = src.gi_mode
		parent.add_child(merged)
		created += 1
		merged_groups += 1
		for it in items:
			to_hide[it[0]] = true
	for mi in to_hide:
		(mi as MeshInstance3D).visible = false
		hidden_sources += 1
