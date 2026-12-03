extends RefCounted
## Room 07 dressed as Brother Tansy's pea garden: a wooden trellis along the east
## wall, a seed table with jars, the pea ledger chalkboard (Brother Tansy's counts and the eyes/spikes joke), seed
## crates and a straw mat in front of the machine. Warm oil-light, no neon.
## Room-local space; +Z is the doorway.

const Geometry := preload("res://scenes/escape/hub_geometry.gd")


static func build(room: Node3D) -> Node3D:
	var garden := Node3D.new()
	garden.name = "PeaGarden"
	room.add_child(garden)

	var wood := Geometry.surface(Color("5a3c28"), 0.05, 0.72)
	var wood_dark := Geometry.surface(Color("3d281b"), 0.05, 0.8)
	var straw := Geometry.material(Color("8d7a4a"), 0.0)
	var chalk := Geometry.material(Color("202a27"), 0.1)
	var pea := Geometry.material(Color("6fae45"), 0.0, 0.15)
	var jar := Geometry.material(Color("cfd8c8"), 0.05)
	var soil := Geometry.material(Color("2a1c12"), 0.0)
	var stem := Geometry.material(Color("365f28"), 0.0)
	var leaf := Geometry.material(Color("3f7f30"), 0.0, 0.02)
	leaf.cull_mode = BaseMaterial3D.CULL_DISABLED
	var pod := Geometry.material(Color("8ab84f"), 0.0, 0.05)
	var flower := Geometry.material(Color("f4efdc"), 0.0, 0.12)
	var flower_center := Geometry.material(Color("8a5aa8"), 0.0, 0.12)

	# A tall pea trellis against the east wall, clear of the doorway.
	for i in 7:
		var z := -2.25 + i * 0.40
		Geometry.box(garden, Vector3(3.10, 1.80, z), Vector3(0.045, 2.30, 0.045), wood_dark)
	for j in 5:
		var y := 0.85 + j * 0.45
		Geometry.box(garden, Vector3(3.10, y, -1.05), Vector3(0.045, 0.035, 2.45), wood)
	# A planter along the foot of the trellis, with six pea plants climbing it.
	Geometry.box(garden, Vector3(3.02, 0.18, -1.05), Vector3(0.18, 0.30, 2.35), wood_dark)
	Geometry.box(garden, Vector3(3.02, 0.335, -1.05), Vector3(0.15, 0.02, 2.30), soil)
	var leaf_mesh := _leaf_mesh()
	for i in 4:
		_plant(garden, -1.85 + i * 0.70, i, stem, leaf, pod, flower, flower_center, leaf_mesh)

	# The seed table and its jars.
	Geometry.box(garden, Vector3(2.62, 0.80, -0.95), Vector3(0.72, 0.07, 1.70), wood)
	for z: float in [-1.60, 1.60]:
		Geometry.box(garden, Vector3(2.62, 0.40, -0.95 + z / 2.0), Vector3(0.60, 0.80, 0.06), wood_dark)
	Geometry.box(garden, Vector3(2.62, 0.72, 0.20), Vector3(0.10, 0.10, 1.50), wood_dark)
	for i in 5:
		var jar_mesh := CylinderMesh.new()
		jar_mesh.top_radius = 0.105
		jar_mesh.bottom_radius = 0.095
		jar_mesh.height = 0.24
		jar_mesh.radial_segments = 14
		var jar_view := MeshInstance3D.new()
		jar_view.mesh = jar_mesh
		jar_view.material_override = jar
		jar_view.position = Vector3(2.56, 0.95, -1.55 + i * 0.30)
		garden.add_child(jar_view)
		var lid := CylinderMesh.new()
		lid.top_radius = 0.11
		lid.height = 0.03
		lid.radial_segments = 14
		var lid_view := MeshInstance3D.new()
		lid_view.mesh = lid
		lid_view.material_override = pea
		lid_view.position = Vector3(2.56, 1.08, -1.55 + i * 0.30)
		garden.add_child(lid_view)

	# The pea ledger on the wall above the table.
	Geometry.box(garden, Vector3(3.09, 2.34, -0.95), Vector3(0.06, 1.05, 1.72), wood_dark)
	Geometry.box(garden, Vector3(3.055, 2.34, -0.95), Vector3(0.02, 0.94, 1.58), chalk)
	var ledger := Label3D.new()
	ledger.text = "PEA LEDGER\n\nROUND 17   WRINKLED 4\nTALL 12    SHORT 3\nEYED 9     SPIKED 2\n\nTHE EYES WATCH THE RABBITS\nTHE SPIKES DISAGREE"
	ledger.font_size = 42
	ledger.pixel_size = 0.0027
	ledger.modulate = Color("e9e3d2")
	ledger.position = Vector3(3.035, 2.34, -0.95)
	ledger.rotation.y = -PI / 2.0
	garden.add_child(ledger)

	# Seed crates on the floor, and a straw mat before the machine.
	Geometry.box(garden, Vector3(2.55, 0.32, 0.55), Vector3(0.62, 0.52, 0.72), wood)
	Geometry.box(garden, Vector3(2.55, 0.62, 0.55), Vector3(0.52, 0.10, 0.62), wood_dark)
	Geometry.box(garden, Vector3(2.45, 0.16, 1.28), Vector3(0.46, 0.32, 0.46), wood_dark)
	Geometry.box(garden, Vector3(0, 0.012, 0.95), Vector3(1.70, 0.02, 1.05), straw)
	Geometry.box(garden, Vector3(0, 0.024, 0.95), Vector3(1.52, 0.01, 0.86), Geometry.material(Color("a28d58"), 0.0))

	# Warm lamps: the room is lit like a workroom, not a parlour.
	Geometry.lamp(garden, Vector3(2.55, 2.55, 0.10), Color("ffd7a0"), 3.4, 1.05)
	Geometry.lamp(garden, Vector3(2.20, 2.30, -1.50), Color("ffcf8a"), 2.8, 0.8)
	Geometry.lamp(garden, Vector3(2.55, 2.95, -1.00), Color("ffe8c4"), 3.2, 1.5)
	return garden


# --- The pea plants -----------------------------------------------------------------

static func _plant(parent: Node3D, z0: float, index: int, stem: Material, leaf: Material,
		pod: Material, flower: Material, flower_center: Material, leaf_mesh: Mesh) -> void:
	var height := 1.55 + float((index * 23) % 4) * 0.14
	var points: Array[Vector3] = []
	for s in 14:
		var t := float(s) / 13.0
		var y := 0.34 + t * height
		var wave := sin(t * 3.9 + index * 1.9) * 0.075 * t
		var x := 3.02 + cos(t * 2.1 + float(index)) * 0.012
		points.append(Vector3(x, y, z0 + wave))
	for s in 13:
		_segment(parent, points[s], points[s + 1], 0.026 - s * 0.0009, 0.030 - s * 0.0010, stem)
	for s in range(2, 14):
		var side := -1.0 if s % 2 == 0 else 1.0
		var direction := Vector3(-0.86, 0.30, side * 0.42).normalized()
		_leaf(parent, points[s] + direction * 0.030, direction, stem, leaf, leaf_mesh, side * 0.4 + index * 0.2)
		var other := Vector3(-0.80, 0.10, -side * 0.55).normalized()
		_leaf(parent, points[s] + other * 0.030, other, stem, leaf, leaf_mesh, -side * 0.35)
		if s % 2 == 0:
			var low := Vector3(-0.72, -0.18, side * 0.62).normalized()
			_leaf(parent, points[s] + low * 0.028, low, stem, leaf, leaf_mesh, side * 0.6)
	# Two side shoots, each with its own leaves, pod and flower.
	for shoot_index in [4, 8]:
		var shoot_base := points[shoot_index]
		var side := -1.0 if shoot_index == 4 else 1.0
		var shoot: Array[Vector3] = []
		for s in 4:
			var t := float(s) / 3.0
			shoot.append(shoot_base + Vector3(-0.02 * t, t * 0.27,
				side * 0.13 * t + sin(t * 3.4 + index) * 0.015))
		for s in 3:
			_segment(parent, shoot[s], shoot[s + 1], 0.008, 0.012, stem)
		for s in [1, 2, 3]:
			var direction := Vector3(-0.82, 0.25, side * 0.5).normalized()
			_leaf(parent, shoot[s] + direction * 0.03, direction, stem, leaf, leaf_mesh, 0.35 * s)
			_leaf(parent, shoot[s] + Vector3(-0.7, -0.05, -side * 0.5).normalized() * 0.03,
				Vector3(-0.7, -0.05, -side * 0.5).normalized(), stem, leaf, leaf_mesh, -0.4)
		_pod(parent, shoot[3], Vector3(-0.55, -0.45, side * 0.4).normalized(), pod, stem)
		_flower(parent, shoot[3] + Vector3(-0.03, 0.05, 0.03), flower, flower_center)
	# Three heavy pods on the main stem, and a flower at the tip.
	for s in [3, 6, 9]:
		var direction := Vector3(-0.55, -0.42, (0.35 if s % 2 == 0 else -0.35)).normalized()
		_pod(parent, points[s], direction, pod, stem)
	_flower(parent, points[13] + Vector3(-0.03, 0.04, 0.04), flower, flower_center)
	# Tendrils curling at the tip.
	var tip := points[13] + Vector3(-0.02, 0.02, 0.02)
	_segment(parent, tip, tip + Vector3(-0.05, 0.08, 0.04), 0.004, 0.005, stem)
	_segment(parent, tip + Vector3(-0.05, 0.08, 0.04), tip + Vector3(-0.11, 0.10, 0.08), 0.002, 0.004, stem)
	_segment(parent, tip, tip + Vector3(-0.03, 0.10, -0.05), 0.0035, 0.0045, stem)


static func _segment(parent: Node3D, a: Vector3, b: Vector3, top: float, bottom: float, mat: Material) -> void:
	var length := a.distance_to(b)
	if length < 0.001:
		return
	var view := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = 1.0
	mesh.radial_segments = 6
	view.mesh = mesh
	view.material_override = mat
	view.transform = Transform3D(Basis(Quaternion(Vector3.UP, (b - a).normalized())).scaled(
		Vector3(1.0, length, 1.0)), (a + b) / 2.0)
	parent.add_child(view)


static func _leaf(parent: Node3D, at: Vector3, direction: Vector3, stem_mat: Material,
		mat: Material, mesh: Mesh, roll: float) -> void:
	# A short petiole carries a compound leaf: one terminal and two side leaflets.
	var out := direction.normalized()
	var petiole_end := at + out * 0.055
	_segment(parent, at, petiole_end, 0.004, 0.005, stem_mat)
	var y := (out + Vector3.UP * 0.42).normalized()
	var z := Vector3.BACK
	if absf(y.dot(z)) > 0.94:
		z = Vector3.RIGHT
	var x := y.cross(z).normalized()
	z = x.cross(y).normalized()
	var basis := Basis(x, y, z) * Basis(Vector3.BACK, roll)
	var scales := [0.95, 0.8, 0.8]
	var offsets := [Vector3(0, 0.035, 0), Vector3(-0.030, -0.004, 0.006), Vector3(0.030, -0.004, 0.006)]
	for i in 3:
		var view := MeshInstance3D.new()
		view.mesh = mesh
		view.material_override = mat
		view.transform = Transform3D(basis.scaled(Vector3.ONE * scales[i]),
			petiole_end + basis * offsets[i])
		parent.add_child(view)


## A pointed oval leaf in the XY plane, tip at +Y, normal +Z.
static func _leaf_mesh() -> ArrayMesh:
	var outline := [Vector2(0, -0.050), Vector2(0.028, -0.018), Vector2(0.034, 0.014),
		Vector2(0.017, 0.048), Vector2(0, 0.066), Vector2(-0.017, 0.048),
		Vector2(-0.034, 0.014), Vector2(-0.028, -0.018)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in outline.size():
		var a: Vector2 = outline[i]
		var b: Vector2 = outline[(i + 1) % outline.size()]
		for point: Vector2 in [Vector2(0, -0.050), b, a]:
			st.add_vertex(Vector3(point.x, point.y, 0.0))
	st.generate_normals()
	return st.commit()


static func _pod(parent: Node3D, at: Vector3, direction: Vector3, mat: Material, stem: Material) -> void:
	_segment(parent, at, at + direction * 0.05, 0.004, 0.006, stem)
	var view := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.045
	mesh.height = 0.150
	mesh.radial_segments = 10
	mesh.rings = 5
	view.mesh = mesh
	view.material_override = mat
	view.transform = Transform3D(Basis(Quaternion(Vector3.UP, direction.normalized())).scaled(
		Vector3(0.80, 1.55, 0.70)), at + direction * 0.16)
	parent.add_child(view)


static func _flower(parent: Node3D, at: Vector3, petal: Material, center: Material) -> void:
	var bloom := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.030
	mesh.height = 0.042
	mesh.radial_segments = 8
	mesh.rings = 4
	bloom.mesh = mesh
	bloom.material_override = petal
	bloom.scale = Vector3(1.0, 0.6, 1.0)
	bloom.position = at
	parent.add_child(bloom)
	var heart := MeshInstance3D.new()
	var dot := SphereMesh.new()
	dot.radius = 0.009
	dot.height = 0.018
	dot.radial_segments = 6
	heart.mesh = dot
	heart.material_override = center
	heart.position = at + Vector3(-0.012, 0.010, 0.012)
	parent.add_child(heart)
