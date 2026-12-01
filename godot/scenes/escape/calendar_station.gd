extends "res://scenes/room/prop.gd"
## 05 Calendar's engine: a stone altar bearing two little wheels, a charge stela, and
## three great copper coils on posts in front of it, cabled in. It has no power until
## jellies fed on sugar in this room fly through the coils; each one adds a notch. When
## full, the Count of Days can be played. Station space: +Z faces the doorway.

signal message(text: String)

const Geometry := preload("res://scenes/escape/hub_geometry.gd")
const Shapes := preload("res://scenes/escape/hall_atrium_mesh.gd")
const FLAG := "calendar_charge"
const NEEDED := 8
const ROOM_ID := "challenge2"
const COILS := [2.85, 2.05, 1.25]      ## Distances in front of the altar.
const COIL_Y := 2.45
const COIL_R := 0.62

var charge := 0
var _notches: Array[MeshInstance3D] = []
var _coil_mats: Array[StandardMaterial3D] = []
var _flash := [0.0, 0.0, 0.0]
var _state: Label3D
var _lit: StandardMaterial3D
var _empty: StandardMaterial3D
var _wheels: Array[Node3D] = []
var _maize: Node3D
var _random := RandomNumberGenerator.new()


func _ready() -> void:
	super()
	_mesh.hide()
	var pedestal := get_node_or_null("Pedestal") as MeshInstance3D
	if pedestal:
		pedestal.visible = false  # The altar stands in its place.
	_light.light_color = Color("ffd38a")
	charge = clampi(int(Game.get_flag(FLAG, 0)), 0, NEEDED)
	_build()
	MiniGames.ended.connect(func(_id: String, _r: Dictionary): _show())
	_show()


func _process(delta: float) -> void:
	for i in COILS.size():
		_flash[i] = maxf(0.0, _flash[i] - delta * 1.5)
		_coil_mats[i].emission_energy_multiplier = 0.05 + 0.5 * charge / NEEDED + 2.5 * _flash[i]
	var power := float(charge) / NEEDED
	for k in _wheels.size():
		_wheels[k].rotate_y(delta * (0.7 if k == 0 else -0.45) * (power if ready_to_play() else 0.0))


func ready_to_play() -> bool:
	return charge >= NEEDED


## Hooks up to the jellies: the way through the coils, and word when one passes.
func connect_jellies(jellies: Node3D) -> void:
	jellies.circuits[ROOM_ID] = circuit
	jellies.passed_hoop.connect(_on_passed_hoop)


## The run a fed jelly makes: in from the altar's side, out through one to three coils
## toward the door.
func circuit(_meal: Dictionary) -> Array:
	var first := _random.randi() % COILS.size()
	var path: Array = [to_global(Vector3(0, COIL_Y, COILS[COILS.size() - 1 - first] - 0.55))]
	for i in range(COILS.size() - 1 - first, -1, -1):
		path.append({"at": to_global(Vector3(0, COIL_Y, COILS[i])), "hoop": i})
	path.append(to_global(Vector3(0, COIL_Y + 0.1, COILS[0] + 0.5)))
	return path


## Each fed jelly adds one notch, however many coils it threads.
func _on_passed_hoop(hoop: int, jelly: Dictionary) -> void:
	if hoop < 0 or hoop >= COILS.size():
		return
	_flash[hoop] = 1.0
	if jelly.get("spent", false):
		return
	jelly.spent = true
	if charge >= NEEDED:
		return
	charge += 1
	Game.set_flag(FLAG, charge)
	Sound.play_at("receiver" if charge >= NEEDED else "dial_snap", global_position + Vector3.UP, self)
	_show()
	if charge >= NEEDED:
		message.emit("The coils sing. The calendar engine is charged and can be played.")
	elif charge == 1:
		message.emit("A jelly threads the coils. The engine takes a little charge.")


func interact(player: Node3D) -> void:
	if not ready_to_play():
		get_tree().call_group("player_feedback", "shrug")
		Sound.play("unavailable", self)
		message.emit("The count is not ready: the engine has %d of %d charge. Its coils want something electric to fly through them." % [charge, NEEDED])
		return
	await super(player)


func _show() -> void:
	for i in NEEDED:
		_notches[i].material_override = _lit if i < charge else _empty
	_state.text = "READY" if ready_to_play() else "CHARGE"
	_state.modulate = Color(0.6, 1.0, 0.7) if ready_to_play() else Color(1.0, 0.85, 0.5)
	prompt = "Play the Count of Days" if ready_to_play() else "Examine the calendar engine"
	_maize.visible = Game.completed_minigames.has("calendar")


func _paint(colour: Color, glow := 0.0, metal := 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colour
	mat.metallic = metal
	mat.roughness = 0.35 if metal > 0.0 else 0.85
	if glow > 0.0:
		mat.emission_enabled = true
		mat.emission = colour
		mat.emission_energy_multiplier = glow
	return mat


func _part(mesh: Mesh, at: Vector3, mat: Material, parent: Node3D = self) -> MeshInstance3D:
	var view := MeshInstance3D.new()
	view.mesh = mesh
	view.material_override = mat
	view.position = at
	parent.add_child(view)
	return view


func _box(at: Vector3, size: Vector3, mat: Material, parent: Node3D = self) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _part(mesh, at, mat, parent)


func _can(at: Vector3, radius: float, height: float, mat: Material, parent: Node3D = self, sides := 24) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = sides
	return _part(mesh, at, mat, parent)


func _build() -> void:
	var stone := _paint(Color(0.46, 0.39, 0.27))
	var pale := _paint(Color(0.68, 0.6, 0.44))
	var dark := _paint(Color(0.22, 0.18, 0.13))
	var copper := _paint(Color(0.86, 0.45, 0.2), 0.05, 0.75)
	_lit = _paint(Color(0.3, 1.0, 0.6), 1.8)
	_empty = _paint(Color(0.04, 0.09, 0.07))
	# The stepped altar.
	_box(Vector3(0, 0.1, -0.05), Vector3(1.5, 0.2, 0.75), dark)
	_box(Vector3(0, 0.32, -0.05), Vector3(1.28, 0.24, 0.6), stone)
	_box(Vector3(0, 0.62, -0.05), Vector3(1.02, 0.36, 0.46), stone)
	_box(Vector3(0, 0.84, -0.05), Vector3(1.18, 0.09, 0.6), pale)
	for k in 5:
		_box(Vector3(-0.4 + k * 0.2, 0.62, 0.19), Vector3(0.1, 0.18, 0.02), pale if k % 2 else _paint(Color(0.2, 0.5, 0.36), 0.15))
	# Two meshing wheels on top, which turn once there is power.
	for spec: Array in [[Vector3(-0.28, 0.93, -0.05), 0.2, 9], [Vector3(0.2, 0.93, -0.05), 0.27, 13]]:
		var wheel := Node3D.new()
		wheel.position = spec[0]
		add_child(wheel)
		_wheels.append(wheel)
		_can(Vector3.ZERO, spec[1], 0.07, pale, wheel)
		_can(Vector3(0, 0.05, 0), float(spec[1]) * 0.3, 0.05, dark, wheel, 8)
		for k in int(spec[2]):
			var a: float = TAU * k / float(spec[2])
			_box(Vector3(cos(a) * (float(spec[1]) + 0.025), 0, sin(a) * (float(spec[1]) + 0.025)), Vector3(0.06, 0.06, 0.05), stone, wheel).rotation.y = -a
	# The charge stela: eight jade notches filling from the foot.
	var stela := Vector3(1.12, 0, 0.1)
	_box(stela + Vector3(0, 0.95, 0), Vector3(0.42, 1.9, 0.16), stone)
	_box(stela + Vector3(0, 1.95, 0), Vector3(0.5, 0.1, 0.22), pale)
	for i in NEEDED:
		_notches.append(_box(stela + Vector3(0, 0.3 + i * 0.17, 0.09), Vector3(0.28, 0.12, 0.03), _empty))
	_state = Label3D.new()
	_state.font_size = 48
	_state.pixel_size = 0.0022
	_state.outline_size = 8
	_state.position = stela + Vector3(0, 1.74, 0.1)
	add_child(_state)
	var solid := StaticBody3D.new()
	for spec: Array in [[Vector3(0, 0.45, -0.05), Vector3(1.5, 0.9, 0.75)], [stela + Vector3(0, 1.0, 0), Vector3(0.42, 2.0, 0.16)]]:
		var shape := CollisionShape3D.new()
		var volume := BoxShape3D.new()
		volume.size = spec[1]
		shape.shape = volume
		shape.position = spec[0]
		solid.add_child(shape)
	add_child(solid)
	# Three separate coils on slim posts: a copper winding on a stone former.
	for i in COILS.size():
		var z: float = COILS[i]
		var mat := _paint(Color(0.9, 0.5, 0.22), 0.05, 0.7)
		_coil_mats.append(mat)
		var coil := Node3D.new()
		coil.name = "Coil%d" % i
		coil.position = Vector3(0, COIL_Y, z)
		add_child(coil)
		var former := TorusMesh.new()
		former.inner_radius = COIL_R - 0.045
		former.outer_radius = COIL_R + 0.045
		former.rings = 40
		var ring := _part(former, Vector3.ZERO, dark, coil)
		ring.rotation.x = PI / 2.0
		var winding: Array = []
		const TURNS := 46
		const PER := 12
		for k in TURNS * PER + 1:
			var around := TAU * k / (TURNS * PER)
			var twist := TAU * k / PER
			var radial := Vector3(cos(around), sin(around), 0)
			winding.append(radial * (COIL_R + cos(twist) * 0.062) + Vector3(0, 0, sin(twist) * 0.062))
		coil.add_child(Shapes.surface(Shapes.tube(winding, [Vector2(0.0115, 0.0115)], 5), mat))
		for side: float in [-1.0, 1.0]:
			var x := side * (COIL_R + 0.2)
			_can(Vector3(x, COIL_Y / 2.0, z), 0.028, COIL_Y, dark, self, 8)
			_can(Vector3(x, 0.03, z), 0.11, 0.06, stone, self, 8)
			_box(Vector3(side * (COIL_R + 0.12), COIL_Y, z), Vector3(0.18, 0.06, 0.06), pale)
		# Its lead, down a post and along the floor to the altar.
		var x := COIL_R + 0.2 + i * 0.045
		add_child(Shapes.surface(Shapes.tube([Vector3(COIL_R + 0.1, COIL_Y - 0.08, z), Vector3(x, COIL_Y - 0.3, z),
			Vector3(x, 0.12, z), Vector3(x - 0.06, 0.04, z - 0.15), Vector3(x - 0.1, 0.04, 0.55), Vector3(0.55 - i * 0.07, 0.04, 0.4),
			Vector3(0.5 - i * 0.07, 0.35, 0.28)], [Vector2(0.02, 0.02)], 6), copper))
	# Grown maize beside the altar once the count has been won.
	_maize = Node3D.new()
	_maize.position = Vector3(-1.0, 0, -0.1)
	add_child(_maize)
	var leaf := _paint(Color(0.28, 0.55, 0.16), 0.1)
	var cob := _paint(Color(0.96, 0.76, 0.2), 0.25)
	for stalk: Vector3 in [Vector3(-0.1, 0, 0), Vector3(0.1, 0, 0.08), Vector3(0.02, 0, -0.1)]:
		_can(stalk + Vector3(0, 0.55, 0), 0.022, 1.1, leaf, _maize, 6)
		for k in 5:
			_box(stalk + Vector3(0, 0.25 + k * 0.18, 0), Vector3(0.32, 0.012, 0.06), leaf, _maize).rotation = Vector3(0, k * 1.9, 0.45)
		_can(stalk + Vector3(0.04, 0.75, 0), 0.04, 0.17, cob, _maize, 8)
