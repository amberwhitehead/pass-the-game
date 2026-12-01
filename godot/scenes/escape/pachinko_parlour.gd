extends RefCounted
## Room 07's parlour dressing: the neon that makes the bay read as a pachinko stand,
## a prize shelf on the east wall and a mat in front of the Garden Engine.
## Room-local space; +Z is the doorway.

const Geometry := preload("res://scenes/escape/hub_geometry.gd")


static func build(room: Node3D) -> Node3D:
	var parlour := Node3D.new()
	parlour.name = "PachinkoParlour"
	room.add_child(parlour)

	var neon := Geometry.material(Color("5ef0a8"), 0.0, 2.4)
	var neon_gold := Geometry.material(Color("ffcf6a"), 0.0, 1.8)
	var dark := Geometry.material(Color("0d1b19"), 0.25)
	var brass := Geometry.material(Color("a8874c"), 0.7)

	# Neon tubes on the side walls, clear of the bay portal on the west wall.
	for side: float in [-1.0, 1.0]:
		var x: float = side * 3.10
		var length := 1.6
		var z := -1.15 if side < 0.0 else 0.55
		Geometry.box(parlour, Vector3(x, 2.35, z), Vector3(0.04, length, 0.05), neon)
		Geometry.box(parlour, Vector3(x, 2.35, z + 0.0), Vector3(0.02, length - 0.12, 0.02), neon_gold)
		Geometry.lamp(parlour, Vector3(side * 2.55, 2.25, z + 0.35), Color("63f0ac"), 3.2, 0.55)

	# A shelf of capsule prizes on the east wall.
	var shelf := Node3D.new()
	shelf.position = Vector3(2.98, 0.0, -1.05)
	parlour.add_child(shelf)
	Geometry.box(shelf, Vector3(0, 1.28, 0), Vector3(0.34, 0.05, 1.30), brass)
	Geometry.box(shelf, Vector3(0.10, 1.72, 0), Vector3(0.06, 0.90, 1.30), dark)
	Geometry.box(shelf, Vector3(0, 1.26, 0), Vector3(0.30, 0.02, 1.26), Geometry.material(Color("102a23"), 0.0, 0.5))
	var colours := [Color("e45f5f"), Color("e8c14d"), Color("5fd58c"), Color("5fa8e8"), Color("c77fe0"), Color("f09a55")]
	for i in colours.size():
		var capsule := SphereMesh.new()
		capsule.radius = 0.055
		capsule.height = 0.11
		capsule.radial_segments = 12
		capsule.rings = 8
		var view := MeshInstance3D.new()
		view.mesh = capsule
		view.material_override = Geometry.material(colours[i], 0.15, 0.35)
		view.position = Vector3(-0.02, 1.37, -0.55 + i * 0.22)
		shelf.add_child(view)

	# A worn mat in front of the cabinet, and two prize tokens on the floor.
	Geometry.box(parlour, Vector3(0, 0.012, 0.95), Vector3(1.7, 0.02, 1.05),
		Geometry.material(Color("4b2320"), 0.0, 0.0))
	Geometry.box(parlour, Vector3(0, 0.025, 0.95), Vector3(1.5, 0.01, 0.85),
		Geometry.material(Color("6b302a"), 0.0, 0.0))
	return parlour
