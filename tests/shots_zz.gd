extends Node
func zz_tally() -> void:
	var rows: Array = []
	var cam: Camera3D = get_viewport().get_camera_3d()
	for n: Node in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		if not n.is_visible_in_tree(): continue
		var t: int = 0
		var mesh: Mesh = null
		var c: int = 1
		if n is MultiMeshInstance3D:
			mesh = n.multimesh.mesh
			c = n.multimesh.visible_instance_count if n.multimesh.visible_instance_count >= 0 else n.multimesh.instance_count
		elif n is MeshInstance3D: mesh = n.mesh
		if mesh == null: continue
		for s: int in mesh.get_surface_count():
			var a: Array = mesh.surface_get_arrays(s)
			t += (a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX] else a[Mesh.ARRAY_VERTEX].size()) / 3
		var far: float = (n.global_transform * n.get_aabb()).get_center().distance_to(cam.global_position)
		if n.visibility_range_end > 0 and far > n.visibility_range_end: continue
		if n.visibility_range_begin > 0 and far < n.visibility_range_begin: continue
		rows.append([t * c, mesh.get_surface_count(), "%s x%d %s d%d" % [str(n.get_path()).right(70), c, "S" if n.cast_shadow else "-", far], (n.global_transform * n.get_aabb()).get_center()])
	rows.sort_custom(func(a, b): return a[0] > b[0])
	print(rows.size(), " visible instances")
	var g: Dictionary = {}
	var fr: Array = [0, 0, 0, 0]
	for r: Array in rows:
		fr[0] += r[0]
		fr[1] += r[1]
		if " S " in r[2]:
			fr[2] += r[0]
			fr[3] += r[1]
	print("tris, surfaces, casting tris, casting surfaces ", fr)
	print("ui ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " visible ", get_viewport().get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME), "/", get_viewport().get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME), " shadow ", get_viewport().get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME), "/", get_viewport().get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME), " canvas ", get_viewport().get_render_info(Viewport.RENDER_INFO_TYPE_CANVAS, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
	for r: Array in rows.slice(0, 160): if cam.is_position_in_frustum(r[3]) or r[0] > 2500: print(r[0], " s", r[1], " ", r[2])
	for r: Array in rows:
		var k: String = r[2].split("/")[-2] + "/" if r[2].count("/") > 1 else r[2]
		g[k] = g.get(k, 0) + r[1]
	print(g)
