extends RefCounted
## Draws a turtle result as a 3D plant. Every branch is a continuous tapered tube
## with a filled joint at each node, so stems read as one connected plant rather
## than loose sticks. Leaves hang from short petioles on the branches and their
## tips; the card's ghost is the same skeleton in translucent gold with buds.

const FIT_HEIGHT := 2.0

static var _leaf_cache: ArrayMesh
static var _stem_cache: CylinderMesh
static var _joint_cache: SphereMesh
static var _pod_cache: SphereMesh
static var _bud_cache: SphereMesh


static func build(result: Dictionary, stem_mat: Material, leaf_mat: Material, pod_mat: Material,
		ghost := false, thickness := 0.018, fit_override := 0.0, center_override := NAN) -> Node3D:
	var root := Node3D.new()
	root.name = "LSystemPlant"
	var height := maxf(float(result.height), 0.001)
	var fit := fit_override if fit_override > 0.0 else FIT_HEIGHT / height
	var center := (float(result.min_x) + float(result.max_x)) / 2.0 if is_nan(center_override) else center_override
	var floor := float(result.get("min_y", 0.0))
	var paths: Array = result.get("paths", [])
	if paths.is_empty():
		paths = _paths_from_segments(result)
	var stem_mesh := _stem_mesh()
	var joint_mesh := _joint_mesh()
	var leaf_mesh := _leaf_mesh()
	var pod_mesh := _pod_mesh()
	var bud_mesh := _bud_mesh()
	var leaf_index := 0
	for path: Dictionary in paths:
		var points: Array = path["points"]
		if points.size() < 2:
			continue
		var depth := int(path.get("depth", 0))
		var mapped: Array[Vector3] = []
		for point: Vector2 in points:
			mapped.append(_map(point, center, fit, floor))
		var count := mapped.size()
		for i in range(1, count):
			var along := float(i - 1) / maxf(float(count - 2), 1.0)
			var radius := thickness * pow(0.76, depth) * (1.0 - 0.42 * along)
			_stem(root, mapped[i - 1], mapped[i], radius, stem_mesh, stem_mat)
			_joint(root, mapped[i], radius * 0.92, joint_mesh, stem_mat)
		_joint(root, mapped[0], thickness * pow(0.76, depth), joint_mesh, stem_mat)
		if ghost:
			_bud(root, mapped[count - 1], bud_mesh, stem_mat)
			continue
		for i in range(1, count):
			if i == 1 or i == count - 1 or i % 2 == 0:
				var along_dir := (mapped[i] - mapped[i - 1]).normalized()
				_leaf(root, mapped[i], along_dir, leaf_index, stem_mesh, stem_mat, leaf_mesh, leaf_mat)
				leaf_index += 1
		if depth > 0 and leaf_index % 7 == 0:
			_pod(root, mapped[count - 1], pod_mesh, stem_mat, pod_mat)
	return root


static func _stem(parent: Node3D, a: Vector3, b: Vector3, radius: float, mesh: CylinderMesh,
		mat: Material, mark_stem := true) -> void:
	var length := a.distance_to(b)
	if length < 0.0001:
		return
	var view := MeshInstance3D.new()
	view.mesh = mesh
	view.material_override = mat
	if mark_stem:
		view.set_meta("loom_stem", true)
	view.transform = Transform3D(Basis(Quaternion(Vector3.UP, (b - a).normalized())).scaled(
		Vector3(radius, length, radius)), (a + b) / 2.0)
	parent.add_child(view)


static func _joint(parent: Node3D, at: Vector3, radius: float, mesh: SphereMesh, mat: Material) -> void:
	var view := MeshInstance3D.new()
	view.mesh = mesh
	view.material_override = mat
	view.position = at
	view.scale = Vector3.ONE * radius
	parent.add_child(view)


static func _leaf(parent: Node3D, at: Vector3, branch_dir: Vector3, index: int,
		stem_mesh: CylinderMesh, stem_mat: Material, leaf_mesh: ArrayMesh, leaf_mat: Material) -> void:
	var side := 1.0 if index % 2 == 0 else -1.0
	var out := (Vector3(side * 0.55, 0.30, 0.30) + branch_dir * 0.45).normalized()
	var petiole := at + out * 0.024
	_stem(parent, at, petiole, 0.0028, stem_mesh, stem_mat, false)
	var y := (out + Vector3.UP * 0.55).normalized()
	var z := Vector3.BACK
	if absf(y.dot(z)) > 0.94:
		z = Vector3.RIGHT
	var x := y.cross(z).normalized()
	z = x.cross(y).normalized()
	var view := MeshInstance3D.new()
	view.mesh = leaf_mesh
	view.material_override = leaf_mat
	view.transform = Transform3D(Basis(x, y, z).scaled(Vector3.ONE * (0.95 + 0.08 * float(index % 3))), petiole)
	parent.add_child(view)


static func _pod(parent: Node3D, at: Vector3, mesh: SphereMesh, stem_mat: Material,
		pod_mat: Material) -> void:
	var down := Vector3(0.0, -0.55, 0.25).normalized()
	_stem(parent, at, at + down * 0.035, 0.0035, _stem_mesh(), stem_mat, false)
	var view := MeshInstance3D.new()
	view.mesh = mesh
	view.material_override = pod_mat
	view.position = at + down * 0.055
	parent.add_child(view)


static func _bud(parent: Node3D, at: Vector3, mesh: SphereMesh, mat: Material) -> void:
	var view := MeshInstance3D.new()
	view.mesh = mesh
	view.material_override = mat
	view.position = at + Vector3(0, 0, 0.03)
	parent.add_child(view)


static func _map(point: Vector2, center: float, fit: float, floor: float) -> Vector3:
	return Vector3((point.x - center) * fit, (point.y - floor) * fit, 0.0)


static func _paths_from_segments(result: Dictionary) -> Array:
	var points: Array[Vector2] = []
	for segment: Array in result.get("segments", []):
		var a: Vector2 = segment[0]
		var b: Vector2 = segment[1]
		if points.is_empty():
			points.append(a)
		points.append(b)
	return [{"points": points, "parent": -1, "depth": 0}]


static func _stem_mesh() -> CylinderMesh:
	if _stem_cache == null:
		_stem_cache = CylinderMesh.new()
		_stem_cache.top_radius = 0.72
		_stem_cache.bottom_radius = 1.0
		_stem_cache.height = 1.0
		_stem_cache.radial_segments = 7
	return _stem_cache


static func _joint_mesh() -> SphereMesh:
	if _joint_cache == null:
		_joint_cache = SphereMesh.new()
		_joint_cache.radius = 1.0
		_joint_cache.height = 2.0
		_joint_cache.radial_segments = 7
		_joint_cache.rings = 4
	return _joint_cache


static func _pod_mesh() -> SphereMesh:
	if _pod_cache == null:
		_pod_cache = SphereMesh.new()
		_pod_cache.radius = 0.020
		_pod_cache.height = 0.070
		_pod_cache.radial_segments = 8
		_pod_cache.rings = 4
	return _pod_cache


static func _bud_mesh() -> SphereMesh:
	if _bud_cache == null:
		_bud_cache = SphereMesh.new()
		_bud_cache.radius = 0.022
		_bud_cache.height = 0.044
		_bud_cache.radial_segments = 6
		_bud_cache.rings = 4
	return _bud_cache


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
