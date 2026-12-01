extends Node3D
## The hall's west exit and the night outside it. The doors stay sealed until every
## winnable minigame is won; then pressing them swings them open (saved), and the player
## can walk out to the time machine.
##
## room.gd adds this node and calls configure() with the west door.

signal message(text: String)
signal unlocked

const Geometry := preload("res://scenes/escape/hub_geometry.gd")
const TimeMachine := preload("res://scenes/exit/time_machine.gd")
const ExitRules := preload("res://scenes/exit/exit_rules.gd")
const OPENED_FLAG := "exit_opened"
const WALL_X := -11.18                      ## Where the hall's west wall stands.
const YARD := Rect2(-19.4, -5.0, 8.4, 10.0) ## x, z of the courtyard floor.
const MACHINE_AT := Vector3(-15.8, 0, 0)

var door: DoubleDoor
var machine: Interactable
var outside: Node3D                ## Everything beyond the doors; hidden while shut.
var _seal_mesh: MeshInstance3D     ## The wall behind the doors, gone once they open.
var _seal_shape: CollisionShape3D


func configure(west_door: DoubleDoor) -> void:
	name = "ExitCourtyard"
	door = west_door
	door.show_gap = false  # The real outdoors shows through, not a white glare.
	door.prompt = "Open the exit"
	_build_seal()
	_build_outside()
	door.opened.connect(_on_door_opened)
	MiniGames.ended.connect(func(_id: String, _result: Dictionary): refresh())
	if bool(Game.get_flag(OPENED_FLAG, false)) and ExitRules.passed():
		door.set_open(true, false)
		_clear_doorway()
	else:
		outside.hide()
		refresh()


func is_open() -> bool:
	return _seal_shape.disabled


## Brings the doors up to date with the wins so far.
func refresh() -> void:
	if is_open():
		return
	var was := door.unlocked
	door.unlocked = ExitRules.passed()
	if not door.unlocked:
		door.locked_message = "I'm afraid I can't let you back to your time machine until you've passed the tests. Still to pass: %s." \
			% ", ".join(ExitRules.remaining_titles())
	elif not was:
		unlocked.emit()
		message.emit("Every test is passed. The exit has unlatched.")


func _on_door_opened() -> void:
	Game.set_flag(OPENED_FLAG)
	Sound.play_at("door", door.global_position + Vector3.UP * 1.4, self)
	_clear_doorway()


func _clear_doorway() -> void:
	outside.show()
	_seal_mesh.hide()
	_seal_shape.disabled = true
	door.unlocked = true
	door.monitorable = false  # Open doors offer nothing more to press.


func _build_seal() -> void:
	var size := Vector3(0.15, 2.7, 3.2)
	var at := Vector3(WALL_X, size.y / 2.0, 0)
	_seal_mesh = Geometry.box(self, at, size, Geometry.surface(Color(0.10, 0.13, 0.15), 0.3, .62))
	var body := StaticBody3D.new()
	body.position = at
	_seal_shape = CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	_seal_shape.shape = shape
	body.add_child(_seal_shape)
	add_child(body)


func _build_outside() -> void:
	outside = Node3D.new()
	outside.name = "Outside"
	add_child(outside)
	var centre := Vector3(YARD.get_center().x, 0, YARD.get_center().y)
	var ground := Geometry.material(Color(0.03, 0.045, 0.055), 0.2)
	var paving := Geometry.surface(Color(0.15, 0.17, 0.19), 0.2, .75)
	Geometry.floor_tiles(outside, centre, YARD.size, ground, paving)
	var stone := Geometry.surface(Color(0.11, 0.13, 0.15), 0.2, .7)
	var glow := Geometry.material(Color(0.3, 0.85, 1.0), 0.0, 1.4)
	# Parapets on three sides: low to see the sky over, with unseen height to stop a hop.
	_parapet(Vector3(YARD.position.x, 0, 0), Vector3(0.3, 1.0, YARD.size.y), stone, glow)
	for z: float in [YARD.position.y, YARD.end.y]:
		_parapet(Vector3(centre.x, 0, z), Vector3(YARD.size.x, 1.0, 0.3), stone, glow)
	# A lit path from the doors to the machine's dais.
	for i in 4:
		for z: float in [-0.9, 0.9]:
			Geometry.box(outside, Vector3(-11.6 - i * 0.6, 0.025, z), Vector3(0.26, 0.02, 0.07), glow)
	Geometry.lamp(outside, Vector3(-12.2, 3.0, 0), Color(0.55, 0.7, 1.0), 6.0, 0.8)
	_build_stars(centre)
	machine = TimeMachine.new()
	machine.position = MACHINE_AT
	machine.rotation.y = PI / 2.0  # The console faces the doors.
	machine.message.connect(func(text: String): message.emit(text))
	outside.add_child(machine)


func _parapet(at: Vector3, size: Vector3, stone: Material, glow: Material) -> void:
	Geometry.box(outside, at + Vector3(0, size.y / 2.0, 0), size, stone)
	Geometry.box(outside, at + Vector3(0, size.y + 0.02, 0), Vector3(size.x, 0.03, size.z) * Vector3(0.9, 1, 0.9), glow)
	var body := StaticBody3D.new()
	body.position = at + Vector3(0, 1.75, 0)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(size.x, 3.5, size.z)
	shape.shape = box
	body.add_child(shape)
	outside.add_child(body)


## A dome of small unlit points, batched into one draw.
func _build_stars(centre: Vector3) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1963
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE * 0.12
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.85, 0.9, 1.0)
	mesh.material = mat
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = 420
	for i in multi.instance_count:
		var yaw := rng.randf() * TAU
		var height := rng.randf_range(0.03, 1.0)
		var flat := sqrt(1.0 - height * height)
		var at := centre + Vector3(cos(yaw) * flat, height, sin(yaw) * flat) * 40.0
		multi.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * rng.randf_range(0.4, 1.3)), at))
	var view := MultiMeshInstance3D.new()
	view.name = "Stars"
	view.multimesh = multi
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	outside.add_child(view)
