extends Node3D
## The Sigil Press as a piece of salvaged metric hardware: an eight-sided deck of riveted
## plate and circuitry, a raised rim carrying every control, a sensor head riding a ring
## round the data cloud, and a stamping head beside the press wheel. The parts are named
## as observatory.gd looks for them, so this file is the whole of the machine's look.

const Ship := preload("res://scenes/escape/observatory_ship.gd")
const Shapes := preload("res://scenes/escape/hall_atrium_mesh.gd")

const RIM_Y := 0.46          ## Top of the control rim.
const CONTROL_R := 2.2
const CLOUD := Vector3(0, 1.6, 0)
const HEAD_R := 1.2          ## The sensor ring's radius: it never reaches the deck.
const PRESS_ANGLE := 1.12
const GREEN := Color(0.25, 1.0, 0.5)
const CYAN := Color(0.2, 0.85, 1.0)
const PINK := Color(1.0, 0.3, 0.75)
const AMBER := Color(1.0, 0.62, 0.18)
## Where data runs: from the column round the deck to the press.
const CONDUIT := [Vector3(0.95, 0.3, -1.4), Vector3(1.5, 0.3, -0.75), Vector3(1.66, 0.3, 0.0),
	Vector3(1.45, 0.3, 0.7), Vector3(0.95, 0.3, 1.25), Vector3(0.75, 0.34, 1.6)]
## Control name -> [angle round the table, words on the rim].
const LABELS := {"sigil": [4.95, "SIGIL"], "az": [4.55, "AZIMUTH"], "el": [4.15, "ELEVATION"], "focus": [3.1, "FOCUS"],
	"help": [3.75, "HELP"], "reset": [3.5, "RESET"], "crank": [0.65, "PRESS"]}

const CIRCUIT := """
shader_type spatial;
render_mode cull_disabled;
// Dark board with lit traces and pulses running along them.
varying vec3 at;
float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453); }
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = at.xz * 2.6;
	vec2 id = floor(p);
	vec2 f = fract(p) - 0.5;
	float turn = step(0.5, hash(id));
	float along = turn > 0.5 ? f.x : f.y;
	float across = turn > 0.5 ? f.y : f.x;
	float used = step(0.45, hash(id + 7.0));
	float trace = (1.0 - smoothstep(0.04, 0.08, abs(across))) * used;
	float pad = (1.0 - smoothstep(0.07, 0.11, length(f))) * step(0.82, hash(id + 3.0));
	float pulse = smoothstep(0.75, 1.0, fract(along * 0.5 - TIME * 0.45 + hash(id + 1.0)));
	float rings = 1.0 - smoothstep(0.006, 0.018, abs(fract(length(at.xz) * 1.7) - 0.5));
	vec3 green = vec3(0.1, 0.9, 0.42);
	ALBEDO = vec3(0.05, 0.08, 0.07) + green * (trace * 0.18 + pad * 0.2);
	EMISSION = green * (trace * (0.22 + pulse * 1.4) + pad * 0.35 + rings * 0.18);
	METALLIC = 0.5;
	ROUGHNESS = 0.45;
}
"""

## Dark deck plates with slots, kept well below the machine in tone.
const FLOOR := """
shader_type spatial;
render_mode specular_disabled;
varying vec3 at;
float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453); }
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 tile = fract(at.xz);
	float seam = 1.0 - smoothstep(0.008, 0.02, min(min(tile.x, 1.0 - tile.x), min(tile.y, 1.0 - tile.y)));
	float slot = step(0.5, fract(at.x / 0.12)) * step(0.15, tile.y) * step(tile.y, 0.85);
	vec3 steel = vec3(0.11, 0.14, 0.14) * (0.7 + hash(floor(at.xz)) * 0.6);
	ALBEDO = steel * (1.0 - slot * 0.7) * (1.0 - seam * 0.8);
	ROUGHNESS = 1.0;
}
"""

var _metal: StandardMaterial3D
var _dark: StandardMaterial3D
var _rubber: StandardMaterial3D
var _copper: StandardMaterial3D
var _plate: ShaderMaterial


func _init() -> void:
	name = "SigilRig"
	_metal = _flat(Color(0.20, 0.23, 0.25), 0.0, 0.6)
	_dark = _flat(Color(0.07, 0.08, 0.09), 0.0, 0.55)
	_rubber = _flat(Color(0.02, 0.02, 0.024))
	_copper = _flat(Color(0.52, 0.28, 0.14), 0.0, 0.7)
	_plate = Ship.plate()
	_deck()
	_core()
	_sensor()
	_dial("AzimuthKnob", 4.55, CYAN, 14)
	_dial("ElevationKnob", 4.15, GREEN, 10)
	_focus()
	_selector()
	_wheel()
	_key("ResetButtonA", 3.5, AMBER)
	_key("ResetButtonB", 3.75, PINK)
	_press()
	_readouts()
	_labels()
	_cables()
	_surroundings()


func _flat(colour: Color, glow := 0.0, metal := 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colour
	mat.metallic = metal
	mat.roughness = 0.38 if metal > 0.0 else 0.7
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if glow > 0.0:
		mat.emission_enabled = true
		mat.emission = colour
		mat.emission_energy_multiplier = glow
	return mat


## A point round the table.
static func around(angle: float, radius: float, y: float) -> Vector3:
	return Vector3(cos(angle) * radius, y, sin(angle) * radius)


func _mesh(mesh: Mesh, mat: Material, at: Vector3, parent: Node3D, called := "") -> MeshInstance3D:
	var view := MeshInstance3D.new()
	view.mesh = mesh
	view.material_override = mat
	view.position = at
	if called != "":
		view.name = called
	parent.add_child(view)
	return view


func _box(at: Vector3, size: Vector3, mat: Material, parent: Node3D = self, called := "") -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _mesh(mesh, mat, at, parent, called)


func _can(at: Vector3, radius: float, height: float, mat: Material, parent: Node3D = self, sides := 28, called := "") -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = 0
	return _mesh(mesh, mat, at, parent, called)


func _torus(at: Vector3, radius: float, width: float, mat: Material, parent: Node3D = self) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.inner_radius = radius - width
	mesh.outer_radius = radius + width
	mesh.rings = 48
	mesh.ring_segments = 10
	return _mesh(mesh, mat, at, parent)


func _rod(path: Array, radius: float, mat: Material, parent: Node3D = self) -> void:
	parent.add_child(Shapes.surface(Shapes.tube(path, [Vector2(radius, radius)], 8), mat))


## Flat-faced rings of an eight-sided solid, from a profile of (radius, height).
func _facets(profile: Array, mat: Material, sides := 8) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	for i in profile.size() - 1:
		for k in sides:
			var a := TAU * (k + 0.5) / sides
			var b := TAU * (k + 1.5) / sides
			var p: Vector2 = profile[i]
			var q: Vector2 = profile[i + 1]
			for corner: Array in [[a, p], [a, q], [b, q], [a, p], [b, q], [b, p]]:
				tool.add_vertex(around(corner[0], (corner[1] as Vector2).x, (corner[1] as Vector2).y))
	tool.generate_normals()
	var plain := mat
	if mat is StandardMaterial3D:
		plain = mat.duplicate()
		(plain as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	_mesh(tool.commit(), plain, Vector3.ZERO, self)


func _deck() -> void:
	_facets([Vector2(3.05, -0.55), Vector2(3.15, 0.18), Vector2(2.88, RIM_Y - 0.02)], _plate)
	_facets([Vector2(2.88, RIM_Y - 0.02), Vector2(2.8, RIM_Y), Vector2(1.92, RIM_Y), Vector2(1.8, RIM_Y - 0.03)], _metal)
	_facets([Vector2(1.8, RIM_Y - 0.03), Vector2(1.72, 0.25)], _dark)
	var board := Shader.new()
	board.code = CIRCUIT
	var mat := ShaderMaterial.new()
	mat.shader = board
	_facets([Vector2(1.72, 0.25), Vector2(0.0, 0.25)], mat)
	# Seams of light round the deck.
	_facets([Vector2(3.165, 0.13), Vector2(3.17, 0.17)], _flat(CYAN, 1.5))
	_facets([Vector2(1.79, RIM_Y - 0.045), Vector2(1.775, RIM_Y - 0.075)], _flat(GREEN, 1.2))
	for k in 8:  # bolted corner braces
		var a := TAU * (k + 0.5) / 8.0
		_rod([around(a, 3.08, -0.55), around(a, 3.2, 0.18), around(a, 2.9, RIM_Y), around(a, 2.7, RIM_Y + 0.015)], 0.045, _dark)
		_can(around(a, 2.72, RIM_Y + 0.03), 0.06, 0.04, _copper, self, 8)


## The projector under the cloud, and the column that shows how good the image is.
func _core() -> void:
	_can(Vector3(0, 0.28, 0), 0.62, 0.07, _dark, self, 8)
	_can(Vector3(0, 0.325, 0), 0.4, 0.03, _flat(GREEN, 0.9), self, 8)
	_torus(Vector3(0, 0.33, 0), 0.52, 0.018, _metal)
	var at := Vector3(0.75, 0.25, -1.45)
	_can(at + Vector3.UP * 0.04, 0.17, 0.08, _metal)
	var glass := _flat(Color(0.5, 0.9, 1.0, 0.2))
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_can(at + Vector3.UP * 0.37, 0.12, 0.58, glass, self, 20, "AetherReservoir")
	var liquid := Node3D.new()
	liquid.name = "AetherLiquid"
	liquid.position = at + Vector3.UP * 0.08
	add_child(liquid)
	_can(Vector3(0, 0.27, 0), 0.07, 0.54, _flat(GREEN, 1.3), liquid)
	_can(at + Vector3.UP * 0.69, 0.15, 0.06, _metal)


## The sensor head, on a ring about the cloud. observatory.gd turns it with the aim; it is
## round the cloud's own centre, so no aim can drive it into the deck.
func _sensor() -> void:
	var mount := Node3D.new()
	mount.name = "TelescopeMount"
	mount.position = CLOUD
	add_child(mount)
	_torus(Vector3.ZERO, HEAD_R, 0.012, _flat(CYAN, 1.1), mount)  # level when the aim is level
	var head := Node3D.new()
	head.position = Vector3(0, 0, -HEAD_R)
	mount.add_child(head)
	_box(Vector3(0, 0, -0.03), Vector3(0.26, 0.2, 0.2), _dark, head)
	for k in 3:
		var lens := _can(Vector3(-0.07 + k * 0.07, 0.0 if k == 1 else -0.035, 0.1), 0.035 if k == 1 else 0.026, 0.08, _metal, head)
		lens.rotation.x = PI / 2.0
		var glow := _can(Vector3(-0.07 + k * 0.07, 0.0 if k == 1 else -0.035, 0.145), 0.024 if k == 1 else 0.016, 0.006, _flat(PINK, 2.0), head)
		glow.rotation.x = PI / 2.0
	for side: float in [-1.0, 1.0]:
		_box(Vector3(side * 0.17, 0, -0.04), Vector3(0.05, 0.13, 0.13), _copper, head)
		_rod([Vector3(side * 0.12, 0.08, -0.1), Vector3(side * 0.2, 0.16, -0.16)], 0.008, _metal, head)


## Where a control sits: a collar on the rim, which stays put under the turning part.
func _seat(angle: float, radius: float) -> Vector3:
	var at := around(angle, CONTROL_R, RIM_Y)
	_can(at + Vector3.UP * 0.012, radius + 0.05, 0.024, _dark, self, 8)
	return at


func _dial(called: String, angle: float, colour: Color, notches: int) -> void:
	var at := _seat(angle, 0.28)
	var dial := _can(at + Vector3.UP * 0.085, 0.25, 0.12, _metal, self, 32, called)
	_torus(Vector3(0, 0.062, 0), 0.19, 0.014, _flat(colour, 1.6), dial)
	_can(Vector3(0, 0.075, 0), 0.09, 0.05, _dark, dial, 6)
	_box(Vector3(0, 0.07, -0.17), Vector3(0.035, 0.02, 0.14), _flat(colour, 2.0), dial)
	for k in notches:
		var a := TAU * k / notches
		_box(Vector3(cos(a) * 0.255, 0, sin(a) * 0.255), Vector3(0.05, 0.1, 0.05), _dark, dial).rotation.y = -a


## A stack of lens rings.
func _focus() -> void:
	var at := _seat(3.1, 0.3)
	var dial := _can(at + Vector3.UP * 0.06, 0.27, 0.07, _dark, self, 32, "FocusRing")
	var glass := _flat(Color(0.3, 0.9, 1.0, 0.45), 0.8)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_torus(Vector3(0, 0.05, 0), 0.22, 0.035, _metal, dial)
	_torus(Vector3(0, 0.09, 0), 0.14, 0.028, _copper, dial)
	_can(Vector3(0, 0.09, 0), 0.11, 0.025, glass, dial)
	_box(Vector3(0, 0.07, -0.24), Vector3(0.04, 0.04, 0.09), _flat(PINK, 2.0), dial)


## Five faces, one lit per sigil.
func _selector() -> void:
	var at := _seat(4.95, 0.27)
	var drum := _can(at + Vector3.UP * 0.12, 0.23, 0.19, _plate, self, 5, "SigilSelector")
	for k in 5:
		var a := TAU * (k + 0.5) / 5.0
		_box(Vector3(sin(a) * 0.19, 0.03, cos(a) * 0.19), Vector3(0.08, 0.06, 0.02), _flat(GREEN, 1.5), drum).rotation.y = a
	_can(Vector3(0, 0.11, 0), 0.1, 0.04, _metal, drum, 5)


## A heavy rotor with three grips, and the bar that holds it while the image is wrong.
func _wheel() -> void:
	var at := _seat(0.65, 0.4)
	var wheel := _can(at + Vector3.UP * 0.09, 0.36, 0.12, _metal, self, 40, "Crank")
	_torus(Vector3(0, 0.065, 0), 0.3, 0.022, _flat(AMBER, 1.2), wheel)
	_can(Vector3(0, 0.09, 0), 0.1, 0.07, _dark, wheel, 8)
	for k in 3:
		var a := TAU * k / 3.0
		_box(Vector3(cos(a) * 0.17, 0.07, sin(a) * 0.17), Vector3(0.25, 0.035, 0.055), _dark, wheel).rotation.y = -a
		_can(Vector3(cos(a) * 0.29, 0.14, sin(a) * 0.29), 0.04, 0.14, _rubber, wheel)
	var lock := Node3D.new()
	lock.name = "CrankLock"
	# Hinged on the inner edge; it lies across the wheel until it is lifted.
	lock.position = around(0.65, CONTROL_R - 0.42, RIM_Y + 0.27)
	lock.rotation.y = PI / 2.0 - 0.65
	add_child(lock)
	_box(Vector3(0, 0, 0.36), Vector3(0.09, 0.05, 0.72), _flat(Color(1.0, 0.22, 0.2), 0.8), lock)
	_can(Vector3.ZERO, 0.05, 0.14, _dark, lock).rotation.z = PI / 2.0
	_rod([around(0.65, CONTROL_R - 0.42, RIM_Y), around(0.65, CONTROL_R - 0.42, RIM_Y + 0.27)], 0.035, _metal)


func _key(called: String, angle: float, colour: Color) -> void:
	var at := _seat(angle, 0.17)
	var key := _box(at + Vector3.UP * 0.065, Vector3(0.24, 0.08, 0.24), _dark, self, called)
	key.rotation.y = PI / 2.0 - angle
	_box(Vector3(0, 0.05, 0), Vector3(0.18, 0.025, 0.18), _flat(colour, 1.2), key)


## The stamping head: two rams, a crown, and the glyph plate it comes down on.
func _press() -> void:
	var at := around(PRESS_ANGLE, CONTROL_R, RIM_Y)
	var frame := Node3D.new()
	frame.position = at
	frame.rotation.y = PI / 2.0 - PRESS_ANGLE
	add_child(frame)
	_box(Vector3(0, 0.015, 0), Vector3(0.66, 0.03, 0.62), _dark, frame)
	for side: float in [-1.0, 1.0]:
		_can(Vector3(side * 0.29, 0.5, -0.2), 0.045, 0.96, _metal, frame)
		_can(Vector3(side * 0.29, 0.2, -0.2), 0.065, 0.36, _dark, frame)
		_rod([Vector3(side * 0.29, 0.98, -0.2), Vector3(side * 0.38, 0.6, -0.34), Vector3(side * 0.34, 0.02, -0.34)], 0.018, _copper, frame)
	_box(Vector3(0, 1.02, -0.17), Vector3(0.74, 0.12, 0.2), _plate, frame)
	_box(Vector3(0, 1.02, -0.065), Vector3(0.5, 0.025, 0.006), _flat(GREEN, 1.6), frame)
	var drum := _can(at + Vector3.UP * 1.18, 0.11, 0.11, _metal, self, 16, "LayerDrum")
	for k in 4:
		var a := TAU * k / 4.0
		_box(Vector3(cos(a) * 0.11, 0, sin(a) * 0.11), Vector3(0.03, 0.08, 0.03), _flat(AMBER, 1.5), drum)
	var platen := Node3D.new()
	platen.name = "PressPlaten"
	platen.position = at + Vector3.UP * 0.59
	platen.rotation.y = frame.rotation.y
	add_child(platen)
	_box(Vector3(0, 0, 0), Vector3(0.44, 0.07, 0.44), _metal, platen)
	_box(Vector3(0, -0.04, 0), Vector3(0.34, 0.02, 0.34), _flat(PINK, 1.0), platen)
	_can(Vector3(0, 0.2, 0), 0.05, 0.34, _dark, platen)
	var plate := _box(at + Vector3.UP * 0.04, Vector3(0.42, 0.02, 0.42), _dark, self, "InscriptionPlate")
	plate.rotation.y = frame.rotation.y


## A needle gauge and three status lamps on the rim.
func _readouts() -> void:
	var gauge := around(2.72, CONTROL_R, RIM_Y)
	_can(gauge + Vector3.UP * 0.03, 0.22, 0.06, _dark, self, 24)
	_can(gauge + Vector3.UP * 0.062, 0.18, 0.006, _flat(Color(0.05, 0.22, 0.14), 0.8), self, 24)
	for k in 9:
		var a := -1.2 + k * 0.3
		_box(gauge + Vector3(sin(a) * 0.15, 0.068, -cos(a) * 0.15), Vector3(0.012, 0.004, 0.03), _flat(GREEN, 1.5)).rotation.y = -a
	var needle := Node3D.new()
	needle.name = "GaugeNeedle"
	needle.position = gauge + Vector3.UP * 0.08
	add_child(needle)
	_box(Vector3(0, 0, -0.07), Vector3(0.016, 0.008, 0.16), _flat(PINK, 2.0), needle)
	var names := ["AetherLamp", "ReadyLamp", "WarningLamp"]
	for i in 3:
		var angle := 0.1 - i * 0.09
		var at := around(angle, CONTROL_R + 0.1, RIM_Y)
		_can(at + Vector3.UP * 0.015, 0.075, 0.03, _metal, self, 8)
		_can(at + Vector3.UP * 0.055, 0.045, 0.06, _dark, self, 12, names[i])


func _labels() -> void:
	for id: String in LABELS:
		var angle: float = LABELS[id][0]
		var label := Label3D.new()
		label.text = LABELS[id][1]
		label.font_size = 48
		label.pixel_size = 0.0024 if label.text.length() > 6 else 0.0028
		label.modulate = Color(0.7, 1.0, 0.82)
		label.outline_size = 10
		label.outline_modulate = Color(0.0, 0.1, 0.05)
		# Flat on the rim outside the control, read from the player's side.
		label.position = around(angle, 2.66, RIM_Y + 0.035)
		label.rotation = Vector3(-PI / 2.0, PI / 2.0 - angle, 0)
		add_child(label)


## Data conduit, and looms spilling over the edge to the floor.
func _cables() -> void:
	_rod(CONDUIT, 0.045, _dark)
	for i in CONDUIT.size():
		_torus(CONDUIT[i], 0.062, 0.012, _copper).rotation.x = PI / 2.0
	var random := RandomNumberGenerator.new()
	random.seed = 1999
	var colours := [_rubber, _rubber, _copper, _flat(Color(0.28, 0.05, 0.04)), _flat(Color(0.03, 0.16, 0.1))]
	for a: float in [0.2, 2.2, 3.95, 5.35]:
		for strand in 5:
			var spread := a + random.randf_range(-0.14, 0.14)
			_rod([around(spread, 2.85, 0.35), around(spread, 3.3, 0.2), around(spread + random.randf_range(-0.1, 0.1), 3.4, -0.4),
				around(spread + random.randf_range(-0.2, 0.2), 3.9, -0.86), around(spread + random.randf_range(-0.3, 0.3), 5.4, -0.88)],
				random.randf_range(0.02, 0.045), colours[strand])


## The cabin round the machine: grated deck plates and stacks of old hardware, kept well
## outside the player's walk so nothing stands in the way of the table.
func _surroundings() -> void:
	var grate := Shader.new()
	grate.code = FLOOR
	var floor := ShaderMaterial.new()
	floor.shader = grate
	var plane := PlaneMesh.new()
	plane.size = Vector2(30, 30)
	_mesh(plane, floor, Vector3(0, -0.92, 0), self)
	var random := RandomNumberGenerator.new()
	random.seed = 2077
	for k in 18:
		var a := TAU * k / 18.0
		var at := around(a, random.randf_range(9.0, 10.5), -0.9)
		var height := random.randf_range(1.4, 3.4)
		var stack := _box(at + Vector3.UP * height / 2.0, Vector3(1.5, height, 0.8), _plate)
		stack.rotation.y = PI / 2.0 - a
		for row in int(height * 3.0):
			var colour: Color = [GREEN, GREEN, CYAN, AMBER][random.randi() % 4]
			_box(Vector3(random.randf_range(-0.4, 0.4), -height / 2.0 + 0.3 + row * 0.3, -0.41), Vector3(random.randf_range(0.08, 0.45), 0.035, 0.01),
				_flat(colour, 1.3), stack)
		_rod([at + Vector3.UP * height, around(a + 0.17, 10.0, height + 0.2), around(a + 0.35, 9.8, -0.9 + random.randf_range(1.4, 3.0))], 0.035, _rubber)
