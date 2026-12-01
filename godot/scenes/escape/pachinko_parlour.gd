extends RefCounted
## Room 07 dressed as Brother Gregor's pea garden: a wooden trellis along the east
## wall, a seed table with jars, the pea ledger chalkboard (Mendel's counts), seed
## crates and a straw mat in front of the machine. Warm oil-light, no neon.
## Room-local space; +Z is the doorway.

const Geometry := preload("res://scenes/escape/hub_geometry.gd")


static func build(room: Node3D) -> Node3D:
	var garden := Node3D.new()
	garden.name = "PachinkoParlour"
	room.add_child(garden)

	var wood := Geometry.surface(Color("5a3c28"), 0.05, 0.72)
	var wood_dark := Geometry.surface(Color("3d281b"), 0.05, 0.8)
	var straw := Geometry.material(Color("8d7a4a"), 0.0)
	var chalk := Geometry.material(Color("202a27"), 0.1)
	var pea := Geometry.material(Color("6fae45"), 0.0, 0.15)
	var jar := Geometry.material(Color("cfd8c8"), 0.05)

	# A tall pea trellis against the east wall, clear of the doorway.
	for i in 7:
		var z := -2.25 + i * 0.40
		Geometry.box(garden, Vector3(3.10, 1.80, z), Vector3(0.045, 2.30, 0.045), wood_dark)
	for j in 5:
		var y := 0.85 + j * 0.45
		Geometry.box(garden, Vector3(3.10, y, -1.05), Vector3(0.045, 0.035, 2.45), wood)
	# Pea clusters and pods clinging to the trellis.
	for k in 12:
		var z := -2.15 + k * 0.20
		var y := 1.0 + float((k * 37) % 19) * 0.10
		var pod := SphereMesh.new()
		pod.radius = 0.030
		pod.height = 0.095
		pod.radial_segments = 8
		pod.rings = 4
		var view := MeshInstance3D.new()
		view.mesh = pod
		view.material_override = pea
		view.position = Vector3(3.02, y, z)
		view.scale = Vector3(0.7, 1.7, 0.65)
		view.rotation = Vector3(0.3, 0.4, -0.25)
		garden.add_child(view)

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
	ledger.text = "PEA LEDGER\n\nROUND      315\nWRINKLED   101\nTALL       787\nSHORT      277"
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
	Geometry.lamp(garden, Vector3(2.55, 2.55, 0.10), Color("ffd7a0"), 3.4, 0.75)
	Geometry.lamp(garden, Vector3(2.20, 2.30, -1.50), Color("ffcf8a"), 2.8, 0.55)
	return garden
