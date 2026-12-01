extends "res://scenes/room/prop.gd"
## Room 07's Garden Engine: a pachinko cabinet built from the room kit. Its lit front
## is a small brass trellis cage with a braided spiral vine and a seed heart at the
## base, mirroring the 3D chamber the minigame opens. Station space: +Z faces the doorway.

const Geometry := preload("res://scenes/escape/hub_geometry.gd")
const Model := preload("res://minigames/pachinko/pachinko_model.gd")

const WIDTH := 1.34
const HEIGHT := 1.90
const DEPTH := 0.56
const PANEL_Y := 1.11
const PANEL_H := 1.26
const TRELLIS := Vector3(0.0, 0.58, 0.30)
const SCALE := Vector3(0.14, 0.16, 0.09)
const TRELLIS_SEEDS := [1]
const TRELLIS_STEPS := 11

var _marquee: Label3D
var _subtitle: Label3D
var _glow: OmniLight3D
var _won := false


func _ready() -> void:
	super()
	# The machine has its own marquee; the paper card in front of it would hide the
	# trellis. Prop builds the card and its two unnamed stand legs as loose children.
	for child in get_children():
		if String(child.name) == "HallSign" 				or (child is MeshInstance3D and String(child.name) not in ["Mesh", "Pedestal"]):
			child.queue_free()
	_mesh.hide()
	var pedestal := get_node_or_null("Pedestal") as MeshInstance3D
	if pedestal != null:
		pedestal.visible = false
	_light.light_color = Color("7dffb0")
	_light.light_energy = 0.7
	_light.omni_range = 2.6
	_build()
	MiniGames.ended.connect(func(_id: String, _result: Dictionary): _refresh())
	_refresh()


func _refresh() -> void:
	_won = Game.completed_minigames.has("pachinko")
	_marquee.modulate = Color("ffe6a3") if _won else Color("cfe8d4")
	_subtitle.text = "THE MOTHER POD IS OPEN" if _won else "GROW THE PEAS  ·  FIND THE POD"
	_subtitle.modulate = Color("ffd98a") if _won else Color("8fc8a6")
	_glow.light_color = Color("ffd36a") if _won else Color("7dffb0")
	_glow.light_energy = 1.1 if _won else 0.65


func _build() -> void:
	var enamel := _paint(Color("123b34"), 0.30, 0.42)
	var enamel_dark := _paint(Color("0a211d"), 0.15, 0.55)
	var chrome := _paint(Color("b9c6bd"), 0.85, 0.22)
	var brass := _paint(Color("b08a4c"), 0.70, 0.30)
	var red := _paint(Color("b2352a"), 0.15, 0.2)

	# Plinth, feet and body.
	Geometry.box(self, Vector3(0, 0.07, 0), Vector3(1.52, 0.14, 0.74), enamel_dark)
	for x: float in [-0.58, 0.58]:
		Geometry.box(self, Vector3(x, 0.11, 0.22), Vector3(0.12, 0.22, 0.12), chrome)
	Geometry.box(self, Vector3(0, 1.02, 0), Vector3(WIDTH, HEIGHT, DEPTH), enamel)
	Geometry.box(self, Vector3(0, 1.02, -DEPTH / 2 + 0.02), Vector3(WIDTH - 0.08, HEIGHT - 0.08, 0.04), enamel_dark)
	Geometry.box(self, Vector3(0, HEIGHT + 0.06, 0), Vector3(WIDTH + 0.10, 0.10, DEPTH + 0.10), chrome)

	# The recessed lit niche.
	Geometry.box(self, Vector3(0, PANEL_Y, 0.283), Vector3(1.16, PANEL_H + 0.10, 0.03), chrome)
	Geometry.box(self, Vector3(0, PANEL_Y, 0.294), Vector3(1.06, PANEL_H, 0.02), _paint(Color("06140f"), 0.0, 0.35))
	Geometry.box(self, Vector3(0, PANEL_Y, 0.300), Vector3(0.98, PANEL_H - 0.08, 0.01), _paint(Color("0b2a1c"), 0.0, 0.55))
	_build_trellis()

	# Marquee and its wording.
	Geometry.box(self, Vector3(0, HEIGHT - 0.02, 0.30), Vector3(WIDTH - 0.14, 0.36, 0.10), enamel_dark)
	Geometry.box(self, Vector3(0, HEIGHT - 0.02, 0.355), Vector3(WIDTH - 0.20, 0.28, 0.01), _paint(Color("0e2b25"), 0.0, 0.7))
	_marquee = Label3D.new()
	_marquee.text = "PEA GARDEN"
	_marquee.font = preload("res://assets/fonts/LibreBaskerville.ttf")
	_marquee.font_size = 54
	_marquee.pixel_size = 0.0022
	_marquee.outline_size = 8
	_marquee.modulate = Color("ffe6a3")
	_marquee.position = Vector3(0, HEIGHT + 0.015, 0.363)
	add_child(_marquee)
	_subtitle = Label3D.new()
	_subtitle.font_size = 34
	_subtitle.pixel_size = 0.0017
	_subtitle.outline_size = 6
	_subtitle.position = Vector3(0, HEIGHT - 0.13, 0.363)
	add_child(_subtitle)

	# Controls: a brass lever on the right, a coin tray below the niche.
	var rod := CylinderMesh.new()
	rod.top_radius = 0.02
	rod.bottom_radius = 0.02
	rod.height = 0.34
	rod.radial_segments = 10
	_part(rod, Vector3(WIDTH / 2 + 0.06, 0.72, 0.20), brass).rotation.z = -0.7
	var knob := SphereMesh.new()
	knob.radius = 0.055
	knob.height = 0.11
	knob.radial_segments = 14
	knob.rings = 8
	_part(knob, Vector3(WIDTH / 2 + 0.16, 0.86, 0.20), red)
	Geometry.box(self, Vector3(0, 0.31, 0.30), Vector3(1.02, 0.10, 0.22), chrome)
	Geometry.box(self, Vector3(0, 0.26, 0.30), Vector3(0.94, 0.04, 0.18), enamel_dark)

	# The cabinet is solid; the station's area only makes it targetable.
	var solid := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var volume := BoxShape3D.new()
	volume.size = Vector3(WIDTH, HEIGHT + 0.2, DEPTH)
	shape.shape = volume
	shape.position = Vector3(0, (HEIGHT + 0.2) / 2.0, 0)
	solid.add_child(shape)
	add_child(solid)

	# A warm light on the player's side, so the niche glints.
	_glow = OmniLight3D.new()
	_glow.light_color = Color("7dffb0")
	_glow.light_energy = 0.65
	_glow.omni_range = 2.8
	_glow.position = Vector3(0, 1.5, 0.9)
	add_child(_glow)


## The miniature chamber: base disc, eight posts, two rings, a full braided vine and
## the seed heart, all flattened in depth like a relief.
func _build_trellis() -> void:
	var brass := _paint(Color("b08a4c"), 0.70, 0.30)
	var vine := _paint(Color("58e08e"), 0.0, 0.9)
	var pea := _paint(Color("7fbf4d"), 0.0, 0.4)
	var gold := _paint(Color("ffcf6a"), 0.15, 1.4)
	var ivory := _paint(Color("7fbf4d"), 0.0, 0.2)
	var base := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 1.95 * SCALE.x * 1.08
	disc.bottom_radius = 1.95 * SCALE.x * 1.12
	disc.height = 0.035
	disc.radial_segments = 32
	base.mesh = disc
	base.material_override = _paint(Color("1a2926"), 0.25)
	base.position = TRELLIS + Vector3(0, -0.005, 0)
	base.scale = Vector3(1, 1, SCALE.z / SCALE.x)
	add_child(base)

	# The heart at the base and its dark well.
	var heart := MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.66 * SCALE.x
	ring.outer_radius = 0.82 * SCALE.x
	ring.rings = 32
	ring.ring_segments = 8
	heart.mesh = ring
	heart.material_override = gold
	heart.position = TRELLIS + Vector3(0, 0.020, 0)
	heart.scale = Vector3(1, 1, SCALE.z / SCALE.x)
	add_child(heart)

	# Eight posts and two rings, like the full cage.
	for i in Model.SLOTS:
		var angle := TAU * i / Model.SLOTS
		var x := cos(angle) * Model.WALL_R * SCALE.x
		var z := sin(angle) * Model.WALL_R * SCALE.z
		var height := (Model.BASE_Y + (Model.LEVELS - 1) * Model.PITCH) * SCALE.y
		var post := MeshInstance3D.new()
		post.mesh = _thin(Model.WALL_R * 0.032, height)
		post.material_override = brass
		post.position = TRELLIS + Vector3(x, height / 2.0, z)
		add_child(post)
	var top := MeshInstance3D.new()
	var top_ring := TorusMesh.new()
	top_ring.inner_radius = Model.WALL_R * SCALE.x
	top_ring.outer_radius = Model.WALL_R * SCALE.x + 0.012
	top_ring.rings = 40
	top_ring.ring_segments = 6
	top.mesh = top_ring
	top.material_override = brass
	top.position = TRELLIS + Vector3(0, (Model.BASE_Y + (Model.LEVELS - 1) * Model.PITCH) * SCALE.y, 0)
	top.scale = Vector3(1, 1, SCALE.z / SCALE.x)
	add_child(top)

	# The braided vine, two seeds at full growth.
	var nodes := Model.build_vine(TRELLIS_SEEDS, TRELLIS_STEPS)
	var places: Array[Vector3] = []
	for node: Dictionary in nodes:
		var at := _trellis_point(Model.position_of(node))
		places.append(at)
		var joint := MeshInstance3D.new()
		var joint_mesh := SphereMesh.new()
		joint_mesh.radius = 0.013
		joint_mesh.height = 0.026
		joint_mesh.radial_segments = 8
		joint_mesh.rings = 4
		joint.mesh = joint_mesh
		joint.material_override = vine
		joint.position = at
		add_child(joint)
		if places.size() % 3 == 0:
			var pod := MeshInstance3D.new()
			var pod_mesh := SphereMesh.new()
			pod_mesh.radius = 0.016
			pod_mesh.height = 0.04
			pod_mesh.radial_segments = 8
			pod_mesh.rings = 4
			pod.mesh = pod_mesh
			pod.material_override = pea
			var angle := TAU * float(node.slot) / Model.SLOTS
			pod.position = at + Vector3(cos(angle) * 0.025, 0.005, sin(angle) * 0.025)
			pod.scale = Vector3(0.75, 1.5, 0.65)
			add_child(pod)
	for i in nodes.size():
		var parent := int(nodes[i].parent)
		if parent >= 0:
			_vine_segment(places[parent], places[i], vine)

	# The ball waiting at the chute.
	var ball := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.018
	sphere.height = 0.036
	sphere.radial_segments = 10
	sphere.rings = 6
	ball.mesh = sphere
	ball.material_override = ivory
	ball.position = _trellis_point(Vector3(cos(Model.SPAWN_ANGLE) * Model.SPAWN_R, Model.SPAWN_Y,
		sin(Model.SPAWN_ANGLE) * Model.SPAWN_R))
	add_child(ball)


func _vine_segment(a: Vector3, b: Vector3, mat: Material) -> void:
	var length := a.distance_to(b)
	if length < 0.001:
		return
	var view := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.007
	mesh.bottom_radius = 0.007
	mesh.height = 1.0
	mesh.radial_segments = 6
	view.mesh = mesh
	view.material_override = mat
	view.transform = Transform3D(Basis(Quaternion(Vector3.UP, (b - a).normalized())).scaled(
		Vector3(1, length, 1)), (a + b) / 2.0)
	add_child(view)


func _thin(radius: float, height: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 8
	return mesh


## A model point in the cabinet's trellis space, flattened in depth.
func _trellis_point(point: Vector3) -> Vector3:
	return TRELLIS + Vector3(point.x * SCALE.x, point.y * SCALE.y, point.z * SCALE.z)


func _paint(colour: Color, metal := 0.0, glow := 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colour
	mat.metallic = metal
	mat.roughness = 0.30 if metal > 0.4 else 0.62
	if glow > 0.0:
		mat.emission_enabled = true
		mat.emission = colour
		mat.emission_energy_multiplier = glow
	return mat


func _part(mesh: Mesh, at: Vector3, mat: Material) -> MeshInstance3D:
	var view := MeshInstance3D.new()
	view.mesh = mesh
	view.material_override = mat
	view.position = at
	add_child(view)
	return view
