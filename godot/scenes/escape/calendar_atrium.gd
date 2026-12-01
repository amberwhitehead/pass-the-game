extends RefCounted
## 05 Calendar: the great wheel on the back wall, and the open atrium above the chamber.
## Chamber space: the entrance is at -Z and the calendar wall at +Z.
## Windows are all upright and frosted; the roof is solid.

const Geometry := preload("res://scenes/escape/hub_geometry.gd")
const CALENDAR := preload("res://assets/props/maya_calendar.glb")

const BASE := 4.5          ## Where an ordinary chamber has its ceiling.
const TOP := 11.6
const LEDGES := [5.75, 8.55]
const LEDGE_DEPTH := 0.5
const CALENDAR_AT := Vector3(0, 3.0, 3.07)
const FRONT_BASE := 5.5    ## The hall's own wall covers the entrance side below this.

## Each side: a point on the inner face, the way along it and the way into the room.
const SIDES := [
	{"name": "back", "face": Vector3(0, 0, 3.07), "along": Vector3.RIGHT, "inward": Vector3.FORWARD},
	{"name": "front", "face": Vector3(0, 0, -3.06), "along": Vector3.RIGHT, "inward": Vector3.BACK},
	{"name": "left", "face": Vector3(-3.07, 0, 0), "along": Vector3.BACK, "inward": Vector3.RIGHT},
	{"name": "right", "face": Vector3(3.07, 0, 0), "along": Vector3.BACK, "inward": Vector3.LEFT},
]

const PANE_SHADER := """
shader_type spatial;
render_mode unshaded;
// Old frosted glass: a hazy sky and the blur of something green outside.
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
	float height = clamp((at.y - 5.5) / 5.5, 0.0, 1.0);
	vec3 sky = mix(vec3(0.34, 0.30, 0.17), vec3(0.13, 0.30, 0.38), height);
	float leaves = smoothstep(0.50, 0.72, noise(p * 3.1) * 0.7 + noise(p * 9.0) * 0.3);
	sky = mix(sky, vec3(0.05, 0.16, 0.10), leaves * (1.0 - height * 0.6));
	ALBEDO = sky + (noise(p * 40.0) - 0.5) * 0.06;
}
"""

var _root: Node3D
var _batches: Dictionary = {}  # material -> Array[Transform3D]
var _leaves: Array = [[], []]
var _random := RandomNumberGenerator.new()
var _stone: Material
var _red: Material
var _blue: Material
var _gold: Material
var _dark: Material
var _stem: Material
var _glow: Material
var _pane: ShaderMaterial


static func build(room: Node3D, wall: Material) -> Node3D:
	var builder := new()
	return builder._build(room, wall)


func _build(room: Node3D, wall: Material) -> Node3D:
	_random.seed = 2012
	_root = Node3D.new()
	_root.name = "CalendarAtrium"
	room.add_child(_root)
	_stone = Geometry.material(Color(0.36, 0.33, 0.25))
	_red = Geometry.material(Color(0.42, 0.13, 0.09))
	_blue = Geometry.material(Color(0.12, 0.36, 0.42))
	_gold = Geometry.material(Color(0.72, 0.55, 0.22), 0.7)
	_dark = Geometry.material(Color(0.08, 0.09, 0.08))
	_stem = Geometry.material(Color(0.16, 0.19, 0.08))
	_glow = Geometry.material(Color(1.0, 0.68, 0.30), 0.0, 1.8)
	var shader := Shader.new()
	shader.code = PANE_SHADER
	_pane = ShaderMaterial.new()
	_pane.shader = shader
	_shell(wall)
	for side: Dictionary in SIDES:
		for level: float in LEDGES:
			_ledge(side, level)
		_windows(side, 6.3, 1.45)
		_windows(side, 9.1, 1.6)
		_cornice(side)
		_greenery(side)
	_corner_creepers()
	_lanterns()
	_calendar()
	_emit_batches()
	_emit_leaves()
	Geometry.lamp(_root, Vector3(0, 6.6, 0.7), Color(1.0, 0.76, 0.46), 5.5, 1.1)
	Geometry.lamp(_root, Vector3(0, 9.8, -0.3), Color(0.72, 0.92, 0.80), 5.5, 1.0)
	return _root


## Walls carried on up from the chamber, and a solid stepped roof.
func _shell(wall: Material) -> void:
	var tall := TOP - BASE
	for x: float in [-3.2, 3.2]:
		Geometry.box(_root, Vector3(x, BASE + tall / 2.0, 0), Vector3(0.25, tall, 6.4), wall)
	Geometry.box(_root, Vector3(0, BASE + tall / 2.0, 3.2), Vector3(6.65, tall, 0.25), wall)
	Geometry.box(_root, Vector3(0, (TOP + FRONT_BASE) / 2.0, -3.2), Vector3(6.65, TOP - FRONT_BASE, 0.25), wall)
	# A facing over the hall wall's inner side, above the doorway.
	Geometry.box(_root, Vector3(0, (3.66 + FRONT_BASE) / 2.0, -3.04), Vector3(6.2, FRONT_BASE - 3.66, 0.04), wall)
	Geometry.box(_root, Vector3(0, TOP + 0.1, 0), Vector3(6.65, 0.2, 6.65), wall)
	for step in 3:  # a shallow stepped coffer, the Maya vault in miniature
		var half := 2.9 - step * 0.75
		var y := TOP - 0.07 - step * 0.012
		for side: float in [-1.0, 1.0]:
			_box(_stone, Vector3(0, y, side * half), Vector3(half * 2.0 + 0.2, 0.14, 0.2))
			_box(_stone, Vector3(side * half, y, 0), Vector3(0.2, 0.14, half * 2.0 - 0.2))
	_box(_gold, Vector3(0, TOP - 0.05, 0), Vector3(0.9, 0.1, 0.9))
	_box(_glow, Vector3(0, TOP - 0.11, 0), Vector3(0.42, 0.03, 0.42), PI / 4.0)


## A box placed by its position along a side, height, and distance out from the wall.
func _on(side: Dictionary, mat: Material, along: float, y: float, out: float, size: Vector3) -> void:
	var tangent: Vector3 = side.along
	var inward: Vector3 = side.inward
	var at: Vector3 = side.face + tangent * along + inward * out + Vector3.UP * y
	# size is (along the wall, up, out from the wall)
	var turned := Vector3(size.z, size.y, size.x) if absf(tangent.z) > 0.5 else size
	_box(mat, at, turned)


func _length(side: Dictionary) -> float:
	return 6.1 if absf((side.along as Vector3).x) > 0.5 else 6.1 - LEDGE_DEPTH * 2.0


func _ledge(side: Dictionary, y: float) -> void:
	var length := _length(side)
	_on(side, _stone, 0, y, LEDGE_DEPTH / 2.0, Vector3(length, 0.14, LEDGE_DEPTH))
	_on(side, _stone, 0, y - 0.14, 0.17, Vector3(length, 0.14, 0.34))  # corbel steps
	_on(side, _dark, 0, y - 0.27, 0.09, Vector3(length, 0.12, 0.18))
	_on(side, _red, 0, y, LEDGE_DEPTH + 0.01, Vector3(length, 0.07, 0.02))
	var along := -length / 2.0 + 0.2
	var count := 0
	while along < length / 2.0 - 0.1:
		_on(side, _blue if count % 2 == 0 else _gold, along, y - 0.14, 0.35, Vector3(0.11, 0.08, 0.02))
		_on(side, _stone, along, y + 0.26, LEDGE_DEPTH - 0.06, Vector3(0.07, 0.4, 0.07))
		along += 0.44
		count += 1
	_on(side, _stone, 0, y + 0.49, LEDGE_DEPTH - 0.06, Vector3(length, 0.07, 0.11))


## Three tall windows with stepped corbel heads, and a sconce on each pier between.
func _windows(side: Dictionary, sill: float, height: float) -> void:
	for along: float in [-1.6, 0.0, 1.6]:
		var middle := sill + height / 2.0
		_on(side, _pane, along, middle, 0.012, Vector3(0.62, height, 0.024))
		_on(side, _pane, along, sill + height + 0.08, 0.012, Vector3(0.38, 0.16, 0.024))
		_on(side, _pane, along, sill + height + 0.22, 0.012, Vector3(0.16, 0.12, 0.024))
		for edge: float in [-1.0, 1.0]:
			_on(side, _stone, along + edge * 0.37, middle, 0.07, Vector3(0.12, height + 0.02, 0.14))
			_on(side, _stone, along + edge * 0.28, sill + height + 0.08, 0.07, Vector3(0.18, 0.16, 0.14))
			_on(side, _stone, along + edge * 0.16, sill + height + 0.22, 0.07, Vector3(0.16, 0.12, 0.14))
		_on(side, _stone, along, sill + height + 0.34, 0.08, Vector3(0.44, 0.12, 0.16))
		_on(side, _red, along, sill - 0.05, 0.11, Vector3(0.94, 0.1, 0.22))
		_on(side, _dark, along, middle, 0.035, Vector3(0.04, height, 0.03))  # mullion
		for bar in [0.34, 0.68]:
			_on(side, _dark, along, sill + height * bar, 0.035, Vector3(0.62, 0.035, 0.03))
	for along: float in [-0.8, 0.8]:
		var y := sill + height * 0.62
		_on(side, _gold, along, y - 0.13, 0.08, Vector3(0.2, 0.06, 0.16))
		_on(side, _glow, along, y, 0.08, Vector3(0.11, 0.2, 0.09))
		_on(side, _gold, along, y + 0.13, 0.08, Vector3(0.17, 0.05, 0.14))


## The painted frieze under the roof.
func _cornice(side: Dictionary) -> void:
	var length := _length(side) + 0.6
	_on(side, _stone, 0, TOP - 0.22, 0.16, Vector3(length, 0.18, 0.32))
	for k in 13:
		var along := -2.4 + k * 0.4
		_on(side, _red if k % 2 == 0 else _blue, along, TOP - 0.42, 0.04, Vector3(0.24, 0.2, 0.08))
		_on(side, _gold, along, TOP - 0.42, 0.09, Vector3(0.08, 0.08, 0.03))


## Bushy tufts along each ledge, with vines trailing over the edge.
func _greenery(side: Dictionary) -> void:
	var tangent: Vector3 = side.along
	var inward: Vector3 = side.inward
	var half := _length(side) / 2.0 - 0.15
	for y: float in LEDGES:
		for tuft in 5:
			var along := _random.randf_range(-half, half)
			var centre: Vector3 = side.face + tangent * along + inward * (LEDGE_DEPTH - 0.14) + Vector3.UP * (y + 0.16)
			_on(side, _red, along, y + 0.13, LEDGE_DEPTH - 0.18, Vector3(0.3, 0.14, 0.22))  # planter
			for leaf in 22:
				_leaf(centre + Vector3(_random.randf_range(-0.2, 0.2), _random.randf_range(0.0, 0.26),
					_random.randf_range(-0.14, 0.14)), 1.15)
		for strand in 7:
			var along := _random.randf_range(-half, half)
			# Nothing trails across the face of the calendar.
			if side.name == "back" and y == LEDGES[0] and absf(along) < 2.55:
				along = signf(along + 0.001) * _random.randf_range(2.6, 2.95)
			var from: Vector3 = side.face + tangent * along + inward * (LEDGE_DEPTH + 0.04) + Vector3.UP * (y + 0.08)
			var longest := 1.7 if y == LEDGES[0] else 2.4
			_vine(from, _random.randf_range(0.5, longest), tangent)


## Old growth reaching down the back corners, either side of the wheel.
func _corner_creepers() -> void:
	for x: float in [-1.0, 1.0]:
		for strand in 3:
			var from := Vector3(x * (2.96 - strand * 0.12), 5.5 - strand * 0.2, 2.98 - strand * 0.05)
			_vine(from, 4.2 - strand * 1.1, Vector3.RIGHT, 0.045)


func _vine(from: Vector3, length: float, sway: Vector3, reach := 0.1) -> void:
	var phase := _random.randf() * TAU
	var steps := maxi(2, int(length / 0.16))
	var previous := from
	for step in range(1, steps + 1):
		var drop := length * step / steps
		var next := from + Vector3.DOWN * drop + sway * sin(drop * 3.4 + phase) * reach
		var run := next - previous
		var basis := Basis(Quaternion(Vector3.UP, run.normalized())) * Basis.from_scale(Vector3(0.018, run.length(), 0.018))
		_batch(_stem, Transform3D(basis, (previous + next) / 2.0))
		for leaf in 2:
			_leaf(next + sway * _random.randf_range(-0.09, 0.09)
				+ Vector3.UP * _random.randf_range(-0.08, 0.08), 1.0 - 0.4 * drop / length)
		previous = next


func _leaf(at: Vector3, size: float) -> void:
	var turn := Basis.from_euler(Vector3(_random.randf_range(-0.9, 0.9),
		_random.randf() * TAU, _random.randf_range(-0.9, 0.9)))
	var scale := size * _random.randf_range(0.75, 1.25)
	_leaves[_random.randi() % 2].append(Transform3D(turn.scaled_local(Vector3.ONE * scale), at))


## Hanging lamps on long chains, at staggered heights.
func _lanterns() -> void:
	for at: Vector3 in [Vector3(-1.35, 7.4, 0.5), Vector3(1.3, 8.6, -0.7), Vector3(0.25, 9.7, 1.1),
			Vector3(-0.8, 10.3, -1.3), Vector3(1.55, 6.9, 1.4)]:
		_box(_dark, Vector3(at.x, (TOP + at.y + 0.2) / 2.0, at.z), Vector3(0.022, TOP - at.y - 0.2, 0.022))
		for turn: float in [0.0, PI / 4.0]:
			_box(_glow, at, Vector3(0.24, 0.3, 0.24), turn)
			_box(_gold, at + Vector3.UP * 0.18, Vector3(0.3, 0.06, 0.3), turn)
			_box(_gold, at + Vector3.DOWN * 0.18, Vector3(0.22, 0.06, 0.22), turn)
		_box(_gold, at + Vector3.DOWN * 0.27, Vector3(0.07, 0.12, 0.07))


func _calendar() -> void:
	var wheel: Node3D = CALENDAR.instantiate()
	wheel.name = "MayaCalendar"
	wheel.position = CALENDAR_AT
	wheel.rotation.y = PI
	_root.add_child(wheel)


func _box(mat: Material, at: Vector3, size: Vector3, yaw := 0.0) -> void:
	_batch(mat, Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(size), at))


func _batch(mat: Material, where: Transform3D) -> void:
	if not _batches.has(mat):
		_batches[mat] = []
	_batches[mat].append(where)


func _emit_batches() -> void:
	var unit := BoxMesh.new()
	for mat: Material in _batches:
		_emit(unit, mat, _batches[mat])


func _emit_leaves() -> void:
	var mesh := _leaf_mesh()
	var greens := [Color(0.13, 0.38, 0.15), Color(0.27, 0.50, 0.16)]
	for i in 2:
		var mat := Geometry.material(greens[i], 0.0, 0.12)
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_emit(mesh, mat, _leaves[i])


func _emit(mesh: Mesh, mat: Material, places: Array) -> void:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = places.size()
	for i in places.size():
		multi.set_instance_transform(i, places[i])
	var view := MultiMeshInstance3D.new()
	view.multimesh = multi
	view.material_override = mat
	_root.add_child(view)


## A single pointed leaf, folded a little along its spine.
static func _leaf_mesh() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tip := Vector3(0, -0.085, 0)
	var stalk := Vector3(0, 0.07, 0)
	for side: float in [-1.0, 1.0]:
		var edge := Vector3(side * 0.05, 0.005, 0.016)
		surface.set_normal(Vector3(-side * 0.3, 0, 1).normalized())
		for point: Vector3 in [stalk, edge, tip]:
			surface.add_vertex(point)
	return surface.commit()
