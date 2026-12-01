extends Node3D
## 04 Workshop dressed as a 1955 machine room: industrial blue paint, racks and consoles
## round the walls, wall sockets, and a short extension cord that wanders into the hall.
## Chamber space: the entrance is at -Z, the portal ring's wall at +Z and east is +X.
## The portal ring, the platform and the middle of the floor are left alone.

const Geometry := preload("res://scenes/escape/hub_geometry.gd")
const Carpet := preload("res://scenes/escape/workshop_carpet.gd")

const PAINT := Color(0.22, 0.40, 0.55)
const RACK_DEPTH := 0.4
const RACK_TOP := 3.35
const SOCKET_HEIGHT := 0.4
## The east-wall socket the extension cord is plugged into (on the wall face).
const CORD_SOCKET := Vector3(3.07, SOCKET_HEIGHT, -1.9)
## Floor run from below that socket, out of the doorway and a little way into the hall.
const CORD_RUN := [Vector3(2.88, 0.045, -1.9), Vector3(2.55, 0.04, -2.15), Vector3(2.0, 0.04, -2.1),
	Vector3(1.45, 0.04, -2.45), Vector3(1.05, 0.04, -3.0), Vector3(1.12, 0.04, -3.6),
	Vector3(0.78, 0.04, -4.05), Vector3(0.9, 0.04, -4.5)]

## Each cabinet's modules from the bottom up: [kind, height].
const STACKS := [
	[["vent", 0.55], ["switches", 0.42], ["tubes", 0.8], ["lamps", 0.62], ["meters", 0.48]],
	[["vent", 0.5], ["patch", 0.7], ["buttons", 0.35], ["scope", 0.78], ["lamps", 0.54]],
	[["vent", 0.45], ["lamps", 0.55], ["switches", 0.4], ["tape", 1.05], ["meters", 0.42]],
	[["vent", 0.6], ["tubes", 0.75], ["meters", 0.45], ["patch", 0.62], ["buttons", 0.45]],
]

const LAMP_SHADER := """
shader_type spatial;
render_mode unshaded;
// Indicator lamps: each holds, then flips, at its own pace.
varying flat vec4 data;
varying flat vec4 tint;
void vertex() { data = INSTANCE_CUSTOM; tint = COLOR; }
float hash(float n) { return fract(sin(n) * 43758.5453); }
void fragment() {
	float tick = floor(TIME * data.y + data.x * 17.0);
	float lit = step(0.45, hash(tick + data.x * 311.0));
	lit = max(lit, step(0.5, data.z));
	ALBEDO = tint.rgb * mix(0.22, 1.35, lit);
}
"""

const SCOPE_SHADER := """
shader_type spatial;
render_mode unshaded;
// A round green-phosphor tube with a graticule and a living trace.
uniform float seed = 0.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.0) discard;
	float t = TIME * 2.0 + seed;
	float wave = sin(p.x * 7.0 + t * 2.0) * 0.28 + sin(p.x * 17.0 - t * 3.1 + seed) * 0.12;
	wave *= 0.7 + 0.3 * sin(t * 0.7);
	float trace = smoothstep(0.09, 0.0, abs(p.y - wave));
	vec2 grid = abs(fract(p * 2.5) - 0.5);
	float lines = step(0.46, max(grid.x, grid.y)) * 0.09;
	vec3 glass = vec3(0.02, 0.09, 0.05) + vec3(0.1, 0.6, 0.3) * lines;
	glass += vec3(0.45, 1.0, 0.6) * trace;
	glass += vec3(0.5, 0.7, 0.7) * smoothstep(0.35, 0.0, length(p - vec2(-0.4, -0.45))) * 0.25;
	ALBEDO = glass * mix(1.0, 0.55, smoothstep(0.6, 1.0, r));
}
"""

var _wall: Transform3D          ## The wall being dressed: x along it, y up, z out into the room.
var _batches: Dictionary = {}   ## [mesh, material] -> Array[Transform3D]
var _lamps: Array = []          ## [Transform3D, Color, Color(phase, rate, steady, 0)]
var _reels: Array[Node3D] = []
var _random := RandomNumberGenerator.new()
var _box_mesh := BoxMesh.new()
var _round_mesh := CylinderMesh.new()
var _blue: Material
var _blue_deep: Material
var _alum: Material
var _black: Material
var _chrome: Material
var _cream: Material
var _red: Material
var _copper: Material
var _filament: Material
var _glass: StandardMaterial3D
var _scope_shader := Shader.new()


static func paint() -> Material:
	return Geometry.surface(PAINT, 0.15, 0.55)


static func build(room: Node3D) -> Node3D:
	var dressing: Node3D = load("res://scenes/escape/workshop_computers.gd").new()
	dressing.name = "MachineRoom"
	room.add_child(dressing)
	dressing._assemble()
	return dressing


func _assemble() -> void:
	_random.seed = 1955
	_round_mesh.top_radius = 0.5
	_round_mesh.bottom_radius = 0.5
	_round_mesh.height = 1.0
	_round_mesh.radial_segments = 14
	_round_mesh.rings = 0
	_blue = Geometry.material(Color(0.27, 0.47, 0.63), 0.25)
	_blue_deep = Geometry.material(Color(0.12, 0.23, 0.34), 0.25)
	_alum = Geometry.material(Color(0.60, 0.63, 0.64), 0.55)
	_black = Geometry.material(Color(0.035, 0.04, 0.045))
	_chrome = Geometry.material(Color(0.82, 0.84, 0.85), 0.75)
	_cream = Geometry.material(Color(0.88, 0.83, 0.68))
	_red = Geometry.material(Color(0.62, 0.12, 0.09))
	_copper = Geometry.material(Color(0.66, 0.40, 0.22), 0.6)
	_filament = Geometry.material(Color(1.0, 0.50, 0.16), 0.0, 2.2)
	_glass = Geometry.material(Color(0.75, 0.85, 0.9, 0.28), 0.3)
	_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_scope_shader.code = SCOPE_SHADER
	Carpet.build(self)
	_paint_entry_wall()
	_back_wall()
	_east_wall()
	_west_wall()
	_front_wall()
	_extension_cord()
	_emit_batches()
	_emit_lamps()


# --- walls -------------------------------------------------------------------------------

func _face(at: Vector3, out: Vector3) -> void:
	_wall = Transform3D(Basis(Vector3.UP.cross(out), Vector3.UP, out), at)


## The hall's own wall shows round the doorway; give its inner side the same paint.
func _paint_entry_wall() -> void:
	var mat := paint()
	for side: float in [-1.0, 1.0]:
		Geometry.box(self, Vector3(side * 2.34, 2.25, -3.045), Vector3(1.46, 4.5, 0.03), mat)
	Geometry.box(self, Vector3(0, 4.08, -3.045), Vector3(3.22, 0.84, 0.03), mat)


func _back_wall() -> void:
	_face(Vector3(0, 0, 3.075), Vector3.FORWARD)
	# Two racks either side of the ring, which stays clear.
	_cabinet(-2.52, 0.92, 0)
	_cabinet(-1.56, 0.92, 1)
	_cabinet(1.56, 0.92, 2)
	_cabinet(2.52, 0.92, 3)
	# A register of lamps over the ring.
	_box(_blue, 0, 3.62, 0.08, 2.0, 0.9, 0.16)
	_box(_black, 0, 3.62, 0.17, 1.82, 0.7, 0.02)
	for row in 5:
		for column in 20:
			_lamp(-0.81 + column * 0.085, 3.38 + row * 0.12, 0.19, 0.045,
				Color(1.0, 0.62, 0.18) if row != 2 else Color(0.95, 0.93, 0.8))
	for u: float in [-0.9, 0.9]:
		_box(_chrome, u, 3.62, 0.185, 0.03, 0.74, 0.02)
	_cable_tray(6.1)


func _east_wall() -> void:
	_face(Vector3(3.075, 0, 0), Vector3.LEFT)  # u runs toward +Z, deeper into the room.
	_cabinet(-0.75, 0.9, 2)
	_console(0.6, 1.6)
	_cabinet(2.0, 0.9, 1)
	# Over the console: a wide status board and a pair of scopes.
	_box(_blue, 0.6, 2.35, 0.09, 1.7, 1.55, 0.18)
	_module("scope", 0.19, 2.12, 0.8, 0.78, 0.18)
	_module("scope", 1.01, 2.12, 0.8, 0.78, 0.18)
	_module("lamps", 0.6, 2.9, 1.62, 0.4, 0.18)
	# The bare stretch nearest the door: a socket, and a breaker box above it.
	_socket(CORD_SOCKET.z, SOCKET_HEIGHT)
	_socket(-2.65, SOCKET_HEIGHT)
	_breaker(-2.2, 1.9)
	_cable_tray(6.0)


func _west_wall() -> void:
	_face(Vector3(-3.075, 0, 0), Vector3.RIGHT)  # u runs toward -Z, back to the door.
	_cabinet(-2.45, 0.9, 3)
	_cabinet(-1.5, 0.9, 0)
	_cabinet(-0.55, 0.9, 2)
	_console(0.85, 1.5)
	_box(_blue, 0.85, 2.35, 0.09, 1.6, 1.5, 0.18)
	_module("tubes", 0.85, 2.62, 1.5, 0.8, 0.18)
	_module("meters", 0.85, 1.9, 1.5, 0.52, 0.18)
	_socket(2.2, SOCKET_HEIGHT)
	_breaker(2.45, 1.7)
	_cable_tray(6.0)


## Narrow stubs either side of the doorway.
func _front_wall() -> void:
	_face(Vector3(0, 0, -3.03), Vector3.BACK)
	_socket(-2.35, SOCKET_HEIGHT)
	_box(_blue_deep, 2.35, 1.9, 0.05, 1.0, 1.2, 0.1)
	_module("meters", 2.35, 2.2, 0.92, 0.48, 0.1)
	_module("buttons", 2.35, 1.66, 0.92, 0.45, 0.1)


# --- furniture ---------------------------------------------------------------------------

func _cabinet(u: float, width: float, stack: int) -> void:
	_box(_black, u, 0.06, RACK_DEPTH / 2.0, width - 0.08, 0.12, RACK_DEPTH - 0.06)  # toe kick
	_box(_blue, u, (RACK_TOP + 0.12) / 2.0, RACK_DEPTH / 2.0, width, RACK_TOP - 0.12, RACK_DEPTH)
	_box(_chrome, u, RACK_TOP + 0.025, RACK_DEPTH / 2.0, width + 0.01, 0.05, RACK_DEPTH + 0.01)
	var y := 0.2
	for module: Array in STACKS[stack]:
		var height: float = module[1]
		_module(module[0], u, y + height / 2.0, width - 0.1, height - 0.06, RACK_DEPTH)
		y += height + 0.015
	for side: float in [-1.0, 1.0]:  # chrome rails
		_box(_chrome, u + side * (width / 2.0 - 0.03), 1.73, RACK_DEPTH + 0.02, 0.018, 3.05, 0.03)
	_collide(u, RACK_TOP / 2.0, RACK_DEPTH / 2.0, width, RACK_TOP, RACK_DEPTH)


## A panel of instruments, its back face `out` from the wall.
func _module(kind: String, u: float, y: float, width: float, height: float, out: float) -> void:
	var face := out + 0.012
	var dark := kind in ["lamps", "tubes", "patch", "vent"]
	_box(_black if dark else _alum, u, y, out + 0.006, width, height, 0.012)
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			_round(_chrome, u + sx * (width / 2.0 - 0.025), y + sy * (height / 2.0 - 0.025), face, 0.018, 0.008)
	var inner := width - 0.14
	match kind:
		"vent":
			for i in int(height / 0.07):
				_box(_blue_deep, u, y - height / 2.0 + 0.07 + i * 0.065, face, inner, 0.025, 0.02)
		"lamps":
			var columns := int(inner / 0.075)
			var rows := maxi(2, int((height - 0.1) / 0.09))
			for row in rows:
				var colour: Color = [Color(1.0, 0.62, 0.18), Color(0.95, 0.93, 0.8), Color(1.0, 0.25, 0.15),
					Color(0.45, 1.0, 0.45)][_random.randi() % 4]
				for column in columns:
					_lamp(u - inner / 2.0 + (column + 0.5) * inner / columns,
						y - (rows - 1) * 0.045 + row * 0.09, face, 0.036, colour)
		"switches":
			var count := int(inner / 0.11)
			for i in count:
				var x := u - inner / 2.0 + (i + 0.5) * inner / count
				_lamp(x, y + height * 0.3, face, 0.03, Color(1.0, 0.35, 0.2))
				_round(_chrome, x, y + 0.02, face + 0.008, 0.045, 0.016)
				var up := 1.0 if _random.randf() > 0.5 else -1.0
				_box(_chrome, x, y + 0.02 + up * 0.026, face + 0.035, 0.016, 0.055, 0.016)
			for i in 4:
				_knob(u - inner / 2.0 + (i + 0.5) * inner / 4.0, y - height * 0.27, face, 0.075)
		"meters":
			var count := maxi(2, int(inner / 0.3))
			for i in count:
				var x := u - inner / 2.0 + (i + 0.5) * inner / count
				var size := minf(inner / count - 0.04, height - 0.12)
				_box(_black, x, y + 0.01, face + 0.01, size + 0.035, size * 0.82 + 0.035, 0.02)
				_box(_cream, x, y + 0.01, face + 0.022, size, size * 0.82, 0.006)
				var lean := _random.randf_range(-0.8, 0.8)
				var needle := Vector3(x - sin(lean) * size * 0.22, y + 0.01 - size * 0.28 + cos(lean) * size * 0.22, face + 0.028)
				_put(_box_mesh, _red, needle, Vector3(0.007, size * 0.46, 0.004), Basis(Vector3.BACK, lean))
				for tick in 5:
					var a := -0.8 + tick * 0.4
					_box(_black, x - sin(a) * size * 0.52, y + 0.01 - size * 0.28 + cos(a) * size * 0.52,
						face + 0.027, 0.008, 0.008, 0.004)
				_round(_black, x, y + 0.01 - size * 0.28, face + 0.03, 0.04, 0.012)
		"buttons":
			var count := int(inner / 0.1)
			for row in 2:
				for i in count:
					var x := u - inner / 2.0 + (i + 0.5) * inner / count
					var yy := y + (row - 0.5) * minf(0.11, height * 0.36)
					_box(_black, x, yy, face + 0.006, 0.075, 0.075, 0.012)
					if _random.randf() < 0.35:
						_lamp(x, yy, face + 0.018, 0.055, [Color(1.0, 0.3, 0.2), Color(1.0, 0.75, 0.25),
							Color(0.4, 0.9, 0.5)][_random.randi() % 3])
					else:
						_box(_cream if row else _red, x, yy, face + 0.02, 0.055, 0.055, 0.018)
		"tubes":
			for shelf in 2:
				var base := y - height * 0.40 + shelf * height * 0.43
				_box(_alum, u, base, face + 0.035, inner + 0.04, 0.025, 0.075)
				var count := int(inner / 0.11)
				for i in count:
					var x := u - inner / 2.0 + (i + 0.5) * inner / count
					var tall := _random.randf_range(0.6, 1.0) * height * 0.3
					_upright(_black, x, base + 0.03, face + 0.05, 0.055, 0.035)
					_box(_copper, x, base + 0.05 + tall * 0.4, face + 0.046, 0.03, tall * 0.55, 0.008)
					_box(_filament, x, base + 0.05 + tall * 0.4, face + 0.054, 0.007, tall * 0.5, 0.006)
					_upright(_glass, x, base + 0.045 + tall / 2.0, face + 0.05, 0.062, tall)
					_upright(_chrome, x, base + 0.05 + tall, face + 0.05, 0.028, 0.018)
		"scope":
			var size := minf(height - 0.14, width * 0.62)
			var x := u - width / 2.0 + size / 2.0 + 0.06
			_round(_chrome, x, y, face + 0.02, size + 0.07, 0.04)
			_round(_black, x, y, face + 0.045, size + 0.025, 0.012)
			_screen(x, y, face + 0.056, size)
			var column := u + width / 2.0 - 0.1
			for i in 3:
				_knob(column, y + height * 0.26 - i * height * 0.26, face, 0.07)
		"patch":
			var columns := int(inner / 0.09)
			var rows := int((height - 0.08) / 0.1)
			var jacks: Array[Vector2] = []
			for row in rows:
				for column in columns:
					var at := Vector2(u - inner / 2.0 + (column + 0.5) * inner / columns,
						y - (rows - 1) * 0.05 + row * 0.1)
					_round(_chrome, at.x, at.y, face + 0.006, 0.036, 0.012)
					_round(_black, at.x, at.y, face + 0.014, 0.018, 0.006)
					jacks.append(at)
			var colours := [Color(0.7, 0.14, 0.1), Color(0.9, 0.68, 0.16), Color(0.08, 0.08, 0.09), Color(0.2, 0.5, 0.3)]
			for i in 4:
				var a: Vector2 = jacks[_random.randi() % jacks.size()]
				var b: Vector2 = jacks[_random.randi() % jacks.size()]
				var sag := Vector2((a.x + b.x) / 2.0, minf(a.y, b.y) - 0.16)
				var points: Array[Vector3] = []
				for step in 11:
					var t := step / 10.0
					var p := a.lerp(sag, t).lerp(sag.lerp(b, t), t)
					points.append(_wall * Vector3(p.x, p.y, face + 0.02 + sin(t * PI) * 0.07))
				_tube(points, 0.008, Geometry.material(colours[i]))
		"tape":
			for side: float in [-1.0, 1.0]:
				_reel(u + side * width * 0.23, y + height * 0.18, face, minf(width * 0.21, height * 0.28))
			_box(_black, u, y - height * 0.22, face + 0.02, width * 0.4, 0.16, 0.04)
			_box(_chrome, u, y - height * 0.22, face + 0.045, width * 0.26, 0.04, 0.012)
			_box(_copper, u, y - height * 0.1, face + 0.012, width * 0.46, 0.012, 0.006)
			for i in 6:
				_lamp(u - 0.2 + i * 0.08, y - height * 0.40, face, 0.035, Color(0.45, 1.0, 0.45))


## A standing desk console: sloped keyboard of keys and lamps with a toe space below.
func _console(u: float, width: float) -> void:
	_box(_blue_deep, u, 0.42, 0.24, width - 0.12, 0.84, 0.48)
	_box(_chrome, u, 0.86, 0.34, width + 0.02, 0.035, 0.70)
	var tilt := Basis(Vector3.RIGHT, 0.3)
	var centre := Vector3(u, 0.98, 0.40)
	_put(_box_mesh, _blue, centre, Vector3(width, 0.1, 0.52), tilt)
	_put(_box_mesh, _alum, centre + tilt * Vector3(0, 0.055, 0), Vector3(width - 0.08, 0.012, 0.44), tilt)
	var columns := int((width - 0.2) / 0.095)
	for column in columns:
		var x := -(columns - 1) * 0.0475 + column * 0.095
		for row in 3:
			var at := centre + tilt * Vector3(x, 0.075, -0.13 + row * 0.12)
			if row == 0:
				_lamp_at(at, tilt * Basis(Vector3.RIGHT, -PI / 2.0), 0.04,
					Color(1.0, 0.62, 0.18) if column % 4 else Color(1.0, 0.25, 0.15))
			else:
				var key: Material = _red if (column + row) % 7 == 0 else (_cream if row == 1 else _black)
				_put(_box_mesh, key, at, Vector3(0.062, 0.03, 0.075), tilt)
	for side: float in [-1.0, 1.0]:
		_box(_chrome, u + side * (width / 2.0 - 0.1), 0.43, 0.49, 0.035, 0.84, 0.02)
	for i in 6:
		_box(_black, u, 0.25 + i * 0.07, 0.485, width * 0.5, 0.025, 0.012)
	_collide(u, 0.55, 0.34, width, 1.1, 0.68)


## A duplex wall socket in an ivory plate.
func _socket(u: float, y: float) -> void:
	_box(_cream, u, y, 0.008, 0.13, 0.2, 0.016)
	for half: float in [-1.0, 1.0]:
		var centre := y + half * 0.047
		_round(Geometry.material(Color(0.74, 0.69, 0.56)), u, centre, 0.018, 0.074, 0.008)
		for slot: float in [-1.0, 1.0]:
			_box(_black, u + slot * 0.016, centre + 0.008, 0.0235, 0.007, 0.028, 0.002)
		_round(_black, u, centre - 0.019, 0.0235, 0.012, 0.002)
	_round(_chrome, u, y, 0.018, 0.016, 0.006)


## A painted breaker box with its conduit up to the cable tray.
func _breaker(u: float, y: float) -> void:
	_box(_blue_deep, u, y, 0.06, 0.44, 0.62, 0.12)
	_box(_blue, u, y, 0.128, 0.38, 0.55, 0.012)
	_box(_chrome, u + 0.14, y, 0.145, 0.03, 0.12, 0.025)
	_lamp(u - 0.08, y + 0.17, 0.136, 0.045, Color(1.0, 0.25, 0.15), true)
	_box(_cream, u - 0.02, y - 0.12, 0.136, 0.2, 0.07, 0.006)
	_upright(_alum, u - 0.12, (y + 0.31 + 3.9) / 2.0, 0.045, 0.055, 3.9 - y - 0.31)


## Overhead: a tray of bundled cables running the length of the wall.
func _cable_tray(length: float) -> void:
	_box(_alum, 0, 3.95, 0.16, length, 0.03, 0.32)
	_box(_alum, 0, 4.01, 0.31, length, 0.1, 0.02)
	var colours := [Color(0.07, 0.07, 0.08), Color(0.55, 0.12, 0.09), Color(0.75, 0.6, 0.18), Color(0.1, 0.1, 0.11)]
	for i in 4:
		_box(Geometry.material(colours[i]), 0, 3.995, 0.07 + i * 0.065, length - 0.05, 0.045, 0.045)
	for i in 7:
		_box(_chrome, -length / 2.0 + 0.25 + i * (length - 0.5) / 6.0, 3.9, 0.12, 0.04, 0.09, 0.24)


# --- the cord ----------------------------------------------------------------------------

## A plug in the east socket, a drooping cloth lead across the floor and out of the door,
## ending in a spare outlet block just inside the hall.
func _extension_cord() -> void:
	var lead := Geometry.material(Color(0.62, 0.30, 0.10))
	var brown := Geometry.material(Color(0.20, 0.10, 0.05))
	var plug := CORD_SOCKET + Vector3(-0.045, -0.047, 0)
	Geometry.box(self, plug, Vector3(0.07, 0.07, 0.065), brown)
	var curve := Curve3D.new()
	var points: Array[Vector3] = [plug + Vector3(-0.03, 0, 0), plug + Vector3(-0.1, -0.04, 0),
		Vector3(2.9, 0.14, -1.9)]
	points.append_array(CORD_RUN)
	for i in points.size():
		var before := points[maxi(0, i - 1)]
		var after := points[mini(points.size() - 1, i + 1)]
		var handle := (after - before) / 6.0
		if i >= 3:
			handle.y = 0.0  # Stay flat on the floor.
		curve.add_point(points[i], -handle, handle)
	var path: Array[Vector3] = []
	var length := curve.get_baked_length()
	for i in 97:
		path.append(curve.sample_baked(length * i / 96.0))
	_tube(path, 0.017, lead).name = "ExtensionCord"
	var end: Vector3 = CORD_RUN[CORD_RUN.size() - 1]
	var heading := (end - CORD_RUN[CORD_RUN.size() - 2] as Vector3)
	var block := Node3D.new()
	block.name = "CordOutlet"
	block.position = end + heading.normalized() * 0.06
	block.rotation.y = atan2(heading.x, heading.z)
	add_child(block)
	Geometry.box(block, Vector3.ZERO, Vector3(0.1, 0.065, 0.14), brown)
	for z: float in [-0.03, 0.035]:
		for x: float in [-0.017, 0.017]:
			Geometry.box(block, Vector3(x, 0.034, z), Vector3(0.007, 0.004, 0.028), _black)


## A round cable through a list of points in chamber space.
func _tube(points: Array[Vector3], radius: float, mat: Material) -> MeshInstance3D:
	const SIDES := 6
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array = []
	for i in points.size():
		var along := (points[mini(points.size() - 1, i + 1)] - points[maxi(0, i - 1)]).normalized()
		var side := along.cross(Vector3.UP if absf(along.y) < 0.95 else Vector3.RIGHT).normalized()
		var other := side.cross(along)
		var ring: Array = []
		for k in SIDES:
			var normal := side * cos(TAU * k / SIDES) + other * sin(TAU * k / SIDES)
			ring.append([points[i] + normal * radius, normal])
		rings.append(ring)
	for i in rings.size() - 1:
		for k in SIDES:
			var next := (k + 1) % SIDES
			for corner: Array in [rings[i][k], rings[i + 1][k], rings[i + 1][next],
					rings[i][k], rings[i + 1][next], rings[i][next]]:
				surface.set_normal(corner[1])
				surface.add_vertex(corner[0])
	var view := MeshInstance3D.new()
	view.mesh = surface.commit()
	var both := mat.duplicate() as StandardMaterial3D
	both.cull_mode = BaseMaterial3D.CULL_DISABLED
	view.material_override = both
	add_child(view)
	return view


# --- parts -------------------------------------------------------------------------------

func _put(mesh: Mesh, mat: Material, at: Vector3, size: Vector3, turn := Basis.IDENTITY) -> void:
	var key := [mesh, mat]
	if not _batches.has(key):
		_batches[key] = []
	_batches[key].append(_wall * Transform3D(turn * Basis.from_scale(size), at))


func _box(mat: Material, u: float, y: float, out: float, width: float, height: float, depth: float) -> void:
	_put(_box_mesh, mat, Vector3(u, y, out), Vector3(width, height, depth))


## A disc facing out of the wall.
func _round(mat: Material, u: float, y: float, out: float, across: float, depth: float) -> void:
	_put(_round_mesh, mat, Vector3(u, y, out), Vector3(across, depth, across), Basis(Vector3.RIGHT, PI / 2.0))


## A standing cylinder.
func _upright(mat: Material, u: float, y: float, out: float, across: float, height: float) -> void:
	_put(_round_mesh, mat, Vector3(u, y, out), Vector3(across, height, across))


func _knob(u: float, y: float, out: float, across: float) -> void:
	_round(_chrome, u, y, out + 0.006, across * 1.15, 0.012)
	_round(_black, u, y, out + 0.028, across * 0.75, 0.034)
	var turn := _random.randf_range(-2.2, 2.2)
	_put(_box_mesh, _cream, Vector3(u - sin(turn) * across * 0.18, y + cos(turn) * across * 0.18, out + 0.047),
		Vector3(0.008, across * 0.3, 0.004), Basis(Vector3.BACK, turn))


func _lamp(u: float, y: float, out: float, across: float, colour: Color, steady := false) -> void:
	_lamp_at(Vector3(u, y, out + 0.006), Basis.IDENTITY, across, colour, steady)


func _lamp_at(at: Vector3, turn: Basis, across: float, colour: Color, steady := false) -> void:
	var data := Color(_random.randf(), _random.randf_range(0.4, 2.6),
		1.0 if steady or _random.randf() < 0.12 else 0.0, 0.0)
	_lamps.append([_wall * Transform3D(turn * Basis.from_scale(Vector3(across, across, 0.012)), at), colour, data])


func _screen(u: float, y: float, out: float, across: float) -> void:
	var view := MeshInstance3D.new()
	view.name = "CrtScreen"
	view.add_to_group("workshop_crt")
	var quad := QuadMesh.new()
	quad.size = Vector2(across, across)
	view.mesh = quad
	var mat := ShaderMaterial.new()
	mat.shader = _scope_shader
	mat.set_shader_parameter("seed", _random.randf() * 20.0)
	view.material_override = mat
	view.transform = _wall * Transform3D(Basis.IDENTITY, Vector3(u, y, out))
	add_child(view)


func _reel(u: float, y: float, out: float, radius: float) -> void:
	var reel := Node3D.new()
	reel.transform = _wall * Transform3D(Basis.IDENTITY, Vector3(u, y, out + 0.025))
	add_child(reel)
	var spinner := Node3D.new()
	reel.add_child(spinner)
	var flat := Basis(Vector3.RIGHT, PI / 2.0)
	for part: Array in [[radius * 2.0, 0.014, _alum, 0.0], [radius * 1.4, 0.016, Geometry.material(Color(0.22, 0.12, 0.08)), 0.004],
			[radius * 0.55, 0.02, _chrome, 0.012]]:
		var view := MeshInstance3D.new()
		view.mesh = _round_mesh
		view.material_override = part[2]
		view.transform = Transform3D(flat * Basis.from_scale(Vector3(part[0], part[1], part[0])), Vector3(0, 0, part[3]))
		spinner.add_child(view)
	for k in 3:
		var angle := TAU * k / 3.0
		var hole := MeshInstance3D.new()
		hole.mesh = _round_mesh
		hole.material_override = _black
		hole.transform = Transform3D(flat * Basis.from_scale(Vector3(radius * 0.42, 0.006, radius * 0.42)),
			Vector3(cos(angle), sin(angle), 0) * radius * 0.55 + Vector3(0, 0, 0.02))
		spinner.add_child(hole)
	_reels.append(spinner)


func _collide(u: float, y: float, out: float, width: float, height: float, depth: float) -> void:
	var body := StaticBody3D.new()
	body.transform = _wall * Transform3D(Basis.IDENTITY, Vector3(u, y, out))
	var shape := CollisionShape3D.new()
	var volume := BoxShape3D.new()
	volume.size = Vector3(width, height, depth)
	shape.shape = volume
	body.add_child(shape)
	add_child(body)


func _emit_batches() -> void:
	for key: Array in _batches:
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = key[0]
		var places: Array = _batches[key]
		multi.instance_count = places.size()
		for i in places.size():
			multi.set_instance_transform(i, places[i])
		var view := MultiMeshInstance3D.new()
		view.multimesh = multi
		view.material_override = key[1]
		add_child(view)


func _emit_lamps() -> void:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.use_custom_data = true
	multi.mesh = _box_mesh
	multi.instance_count = _lamps.size()
	for i in _lamps.size():
		multi.set_instance_transform(i, _lamps[i][0])
		multi.set_instance_color(i, _lamps[i][1])
		multi.set_instance_custom_data(i, _lamps[i][2])
	var shader := Shader.new()
	shader.code = LAMP_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = shader
	var view := MultiMeshInstance3D.new()
	view.name = "IndicatorLamps"
	view.multimesh = multi
	view.material_override = mat
	add_child(view)


func _process(delta: float) -> void:
	for i in _reels.size():
		_reels[i].rotate_object_local(Vector3.BACK, delta * (1.7 if i % 2 == 0 else 1.2))
