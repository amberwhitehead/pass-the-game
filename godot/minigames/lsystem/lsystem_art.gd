extends RefCounted
## Draws a turtle result as a 3D plant for the loom and the room's cabinet: stems as
## tapered cylinders, a leaf at every branch tip, pods on some tips. The ghost target
## uses the same silhouette in translucent gold with small buds instead of leaves.

const FIT_HEIGHT := 2.0

static var _leaf_cache: ArrayMesh


static func build(result: Dictionary, stem_mat: Material, leaf_mat: Material, pod_mat: Material,
		ghost := false, thickness := 0.018, fit_override := 0.0, center_override := NAN) -> Node3D:
	var root := Node3D.new()
	root.name = "LSystemPlant"
	var height := maxf(float(result.height), 0.001)
	var fit := fit_override if fit_override > 0.0 else FIT_HEIGHT / height
	var center := (float(result.min_x) + float(result.max_x)) / 2.0 if is_nan(center_override) else center_override
	var floor := float(result.get("min_y", 0.0))
	var leaf_mesh := _leaf_mesh()
	var stem_mesh := _stem_mesh(thickness)
	var pod_mesh: SphereMesh = null
	if not ghost:
		pod_mesh = SphereMesh.new()
		pod_mesh.radius = 0.020
		pod_mesh.height = 0.070
		pod_mesh.radial_segments = 8
		pod_mesh.rings = 4
	var bud_mesh: SphereMesh = null
	if ghost:
		bud_mesh = SphereMesh.new()
		bud_mesh.radius = 0.024
		bud_mesh.height = 0.048
		bud_mesh.radial_segments = 6
		bud_mesh.rings = 4
	for segment: Array in result.segments:
		var a: Vector2 = segment[0]
		var b: Vector2 = segment[1]
		_stem(root, _map(a, center, fit, floor), _map(b, center, fit, floor), stem_mesh, stem_mat)
	if ghost:
		for tip: Vector2 in result.tips:
			var bud := MeshInstance3D.new()
			bud.mesh = bud_mesh
			bud.material_override = stem_mat
			bud.position = _map(tip, center, fit, floor) + Vector3(0, 0, 0.03)
			root.add_child(bud)
	else:
		var index := 0
		for tip: Vector2 in result.tips:
			var at := _map(tip, center, fit, floor)
			for side: float in [-1.0, 1.0]:
				var leaf := MeshInstance3D.new()
				leaf.mesh = leaf_mesh
				leaf.material_override = leaf_mat
				leaf.position = at + Vector3(side * 0.035, 0.02, 0.02)
				leaf.rotation = Vector3(-0.25, side * 0.35, side * 0.55 + float(index % 3) * 0.15)
				leaf.scale = Vector3.ONE * 1.5
				root.add_child(leaf)
			if index % 5 == 0:
				var pod := MeshInstance3D.new()
				pod.mesh = pod_mesh
				pod.material_override = pod_mat
				pod.position = at + Vector3(0.02, -0.03, 0.04)
				pod.rotation = Vector3(0.2, 0.3, 0.35)
				root.add_child(pod)
			index += 1
	return root


static func _map(point: Vector2, center: float, fit: float, floor: float) -> Vector3:
	return Vector3((point.x - center) * fit, (point.y - floor) * fit, 0.0)


static func _stem_mesh(radius: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius * 0.72
	mesh.bottom_radius = radius
	mesh.height = 1.0
	mesh.radial_segments = 6
	return mesh


static func _stem(parent: Node3D, a: Vector3, b: Vector3, mesh: CylinderMesh, mat: Material) -> void:
	var length := a.distance_to(b)
	if length < 0.001:
		return
	var view := MeshInstance3D.new()
	view.mesh = mesh
	view.material_override = mat
	view.transform = Transform3D(Basis(Quaternion(Vector3.UP, (b - a).normalized())).scaled(
		Vector3(1.0, length, 1.0)), (a + b) / 2.0)
	parent.add_child(view)


static func _leaf_mesh() -> ArrayMesh:
	if _leaf_cache != null:
		return _leaf_cache
	var outline := [Vector2(0, -0.045), Vector2(0.026, -0.014), Vector2(0.032, 0.016),
		Vector2(0.015, 0.048), Vector2(0, 0.064), Vector2(-0.015, 0.048),
		Vector2(-0.032, 0.016), Vector2(-0.026, -0.014)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in outline.size():
		var a: Vector2 = outline[i]
		var b: Vector2 = outline[(i + 1) % outline.size()]
		for point: Vector2 in [Vector2(0, -0.045), b, a]:
			st.add_vertex(Vector3(point.x, point.y, 0.0))
	st.generate_normals()
	_leaf_cache = st.commit()
	return _leaf_cache
