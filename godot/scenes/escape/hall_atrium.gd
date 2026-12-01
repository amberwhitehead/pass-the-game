extends RefCounted
## The main hall's ceiling: a light court in the manner of a 1960s architect who liked
## concrete without making a creed of it, and who had walked through Wright's offices.
## Long cantilevered planting trays over oak soffits, two tiers of upright art glass
## between slim fins, a solid waffle roof and white grow lights. The refraction puzzle's
## ceiling emitter hangs where it always did, now from the east tie beam.
## All of it is overhead and out of reach, so none of it collides.

const Planting := preload("res://scenes/escape/hall_atrium_planting.gd")
const Model := preload("res://scenes/escape/optics_model.gd")

const OUTER := Vector2(11.0, 8.0)       ## Half size of the hall (x, z).
const VOID_LOW := Vector2(9.0, 6.0)     ## Half size of the opening in the first slab.
const VOID_HIGH := Vector2(9.5, 6.5)    ## The upper tray reaches in a little less.
const WALL := Vector2(10.3, 7.3)        ## Window walls, set back behind the trays.
const SLAB_LOW := 5.5                   ## Underside of the first slab: the old ceiling.
const SLAB_HIGH := 8.75
const ROOF := 12.2
const TIE_X := [-3.6, 3.58]             ## Two beams across the court.

const CONCRETE_SHADER := """
shader_type spatial;
// Board-formed concrete: plank lines, a little mottling, and a soft fill of its own so
// the upper court reads without extra lamps.
uniform vec3 tone : source_color = vec3(0.66, 0.62, 0.55);
uniform float fill = 0.16;
varying vec3 at;
float hash(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float board = floor(at.y / 0.17);
	float along = at.x + at.z;
	float plank = hash(vec3(board, floor(along / 1.9 + hash(vec3(board)) * 3.0), 0.0));
	float fade = 1.0 - smoothstep(0.02, 0.07, fwidth(at.y));
	float seam = (1.0 - smoothstep(0.004, 0.012, abs(fract(at.y / 0.17) - 0.5) * 0.17)) * fade;
	vec3 colour = tone * (0.93 + plank * 0.12);
	colour *= 1.0 + (hash(floor(at * 45.0)) - 0.5) * 0.10 * fade;
	colour *= 1.0 - seam * 0.22;
	ALBEDO = colour;
	EMISSION = colour * fill;
	ROUGHNESS = 0.92;
}
"""

const GLASS_SHADER := """
shader_type spatial;
render_mode unshaded;
// Art glass: milky daylight crossed by brass came and a few small squares of colour.
// Nothing beyond it can be made out.
uniform float brightness = 0.7;
varying flat float pick;
varying vec3 at;
float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	pick = hash(floor(vec2(MODEL_MATRIX[3].x + MODEL_MATRIX[3].z, MODEL_MATRIX[3].y) * 3.0));
}
float line(float v, float where, float width) {
	float soft = fwidth(v);
	return 1.0 - smoothstep(width, width + soft, abs(v - where));
}
float block(vec2 uv, vec2 centre, vec2 half_size) {
	vec2 d = abs(uv - centre) - half_size;
	float soft = max(fwidth(uv.x), fwidth(uv.y));
	return 1.0 - smoothstep(0.0, soft, max(d.x, d.y));
}
void fragment() {
	vec2 uv = UV;
	vec3 sky = mix(vec3(0.62, 0.74, 0.70), vec3(0.93, 0.95, 0.92), 1.0 - uv.y);
	sky *= 0.86 + noise(at.xy * 5.0 + at.z * 5.0) * 0.2 + noise(at.zy * 21.0 + at.x) * 0.08;
	vec3 colour = sky * brightness;
	float high = pick < 0.5 ? 0.14 : 0.22;
	vec3 amber = vec3(0.86, 0.52, 0.10), red = vec3(0.55, 0.14, 0.08), olive = vec3(0.36, 0.46, 0.18);
	colour = mix(colour, amber, block(uv, vec2(0.27, high), vec2(0.09, 0.022)));
	colour = mix(colour, red, block(uv, vec2(0.50, high + 0.06), vec2(0.07, 0.034)));
	colour = mix(colour, olive, block(uv, vec2(0.73, high), vec2(0.09, 0.022)));
	colour = mix(colour, amber, block(uv, vec2(0.73, 0.82), vec2(0.09, 0.015)));
	float came = max(line(uv.x, 0.17, 0.012), line(uv.x, 0.83, 0.012));
	came = max(came, max(line(uv.x, 0.38, 0.008), line(uv.x, 0.62, 0.008)));
	came = max(came, max(line(uv.y, high, 0.003), line(uv.y, high + 0.12, 0.003)));
	came = max(came, line(uv.y, 0.82, 0.003));
	came = max(came, max(line(uv.x, 0.0, 0.05), line(uv.x, 1.0, 0.05)));
	came = max(came, max(line(uv.y, 0.0, 0.012), line(uv.y, 1.0, 0.012)));
	ALBEDO = mix(colour, vec3(0.20, 0.14, 0.06), came);
}
"""

## The four sides: out is from the middle of the hall toward that side.
const SIDES := [
	{"out": Vector3.FORWARD, "along": Vector3.RIGHT, "long": true},
	{"out": Vector3.BACK, "along": Vector3.RIGHT, "long": true},
	{"out": Vector3.LEFT, "along": Vector3.BACK, "long": false},
	{"out": Vector3.RIGHT, "along": Vector3.BACK, "long": false},
]

var _root: Node3D
var _batches: Dictionary = {}
var _concrete: ShaderMaterial
var _shadowed: ShaderMaterial
var _oak: StandardMaterial3D
var _red: StandardMaterial3D
var _brass: StandardMaterial3D
var _dark: StandardMaterial3D
var _housing: StandardMaterial3D
var _grow: StandardMaterial3D
var _planting: RefCounted


static func build(hall: Node3D) -> Node3D:
	var builder := new()
	return builder._build(hall)


func _build(hall: Node3D) -> Node3D:
	_root = Node3D.new()
	_root.name = "HallAtrium"
	hall.add_child(_root)
	_concrete = _cast(Color(0.66, 0.58, 0.47), 0.04)
	_shadowed = _cast(Color(0.46, 0.40, 0.32), 0.03)
	_oak = _flat(Color(0.55, 0.33, 0.15), 0.12)
	_red = _flat(Color(0.52, 0.15, 0.09), 0.14)
	_brass = _flat(Color(0.74, 0.56, 0.24), 0.10)
	_brass.metallic = 0.7
	_dark = _flat(Color(0.07, 0.06, 0.055), 0.0)
	_housing = _flat(Color(0.72, 0.74, 0.74), 0.15)
	_grow = _flat(Color(0.94, 0.97, 1.0), 1.1)
	_planting = Planting.new(self)
	for side: Dictionary in SIDES:
		_tray(side, VOID_LOW, SLAB_LOW)
		_soffit(side)
		_tray(side, VOID_HIGH, SLAB_HIGH)
		_glazing(side, SLAB_LOW + 0.4, SLAB_HIGH, 0.55)
		_glazing(side, SLAB_HIGH + 0.4, ROOF - 0.65, 0.74)
	_corner_piers()
	_roof()
	_tie_beams()
	_emitter_mount()
	_grow_lights()
	_planting.plant()
	_emit_batches()
	return _root


func _cast(tone: Color, fill: float) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = CONCRETE_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("tone", tone)
	mat.set_shader_parameter("fill", fill)
	return mat


func _flat(colour: Color, glow: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colour
	mat.roughness = 0.65
	if glow > 0.0:
		mat.emission_enabled = true
		mat.emission = colour
		mat.emission_energy_multiplier = glow
	return mat


# --- placing -----------------------------------------------------------------------------

## A box on one side of the hall: `along` it, height, and `reach` out from the middle.
## size is (along, up, outward).
func on(side: Dictionary, mat: Material, along: float, y: float, reach: float, size: Vector3) -> void:
	var tangent: Vector3 = side.along
	var at: Vector3 = tangent * along + (side.out as Vector3) * reach + Vector3.UP * y
	box(mat, at, size if side.long else Vector3(size.z, size.y, size.x))


func box(mat: Material, at: Vector3, size: Vector3, turn := Basis.IDENTITY) -> void:
	put(null, mat, Transform3D(turn * Basis.from_scale(size), at))


## mesh null means a unit box.
func put(mesh: Mesh, mat: Material, where: Transform3D) -> void:
	var key := [mesh, mat]
	if not _batches.has(key):
		_batches[key] = []
	_batches[key].append(where)


## Distance out to an edge of a rectangle on this side, and half the side's length there.
static func reach_of(side: Dictionary, half: Vector2) -> float:
	return half.y if side.long else half.x


static func half_length(side: Dictionary, half: Vector2) -> float:
	return half.x if side.long else half.y


# --- structure ---------------------------------------------------------------------------

## A cantilevered slab with a deep planting trough along its inner edge.
func _tray(side: Dictionary, void_half: Vector2, base: float) -> void:
	var edge := reach_of(side, void_half)
	var outer := reach_of(side, OUTER)
	var length := half_length(side, OUTER) * 2.0
	on(side, _concrete, 0, base + 0.2, (edge + 0.5 + outer) / 2.0, Vector3(length, 0.4, outer - edge - 0.5))
	# The trough: front face hung a little below the slab, lip standing above it.
	var inner := half_length(side, void_half) * 2.0
	on(side, _concrete, 0, base + 0.30, edge + 0.06, Vector3(inner + 0.24, 0.72, 0.12))
	on(side, _concrete, 0, base + 0.04, edge + 0.31, Vector3(inner + 0.62, 0.2, 0.38))
	on(side, _concrete, 0, base + 0.42, edge + 0.56, Vector3(inner + 1.12, 0.46, 0.12))
	on(side, _dark, 0, base + 0.46, edge + 0.31, Vector3(inner + 0.5, 0.06, 0.38))  # soil
	on(side, _oak, 0, base + 0.69, edge + 0.06, Vector3(inner + 0.3, 0.06, 0.2))    # oak cap
	on(side, _red, 0, base + 0.12, edge - 0.005, Vector3(inner + 0.2, 0.055, 0.02))
	on(side, _brass, 0, base + 0.21, edge - 0.008, Vector3(inner + 0.2, 0.014, 0.02))
	# Dentil blocks, spaced evenly: Wright's habit of ornament cut from the structure.
	var count := int(inner / 1.5)
	for i in count + 1:
		var along := -inner / 2.0 + 0.2 + i * (inner - 0.4) / count
		for step in 3:
			on(side, _shadowed, along + (step - 1) * 0.11, base + 0.40 + (0.07 if step == 1 else 0.0),
				edge - 0.012, Vector3(0.08, 0.2 if step == 1 else 0.14, 0.03))


## Oak slats under the first slab, between the walls and the opening.
func _soffit(side: Dictionary) -> void:
	var edge := reach_of(side, VOID_LOW) + 0.2
	var outer := reach_of(side, OUTER) - 0.15
	var length := half_length(side, OUTER) * 2.0 - 0.3
	var reach := edge
	while reach < outer:
		on(side, _oak, 0, SLAB_LOW - 0.025, reach, Vector3(length if side.long else length - 4.0, 0.05, 0.13))
		reach += 0.23
	var along := -half_length(side, VOID_LOW) + 1.2
	while along < half_length(side, VOID_LOW) - 0.8:
		on(side, _grow, along, SLAB_LOW - 0.06, reach_of(side, VOID_LOW) + 0.75, Vector3(0.9, 0.025, 0.09))
		along += 2.6


## Upright art glass between projecting concrete fins.
func _glazing(side: Dictionary, sill: float, head: float, brightness: float) -> void:
	var wall := reach_of(side, WALL)
	var half := half_length(side, WALL)
	var height := head - sill
	on(side, _shadowed, 0, (sill + head) / 2.0, wall + 0.14, Vector3(half * 2.0 + 0.3, height, 0.24))
	var shader := Shader.new()
	shader.code = GLASS_SHADER
	var glass := ShaderMaterial.new()
	glass.shader = shader
	glass.set_shader_parameter("brightness", brightness)
	var bays := 13 if side.long else 9
	var width := half * 2.0 / bays
	var out: Vector3 = side.out
	for i in bays:
		var along := -half + width * (i + 0.5)
		var pane := QuadMesh.new()
		pane.size = Vector2.ONE
		var at: Vector3 = (side.along as Vector3) * along + out * (wall - 0.0) + Vector3.UP * ((sill + head) / 2.0 + 0.05)
		var facing := Basis(Vector3.UP.cross(-out), Vector3.UP, -out)
		put(_pane_mesh(), glass, Transform3D(facing * Basis.from_scale(Vector3(width - 0.46, height - 0.42, 1)), at))
	for i in bays + 1:
		var along := -half + width * i
		on(side, _concrete, along, (sill + head) / 2.0, wall - 0.17, Vector3(0.16, height, 0.38))
		on(side, _red, along, sill + 0.34, wall - 0.37, Vector3(0.17, 0.09, 0.025))
	on(side, _concrete, 0, head - 0.09, wall - 0.12, Vector3(half * 2.0, 0.18, 0.28))
	on(side, _oak, 0, sill + 0.12, wall - 0.1, Vector3(half * 2.0, 0.07, 0.24))


var _quad: QuadMesh


func _pane_mesh() -> QuadMesh:
	if _quad == null:
		_quad = QuadMesh.new()
		_quad.size = Vector2.ONE
	return _quad


func _corner_piers() -> void:
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var tall := ROOF - SLAB_LOW
			box(_concrete, Vector3(x * (WALL.x - 0.15), SLAB_LOW + tall / 2.0, z * (WALL.y - 0.15)),
				Vector3(0.9, tall, 0.9))
			for k in 4:  # a stack of red tiles on each inward face
				box(_red, Vector3(x * (WALL.x - 0.605), 7.0 + k * 0.28, z * (WALL.y - 0.15)), Vector3(0.02, 0.16, 0.16))


## A solid roof carried on a deep waffle of beams, with a white panel in every other bay.
func _roof() -> void:
	box(_shadowed, Vector3(0, ROOF + 0.12, 0), Vector3(WALL.x * 2.0 + 0.5, 0.24, WALL.y * 2.0 + 0.5))
	var columns := 7
	var rows := 5
	var width := WALL.x * 2.0 / columns
	var depth := WALL.y * 2.0 / rows
	for i in columns + 1:
		box(_concrete, Vector3(-WALL.x + width * i, ROOF - 0.34, 0), Vector3(0.28, 0.68, WALL.y * 2.0))
	for j in rows + 1:
		box(_concrete, Vector3(0, ROOF - 0.34, -WALL.y + depth * j), Vector3(WALL.x * 2.0, 0.68, 0.28))
	for i in columns:
		for j in rows:
			var middle := Vector3(-WALL.x + width * (i + 0.5), 0, -WALL.y + depth * (j + 0.5))
			for side: float in [-1.0, 1.0]:  # oak liners inside each coffer
				box(_oak, middle + Vector3(side * (width / 2.0 - 0.18), ROOF - 0.12, 0), Vector3(0.08, 0.2, depth - 0.36))
				box(_oak, middle + Vector3(0, ROOF - 0.12, side * (depth / 2.0 - 0.18)), Vector3(width - 0.36, 0.2, 0.08))
			if (i + j) % 2 == 0:
				box(_brass, middle + Vector3.UP * (ROOF - 0.02), Vector3(1.34, 0.05, 1.34))
				box(_grow, middle + Vector3.UP * (ROOF - 0.055), Vector3(1.2, 0.03, 1.2))
				for turn: float in [-0.3, 0.3]:
					box(_brass, middle + Vector3(turn, ROOF - 0.08, 0), Vector3(0.025, 0.02, 1.2))


func _tie_beams() -> void:
	for x: float in TIE_X:
		box(_concrete, Vector3(x, SLAB_LOW + 0.31, 0), Vector3(0.34, 0.38, VOID_LOW.y * 2.0 + 0.2))
		box(_oak, Vector3(x, SLAB_LOW + 0.53, 0), Vector3(0.42, 0.06, VOID_LOW.y * 2.0))
		for side: float in [-1.0, 1.0]:
			box(_red, Vector3(x + side * 0.175, SLAB_LOW + 0.22, 0), Vector3(0.012, 0.045, VOID_LOW.y * 2.0))


## The refraction puzzle's emitter stays at 4.8 m; a brass stem holds it from the beam.
func _emitter_mount() -> void:
	var emitter := Model.world(Model.SOURCE, 4.8)
	var top := SLAB_LOW + 0.12
	box(_brass, Vector3(emitter.x, (emitter.y + 0.09 + top) / 2.0, emitter.z), Vector3(0.07, top - emitter.y - 0.09, 0.07))
	box(_brass, emitter + Vector3.UP * 0.115, Vector3(0.36, 0.05, 0.36))
	box(_brass, emitter + Vector3.UP * 0.115, Vector3(0.36, 0.05, 0.36), Basis(Vector3.UP, PI / 4.0))
	box(_red, Vector3(emitter.x, SLAB_LOW + 0.1, emitter.z), Vector3(0.42, 0.08, 0.42))


## Linear grow lamps on fine cables, in two staggered ranks down the court.
func _grow_lights() -> void:
	for x: float in [-6.4, 0.0, 6.4]:
		for z: float in [-3.0, 3.0]:
			var y := 7.9 if x == 0.0 else 7.35
			var at := Vector3(x, y, z)
			box(_housing, at, Vector3(3.0, 0.09, 0.5))
			box(_oak, at + Vector3.UP * 0.075, Vector3(3.08, 0.06, 0.2))
			for row: float in [-0.13, 0.0, 0.13]:
				box(_grow, at + Vector3(0, -0.055, row), Vector3(2.88, 0.022, 0.075))
			for end: float in [-1.25, 1.25]:
				box(_dark, Vector3(x + end, (y + ROOF - 0.68) / 2.0, z), Vector3(0.012, ROOF - 0.68 - y, 0.012))
				box(_brass, at + Vector3(end * 1.2, 0, 0), Vector3(0.05, 0.13, 0.54))


func _emit_batches() -> void:
	var unit := BoxMesh.new()
	var bounds := AABB(Vector3(0, ROOF, 0), Vector3.ZERO)
	for key: Array in _batches:
		# Kept for the tests: headless rendering cannot report a MultiMesh's size.
		var part := AABB(-Vector3.ONE * 0.09, Vector3.ONE * 0.18) if key[0] is ArrayMesh else AABB(-Vector3.ONE * 0.5, Vector3.ONE)
		for place: Transform3D in _batches[key]:
			bounds = bounds.merge(place * part)
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = key[0] if key[0] else unit
		var places: Array = _batches[key]
		multi.instance_count = places.size()
		for i in places.size():
			multi.set_instance_transform(i, places[i])
		var view := MultiMeshInstance3D.new()
		view.multimesh = multi
		view.material_override = key[1]
		_root.add_child(view)
	_root.set_meta("bounds", bounds)
