extends RefCounted
## Everything growing in the hall's light court, and the perches among it.

const Atrium := "res://scenes/escape/hall_atrium.gd"
const LeafShapes := preload("res://scenes/escape/calendar_atrium.gd")
## Trailing growth stops here, above every sign and the refraction emitter's beam.
const LOWEST := 4.4
const GREENS := [Color(0.12, 0.36, 0.14), Color(0.24, 0.50, 0.17), Color(0.42, 0.58, 0.18), Color(0.08, 0.27, 0.17)]

var _atrium: RefCounted
var _random := RandomNumberGenerator.new()
var _leaves: Array = [[], [], [], []]
var _stem: StandardMaterial3D
var _wood: StandardMaterial3D
var _clay: StandardMaterial3D
var _brass: StandardMaterial3D
var _seed_cup: StandardMaterial3D


func _init(atrium: RefCounted) -> void:
	_atrium = atrium
	_random.seed = 1967
	_stem = atrium._flat(Color(0.20, 0.24, 0.08), 0.1)
	_wood = atrium._flat(Color(0.42, 0.27, 0.13), 0.14)
	_clay = atrium._flat(Color(0.60, 0.27, 0.14), 0.12)
	_brass = atrium._flat(Color(0.74, 0.56, 0.24), 0.1)
	_brass.metallic = 0.7
	_seed_cup = atrium._flat(Color(0.85, 0.80, 0.66), 0.12)


func plant() -> void:
	var atrium_script: GDScript = load(Atrium)
	for side: Dictionary in atrium_script.SIDES:
		_trough(side, atrium_script.VOID_LOW, atrium_script.SLAB_LOW, 1.15)
		_trough(side, atrium_script.VOID_HIGH, atrium_script.SLAB_HIGH, 2.1)
	for x: float in atrium_script.TIE_X:
		_on_beam(x, atrium_script.SLAB_LOW + 0.56, atrium_script.VOID_LOW.y)
	_hanging_gardens()
	_perches()
	_emit_leaves()


## Bushes, fern fronds and trailing vines along one planting trough.
func _trough(side: Dictionary, void_half: Vector2, base: float, longest: float) -> void:
	var atrium_script: GDScript = load(Atrium)
	var edge: float = atrium_script.reach_of(side, void_half)
	var half: float = atrium_script.half_length(side, void_half)
	var tangent: Vector3 = side.along
	var out: Vector3 = side.out
	var along := -half + 0.4
	while along < half - 0.2:
		var soil := tangent * along + out * (edge + 0.3) + Vector3.UP * (base + 0.55)
		match _random.randi() % 4:
			0:
				_fronds(soil, _random.randf_range(0.5, 0.8))
			1:
				_bush(soil + Vector3.UP * 0.35, Vector3(0.34, 0.42, 0.28), 70, 1.7)
			_:
				_bush(soil + Vector3.UP * 0.18, Vector3(0.4, 0.2, 0.24), 55, 1.25)
		along += _random.randf_range(0.55, 0.95)
	var drop := -half + 0.25
	while drop < half - 0.2:
		var lip := tangent * drop + out * (edge - 0.08) + Vector3.UP * (base + 0.72)
		var length := _random.randf_range(0.45, longest)
		_vine(lip, minf(length, lip.y - LOWEST), tangent, -out)
		drop += _random.randf_range(0.22, 0.85)


func _on_beam(x: float, y: float, half: float) -> void:
	var z := -half + 0.5
	while z < half - 0.3:
		# Leave the stretch over the emitter bare so its mount reads clearly.
		if not (x > 0.0 and absf(z + 1.72) < 0.8):
			_bush(Vector3(x, y + 0.1, z), Vector3(0.24, 0.13, 0.36), 32, 1.1)
			for strand in 2:
				var face := -1.0 if strand == 0 else 1.0
				var from := Vector3(x + face * 0.23, y, z + _random.randf_range(-0.3, 0.3))
				_vine(from, _random.randf_range(0.3, 1.2), Vector3.BACK, Vector3(face, 0, 0))
		z += _random.randf_range(0.8, 1.4)


## Terracotta bowls on long brass rods, brimming over.
func _hanging_gardens() -> void:
	for at: Vector3 in [Vector3(-7.4, 6.6, 0.4), Vector3(-1.7, 7.0, -4.3), Vector3(1.4, 6.5, 4.2),
			Vector3(7.2, 6.9, -0.6), Vector3(-5.2, 8.3, -1.3), Vector3(5.4, 8.6, 1.5)]:
		var top := 11.52
		_atrium.box(_brass, Vector3(at.x, (at.y + 0.1 + top) / 2.0, at.z), Vector3(0.025, top - at.y - 0.1, 0.025))
		for turn in 2:
			var basis := Basis(Vector3.UP, turn * PI / 4.0)
			_atrium.box(_clay, at, Vector3(0.62, 0.2, 0.62), basis)
			_atrium.box(_clay, at + Vector3.DOWN * 0.14, Vector3(0.42, 0.1, 0.42), basis)
			_atrium.box(_brass, at + Vector3.UP * 0.11, Vector3(0.68, 0.035, 0.68), basis)
		_bush(at + Vector3.UP * 0.34, Vector3(0.46, 0.26, 0.46), 110, 1.4)
		for strand in 11:
			var angle := TAU * strand / 11.0
			var outward := Vector3(cos(angle), 0, sin(angle))
			var from := at + outward * 0.36 + Vector3.UP * 0.12
			_vine(from, minf(_random.randf_range(0.5, 1.6), from.y - LOWEST), outward.cross(Vector3.UP), outward)


# --- perches -----------------------------------------------------------------------------

func _perches() -> void:
	# Swings hung in the open court.
	for at: Vector3 in [Vector3(-8.0, 7.2, -2.8), Vector3(-1.8, 6.4, 1.6), Vector3(1.7, 7.5, -1.2),
			Vector3(7.8, 6.5, 2.9), Vector3(-5.4, 6.7, 4.4)]:
		_swing(at)
	# Branching stands rooted in the lower troughs.
	for at: Vector3 in [Vector3(-9.3, 6.0, -4.2), Vector3(9.3, 6.0, 4.0), Vector3(-5.0, 6.0, 6.3), Vector3(5.8, 6.0, -6.3)]:
		_stand(at)
	# Long dowels under the tie beams.
	for z: float in [-3.9, 0.9, 4.1]:
		for x: float in [-3.6, 3.58]:
			for end: float in [-0.36, 0.36]:
				_atrium.box(_brass, Vector3(x, 5.36, z + end), Vector3(0.02, 0.3, 0.02))
			_atrium.box(_wood, Vector3(x, 5.2, z), Vector3(0.065, 0.065, 0.96))


func _swing(at: Vector3) -> void:
	var width := 0.7
	_atrium.box(_wood, at, Vector3(width + 0.12, 0.06, 0.06))
	for end: float in [-1.0, 1.0]:
		_atrium.box(_brass, at + Vector3(end * width / 2.0, (11.52 - at.y) / 2.0, 0), Vector3(0.014, 11.52 - at.y, 0.014))
		_atrium.box(_brass, at + Vector3(end * (width / 2.0 + 0.07), 0, 0), Vector3(0.03, 0.09, 0.09))
	_atrium.box(_seed_cup, at + Vector3(width / 2.0 - 0.1, 0.07, 0), Vector3(0.11, 0.07, 0.11))


func _stand(at: Vector3) -> void:
	_atrium.box(_wood, at + Vector3.UP * 0.75, Vector3(0.08, 1.5, 0.08))
	var heights := [0.65, 1.05, 1.5]
	for i in 3:
		var turn := Basis(Vector3.UP, i * 2.3 + at.x)
		var length := 0.85 - i * 0.12
		var centre: Vector3 = at + Vector3.UP * heights[i] + turn * Vector3(0.0 if i == 2 else length * 0.35, 0, 0)
		_atrium.box(_wood, centre, Vector3(length, 0.05, 0.05), turn)
	_atrium.box(_seed_cup, at + Vector3.UP * 1.0, Vector3(0.18, 0.06, 0.18))


# --- growth ------------------------------------------------------------------------------

func _bush(centre: Vector3, spread: Vector3, count: int, size: float) -> void:
	var green := _random.randi() % GREENS.size()
	for i in count:
		var direction := Vector3(_random.randf_range(-1, 1), _random.randf_range(-1, 1), _random.randf_range(-1, 1))
		direction = direction.limit_length(1.0)
		_leaf(centre + direction * spread, size, green,
			Vector3(_random.randf_range(-1.2, 1.2), _random.randf() * TAU, _random.randf_range(-1.2, 1.2)))


## Arching blades from a common crown, like a sword fern.
func _fronds(root: Vector3, reach: float) -> void:
	var green := _random.randi() % GREENS.size()
	for blade in 11:
		var angle := TAU * blade / 11.0 + _random.randf_range(-0.2, 0.2)
		var outward := Vector3(cos(angle), 0, sin(angle))
		var length := reach * _random.randf_range(0.75, 1.15)
		var rise := _random.randf_range(0.9, 1.5)
		var previous := root
		for step in range(1, 8):
			var t := step / 7.0
			var next := root + outward * length * t + Vector3.UP * length * (rise * t - 1.25 * t * t)
			var run := (next - previous).normalized()
			var side := run.cross(Vector3.UP).normalized()
			for flank: float in [-1.0, 1.0]:
				var tip := (side * flank + run * 0.5).normalized()
				var basis := Basis(Quaternion(Vector3.DOWN, tip)).scaled_local(Vector3.ONE * (1.35 - t * 0.6))
				_leaves[green].append(Transform3D(basis, (previous + next) / 2.0 + tip * 0.07))
			previous = next


func _vine(from: Vector3, length: float, sway: Vector3, away: Vector3) -> void:
	if length < 0.15:
		return
	var phase := _random.randf() * TAU
	var green := _random.randi() % GREENS.size()
	var steps := maxi(2, int(length / 0.15))
	var previous := from
	for step in range(1, steps + 1):
		var drop := length * step / steps
		var next := from + Vector3.DOWN * drop + sway * sin(drop * 3.1 + phase) * 0.11 + away * minf(drop, 0.25) * 0.4
		var run := next - previous
		_atrium.box(_stem, (previous + next) / 2.0, Vector3(0.016, run.length(), 0.016),
			Basis(Quaternion(Vector3.UP, run.normalized())))
		for i in 2:
			_leaf(next + sway * _random.randf_range(-0.1, 0.1) + Vector3.UP * _random.randf_range(-0.07, 0.07),
				1.25 - 0.55 * drop / length, green,
				Vector3(_random.randf_range(-0.9, 0.9), _random.randf() * TAU, _random.randf_range(-0.9, 0.9)))
		previous = next


func _leaf(at: Vector3, size: float, green: int, turn: Vector3) -> void:
	var scale := size * _random.randf_range(0.75, 1.3)
	_leaves[green].append(Transform3D(Basis.from_euler(turn).scaled_local(Vector3.ONE * scale), at))


func _emit_leaves() -> void:
	var mesh: ArrayMesh = LeafShapes._leaf_mesh()
	for i in GREENS.size():
		var mat: StandardMaterial3D = _atrium._flat(GREENS[i], 0.2)
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		for place: Transform3D in _leaves[i]:
			_atrium.put(mesh, mat, place)
