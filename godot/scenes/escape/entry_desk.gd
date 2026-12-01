extends Node3D
## The front desk just inside the entrance, circa 1963: a walnut writing desk on splayed
## brass-footed legs with a swivel chair, a green-shaded lamp, trays, and within reach of
## whoever sits there a rotary telephone at the right hand and, out of step with the
## period, a flat keyboard in front of the left. A hologram of the hall stands beyond. The controls mat and the "next test" card lie on top (added by room.gd).
## Desk space: the visitor stands at -X, the officer sits at +X.

const Geometry := preload("res://scenes/escape/hub_geometry.gd")
const Shapes := preload("res://scenes/escape/hall_atrium_mesh.gd")

const TOP := 0.76
const MIDDLE_X := -3.5               ## The middle of the hall, for the hologram.
## The officer sits at +X, facing -X, centred on z -0.1: their right hand is toward -Z.
const SEAT_Z := -0.1
const KEYBOARD_AT := Vector3(0.31, TOP, 0.08)
const PHONE_AT := Vector3(0.3, TOP, -0.49)
const SIZE := Vector2(0.92, 2.3)    ## Depth (x) and width (z).

const HOLOGRAM := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
// Cyan light with drifting scan lines.
uniform float strength = 0.55;
varying vec3 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float scan = 0.65 + 0.35 * step(0.5, fract(at.y * 90.0 - TIME * 3.0));
	float flicker = 0.92 + 0.08 * sin(TIME * 23.0);
	ALBEDO = vec3(0.15, 0.85, 1.0);
	ALPHA = strength * scan * flicker;
}
"""

var chair: Node3D
var _map: Node3D
var _beacon: Node3D
var _walnut: StandardMaterial3D
var _walnut_dark: StandardMaterial3D
var _brass: StandardMaterial3D
var _black: StandardMaterial3D
var _cream: StandardMaterial3D
var _green: StandardMaterial3D
var _leather: StandardMaterial3D
var _chrome: StandardMaterial3D
var _holo: ShaderMaterial
var _holo_faint: ShaderMaterial
var _time := 0.0


func _ready() -> void:
	name = "EntryDesk"
	_walnut = _flat(Color(0.34, 0.18, 0.08), 0.03)
	_walnut_dark = _flat(Color(0.20, 0.10, 0.045), 0.02)
	_brass = _flat(Color(0.76, 0.58, 0.27), 0.08, 0.7)
	_black = _flat(Color(0.035, 0.035, 0.04), 0.0)
	_cream = _flat(Color(0.88, 0.83, 0.68), 0.04)
	_green = _flat(Color(0.12, 0.34, 0.22), 0.25)
	_leather = _flat(Color(0.34, 0.12, 0.08), 0.03)
	_chrome = _flat(Color(0.76, 0.78, 0.80), 0.06, 0.75)
	var shader := Shader.new()
	shader.code = HOLOGRAM
	_holo = ShaderMaterial.new()
	_holo.shader = shader
	_holo_faint = ShaderMaterial.new()
	_holo_faint.shader = shader
	_holo_faint.set_shader_parameter("strength", 0.1)
	_desk()
	_chair()
	_lamp(Vector3(0.22, TOP, -1.0))
	_telephone(PHONE_AT)
	_trays(Vector3(0.16, TOP, 0.58))
	_keyboard(KEYBOARD_AT)
	_hologram(Vector3(0.16, TOP, 0.92))
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var volume := BoxShape3D.new()
	volume.size = Vector3(SIZE.x, TOP, SIZE.y)
	shape.shape = volume
	shape.position.y = TOP / 2.0
	body.add_child(shape)
	add_child(body)


func _flat(colour: Color, glow: float, metal := 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colour
	mat.metallic = metal
	mat.roughness = 0.3 if metal > 0.0 else 0.55
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if glow > 0.0:
		mat.emission_enabled = true
		mat.emission = colour
		mat.emission_energy_multiplier = glow
	return mat


func _box(at: Vector3, size: Vector3, mat: Material, parent: Node3D = self, turn := Vector3.ZERO) -> void:
	Geometry.box(parent, at, size, mat).rotation = turn


func _rod(path: Array, thick: float, thin: float, mat: Material, parent: Node3D = self) -> void:
	var radii: Array = []
	for i in path.size():
		var r := lerpf(thick, thin, float(i) / maxi(1, path.size() - 1))
		radii.append(Vector2(r, r))
	parent.add_child(Shapes.surface(Shapes.tube(path, radii, 10), mat))


func _turned(at: Vector3, profile: Array, mat: Material, parent: Node3D = self) -> void:
	parent.add_child(Shapes.surface(Shapes.lathe(at, profile, 24), mat))


func _desk() -> void:
	_box(Vector3(0, TOP - 0.025, 0), Vector3(SIZE.x, 0.05, SIZE.y), _walnut)
	_box(Vector3(0, TOP - 0.055, 0), Vector3(SIZE.x - 0.05, 0.012, SIZE.y - 0.05), _brass)
	# A drawer pedestal at each end, and a slatted front toward the visitor.
	for side: float in [-1.0, 1.0]:
		var z := side * (SIZE.y / 2.0 - 0.3)
		_box(Vector3(0.02, 0.45, z), Vector3(SIZE.x - 0.16, 0.48, 0.46), _walnut_dark)
		for k in 3:
			_box(Vector3(SIZE.x / 2.0 - 0.055, 0.31 + k * 0.145, z), Vector3(0.015, 0.125, 0.41), _walnut)
			_rod([Vector3(SIZE.x / 2.0 - 0.035, 0.31 + k * 0.145, z - 0.07), Vector3(SIZE.x / 2.0 - 0.035, 0.31 + k * 0.145, z + 0.07)], 0.009, 0.009, _brass)
		for x: float in [-1.0, 1.0]:
			var head := Vector3(x * (SIZE.x / 2.0 - 0.12), 0.24, side * (SIZE.y / 2.0 - 0.14))
			var foot := head + Vector3(x * 0.08, -0.24, side * 0.08)
			_rod([head, foot], 0.036, 0.017, _walnut_dark)
			_rod([foot + (head - foot) * 0.18, foot], 0.022, 0.019, _brass)
	_box(Vector3(-SIZE.x / 2.0 + 0.09, 0.48, 0), Vector3(0.03, 0.4, SIZE.y - 1.1), _walnut_dark)
	var count := 17
	for i in count:
		var z := -0.55 + i * 1.1 / (count - 1)
		_box(Vector3(-SIZE.x / 2.0 + 0.07, 0.48, z), Vector3(0.02, 0.42, 0.032), _walnut)


## A swivel chair on a five-star foot; it turns with its occupant (+Z is its front).
func _chair() -> void:
	chair = Node3D.new()
	chair.name = "Chair"
	chair.position = Vector3(0.78, 0, -0.1)
	add_child(chair)
	for k in 5:
		var a := TAU * k / 5.0
		var out := Vector3(cos(a), 0, sin(a))
		_rod([Vector3(0, 0.12, 0), out * 0.28 + Vector3.UP * 0.05], 0.025, 0.018, _chrome, chair)
		_turned(out * 0.28, [Vector2(0.0, 0.005), Vector2(0.028, 0.02), Vector2(0.028, 0.04), Vector2(0.0, 0.055)], _black, chair)
	_rod([Vector3(0, 0.1, 0), Vector3(0, 0.46, 0)], 0.035, 0.035, _chrome, chair)
	_box(Vector3(0, 0.49, 0.03), Vector3(0.46, 0.08, 0.44), _leather, chair)
	_box(Vector3(0, 0.87, -0.23), Vector3(0.42, 0.46, 0.07), _leather, chair, Vector3(-0.1, 0, 0))
	_rod([Vector3(0, 0.46, -0.18), Vector3(0, 0.55, -0.27), Vector3(0, 0.72, -0.26)], 0.022, 0.022, _chrome, chair)


func _lamp(at: Vector3) -> void:
	_turned(at, [Vector2(0.0, 0.002), Vector2(0.09, 0.002), Vector2(0.08, 0.025), Vector2(0.02, 0.035)], _brass)
	_rod([at + Vector3.UP * 0.03, at + Vector3(0, 0.26, 0), at + Vector3(-0.05, 0.34, 0.02)], 0.011, 0.011, _brass)
	_turned(at + Vector3(-0.07, 0.3, 0.02), [Vector2(0.12, 0.0), Vector2(0.09, 0.07), Vector2(0.03, 0.1), Vector2(0.0, 0.105)], _green)
	_turned(at + Vector3(-0.07, 0.298, 0.02), [Vector2(0.1, 0.004), Vector2(0.0, 0.006)], _flat(Color(1.0, 0.88, 0.62), 1.6))


func _telephone(at: Vector3) -> void:
	var phone := Node3D.new()
	phone.name = "Telephone"
	phone.position = at
	phone.rotation.y = PI + 0.35  # Dial toward the chair, turned a little to the right hand.
	add_child(phone)
	_box(Vector3(0, 0.04, 0), Vector3(0.16, 0.08, 0.2), _black, phone)
	_turned(Vector3(-0.025, 0.08, 0), [Vector2(0.0, 0.016), Vector2(0.058, 0.012), Vector2(0.062, 0.0)], _chrome, phone)
	for k in 10:
		var a := TAU * k / 12.0
		_turned(Vector3(-0.025 + cos(a) * 0.042, 0.094, sin(a) * 0.042), [Vector2(0.0, 0.004), Vector2(0.008, 0.002)], _black, phone)
	_rod([Vector3(0.045, 0.12, -0.12), Vector3(0.05, 0.14, -0.06), Vector3(0.05, 0.14, 0.06), Vector3(0.045, 0.12, 0.12)], 0.022, 0.022, _black, phone)
	for side: float in [-1.0, 1.0]:
		_turned(Vector3(0.045, 0.085, side * 0.12), [Vector2(0.0, 0.0), Vector2(0.036, 0.01), Vector2(0.026, 0.042)], _black, phone)


func _trays(at: Vector3) -> void:
	for level in 2:
		var y := 0.015 + level * 0.07
		_box(at + Vector3(0, y, 0), Vector3(0.26, 0.012, 0.2), _walnut_dark)
		_box(at + Vector3(0, y + 0.015, 0.005), Vector3(0.22, 0.016, 0.17), _cream)
		for x: float in [-0.12, 0.12]:
			_box(at + Vector3(x, y + 0.035, -0.095), Vector3(0.012, 0.07, 0.012), _brass)


## A thin modern board with softly lit keys under the officer's hands, its space bar
## nearest them.
func _keyboard(at: Vector3) -> void:
	var board := Node3D.new()
	board.name = "Keyboard"
	board.position = at
	add_child(board)
	_box(Vector3(0, 0.012, 0), Vector3(0.16, 0.02, 0.38), _chrome, board)
	var glow := _flat(Color(0.35, 0.9, 1.0), 0.8)
	for row in 4:
		for column in 12:
			_box(Vector3(-0.054 + row * 0.028, 0.026, -0.154 + column * 0.028), Vector3(0.021, 0.008, 0.022),
				glow if (row * 5 + column * 3) % 11 == 0 else _black, board)
	_box(Vector3(0.058, 0.026, 0.0), Vector3(0.022, 0.008, 0.15), _black, board)


## A puck throwing up a little turning model of the hall, the next place marked.
func _hologram(at: Vector3) -> void:
	_turned(at, [Vector2(0.0, 0.004), Vector2(0.12, 0.004), Vector2(0.11, 0.035), Vector2(0.07, 0.045), Vector2(0.0, 0.045)], _chrome)
	_turned(at + Vector3.UP * 0.047, [Vector2(0.07, 0.0), Vector2(0.0, 0.002)], _flat(Color(0.3, 0.9, 1.0), 1.5))
	var beam := Shapes.surface(Shapes.lathe(at, [Vector2(0.07, 0.05), Vector2(0.2, 0.28)], 28), _holo_faint)
	add_child(beam)
	_map = Node3D.new()
	_map.name = "Hologram"
	_map.position = at + Vector3.UP * 0.3
	add_child(_map)
	var screen := Node3D.new()
	_map.add_child(screen)
	# Walls of the hall and the six chambers, at one to eighty.
	for wall: Array in [[Vector3(0, 0, -0.1), Vector3(0.362, 0.025, 0.004)], [Vector3(0, 0, 0.1), Vector3(0.362, 0.025, 0.004)],
			[Vector3(-0.181, 0, 0), Vector3(0.004, 0.025, 0.2)], [Vector3(0.181, 0, 0), Vector3(0.004, 0.025, 0.2)]]:
		_holo_box(screen, wall[0], wall[1])
	for room: Vector2 in [Vector2(-13, -11.2), Vector2(-5.5, -11.2), Vector2(2, -11.2), Vector2(-14, 11.2), Vector2(-7, 11.2),
			Vector2(0, 11.2), Vector2(7, 11.2), Vector2(14.2, 0)]:
		_holo_box(screen, Vector3(room.x - MIDDLE_X, 0, room.y) * 0.0125, Vector3(0.07, 0.04, 0.07))
	_beacon = Node3D.new()
	_beacon.name = "Beacon"
	screen.add_child(_beacon)
	_holo_box(_beacon, Vector3(0, 0.065, 0), Vector3(0.022, 0.05, 0.022))
	_holo_box(_beacon, Vector3(0, 0.025, 0), Vector3(0.012, 0.012, 0.012))


func _holo_box(parent: Node3D, at: Vector3, size: Vector3) -> void:
	var view := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	view.mesh = mesh
	view.material_override = _holo
	view.position = at
	parent.add_child(view)


## Moves the hologram's marker over a place in the hall.
func mark(place: Vector3) -> void:
	_beacon.position = Vector3(place.x - MIDDLE_X, 0, place.z) * 0.0125


func _process(delta: float) -> void:
	_time += delta
	_map.rotation.y = _time * 0.35
	_beacon.position.y = absf(sin(_time * 3.0)) * 0.012
