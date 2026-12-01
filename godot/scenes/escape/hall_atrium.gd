extends RefCounted
## The main hall's ceiling. From the flat ceiling at the old height, a pill shape is
## pushed up a couple of metres and capped with a smooth dome. Its upright walls are
## softly lit panels between flaring columns; planted troughs and gently arched beams
## reach out at ceiling level. The refraction emitter stays put, hung from one beam.
## All of it is overhead and out of reach, so none of it collides.

const Shapes := preload("res://scenes/escape/hall_atrium_mesh.gd")
const Planting := preload("res://scenes/escape/hall_atrium_planting.gd")
const Model := preload("res://scenes/escape/optics_model.gd")

const CEILING := 5.5          ## The flat ceiling, at the hall's old height.
const SPRING := 8.1           ## Top of the upright walls, where the dome starts.
## The two domes: the long one over the puzzle floor and a small one over the entrance.
## "ceiling" is the stretch of flat ceiling each one is cut from (x, z about its middle),
## "bays" the wall divisions with a column between each, "beams" [x at mid-span, bow in
## plan, arch]. The main dome's last beam carries the emitter.
const SECTIONS := [
	{"name": "HallAtrium", "at": Vector3.ZERO, "half": 3.8, "radius": 5.5, "rise": 2.9, "ceiling": Rect2(-9.55, -8, 20.55, 16),
		"bays": 30, "beams": [[-5.0, -0.7, 0.5], [-0.8, 0.55, 0.62], [3.9, -0.355, 0.5]], "emitter": true, "seed": 1967,
		"swings": [Vector3(-6.6, 6.6, -1.9), Vector3(-2.6, 7.1, 2.1), Vector3(1.5, 6.7, -3.0), Vector3(5.7, 6.5, 2.2), Vector3(7.4, 7.1, -1.7)],
		"pods": [Vector3(-7.0, 6.9, 1.3), Vector3(-2.9, 7.3, -2.4), Vector3(1.4, 7.0, 2.4), Vector3(6.6, 7.2, 0.4)],
		"branches": [2.5, 9.0, 17.5, 24.0, 33.0, 41.0]},
	{"name": "EntryAtrium", "at": Vector3(-13.8, 0, 0), "half": 0.7, "radius": 3.4, "rise": 2.2, "ceiling": Rect2(-4.2, -8, 8.45, 16),
		"bays": 15, "beams": [[0.3, -0.7, 0.45]], "emitter": false, "seed": 1971,
		"swings": [Vector3(-1.7, 6.6, 0.9), Vector3(1.6, 6.9, -1.1), Vector3(-0.6, 7.3, -1.5)],
		"pods": [Vector3(1.2, 6.8, 1.5), Vector3(-1.9, 7.0, -0.9)],
		"branches": [1.5, 8.0, 14.5, 20.5]},
]

const PLASTER_SHADER := """
shader_type spatial;
render_mode cull_disabled;
// Hand-finished plaster: soft mottling, and a little light of its own that is
// strongest near the cove at the foot of the dome.
uniform vec3 tone : source_color = vec3(0.70, 0.62, 0.50);
uniform float fill = 0.05;
uniform float cove = 0.0;
uniform float cove_height = 8.1;
uniform vec3 crown : source_color = vec3(0.3);
uniform float crown_rise = 0.0;
varying vec3 at;
float hash(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	// A dome shades from warm at the cove to deep at the crown, so its curve reads.
	float up = crown_rise > 0.0 ? clamp((at.y - cove_height) / crown_rise, 0.0, 1.0) : 0.0;
	vec3 colour = mix(tone, crown, sqrt(up)) * (0.93 + noise(at * 1.3) * 0.09 + noise(at * 7.0) * 0.05);
	float glow = cove * exp(-max(at.y - cove_height, 0.0) * 1.9);
	ALBEDO = colour;
	EMISSION = colour * fill + vec3(1.0, 0.95, 0.85) * glow;
	ROUGHNESS = 0.9;
}
"""

const PANEL_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled;
// A lit panel behind rounded glass tubing: brightest in the middle, never glaring.
void fragment() {
	float across = abs(UV.x - 0.5) * 2.0;
	float up = abs(UV.y - 0.5) * 2.0;
	float soft = (1.0 - across * across * 0.35) * (1.0 - up * up * up * 0.28);
	float count = UV.y * 17.0;
	float ribs = sin(fract(count) * 3.14159);
	float fade = 1.0 - smoothstep(0.25, 0.6, fwidth(count));
	float glass = mix(0.98, 0.94 + ribs * 0.08, fade);
	ALBEDO = vec3(1.0, 0.985, 0.93) * min(1.0, soft * 1.12) * glass;
}
"""

var _root: Node3D
var _bounds := AABB(Vector3(0, CEILING, 0), Vector3.ZERO)
var _plaster: ShaderMaterial
var _dome: ShaderMaterial
var _concrete: ShaderMaterial
var _terracotta: ShaderMaterial
var _panel: ShaderMaterial
var _brass: StandardMaterial3D
var _red: StandardMaterial3D
var _soil: StandardMaterial3D
var _glow: StandardMaterial3D


var section: Dictionary
var half := 0.0
var radius := 0.0


static func build(hall: Node3D) -> void:
	for each: Dictionary in SECTIONS:
		var builder := new()
		builder.section = each
		builder.half = each.half
		builder.radius = each.radius
		builder._build(hall)


func perimeter() -> float:
	return Shapes.perimeter(half, radius)


func outline(s: float) -> Array:
	return Shapes.outline(s, half, radius)


## A profile swept round this section's pill.
func _sweep(from: float, to: float, steps: int, profile: Array, reach := Callable()) -> Array:
	return Shapes.sweep(from, to, steps, profile, reach, half, radius)


func _build(hall: Node3D) -> Node3D:
	_root = Node3D.new()
	_root.name = section.name
	_root.position = section.at
	hall.add_child(_root)
	_plaster = _finish(Color(0.40, 0.35, 0.29), 0.0)
	_dome = _finish(Color(0.60, 0.52, 0.40), 0.0, 0.5)
	_dome.set_shader_parameter("crown", Color(0.16, 0.20, 0.23))
	_dome.set_shader_parameter("crown_rise", section.rise)
	_concrete = _finish(Color(0.60, 0.53, 0.43), 0.02)
	_terracotta = _finish(Color(0.62, 0.30, 0.17), 0.08)
	var shader := Shader.new()
	shader.code = PANEL_SHADER
	_panel = ShaderMaterial.new()
	_panel.shader = shader
	_brass = flat(Color(0.76, 0.58, 0.27), 0.1, 0.7)
	_red = flat(Color(0.55, 0.17, 0.10), 0.14)
	_soil = flat(Color(0.10, 0.07, 0.045), 0.0)
	_glow = flat(Color(1.0, 0.96, 0.88), 1.0)
	_flat_ceiling()
	_walls()
	_dome_cap()
	_troughs()
	_beams()
	if section.emitter:
		_emitter_mount()
	var planting := Planting.new(self)
	planting.plant()
	_root.set_meta("bounds", AABB(_bounds.position + (section.at as Vector3), _bounds.size))
	return _root


func _finish(tone: Color, fill: float, cove := 0.0) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = PLASTER_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("tone", tone)
	mat.set_shader_parameter("fill", fill)
	mat.set_shader_parameter("cove", cove)
	mat.set_shader_parameter("cove_height", SPRING)
	return mat


func flat(colour: Color, glow: float, metal := 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colour
	mat.roughness = 0.4 if metal > 0.0 else 0.75
	mat.metallic = metal
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if glow > 0.0:
		mat.emission_enabled = true
		mat.emission = colour
		mat.emission_energy_multiplier = glow
	return mat


## Adds a surface through `rows`, remembering its extent (headless tests cannot ask).
func add(rows: Array, mat: Material) -> MeshInstance3D:
	for row: Array in rows:
		for point: Vector3 in row:
			_bounds = _bounds.expand(point)
	var view := Shapes.surface(rows, mat)
	_root.add_child(view)
	return view


func add_node(node: Node3D, reach: AABB) -> void:
	_bounds = _bounds.merge(reach)
	_root.add_child(node)


## A round rod or limb along a path, tapering from `thick` to `thin`.
func rod(path: Array, thick: float, thin: float, mat: Material, sides := 8) -> void:
	var radii: Array = []
	for i in path.size():
		var r := lerpf(thick, thin, float(i) / maxi(1, path.size() - 1))
		radii.append(Vector2(r, r))
	add(Shapes.tube(path, radii, sides), mat)


## The height of the dome's underside over a point of the plan (about the section's middle).
func dome_height(x: float, z: float) -> float:
	var spine := Vector2(clampf(x, -half, half), 0)
	var out := minf(1.0, Vector2(x, z).distance_to(spine) / radius)
	return SPRING + float(section.rise) * sqrt(1.0 - out * out)


## How far the planting trough reaches in at `s` round a pill of this length: broad lobes.
static func trough_reach(s: float, round: float) -> float:
	var turns := TAU * s / round
	var lobes := _lobes(round)
	return 0.78 + 0.30 * pow(0.5 + 0.5 * sin(turns * lobes), 2.0) + 0.08 * sin(turns * 4.0 + 1.0)


static func _lobes(round: float) -> float:
	return roundf(round / 5.5)


# --- shell -------------------------------------------------------------------------------

## The flat ceiling from the edges of this section's stretch to the pill-shaped opening.
func _flat_ceiling() -> void:
	var rect: Rect2 = section.ceiling
	var rows: Array = []
	const STEPS := 220
	var previous := -1
	var last := Vector3.ZERO
	for i in STEPS + 1:
		var at := outline(perimeter() * i / STEPS)
		var inner: Vector3 = at[0]
		var out: Vector3 = -(at[1] as Vector3)
		var to_x := ((rect.end.x if out.x > 0 else rect.position.x) - inner.x) / out.x if absf(out.x) > 0.001 else INF
		var to_z := ((rect.end.y if out.z > 0 else rect.position.y) - inner.z) / out.z if absf(out.z) > 0.001 else INF
		var edge := 0 if to_x < to_z else 1
		var outer := inner + out * minf(to_x, to_z)
		if previous >= 0 and edge != previous:  # turn the corner
			var corner := Vector3(outer.x if edge == 0 else last.x, 0, outer.z if edge == 1 else last.z)
			rows.append([rows[rows.size() - 1][0], corner + Vector3.UP * CEILING])
		previous = edge
		last = outer
		rows.append([inner + Vector3.UP * CEILING, outer + Vector3.UP * CEILING])
	add(rows, _plaster)
	var lip: Array = []
	for i in STEPS + 1:
		var at := outline(perimeter() * i / STEPS)
		lip.append((at[0] as Vector3) - (at[1] as Vector3) * 0.2 + Vector3.UP * (CEILING - 0.02))
	rod(lip, 0.035, 0.035, _brass)


## Upright walls: lit panels, living bays, and a column at every division.
func _walls() -> void:
	var bay: float = perimeter() / float(section.bays)
	add(_sweep(0, perimeter(), 220, [Vector2(-0.12, CEILING), Vector2(-0.12, SPRING + 0.1)]), _concrete)
	for i in int(section.bays):
		var from := i * bay
		if not living_bay(i):
			add(_sweep(from + 0.17, from + bay - 0.17, 10,
				[Vector2(-0.05, 5.92), Vector2(-0.05, 7.78)]), _panel)
			for y: float in [5.9, 7.8]:
				var frame: Array = []
				for k in 9:
					var at := outline(from + 0.17 + (bay - 0.34) * k / 8.0)
					frame.append((at[0] as Vector3) + Vector3.UP * y)
				rod(frame, 0.032, 0.032, _brass, 6)
		_column(from)
	# The cove: a rounded shelf at the foot of the dome, with its hidden strip of light.
	add(_sweep(0, perimeter(), 220, [Vector2(-0.1, SPRING - 0.2), Vector2(0.16, SPRING - 0.19),
		Vector2(0.34, SPRING - 0.1), Vector2(0.37, SPRING + 0.02), Vector2(0.3, SPRING + 0.08),
		Vector2(0.24, SPRING + 0.03)]), _concrete)
	add(_sweep(0, perimeter(), 220, [Vector2(0.22, SPRING + 0.035), Vector2(0.02, SPRING + 0.035)]), _glow)
	add(_sweep(0, perimeter(), 220, [Vector2(0.368, SPRING - 0.07), Vector2(0.376, SPRING - 0.03)]), _red)


static func living_bay(index: int) -> bool:
	return index % 3 == 1


## Slender at the foot and opening like a lily pad under the cove.
func _column(s: float) -> void:
	var at := outline(s)
	var centre: Vector3 = (at[0] as Vector3) + (at[1] as Vector3) * 0.14
	add(Shapes.lathe(centre, [Vector2(0.075, 5.7), Vector2(0.085, 6.3), Vector2(0.11, 7.0), Vector2(0.15, 7.5),
		Vector2(0.24, 7.76), Vector2(0.38, 7.9), Vector2(0.40, 7.95), Vector2(0.05, 7.97)], 18), _concrete)
	add(Shapes.lathe(centre, [Vector2(0.098, 6.62), Vector2(0.112, 6.66), Vector2(0.102, 6.70)], 18), _brass)


func _dome_cap() -> void:
	var rows: Array = []
	const AROUND := 220
	const UP := 22
	for i in AROUND + 1:
		var at := outline(perimeter() * i / AROUND)
		var rim: Vector3 = at[0]
		var spine := Vector3(clampf(rim.x, -half, half), 0, 0)
		var row: Array = []
		for j in UP + 1:
			var a := PI / 2.0 * j / UP
			row.append(spine.lerp(rim, cos(a)) + Vector3.UP * (SPRING + float(section.rise) * sin(a)))
		rows.append(row)
	add(rows, _dome)
	# Two fine brass lines follow the curve of the dome.
	for a: float in [0.55, 0.98]:
		var line: Array = []
		for i in AROUND + 1:
			var rim: Vector3 = outline(perimeter() * i / AROUND)[0]
			var spine := Vector3(clampf(rim.x, -half, half), 0, 0)
			line.append(spine.lerp(rim, cos(a) * 0.996) + Vector3.UP * (SPRING + float(section.rise) * sin(a) - 0.012))
		rod(line, 0.018, 0.018, _brass, 5)


# --- planters and beams ------------------------------------------------------------------

## A rounded, lobed trough running all the way round at ceiling level.
func _troughs() -> void:
	var total := perimeter()
	add(_sweep(0, total, 300, [Vector2(-0.02, 5.46), Vector2(0.14, 5.33), Vector2(0.45, 5.29),
		Vector2(0.76, 5.38), Vector2(0.95, 5.55), Vector2(1.0, 5.76), Vector2(0.97, 5.9),
		Vector2(0.9, 5.93), Vector2(0.86, 5.84)], _reach), _concrete)
	add(_sweep(0, total, 300, [Vector2(0.87, 5.83), Vector2(0.0, 5.82)], _reach), _soil)
	add(_sweep(0, total, 300, [Vector2(0.992, 5.66), Vector2(1.012, 5.70), Vector2(1.0, 5.745)], _reach), _red)


func _reach(s_: float) -> float:
	return trough_reach(s_, perimeter())


## A point along a beam [x, bow, arch] across a pill, from its north side to its south.
static func beam_point(spec: Array, t: float, straight: float, round: float) -> Vector3:
	var x: float = spec[0]
	var reach := round
	if absf(x) > straight:
		reach = sqrt(maxf(0.0, round * round - pow(absf(x) - straight, 2.0)))
	var z := lerpf(-reach, reach, t)
	var middle := 1.0 - pow(z / reach, 2.0)
	return Vector3(x + spec[1] * middle, 5.66 + spec[2] * middle, z)


func _beams() -> void:
	for spec: Array in section.beams:
		var path: Array = []
		var radii: Array = []
		var rail: Array = []
		for i in 41:
			var t := i / 40.0
			var point := beam_point(spec, t, half, radius)
			path.append(point)
			var swell := 1.0 + pow(absf(t - 0.5) * 2.0, 3.0) * 0.8  # thicker where it meets the wall
			radii.append(Vector2(0.17, 0.13) * swell)
			rail.append(point + Vector3.DOWN * (0.13 * swell))
		add(Shapes.tube(path, radii, 16), _concrete)
		rod(rail, 0.022, 0.022, _red, 6)


## The refraction puzzle's emitter stays at 4.8 m, on a brass stem from the east beam.
func _emitter_mount() -> void:
	var emitter := Model.world(Model.SOURCE, 4.8)
	var carrier: Array = section.beams[section.beams.size() - 1]
	var nearest := beam_point(carrier, 0.0, half, radius)
	for i in 401:
		var point := beam_point(carrier, i / 400.0, half, radius)
		if absf(point.z - emitter.z) < absf(nearest.z - emitter.z):
			nearest = point
	var foot := emitter + Vector3.UP * 0.09
	var top := Vector3(emitter.x, nearest.y - 0.1, emitter.z)
	rod([foot, foot.lerp(top, 0.5), top], 0.034, 0.034, _brass, 12)
	add(Shapes.lathe(emitter, [Vector2(0.05, 0.2), Vector2(0.18, 0.14), Vector2(0.29, 0.1), Vector2(0.27, 0.085)]), _brass)
	add(Shapes.lathe(Vector3(emitter.x, top.y, emitter.z), [Vector2(0.035, -0.1), Vector2(0.13, -0.04), Vector2(0.15, 0.03)]), _red)


func terracotta() -> Material:
	return _terracotta
