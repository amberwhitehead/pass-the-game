extends RefCounted
## Everything growing in the hall's atrium, and the bird perches among it.

const Shapes := preload("res://scenes/escape/hall_atrium_mesh.gd")
const Atrium := "res://scenes/escape/hall_atrium.gd"
## Trailing growth stops here, above every sign and the refraction emitter's beam.
const LOWEST := 4.4
const GREENS := [Color(0.13, 0.38, 0.15), Color(0.23, 0.50, 0.17), Color(0.40, 0.58, 0.18),
	Color(0.07, 0.27, 0.16), Color(0.30, 0.47, 0.30)]
const BROAD := 0
const OVAL := 1
const STRAP := 2
var _atrium  ## The hall_atrium.gd section being planted.
var _script: GDScript
var _random := RandomNumberGenerator.new()
var _leaves: Array = [[], [], []]  ## per shape: [Transform3D, Color]
var _stems := SurfaceTool.new()
var _stem_count := 0
var _wood: StandardMaterial3D
var _brass: StandardMaterial3D


func _init(atrium: RefCounted) -> void:
	_atrium = atrium
	_random.seed = int(atrium.section.seed)
	_wood = atrium.flat(Color(0.45, 0.29, 0.14), 0.14)
	_brass = atrium.flat(Color(0.76, 0.58, 0.27), 0.1, 0.7)
	_stems.begin(Mesh.PRIMITIVE_TRIANGLES)


func plant() -> void:
	_script = load(Atrium)
	_troughs()
	_beams()
	_walls()
	_hanging_pods()
	_perches()
	_emit()


func _troughs() -> void:
	var s := 0.0
	while s < _atrium.perimeter():
		var at: Array = _atrium.outline(s)
		var inward: Vector3 = at[1]
		var reach: float = _script.trough_reach(s, _atrium.perimeter())
		var soil: Vector3 = (at[0] as Vector3) + inward * reach * 0.55 + Vector3.UP * 5.86
		match _random.randi() % 5:
			0:
				_fern(soil, _random.randf_range(0.55, 0.85))
			1:
				_straps(soil, _random.randf_range(0.8, 1.25))
			2:
				_mound(soil + Vector3.UP * 0.24, Vector3(0.36, 0.34, 0.36), 60, BROAD)
			_:
				_mound(soil + Vector3.UP * 0.1, Vector3(0.38, 0.18, 0.38), 75, OVAL)
		s += _random.randf_range(0.27, 0.42)
	s = 0.0
	while s < _atrium.perimeter():
		var at: Array = _atrium.outline(s)
		var inward: Vector3 = at[1]
		var reach: float = _script.trough_reach(s, _atrium.perimeter())
		var lip: Vector3 = (at[0] as Vector3) + inward * (reach * 0.97 + 0.03) + Vector3.UP * 5.9
		var tangent := inward.cross(Vector3.UP)
		_vine(lip, _random.randf_range(0.4, 1.45), tangent, inward, BROAD if _random.randf() < 0.6 else OVAL)
		s += _random.randf_range(0.18, 0.55)


func _beams() -> void:
	var beams: Array = _atrium.section.beams
	for index in beams.size():
		var spec: Array = beams[index]
		var emitter_beam: bool = _atrium.section.emitter and index == beams.size() - 1
		for i in 28:
			var t := (i + 0.5) / 28.0
			var point: Vector3 = _script.beam_point(spec, t, _atrium.half, _atrium.radius)
			# Bare over the emitter, so its mount reads clearly.
			if emitter_beam and absf(point.z + 1.72) < 0.75:
				continue
			_mound(point + Vector3.UP * 0.15, Vector3(0.3, 0.17, 0.3), 44, OVAL if i % 3 else BROAD)
			for side: float in [-1.0, 1.0]:
				if _random.randf() > 0.55:
					continue
				var from := point + Vector3(side * 0.19, 0.05, _random.randf_range(-0.2, 0.2))
				_vine(from, _random.randf_range(0.3, 1.25), Vector3.BACK, Vector3(side, 0, 0), BROAD)
			if i % 5 == 2:
				_fern(point + Vector3.UP * 0.12, 0.55)
		# One stem winds the whole length of the beam.
		var winding: Array = []
		for i in 121:
			var t := i / 120.0
			var point: Vector3 = _script.beam_point(spec, t, _atrium.half, _atrium.radius)
			if emitter_beam and absf(point.z + 1.72) < 0.45:
				_stem(winding, 0.011)
				winding = []
				continue
			var a: float = t * 52.0 + index
			var swell: float = 1.0 + pow(absf(t - 0.5) * 2.0, 3.0) * 0.8
			var place := point + Vector3(cos(a) * 0.19, sin(a) * 0.15, 0) * swell
			winding.append(place)
			_leaf(place, OVAL, _random.randi() % GREENS.size(), _random.randf_range(0.7, 1.1),
				Vector3(cos(a), sin(a) - 0.5, _random.randf_range(-0.6, 0.6)))
		_stem(winding, 0.011)


## Living bays between the lit panels, and climbers up some of the columns.
func _walls() -> void:
	var bay: float = _atrium.perimeter() / float(_atrium.section.bays)
	for i in _atrium.section.bays:
		if _script.living_bay(i):
			for n in 230:
				var s: float = i * bay + _random.randf_range(0.14, bay - 0.14)
				var y := _random.randf_range(5.9, 7.8)
				var at: Array = _atrium.outline(s)
				var inward: Vector3 = at[1]
				var depth := _random.randf_range(-0.04, 0.12) + 0.07 * sin(s * 7.0) * sin(y * 5.0)
				var green := absi(int(floor(s * 2.3) + floor(y * 2.7))) % GREENS.size()
				_leaf((at[0] as Vector3) + inward * depth + Vector3.UP * y, BROAD if (n + i) % 4 else STRAP,
					green, _random.randf_range(0.6, 1.15),
					Vector3.DOWN + inward * _random.randf_range(0.1, 1.1) + inward.cross(Vector3.UP) * _random.randf_range(-0.8, 0.8))
		elif i % 4 == 0:
			var at: Array = _atrium.outline(i * bay)
			var centre: Vector3 = (at[0] as Vector3) + (at[1] as Vector3) * 0.14
			var path: Array = []
			for step in 50:
				var t := step / 49.0
				var a: float = t * 15.0 + i
				var radius := 0.095 + t * t * 0.11
				var point := centre + Vector3(cos(a) * radius, 5.85 + t * 1.9, sin(a) * radius)
				path.append(point)
				_leaf(point, OVAL, _random.randi() % GREENS.size(), _random.randf_range(0.65, 1.0),
					Vector3(cos(a), -0.6, sin(a)))
			_stem(path, 0.009)


## Rounded terracotta bowls on fine cables from the dome.
func _hanging_pods() -> void:
	for at: Vector3 in _atrium.section.pods:
		_atrium.add(Shapes.lathe(at, [Vector2(0.03, -0.24), Vector2(0.2, -0.2), Vector2(0.32, -0.09),
			Vector2(0.36, 0.05), Vector2(0.32, 0.11), Vector2(0.27, 0.07)]), _atrium.terracotta())
		var hook := Vector3(at.x, _atrium.dome_height(at.x, at.z), at.z)
		for k in 3:
			var a := TAU * k / 3.0
			var rim := at + Vector3(cos(a) * 0.33, 0.08, sin(a) * 0.33)
			_atrium.rod([rim, rim.lerp(at + Vector3.UP * 0.9, 1.0), hook], 0.007, 0.007, _brass, 4)
		_mound(at + Vector3.UP * 0.2, Vector3(0.38, 0.2, 0.38), 90, BROAD)
		for strand in 9:
			var a := TAU * strand / 9.0
			var outward := Vector3(cos(a), 0, sin(a))
			_vine(at + outward * 0.33 + Vector3.UP * 0.1, _random.randf_range(0.5, 1.5), outward.cross(Vector3.UP), outward, OVAL)


# --- perches -----------------------------------------------------------------------------

func _perches() -> void:
	# Swings in the open court.
	for at: Vector3 in _atrium.section.swings:
		var left := at + Vector3(-0.34, 0, 0)
		var right := at + Vector3(0.34, 0, 0)
		_atrium.rod([left + Vector3(-0.07, 0, 0), at + Vector3.DOWN * 0.025, right + Vector3(0.07, 0, 0)], 0.028, 0.028, _wood, 10)
		var hook := Vector3(at.x, _atrium.dome_height(at.x, at.z), at.z)
		_atrium.rod([left, left.lerp(hook, 0.85), hook], 0.006, 0.006, _brass, 4)
		_atrium.rod([right, right.lerp(hook, 0.85), hook], 0.006, 0.006, _brass, 4)
	# Smooth branches reaching out of the troughs.
	for s: float in _atrium.section.branches:
		var at: Array = _atrium.outline(s)
		var inward: Vector3 = at[1]
		var tangent := inward.cross(Vector3.UP)
		var root: Vector3 = (at[0] as Vector3) + inward * 0.5 + Vector3.UP * 5.8
		var limb: Array = []
		for step in 9:
			limb.append(branch_point(s, step / 8.0, _atrium.half, _atrium.radius))
		_atrium.rod(limb, 0.06, 0.018, _wood)
		var fork: Vector3 = limb[4]
		_atrium.rod([fork, fork + tangent * -0.22 + Vector3.UP * 0.12 + inward * 0.1,
			fork + tangent * -0.5 + Vector3.UP * 0.17 + inward * 0.18], 0.032, 0.014, _wood)


## A point along the branch that starts `s` metres round the pill (0 root .. 1 tip).
static func branch_point(s: float, t: float, half: float, radius: float) -> Vector3:
	var at := Shapes.outline(s, half, radius)
	var inward: Vector3 = at[1]
	var tangent := inward.cross(Vector3.UP)
	var root: Vector3 = (at[0] as Vector3) + inward * 0.5 + Vector3.UP * 5.8
	return root + inward * t * 1.05 + tangent * sin(t * 2.6) * 0.3 + Vector3.UP * (sin(t * 2.2) * 0.6)


# --- growth ------------------------------------------------------------------------------

## A soft dome of leaves, each turned outward from the middle and drooping a little.
func _mound(centre: Vector3, spread: Vector3, count: int, shape: int) -> void:
	var green := _random.randi() % GREENS.size()
	for i in count:
		var direction := Vector3(_random.randfn(), _random.randfn() * 0.8 + 0.35, _random.randfn()).normalized()
		var depth := _random.randf_range(0.45, 1.0)
		_leaf(centre + direction * spread * depth, shape, green, _random.randf_range(0.75, 1.2),
			Vector3(direction.x, direction.y * 0.35 - 0.55, direction.z))


## Arching fronds from one crown.
func _fern(root: Vector3, reach: float) -> void:
	var green := _random.randi() % GREENS.size()
	for blade in 10:
		var angle := TAU * blade / 10.0 + _random.randf_range(-0.25, 0.25)
		var outward := Vector3(cos(angle), 0, sin(angle))
		var length := reach * _random.randf_range(0.75, 1.15)
		var rise := _random.randf_range(0.9, 1.5)
		var path: Array = [root]
		for step in range(1, 9):
			var t := step / 8.0
			var next := root + outward * length * t + Vector3.UP * length * (rise * t - 1.2 * t * t)
			var run: Vector3 = (next - path[path.size() - 1]).normalized()
			var side := run.cross(Vector3.UP).normalized()
			for flank: float in [-1.0, 1.0]:
				_leaf(next, OVAL, green, 1.15 - t * 0.55, side * flank + run * 0.6 + Vector3.DOWN * 0.2)
			path.append(next)
		_stem(path, 0.006)


## A tuft of long strap leaves, springing up and folding over.
func _straps(root: Vector3, size: float) -> void:
	var green := _random.randi() % GREENS.size()
	for i in 34:
		var angle := _random.randf() * TAU
		_leaf(root, STRAP, green, size * _random.randf_range(0.8, 1.45),
			Vector3(cos(angle), _random.randf_range(0.2, 1.8), sin(angle)))


func _vine(from: Vector3, length: float, sway: Vector3, away: Vector3, shape: int) -> void:
	length = minf(length, from.y - LOWEST)
	if length < 0.2:
		return
	var phase := _random.randf() * TAU
	var green := _random.randi() % GREENS.size()
	var steps := maxi(3, int(length / 0.12))
	var path: Array = [from]
	for step in range(1, steps + 1):
		var drop := length * step / steps
		var next := from + Vector3.DOWN * drop + sway * sin(drop * 3.3 + phase) * 0.12 \
			+ away * sqrt(minf(drop, 0.3)) * 0.2
		path.append(next)
		var flank := sway if step % 2 else -sway
		_leaf(next, shape, green, 1.15 - 0.55 * drop / length,
			flank + away * _random.randf_range(0.0, 0.9) + Vector3.DOWN * _random.randf_range(0.3, 1.0))
	_stem(path, 0.007)


## A leaf growing from `at` toward `heading`, its face turned up to the light.
func _leaf(at: Vector3, shape: int, green: int, size: float, heading: Vector3) -> void:
	var down := heading.normalized()
	var side := down.cross(Vector3.UP)
	if side.length() < 0.1:
		side = Vector3.RIGHT
	side = side.normalized()
	var face := side.cross(down).normalized()
	if face.y < 0.0:
		face = -face
		side = -side
	var basis := Basis(side, -down, face)
	if basis.determinant() < 0.0:
		basis.x = -basis.x
	basis = Basis(down, _random.randf_range(-0.5, 0.5)) * basis
	var colour: Color = GREENS[green]
	colour = colour.lightened(_random.randf_range(0.0, 0.14)).darkened(_random.randf_range(0.0, 0.12))
	_leaves[shape].append([Transform3D(basis.scaled_local(Vector3.ONE * size), at), colour])


## A thin round stem through the points, gathered into one mesh.
func _stem(path: Array, radius: float) -> void:
	if path.size() < 2:
		return
	var rows := Shapes.tube(path, [Vector2(radius, radius)], 4)
	for i in rows.size() - 1:
		for k in 4:
			for corner: Vector3 in [rows[i][k], rows[i + 1][k], rows[i + 1][k + 1], rows[i][k], rows[i + 1][k + 1], rows[i][k + 1]]:
				_stems.add_vertex(corner)
				_stem_count += 1


func _emit() -> void:
	_stems.generate_normals()
	var stems := MeshInstance3D.new()
	stems.mesh = _stems.commit()
	stems.material_override = _atrium.flat(Color(0.22, 0.27, 0.09), 0.12)
	_atrium.add_node(stems, AABB(Vector3(0, LOWEST, 0), Vector3.ZERO))
	var mat: StandardMaterial3D = _atrium.flat(Color.WHITE, 0.0)
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.55
	# Light through the leaves: they are never black on the shaded side.
	mat.emission_enabled = true
	mat.emission = Color(0.035, 0.085, 0.025)
	for shape in _leaves.size():
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.use_colors = true
		multi.mesh = Shapes.leaf(shape)
		multi.instance_count = _leaves[shape].size()
		var reach := AABB(_leaves[shape][0][0].origin, Vector3.ZERO)
		for i in _leaves[shape].size():
			multi.set_instance_transform(i, _leaves[shape][i][0])
			multi.set_instance_color(i, _leaves[shape][i][1])
			reach = reach.expand(_leaves[shape][i][0].origin)
		var view := MultiMeshInstance3D.new()
		view.name = "Leaves%d" % shape
		view.multimesh = multi
		view.material_override = mat
		_atrium.add_node(view, reach)
