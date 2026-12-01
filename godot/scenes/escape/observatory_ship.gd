extends Node3D
## The salvaged-hovercraft fittings of the Observatory den: hull ribs, patched pipework,
## looms of cable, a jack-in chair with its cluster of mismatched tubes, caged work
## lamps and a tired extractor fan. All welded together out of other people's rubbish.

const Shapes := preload("res://scenes/escape/hall_atrium_mesh.gd")

const METAL_SHADER := """
shader_type spatial;
render_mode cull_disabled;
// Riveted plate: mismatched panels, weld seams, grime and rust.
uniform vec3 steel : source_color = vec3(0.20, 0.23, 0.23);
varying vec3 at;
float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = vec2(at.x + at.z, at.y);
	float row = floor(p.y / 0.95);
	float u = p.x / 1.15 + hash(vec2(row, 7.0));
	vec2 id = vec2(floor(u), row);
	vec2 f = vec2(fract(u) * 1.15, mod(p.y, 0.95));
	float edge = min(min(f.x, 1.15 - f.x), min(f.y, 0.95 - f.y));
	vec3 colour = steel * (0.72 + hash(id) * 0.55);
	colour *= 0.90 + noise(p * 5.0) * 0.14 + noise(p * 40.0) * 0.08;
	float rust = smoothstep(0.58, 0.80, noise(p * 2.3 + 4.0) * 0.7 + noise(p * 9.0) * 0.3);
	rust = max(rust, smoothstep(0.62, 0.9, noise(vec2(p.x * 14.0, p.y * 1.4))) * 0.6);
	colour = mix(colour, vec3(0.28, 0.11, 0.04) * (0.7 + noise(p * 30.0) * 0.6), rust * 0.8);
	vec2 rivet = vec2(mod(f.x, 0.16) - 0.08, mod(f.y, 0.16) - 0.08);
	float along_edge = step(edge, 0.085) * step(0.035, edge);
	float head = (1.0 - smoothstep(0.012, 0.019, length(vec2(min(f.x, 1.15 - f.x) < 0.085 ? min(f.x, 1.15 - f.x) - 0.055 : rivet.x,
		min(f.y, 0.95 - f.y) < 0.085 ? min(f.y, 0.95 - f.y) - 0.055 : rivet.y)))) * along_edge;
	colour = mix(colour, steel * 1.7, head);
	colour *= 1.0 - (1.0 - smoothstep(0.004, 0.016, edge)) * 0.75;
	ALBEDO = colour;
	METALLIC = 0.45 * (1.0 - rust);
	ROUGHNESS = 0.55 + rust * 0.35;
}
"""

const DECK_SHADER := """
shader_type spatial;
render_mode cull_disabled;
// Raised-floor grating: bolted square panels of open bars, so what is underneath shows.
varying vec3 at;
float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453); }
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = at.xz;
	vec2 tile = fract(p);
	vec2 id = floor(p);
	float frame = min(min(tile.x, 1.0 - tile.x), min(tile.y, 1.0 - tile.y));
	float bar = fract(p.x / 0.105);
	float brace = abs(fract(p.y / 0.34) - 0.5) * 0.34;
	if (frame > 0.055 && bar > 0.3 && brace > 0.012) discard;
	vec3 steel = vec3(0.23, 0.25, 0.25) * (0.75 + hash(id) * 0.4 + hash(floor(p * 60.0)) * 0.12);
	float seam = 1.0 - smoothstep(0.004, 0.012, frame);
	float bolt = 1.0 - smoothstep(0.012, 0.018, length(min(tile, 1.0 - tile) - 0.03));
	ALBEDO = steel * (1.0 - seam * 0.75) + vec3(0.2) * bolt;
	METALLIC = 0.55;
	ROUGHNESS = 0.45;
}
"""

## Phosphor tubes that still work: a waveform, rolling static or a slow bar. No code.
const TUBE_SHADER := """
shader_type spatial;
render_mode unshaded;
uniform vec3 phosphor : source_color = vec3(1.0, 0.62, 0.16);
uniform float kind = 0.0;
uniform float seed = 0.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453); }
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float t = TIME + seed * 7.0;
	float v = 0.0;
	if (kind < 0.5) {
		float wave = sin(p.x * 8.0 + t * 3.0) * 0.3 * sin(t * 0.8 + p.x * 2.0) + sin(p.x * 23.0 - t * 5.0) * 0.07;
		v = smoothstep(0.10, 0.0, abs(p.y - wave));
	} else if (kind < 1.5) {
		v = hash(floor(UV * vec2(60.0, 44.0)) + floor(t * 12.0)) * 0.45;
		v += smoothstep(0.18, 0.0, abs(fract(UV.y - t * 0.17) - 0.5)) * 0.35;
	} else {
		float bar = step(abs(fract(UV.y * 5.0) - 0.5), 0.2);
		v = bar * step(UV.x, 0.25 + 0.65 * hash(vec2(floor(UV.y * 5.0), floor(t * 1.5)))) * step(0.08, UV.x) * 0.8;
	}
	v *= 0.82 + 0.18 * sin(UV.y * 260.0);
	ALBEDO = phosphor * (0.07 + v) * (1.0 - 0.35 * dot(p * 0.7, p * 0.7));
}
"""

## A wireframe floor and sky rushing toward the viewer, with a slow targeting ring.
const CONSTRUCT_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled;
float line(float v) { return 1.0 - smoothstep(0.0, fwidth(v) * 1.5, abs(fract(v) - 0.5) * -1.0 + 0.5); }
void fragment() {
	vec2 p = (UV - 0.5) * vec2(1.56, 1.0);
	float h = abs(p.y) + 0.02;
	float depth = 0.28 / h;
	float grid = max(line(depth * 2.0 + TIME * 1.4), line(p.x * depth * 5.0));
	float fade = smoothstep(0.03, 0.4, abs(p.y));
	vec3 colour = vec3(0.004, 0.02, 0.03);
	colour += mix(vec3(0.1, 0.85, 1.0), vec3(1.0, 0.3, 0.75), step(p.y, 0.0)) * grid * fade;
	colour += vec3(0.9, 0.95, 1.0) * exp(-abs(p.y) * 90.0) * 0.8;
	float r = length(p);
	float ring = (1.0 - smoothstep(0.004, 0.01, abs(r - 0.16))) * step(0.25, fract(atan(p.y, p.x) * 0.9549 + TIME * 0.3));
	colour += vec3(0.4, 1.0, 0.6) * ring;
	colour *= 0.88 + 0.12 * sin(UV.y * 320.0);
	ALBEDO = colour;
}
"""

var _steel: StandardMaterial3D
var _dark: StandardMaterial3D
var _rust: StandardMaterial3D
var _copper: StandardMaterial3D
var _leather: StandardMaterial3D
var _rubber: StandardMaterial3D
var _amber: StandardMaterial3D
var _red: StandardMaterial3D
var _olive: StandardMaterial3D
var _fan: Node3D
var _tube := Shader.new()
var _random := RandomNumberGenerator.new()


static func plate() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = METAL_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = shader
	return mat


static func build(den: Node3D) -> Node3D:
	var ship: Node3D = load("res://scenes/escape/observatory_ship.gd").new()
	ship.name = "ShipFittings"
	den.add_child(ship)
	ship._assemble()
	return ship


func _assemble() -> void:
	_random.seed = 1999
	_steel = _flat(Color(0.36, 0.39, 0.40), 0.04, 0.65)
	_dark = _flat(Color(0.09, 0.10, 0.105), 0.0, 0.5)
	_rust = _flat(Color(0.35, 0.17, 0.08), 0.03, 0.3)
	_copper = _flat(Color(0.55, 0.32, 0.17), 0.04, 0.7)
	_leather = _flat(Color(0.20, 0.13, 0.09), 0.03)
	_rubber = _flat(Color(0.025, 0.025, 0.028), 0.0)
	_amber = _flat(Color(1.0, 0.64, 0.22), 1.8)
	_red = _flat(Color(1.0, 0.14, 0.08), 1.6)
	_olive = _flat(Color(0.20, 0.23, 0.15), 0.02, 0.2)
	_tube.code = TUBE_SHADER
	_deck()
	_ribs()
	_pipes()
	_looms()
	_chair(Vector3(-2.3, 0, 1.45))
	_tubes_on_arms()
	_construct(Vector3(-2.3, 1.75, 2.99))
	_headsets()
	_lamps()
	_extractor(Vector3(-2.96, 3.75, 1.5))


func _flat(colour: Color, glow := 0.0, metal := 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colour
	mat.metallic = metal
	mat.roughness = 0.45 if metal > 0.0 else 0.75
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if glow > 0.0:
		mat.emission_enabled = true
		mat.emission = colour
		mat.emission_energy_multiplier = glow
	return mat


func _box(at: Vector3, size: Vector3, mat: Material, turn := Vector3.ZERO, parent: Node3D = self) -> void:
	var view := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	view.mesh = mesh
	view.material_override = mat
	view.position = at
	view.rotation = turn
	parent.add_child(view)


func _rod(path: Array, radius: float, mat: Material, sides := 10, parent: Node3D = self) -> void:
	parent.add_child(Shapes.surface(Shapes.tube(path, [Vector2(radius, radius)], sides), mat))


func _disc(at: Vector3, radius: float, depth: float, mat: Material, axis := Vector3.UP, parent: Node3D = self) -> void:
	_rod([at - axis * depth / 2.0, at + axis * depth / 2.0], radius, mat, 16, parent)
	for end: float in [-0.5, 0.5]:
		var cap := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.top_radius = radius
		mesh.bottom_radius = radius
		mesh.height = 0.004
		cap.mesh = mesh
		cap.material_override = mat
		cap.position = at + axis * depth * end
		cap.quaternion = Quaternion(Vector3.UP, axis)
		parent.add_child(cap)


## A smooth run through the points, rounding the corners.
func _run_of(points: Array, radius: float, mat: Material) -> void:
	var path: Array = []
	for i in points.size():
		if i == 0 or i == points.size() - 1:
			path.append(points[i])
			continue
		var before: Vector3 = points[i] + (points[i - 1] - points[i]).limit_length(radius * 3.0)
		var after: Vector3 = points[i] + (points[i + 1] - points[i]).limit_length(radius * 3.0)
		for step in 5:
			var t := step / 4.0
			path.append(before.lerp(points[i], t).lerp((points[i] as Vector3).lerp(after, t), t))
	_rod(path, radius, mat)


const PIT := 0.38   ## How far below the grating the real floor of the cabin lies.


func _deck() -> void:
	_underfloor()
	var shader := Shader.new()
	shader.code = DECK_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = shader
	var plane := PlaneMesh.new()
	plane.size = Vector2(6.14, 5.69)
	var view := MeshInstance3D.new()
	view.name = "Grating"
	view.mesh = plane
	view.material_override = mat
	view.position = Vector3(0, 0.019, -0.225)
	add_child(view)
	var body := StaticBody3D.new()
	body.name = "DeckCollision"
	body.position = Vector3(0, -0.12, 0)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(6.4, 0.24, 6.4)
	shape.shape = box
	body.add_child(shape)
	add_child(body)
	_box(Vector3(0, 0.0, 2.9), Vector3(6.2, 0.036, 0.58), _steel)   # sill at the door


## What a raised floor hides: looms of cable, pipes, junction boxes with their lamps and
## the pedestals the panels rest on.
func _underfloor() -> void:
	var under := Node3D.new()
	under.name = "Underfloor"
	add_child(under)
	var random := RandomNumberGenerator.new()
	random.seed = 404
	_box(Vector3(0, -PIT - 0.03, 0), Vector3(6.3, 0.06, 6.3), _flat(Color(0.025, 0.03, 0.032)), Vector3.ZERO, under)
	for side: float in [-1.0, 1.0]:
		_box(Vector3(side * 3.1, -PIT / 2.0, 0), Vector3(0.06, PIT, 6.3), _dark, Vector3.ZERO, under)
		_box(Vector3(0, -PIT / 2.0, side * 3.12), Vector3(6.3, PIT, 0.06), _dark, Vector3.ZERO, under)
	for x in 7:
		for z in 7:
			var at := Vector3(-3.0 + x, 0, -3.0 + z)
			_box(at + Vector3(0, -PIT / 2.0, 0), Vector3(0.045, PIT, 0.045), _steel, Vector3.ZERO, under)
			_box(at + Vector3(0, -0.02, 0), Vector3(0.13, 0.02, 0.13), _steel, Vector3.ZERO, under)
	var colours := [_flat(Color(0.75, 0.12, 0.08), 0.35), _flat(Color(0.1, 0.35, 0.8), 0.35), _flat(Color(0.85, 0.62, 0.1), 0.35),
		_flat(Color(0.12, 0.5, 0.28), 0.35), _rubber, _copper]
	# Bundles running mostly one way or the other, wandering as they go.
	for bundle in 11:
		var along_x := bundle % 2 == 0
		var offset := random.randf_range(-2.5, 2.5)
		var strands := random.randi_range(3, 5)
		var wander: Array = []
		for k in 7:
			wander.append(random.randf_range(-0.28, 0.28))
		for strand in strands:
			var path: Array = []
			var colour: Material = colours[random.randi() % colours.size()]
			for k in 7:
				var t := -3.0 + k
				var across: float = offset + wander[k] + (strand - strands / 2.0) * 0.045
				var y := -PIT + 0.045 + (bundle % 3) * 0.035 + random.randf_range(0.0, 0.03)
				path.append(Vector3(t, y, across) if along_x else Vector3(across, y, t))
			_rod(path, random.randf_range(0.012, 0.022), colour, 6, under)
	for run: Array in [[Vector3(-3.0, -PIT + 0.1, -1.7), Vector3(3.0, -PIT + 0.1, -1.7)], [Vector3(1.9, -PIT + 0.09, -3.0), Vector3(1.9, -PIT + 0.09, 3.0)]]:
		_rod(run, 0.075, _rust, 10, under)
	for i in 14:
		var at := Vector3(random.randf_range(-2.7, 2.7), -PIT + 0.07, random.randf_range(-2.7, 2.5))
		var turn := Vector3(0, random.randf() * PI, 0)
		_box(at, Vector3(random.randf_range(0.2, 0.42), 0.13, random.randf_range(0.14, 0.3)), _olive if i % 3 else _steel, turn, under)
		_box(at + Vector3(0.03, 0.072, 0.0), Vector3(0.035, 0.014, 0.035), [_amber, _red, _flat(Color(0.2, 1.0, 0.6), 1.8)][i % 3], turn, under)


## Hull frames climbing each wall and crossing overhead.
func _ribs() -> void:
	for z: float in [-2.95, -0.1, 1.75]:
		var path: Array = [Vector3(-3.0, 0, z), Vector3(-3.0, 3.6, z)]
		for step in range(1, 8):
			var a := PI / 2.0 * step / 8.0
			path.append(Vector3(-3.0 + (1.0 - cos(a)) * 0.8, 3.6 + sin(a) * 0.8, z))
		path.append(Vector3(-2.2, 4.4, z))
		for i in range(path.size() - 1, -1, -1):
			var p: Vector3 = path[i]
			path.append(Vector3(-p.x, p.y, p.z))
		add_child(Shapes.surface(Shapes.tube(path, [Vector2(0.075, 0.075)], 4), _rust))
		for side: float in [-1.0, 1.0]:
			for y: float in [0.1, 1.2, 2.4, 3.5]:
				_disc(Vector3(side * 2.92, y, z), 0.045, 0.03, _steel, Vector3.RIGHT)


func _pipes() -> void:
	# [points, radius, material]
	var runs := [
		[[Vector3(-2.94, 0.32, 3.0), Vector3(-2.94, 0.32, -2.9), Vector3(-1.4, 0.32, -2.95)], 0.07, _copper],
		[[Vector3(-2.93, 3.55, 3.0), Vector3(-2.93, 3.55, -2.75), Vector3(-2.93, 4.4, -2.75)], 0.11, _steel],
		[[Vector3(-2.9, 3.85, 0.9), Vector3(-2.9, 3.85, -2.4), Vector3(-2.9, 0.32, -2.4)], 0.045, _rust],
		[[Vector3(2.93, 3.6, 1.7), Vector3(2.93, 3.6, -2.8), Vector3(1.6, 4.1, -2.85), Vector3(-1.6, 4.1, -2.85), Vector3(-2.7, 3.6, -2.9)], 0.09, _steel],
		[[Vector3(2.9, 3.25, 1.7), Vector3(2.9, 3.25, -1.9), Vector3(2.9, 2.0, -1.9), Vector3(2.9, 2.0, -2.9)], 0.055, _copper],
		[[Vector3(2.92, 0.3, -2.9), Vector3(2.92, 0.3, 1.8), Vector3(2.92, 0.12, 1.8)], 0.065, _rust],
		[[Vector3(-1.2, 4.32, -2.9), Vector3(-1.2, 4.32, 3.0)], 0.13, _steel],
		[[Vector3(1.35, 4.36, -2.9), Vector3(1.35, 4.36, 0.4), Vector3(2.2, 4.36, 1.0), Vector3(2.2, 4.36, 3.0)], 0.08, _rust],
	]
	for run: Array in runs:
		var points: Array = run[0]
		_run_of(points, run[1], run[2])
		for i in points.size() - 1:  # flanges part way along
			var along: Vector3 = points[i + 1] - points[i]
			if along.length() > 1.2:
				for t: float in [0.3, 0.72]:
					_disc((points[i] as Vector3) + along * t, float(run[1]) * 1.45, 0.05, _dark, along.normalized())
	# Hand wheels.
	for wheel: Array in [[Vector3(2.78, 2.0, -2.3), Vector3.LEFT], [Vector3(-2.76, 0.62, -2.62), Vector3.RIGHT]]:
		var at: Vector3 = wheel[0]
		var out: Vector3 = wheel[1]
		var rim: Array = []
		for i in 21:
			var a := TAU * i / 20.0
			rim.append(at + Vector3(0, cos(a), sin(a)) * 0.17)
		_rod(rim, 0.022, _red if at.x > 0 else _rust)
		for k in 3:
			var a := TAU * k / 6.0
			var spoke := Vector3(0, cos(a), sin(a)) * 0.17
			_rod([at - spoke, at + spoke], 0.012, _rust, 6)
		_rod([at, at - out * 0.2], 0.03, _steel)


## Looms of mismatched cable sagging across the overhead and down the corners.
func _looms() -> void:
	var colours := [_rubber, _rubber, _rubber, _copper, _flat(Color(0.35, 0.06, 0.04), 0.02), _olive]
	var spans := [
		[Vector3(-2.9, 4.2, 1.9), Vector3(-0.3, 4.4, 0.6), 0.75], [Vector3(-0.3, 4.4, 0.6), Vector3(2.9, 4.0, -0.9), 0.65],
		[Vector3(-2.9, 4.1, -2.0), Vector3(-1.2, 4.3, -2.6), 0.5], [Vector3(2.9, 4.2, 2.8), Vector3(1.3, 4.35, 1.2), 0.55],
		[Vector3(-2.9, 3.5, 2.9), Vector3(-2.6, 1.35, 2.55), 0.45]]
	for span: Array in spans:
		for strand in 6:
			var from: Vector3 = span[0] + Vector3(_random.randf_range(-0.12, 0.12), 0, _random.randf_range(-0.12, 0.12))
			var to: Vector3 = span[1] + Vector3(_random.randf_range(-0.12, 0.12), 0, _random.randf_range(-0.12, 0.12))
			var sag: float = float(span[2]) * _random.randf_range(0.45, 1.15)
			var path: Array = []
			for step in 17:
				var t := step / 16.0
				path.append(from.lerp(to, t) + Vector3.DOWN * sag * 4.0 * t * (1.0 - t))
			_rod(path, _random.randf_range(0.011, 0.024), colours[strand % colours.size()], 6)
		_disc((span[0] as Vector3).lerp(span[1], 0.5) + Vector3.DOWN * float(span[2]) * 0.75, 0.05, 0.09, _dark, Vector3.RIGHT)


## The reclining operator's chair, with its headrest spike and umbilicals.
func _chair(at: Vector3) -> void:
	var chair := Node3D.new()
	chair.name = "JackChair"
	chair.position = at
	add_child(chair)
	_disc(Vector3(0, 0.05, 0), 0.42, 0.08, _dark, Vector3.UP, chair)
	_rod([Vector3(0, 0.08, 0), Vector3(0, 0.44, 0)], 0.11, _steel, 12, chair)
	# Padded segments: legs low toward the door, seat, then the back rising to the head.
	var pads := [[Vector3(0, 0.50, 0.72), Vector3(0.46, 0.11, 0.42), 0.14], [Vector3(0, 0.56, 0.28), Vector3(0.56, 0.13, 0.46), -0.05],
		[Vector3(0, 0.74, -0.18), Vector3(0.58, 0.13, 0.5), 0.55], [Vector3(0, 1.02, -0.55), Vector3(0.52, 0.12, 0.36), 0.72],
		[Vector3(0, 1.22, -0.78), Vector3(0.30, 0.13, 0.22), 0.5]]
	for pad: Array in pads:
		var turn := Vector3(pad[2], 0, 0)
		_box(pad[0], pad[1], _leather, turn, chair)
		_box((pad[0] as Vector3) + Vector3(0, -0.085, 0), (pad[1] as Vector3) * Vector3(0.85, 0.35, 0.85), _steel, turn, chair)
		for stitch: float in [-0.13, 0.13]:
			_box((pad[0] as Vector3) + Vector3(stitch, 0.068, 0), Vector3(0.012, 0.006, (pad[1] as Vector3).z * 0.8), _rubber, turn, chair)
	for side: float in [-1.0, 1.0]:
		_rod([Vector3(side * 0.34, 0.52, 0.45), Vector3(side * 0.36, 0.74, 0.35), Vector3(side * 0.36, 0.78, -0.2),
			Vector3(side * 0.32, 0.66, -0.35)], 0.035, _steel, 8, chair)
		_box(Vector3(side * 0.37, 0.8, 0.08), Vector3(0.12, 0.07, 0.42), _leather, Vector3.ZERO, chair)
		_rod([Vector3(side * 0.28, 1.15, -0.7), Vector3(side * 0.34, 1.45, -0.86), Vector3(side * 0.1, 1.5, -0.84)], 0.022, _copper, 8, chair)
	_rod([Vector3(0, 1.24, -0.88), Vector3(0, 1.3, -0.74)], 0.025, _steel, 8, chair)  # the spike
	for k in 4:
		var x := -0.12 + k * 0.08
		_rod([Vector3(x, 1.18, -0.9), Vector3(x * 2.0, 0.7, -1.08), Vector3(x * 3.0, 0.06, -1.0), Vector3(x * 2.0 - 0.4, 0.06, -0.4)], 0.016, _rubber, 6, chair)
	var body := StaticBody3D.new()
	body.position = Vector3(0, 0.55, -0.02)
	var shape := CollisionShape3D.new()
	var volume := BoxShape3D.new()
	volume.size = Vector3(0.86, 1.1, 1.9)
	shape.shape = volume
	body.add_child(shape)
	chair.add_child(body)


## Salvaged tubes of every size, bracketed to a post beside the chair.
func _tubes_on_arms() -> void:
	var back := Vector3(0, 0, -2.15)
	var post := Vector3(-2.88, 0, 2.68) + back
	_rod([post, post + Vector3.UP * 2.3], 0.05, _dark)
	# [position, size, yaw, kind, colour]
	var screens := [
		[Vector3(-2.66, 1.05, 2.5), Vector2(0.52, 0.40), 1.15, 0.0, Color(1.0, 0.62, 0.16)],
		[Vector3(-2.62, 1.52, 2.66), Vector2(0.40, 0.34), 1.7, 2.0, Color(0.45, 0.85, 1.0)],
		[Vector3(-2.74, 1.92, 2.34), Vector2(0.34, 0.27), 1.3, 1.0, Color(0.75, 0.8, 0.85)],
		[Vector3(-2.68, 1.60, 2.14), Vector2(0.28, 0.24), 0.95, 0.0, Color(1.0, 0.62, 0.16)]]
	for i in screens.size():
		var spec: Array = screens[i]
		var size: Vector2 = spec[1]
		spec[0] = (spec[0] as Vector3) + back
		var set := Node3D.new()
		set.position = spec[0]
		set.rotation.y = spec[2]
		add_child(set)
		_box(Vector3(0, 0, -0.06), Vector3(size.x, size.y, 0.12), _olive if i % 2 == 0 else _dark, Vector3.ZERO, set)
		_box(Vector3(0, 0, -0.18), Vector3(size.x * 0.62, size.y * 0.62, 0.16), _dark, Vector3.ZERO, set)
		for sx: float in [-0.5, 0.5]:
			for sy: float in [-0.5, 0.5]:
				_disc(Vector3(sx * (size.x - 0.05), sy * (size.y - 0.05), 0.004), 0.012, 0.008, _steel, Vector3.BACK, set)
		var view := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = size - Vector2(0.09, 0.1)
		view.mesh = quad
		var mat := ShaderMaterial.new()
		mat.shader = _tube
		mat.set_shader_parameter("phosphor", spec[4])
		mat.set_shader_parameter("kind", spec[3])
		mat.set_shader_parameter("seed", float(i))
		view.material_override = mat
		view.position.z = 0.005
		set.add_child(view)
		_rod([Vector3(post.x, (spec[0] as Vector3).y - 0.05, post.z), (spec[0] as Vector3) + Vector3(-0.1, -0.04, 0)], 0.022, _steel, 6)


## The screen the chair looks at: a wireframe world scrolling toward whoever is plugged in.
func _construct(at: Vector3) -> void:
	var shader := Shader.new()
	shader.code = CONSTRUCT_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = shader
	var view := MeshInstance3D.new()
	view.name = "ConstructScreen"
	var quad := QuadMesh.new()
	quad.size = Vector2(1.25, 0.8)
	view.mesh = quad
	view.material_override = mat
	view.position = at
	view.rotation.y = PI
	add_child(view)
	for edge: float in [-1.0, 1.0]:
		_box(at + Vector3(edge * 0.655, 0, -0.025), Vector3(0.07, 0.94, 0.07), _steel)
		_box(at + Vector3(0, edge * 0.435, -0.025), Vector3(1.38, 0.07, 0.07), _steel)
		_rod([at + Vector3(edge * 0.55, -0.47, -0.02), at + Vector3(edge * 0.6, -0.9, -0.03), at + Vector3(edge * 0.3, -1.7, -0.03)], 0.016, _rubber, 6)
	_box(at + Vector3(0.52, -0.52, -0.03), Vector3(0.09, 0.05, 0.03), _amber)


## A visor with its strap and lead. It faces local +Z.
func _headset(at: Vector3, turn: Vector3, glow: Material) -> void:
	var set := Node3D.new()
	set.add_to_group("vr_headset")
	set.position = at
	set.rotation = turn
	add_child(set)
	_box(Vector3(0, 0, 0.055), Vector3(0.23, 0.11, 0.09), _dark, Vector3.ZERO, set)
	_box(Vector3(0, 0, 0.103), Vector3(0.2, 0.075, 0.008), _steel, Vector3.ZERO, set)
	_box(Vector3(0, 0.008, 0.109), Vector3(0.17, 0.018, 0.004), glow, Vector3.ZERO, set)
	_box(Vector3(0, 0, 0.005), Vector3(0.2, 0.095, 0.025), _leather, Vector3.ZERO, set)
	var strap: Array = []
	for i in 13:
		var a := PI * i / 12.0
		strap.append(Vector3(cos(a) * 0.115, 0, 0.03 - sin(a) * 0.17))
	_rod(strap, 0.014, _rubber, 6, set)
	_rod([Vector3(0, 0.055, 0.05), Vector3(0, 0.085, -0.03), Vector3(0, 0.03, -0.14)], 0.011, _rubber, 6, set)
	for side: float in [-1.0, 1.0]:
		_disc(Vector3(side * 0.118, 0, -0.03), 0.04, 0.03, _copper, Vector3.RIGHT, set)


func _headsets() -> void:
	var cyan := _flat(Color(0.25, 0.9, 1.0), 2.0)
	var green := _flat(Color(0.3, 1.0, 0.5), 2.0)
	# One left on the seat, two on pegs on the wall beside the chair.
	_headset(Vector3(-2.3, 0.70, 1.78), Vector3(-0.2, 0.5, 0), cyan)
	for spec: Array in [[1.05, green], [1.75, cyan]]:
		var at := Vector3(-2.9, 1.55, spec[0])
		_rod([Vector3(-3.06, 1.64, at.z), Vector3(-2.92, 1.64, at.z), Vector3(-2.9, 1.6, at.z)], 0.016, _steel, 6)
		_headset(at, Vector3(0.15, PI / 2.0, 0), spec[1])
		_rod([at + Vector3(0, -0.02, 0.12), at + Vector3(-0.05, -0.5, 0.16), at + Vector3(-0.1, -1.0, 0.05), Vector3(-2.7, 0.55, 1.2)], 0.009, _rubber, 6)
	# A crate of spares.
	_box(Vector3(-2.83, 0.18, 2.55), Vector3(0.42, 0.36, 0.5), _olive)
	_headset(Vector3(-2.82, 0.42, 2.46), Vector3(0, 2.3, 0.1), green)
	_headset(Vector3(-2.84, 0.42, 2.68), Vector3(-0.1, 0.9, -0.15), _amber)


## Work lamps in wire cages, and one red one that is probably fine.
func _lamps() -> void:
	for spec: Array in [[Vector3(-2.82, 3.15, 0.55), _amber], [Vector3(2.82, 2.75, -1.1), _amber], [Vector3(-2.74, 3.0, -2.86), _amber],
			[Vector3(2.74, 3.0, -2.86), _red]]:
		var at: Vector3 = spec[0]
		_disc(at + Vector3.UP * 0.14, 0.09, 0.05, _dark)
		_rod([at + Vector3.UP * 0.11, at + Vector3.DOWN * 0.08], 0.045, spec[1], 12)
		_disc(at + Vector3.DOWN * 0.1, 0.045, 0.02, spec[1])
		for k in 5:
			var a := TAU * k / 5.0
			var out := Vector3(cos(a), 0, sin(a)) * 0.085
			_rod([at + out + Vector3.UP * 0.12, at + out * 1.1, at + out * 0.5 + Vector3.DOWN * 0.15, at + Vector3.DOWN * 0.16], 0.006, _steel, 4)


func _extractor(at: Vector3) -> void:
	var ring: Array = []
	for i in 25:
		var a := TAU * i / 24.0
		ring.append(at + Vector3(0.05, cos(a) * 0.36, sin(a) * 0.36))
	_rod(ring, 0.05, _rust)
	_disc(at, 0.35, 0.02, _rubber, Vector3.RIGHT)
	_fan = Node3D.new()
	_fan.position = at + Vector3(0.05, 0, 0)
	add_child(_fan)
	for k in 5:
		var blade := Node3D.new()
		blade.rotation.x = TAU * k / 5.0
		_fan.add_child(blade)
		_box(Vector3(0, 0.17, 0), Vector3(0.012, 0.26, 0.13), _steel, Vector3(0, 0.5, 0), blade)
	_disc(at + Vector3(0.08, 0, 0), 0.07, 0.07, _dark, Vector3.RIGHT)
	for k in 3:
		var a := PI * k / 3.0
		var bar := Vector3(0, cos(a), sin(a)) * 0.36
		_rod([at + Vector3(0.12, 0, 0) - bar, at + Vector3(0.12, 0, 0) + bar], 0.008, _dark, 4)


func _process(delta: float) -> void:
	if _fan:
		_fan.rotate_x(delta * 2.4)
