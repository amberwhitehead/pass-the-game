extends "res://scenes/room/prop.gd"
## Room 07's Garden Engine: a pachinko cabinet built from the room kit. Its playfield
## shows the machine's seed (the same pattern the minigame starts from), with the chute,
## the three pockets and a brass lever. Station space: +Z faces the doorway.

const Geometry := preload("res://scenes/escape/hub_geometry.gd")
const Model := preload("res://minigames/pachinko/pachinko_model.gd")

const WIDTH := 1.34
const HEIGHT := 1.9
const DEPTH := 0.56
const FIELD_W := 0.98
const FIELD_H := 1.12
const FIELD_Y := 1.15
const FIELD_Z := 0.293
const CELL := FIELD_W / Model.COLS

var _marquee: Label3D
var _subtitle: Label3D
var _glow: OmniLight3D
var _won := false


func _ready() -> void:
	super()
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
	_subtitle.text = "THE VAULT IS OPEN" if _won else "PLANT  ·  STEP  ·  DROP"
	_subtitle.modulate = Color("ffd98a") if _won else Color("8fc8a6")
	_glow.light_color = Color("ffd36a") if _won else Color("7dffb0")
	_glow.light_energy = 1.1 if _won else 0.65


func _build() -> void:
	var enamel := _paint(Color("123b34"), 0.30, 0.42)
	var enamel_dark := _paint(Color("0a211d"), 0.15, 0.55)
	var chrome := _paint(Color("b9c6bd"), 0.85, 0.22)
	var brass := _paint(Color("b08a4c"), 0.70, 0.30)
	var field := _paint(Color("06140f"), 0.0, 0.30)
	var field_glow := _paint(Color("0d3a26"), 0.0, 0.55)
	var ivory := _paint(Color("f1e7d0"), 0.0, 0.0)
	var peg_mat := _paint(Color("8fe6a8"), 0.35, 1.4)
	var red := _paint(Color("b2352a"), 0.15, 0.2)

	# Plinth, feet and body.
	Geometry.box(self, Vector3(0, 0.07, 0), Vector3(1.52, 0.14, 0.74), enamel_dark)
	for x: float in [-0.58, 0.58]:
		Geometry.box(self, Vector3(x, 0.11, 0.22), Vector3(0.12, 0.22, 0.12), chrome)
	Geometry.box(self, Vector3(0, 1.02, 0), Vector3(WIDTH, HEIGHT, DEPTH), enamel)
	Geometry.box(self, Vector3(0, 1.02, -DEPTH / 2 + 0.02), Vector3(WIDTH - 0.08, HEIGHT - 0.08, 0.04), enamel_dark)
	Geometry.box(self, Vector3(0, HEIGHT + 0.06, 0), Vector3(WIDTH + 0.10, 0.10, DEPTH + 0.10), chrome)

	# The recessed playfield.
	Geometry.box(self, Vector3(0, FIELD_Y, FIELD_Z - 0.03), Vector3(FIELD_W + 0.12, FIELD_H + 0.12, 0.03), chrome)
	Geometry.box(self, Vector3(0, FIELD_Y, FIELD_Z), Vector3(FIELD_W, FIELD_H, 0.015), field)
	Geometry.box(self, Vector3(0, FIELD_Y, FIELD_Z + 0.006), Vector3(FIELD_W - 0.04, FIELD_H - 0.04, 0.004), field_glow)

	# The chute, drawn where the minigame's five-row guide begins.
	var left := _field_x(Model.CHUTE_X - 0.42)
	var right := _field_x(Model.CHUTE_X + 0.42)
	var top := _field_y(0.0)
	var bottom := _field_y(Model.CHUTE_ROWS)
	for x: float in [left, right - 0.012]:
		Geometry.box(self, Vector3(x, (top + bottom) / 2, FIELD_Z + 0.02), Vector3(0.012, top - bottom, 0.02), chrome)
	Geometry.box(self, Vector3((left + right) / 2, top, FIELD_Z + 0.02), Vector3(right - left + 0.02, 0.018, 0.02), chrome)

	# The seed, pocket separators and the ball waiting in the chute.
	var seed := Model.seed_cells()
	for row in Model.ROWS:
		for col in Model.COLS:
			if seed[row * Model.COLS + col] == 0:
				continue
			_peg(_field_x(col + 0.5), _field_y(row + 0.5), peg_mat)
	for sx: float in Model.SEPARATOR_X:
		var x := _field_x(sx)
		var top_y := _field_y(Model.SEPARATOR_TOP)
		Geometry.box(self, Vector3(x, (top_y + _field_y(Model.ROWS)) / 2, FIELD_Z + 0.02),
			Vector3(0.014, _field_y(Model.ROWS) - top_y, 0.02), brass)
	var ball := SphereMesh.new()
	ball.radius = 0.026
	ball.height = 0.052
	ball.radial_segments = 12
	ball.rings = 8
	_part(ball, Vector3(_field_x(Model.CHUTE_X), _field_y(Model.SPAWN_Y), FIELD_Z + 0.045), ivory)

	# Marquee and its wording.
	Geometry.box(self, Vector3(0, HEIGHT - 0.02, 0.30), Vector3(WIDTH - 0.14, 0.36, 0.10), enamel_dark)
	Geometry.box(self, Vector3(0, HEIGHT - 0.02, 0.355), Vector3(WIDTH - 0.20, 0.28, 0.01), _paint(Color("0e2b25"), 0.0, 0.7))
	_marquee = Label3D.new()
	_marquee.text = "GARDEN ENGINE"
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

	# Controls: a brass lever on the right, a coin tray below the playfield.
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

	# A warm light on the player's side, so the glass glints.
	_glow = OmniLight3D.new()
	_glow.light_color = Color("7dffb0")
	_glow.light_energy = 0.65
	_glow.omni_range = 2.8
	_glow.position = Vector3(0, 1.5, 0.9)
	add_child(_glow)


func _peg(x: float, y: float, mat: Material) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 0.018
	mesh.height = 0.036
	mesh.radial_segments = 8
	mesh.rings = 4
	_part(mesh, Vector3(x, y, FIELD_Z + 0.022), mat)


func _field_x(unit: float) -> float:
	return (unit / Model.COLS - 0.5) * FIELD_W


func _field_y(unit: float) -> float:
	return FIELD_Y + (0.5 - unit / Model.ROWS) * FIELD_H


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
