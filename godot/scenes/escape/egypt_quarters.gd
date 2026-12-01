extends RefCounted
## 01 Egypt Fractal furnished as the quarters of a royal advisor who was a soldier
## first: limestone and painted plaster, palm-log ceiling, papyrus columns, linen, a
## bed and headrest, stool, chest, jars, oil lamps, a scribe's table and his arms.
## Chamber space: the entrance is at +Z and east is +X. The platform, the Egyptian, the
## prism pedestal and the sun disc with its beam from the doorway are left clear.

const Shapes := preload("res://scenes/escape/hall_atrium_mesh.gd")
const Surfaces := preload("res://scenes/escape/egypt_surfaces.gd")

var _root: Node3D
var _random := RandomNumberGenerator.new()
var _wood: Material
var _ebony: Material
var _gold: Material
var _bronze: Material
var _stone: Material
var _alabaster: Material
var _clay: Material
var _clay_dark: Material
var _red: Material
var _blue: Material
var _green: Material
var _linen: Material
var _papyrus: Material
var _flame: Material
var _hide: Material
var _spot: Material


static func build(room: Node3D) -> Node3D:
	var builder := new()
	return builder._build(room)


func _build(room: Node3D) -> Node3D:
	_random.seed = 1350
	_root = Node3D.new()
	_root.name = "EgyptQuarters"
	room.add_child(_root)
	_wood = _flat(Color(0.45, 0.25, 0.11))
	_ebony = _flat(Color(0.10, 0.065, 0.045))
	_gold = _flat(Color(0.80, 0.58, 0.17), 0.12, 0.7)
	_bronze = _flat(Color(0.62, 0.40, 0.19), 0.08, 0.65)
	_stone = _flat(Color(0.68, 0.54, 0.34))
	_alabaster = _flat(Color(0.90, 0.84, 0.68), 0.12)
	_clay = _flat(Color(0.62, 0.31, 0.15))
	_clay_dark = _flat(Color(0.32, 0.14, 0.08))
	_red = _flat(Color(0.56, 0.16, 0.08))
	_blue = _flat(Color(0.08, 0.25, 0.50))
	_green = _flat(Color(0.12, 0.38, 0.26))
	_linen = _flat(Color(0.85, 0.79, 0.64))
	_papyrus = _flat(Color(0.82, 0.72, 0.46), 0.06)
	_flame = _flat(Color(1.0, 0.62, 0.18), 2.4)
	_hide = _flat(Color(0.82, 0.74, 0.60))
	_spot = _flat(Color(0.30, 0.17, 0.09))
	_shell()
	for x: float in [-2.55, 2.55]:
		_column(Vector3(x, 0, -2.55))
	_winged_sun(Vector3(0, 2.8, -3.05))
	_hangings()
	_bed(Vector3(-2.62, 0, 1.4))
	_arms(Vector3(-3.0, 0, -1.55))
	_scribe_table(Vector3(2.58, 0, -1.65))
	_stool(Vector3(1.95, 0, -2.0))
	_chest(Vector3(1.55, 0, -2.72))
	_jars()
	_rugs()
	for at: Vector3 in [Vector3(-1.35, 0, -2.72), Vector3(2.75, 0, 2.68), Vector3(-2.75, 0, 2.7)]:
		_lamp_stand(at)
	return _root


func _flat(colour: Color, glow := 0.04, metal := 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colour
	mat.roughness = 0.35 if metal > 0.0 else 0.8
	mat.metallic = metal
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.emission_enabled = true
	mat.emission = colour
	mat.emission_energy_multiplier = glow
	return mat


# --- shapes ------------------------------------------------------------------------------

func _surface(rows: Array, mat: Material) -> MeshInstance3D:
	var view := Shapes.surface(rows, mat)
	_root.add_child(view)
	return view


## A turned shape from (radius, height) pairs.
func _turned(at: Vector3, profile: Array, mat: Material, sides := 24) -> void:
	_surface(Shapes.lathe(at, profile, sides), mat)


func _rod(path: Array, thick: float, thin: float, mat: Material, sides := 8) -> void:
	var radii: Array = []
	for i in path.size():
		var r := lerpf(thick, thin, float(i) / maxi(1, path.size() - 1))
		radii.append(Vector2(r, r))
	_surface(Shapes.tube(path, radii, sides), mat)


func _box(at: Vector3, size: Vector3, mat: Material, turn := Vector3.ZERO) -> MeshInstance3D:
	var view := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	view.mesh = mesh
	view.material_override = mat
	view.position = at
	view.rotation = turn
	_root.add_child(view)
	return view


func _solid(at: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = at
	var shape := CollisionShape3D.new()
	var volume := BoxShape3D.new()
	volume.size = size
	shape.shape = volume
	body.add_child(shape)
	_root.add_child(body)


# --- the room itself ---------------------------------------------------------------------

func _shell() -> void:
	var floor := Surfaces.of(Surfaces.FLOOR)
	var plane := PlaneMesh.new()
	plane.size = Vector2(6.14, 5.69)
	var view := MeshInstance3D.new()
	view.name = "Flagstones"
	view.mesh = plane
	view.material_override = floor
	view.position = Vector3(0, 0.019, -0.225)
	_root.add_child(view)
	# The hall's own wall round the doorway, plastered to match on this side.
	var plaster := Surfaces.wall()
	for side: float in [-1.0, 1.0]:
		_box(Vector3(side * 2.34, 2.25, 3.045), Vector3(1.46, 4.5, 0.03), plaster)
	_box(Vector3(0, 4.08, 3.045), Vector3(3.22, 0.84, 0.03), plaster)
	# Matting laid over palm logs.
	_box(Vector3(0, 4.47, 0), Vector3(6.3, 0.03, 6.3), Surfaces.of(Surfaces.MAT))
	for i in 9:
		var z := -2.8 + i * 0.7
		var log: Array = []
		for k in 13:
			log.append(Vector3(-3.1 + k * 6.2 / 12.0, 4.34 + sin(k * 1.9 + i) * 0.012, z))
		_rod(log, 0.11, 0.095, _wood, 10)
	_box(Vector3(0, 4.2, 0), Vector3(0.24, 0.2, 6.2), _ebony)


## A bundled papyrus column with a bell capital, painted in bands.
func _column(at: Vector3) -> void:
	_turned(at, [Vector2(0.0, 0.02), Vector2(0.42, 0.02), Vector2(0.4, 0.16), Vector2(0.24, 0.18)], _stone)
	_turned(at, [Vector2(0.17, 0.17), Vector2(0.245, 0.55), Vector2(0.215, 1.6), Vector2(0.19, 3.1)], _stone)
	for stem in 8:
		var a := TAU * stem / 8.0
		var out := Vector3(cos(a), 0, sin(a))
		_rod([at + out * 0.16 + Vector3.UP * 0.2, at + out * 0.222 + Vector3.UP * 0.6,
			at + out * 0.195 + Vector3.UP * 1.7, at + out * 0.17 + Vector3.UP * 3.05], 0.045, 0.036, _stone)
	var bands := [_blue, _gold, _red, _gold, _green]
	for i in bands.size():
		var y := 3.02 + i * 0.055
		_turned(at, [Vector2(0.21, y), Vector2(0.228, y + 0.025), Vector2(0.21, y + 0.05)], bands[i])
	_turned(at, [Vector2(0.2, 3.3), Vector2(0.22, 3.55), Vector2(0.3, 3.85), Vector2(0.46, 4.08), Vector2(0.44, 4.12)], _green)
	for petal in 12:
		var a := TAU * petal / 12.0
		var out := Vector3(cos(a), 0, sin(a))
		_rod([at + out * 0.21 + Vector3.UP * 3.32, at + out * 0.27 + Vector3.UP * 3.72,
			at + out * 0.47 + Vector3.UP * 4.1], 0.03, 0.006, _gold if petal % 2 else _blue, 6)
	_box(at + Vector3(0, 4.2, 0), Vector3(0.44, 0.18, 0.44), _stone)
	_solid(at + Vector3(0, 1.5, 0), Vector3(0.6, 3.0, 0.6))


## The winged sun, protector over a lintel.
func _winged_sun(at: Vector3) -> void:
	for side: float in [-1.0, 1.0]:
		var rows := [[_blue, 14, 0.30, 0.13], [_green, 12, 0.22, 0.02], [_gold, 9, 0.15, -0.075]]
		for row: Array in rows:
			var count: int = row[1]
			for i in count:
				var t := float(i) / (count - 1)
				var root := at + Vector3(side * (0.28 + t * 1.2), row[3] + sin(t * 2.4) * 0.12, 0.02 + (0.3 - row[2]) * 0.1)
				var length: float = row[2] * (1.0 - t * 0.35)
				var tip := root + Vector3(side * length * (0.5 + t * 0.5), -length, 0)
				_rod([root, root.lerp(tip, 0.55), tip], 0.045, 0.012, row[0], 6)
		var spine: Array = []
		for i in 9:
			var t := i / 8.0
			spine.append(at + Vector3(side * (0.22 + t * 1.38), 0.17 + sin(t * 2.4) * 0.13, 0.05))
		_rod(spine, 0.05, 0.012, _gold)
		# A cobra rearing on each side of the disc.
		_rod([at + Vector3(side * 0.12, -0.2, 0.09), at + Vector3(side * 0.3, -0.18, 0.09),
			at + Vector3(side * 0.33, -0.02, 0.09), at + Vector3(side * 0.28, 0.1, 0.09)], 0.032, 0.045, _gold)
	var face := Basis(Vector3.RIGHT, PI / 2.0)
	for ring: Array in [[0.27, 0.06, _gold, 0.0], [0.215, 0.05, _red, 0.035]]:
		var disc := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.top_radius = ring[0]
		mesh.bottom_radius = ring[0]
		mesh.height = ring[1]
		mesh.radial_segments = 36
		disc.mesh = mesh
		disc.material_override = ring[2]
		disc.transform = Transform3D(face, at + Vector3(0, 0, ring[3]))
		_root.add_child(disc)


## Cloth hanging in folds: from `from` to `to` at the top, down to `foot`.
func _drape(from: Vector3, to: Vector3, foot: float, mat: Material, gathered := 0.0) -> void:
	var rows: Array = []
	const ACROSS := 40
	const DOWN := 16
	var along := (to - from).normalized()
	var out := Vector3.UP.cross(along).normalized()
	for i in ACROSS + 1:
		var u := float(i) / ACROSS
		var row: Array = []
		for j in DOWN + 1:
			var v := float(j) / DOWN
			# A tie two thirds down draws the cloth toward its outer edge.
			var pull := 1.0 - gathered * exp(-pow((v - 0.66) * 3.6, 2.0))
			var fold := sin(u * from.distance_to(to) * 26.0) * (0.025 + 0.045 * v)
			var point := from.lerp(to, u * pull)
			point.y = lerpf(from.y, foot, v)
			row.append(point + out * fold)
		rows.append(row)
	_surface(rows, mat)
	_rod([from - along * 0.06 + Vector3.UP * 0.02, to + along * 0.06 + Vector3.UP * 0.02], 0.025, 0.025, _bronze)


func _hangings() -> void:
	var linen := Surfaces.cloth(Color(0.88, 0.83, 0.70), Color(0.56, 0.16, 0.08), Color(0.08, 0.25, 0.5))
	var dyed := Surfaces.cloth(Color(0.52, 0.14, 0.08), Color(0.80, 0.60, 0.20), Color(0.08, 0.25, 0.5))
	for side: float in [-1.0, 1.0]:
		_drape(Vector3(side * 2.15, 3.2, -2.9), Vector3(side * 1.45, 3.2, -2.9), 0.2, linen, 0.55)
		var tie := Vector3(side * 1.98, 1.2, -2.86)
		_rod([tie + Vector3(-0.16, 0, 0.02), tie + Vector3(0.16, 0, 0.02)], 0.03, 0.03, _gold)
	# A long hanging over the bed.
	_drape(Vector3(-2.99, 2.7, 2.45), Vector3(-2.99, 2.7, 0.35), 1.2, dyed)
	# And one on each side of the doorway.
	for side: float in [-1.0, 1.0]:
		_drape(Vector3(side * 2.75, 3.2, 2.96), Vector3(side * 1.85, 3.2, 2.96), 0.9, linen)


# --- furniture ---------------------------------------------------------------------------

## A lion-legged bed with a woven deck, linen, a bolster and a headrest.
func _bed(at: Vector3) -> void:
	var half := 0.98
	for z: float in [-half, half]:
		for x: float in [-0.32, 0.32]:
			var foot := at + Vector3(x, 0.03, z)
			_rod([foot, foot + Vector3(0, 0.09, 0.02), foot + Vector3(0, 0.22, -0.05), foot + Vector3(0, 0.42, 0)], 0.045, 0.055, _ebony)
			_box(foot + Vector3(0, 0.0, 0.025), Vector3(0.12, 0.06, 0.14), _gold)
	for x: float in [-0.33, 0.33]:
		_rod([at + Vector3(x, 0.42, -half - 0.06), at + Vector3(x, 0.38, 0), at + Vector3(x, 0.42, half + 0.06)], 0.045, 0.045, _wood)
	_box(at + Vector3(0, 0.40, 0), Vector3(0.68, 0.05, half * 2.0), Surfaces.of(Surfaces.MAT))
	var rows: Array = []
	for i in 17:
		var u := i / 16.0
		var row: Array = []
		for j in 11:
			var v := j / 10.0
			var x := lerpf(-0.43, 0.43, v)
			var y := 0.49 + sin(u * 23.0 + v * 9.0) * 0.008 - maxf(0.0, absf(x) - 0.32) * 1.5
			row.append(at + Vector3(x, y, lerpf(-0.55, 0.8, u)))
		rows.append(row)
	_surface(rows, Surfaces.cloth(Color(0.86, 0.81, 0.68), Color(0.56, 0.16, 0.08), Color(0.08, 0.25, 0.5)))
	# Headrest at the north end, footboard at the south.
	var head := at + Vector3(0, 0.43, -0.76)
	_box(head + Vector3(0, 0.02, 0), Vector3(0.24, 0.035, 0.12), _alabaster)
	_turned(head, [Vector2(0.04, 0.03), Vector2(0.028, 0.11), Vector2(0.045, 0.16)], _alabaster, 12)
	var cradle: Array = []
	for i in 9:
		var t := i / 8.0 - 0.5
		cradle.append(head + Vector3(t * 0.34, 0.18 + t * t * 0.34, 0))
	_rod(cradle, 0.032, 0.032, _alabaster)
	_box(at + Vector3(0, 0.66, half + 0.02), Vector3(0.64, 0.42, 0.05), _wood)
	for k in 3:
		_box(at + Vector3(-0.2 + k * 0.2, 0.66, half - 0.008), Vector3(0.11, 0.3, 0.012), _gold if k == 1 else _blue)
	var bolster: Array = [at + Vector3(-0.28, 0.55, 0.78), at + Vector3(0, 0.57, 0.78), at + Vector3(0.28, 0.55, 0.78)]
	_rod(bolster, 0.1, 0.1, _red, 14)
	_solid(at + Vector3(0, 0.35, 0), Vector3(0.82, 0.7, half * 2.0 + 0.1))


## The soldier's arms: a rack of spears, a hide shield, a sickle sword and a bow.
func _arms(at: Vector3) -> void:
	for y: float in [0.55, 1.75]:
		_box(at + Vector3(0.07, y, 0), Vector3(0.07, 0.07, 1.5), _wood)
	for k in 4:
		var z := -0.62 + k * 0.17
		var foot := at + Vector3(0.2, 0.04, z)
		var top := at + Vector3(0.1, 2.35, z)
		_rod([foot, top], 0.017, 0.017, _wood, 6)
		_rod([top, top.lerp(foot, -0.045), top.lerp(foot, -0.13)], 0.045, 0.002, _bronze, 6)
		_turned(top + Vector3.DOWN * 0.04, [Vector2(0.026, -0.03), Vector2(0.026, 0.03)], _red, 8)
	# Shield: straight foot, rounded head, patched cowhide.
	var centre := at + Vector3(0.2, 1.05, 0.42)
	var outline: Array = []
	for i in 21:
		var t := i / 20.0
		var half := 0.32 if t < 0.6 else 0.32 * sqrt(maxf(0.0, 1.0 - pow((t - 0.6) / 0.4, 2.0)))
		var row: Array = []
		for j in 9:
			var u := j / 8.0 * 2.0 - 1.0
			row.append(centre + Vector3((1.0 - u * u) * 0.07, t * 0.95 - 0.45, u * half))
		outline.append(row)
	_surface(outline, _hide)
	var edge: Array = []
	for i in outline.size():
		edge.append(outline[i][0])
	for i in range(outline.size() - 1, -1, -1):
		edge.append(outline[i][8])
	edge.append(outline[0][0])
	_rod(edge, 0.022, 0.022, _ebony, 6)
	for spot: Vector2 in [Vector2(-0.12, 0.2), Vector2(0.13, 0.05), Vector2(-0.06, -0.22), Vector2(0.14, -0.3), Vector2(0.05, 0.33)]:
		_turned_flat(centre + Vector3(0.078 - spot.x * spot.x * 0.5, spot.y, spot.x), _random.randf_range(0.035, 0.07), _spot)
	_turned_flat(centre + Vector3(0.09, 0.08, 0), 0.085, _bronze)
	# Khopesh on pegs.
	var hilt := at + Vector3(0.12, 2.15, 0.28)
	_rod([hilt, hilt + Vector3(0, 0, 0.18)], 0.022, 0.022, _ebony)
	_rod([hilt + Vector3(0, 0, 0.18), hilt + Vector3(0, 0, 0.36), hilt + Vector3(0, 0.12, 0.45),
		hilt + Vector3(0, 0.14, 0.58), hilt + Vector3(0, 0.07, 0.68), hilt + Vector3(0, -0.02, 0.72)], 0.028, 0.008, _bronze, 6)
	var bow: Array = []
	for i in 15:
		var t := i / 14.0 - 0.5
		bow.append(at + Vector3(0.1, 2.75 - t * t * 0.9 + absf(sin(t * 6.0)) * 0.04, t * 1.4))
	_rod(bow, 0.02, 0.02, _wood, 6)
	_rod([bow[0], bow[bow.size() - 1]], 0.004, 0.004, _linen, 4)
	_solid(at + Vector3(0.17, 1.0, 0), Vector3(0.3, 2.0, 1.55))


## A disc facing east.
func _turned_flat(at: Vector3, radius: float, mat: Material) -> void:
	var view := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius * 0.8
	mesh.bottom_radius = radius
	mesh.height = 0.025
	view.mesh = mesh
	view.material_override = mat
	view.position = at
	view.rotation.z = -PI / 2.0
	_root.add_child(view)


## Low table: papyrus rolls, the scribe's palette and reeds, bread and fruit.
func _scribe_table(at: Vector3) -> void:
	_box(at + Vector3(0, 0.56, 0), Vector3(0.62, 0.05, 0.95), _wood)
	_box(at + Vector3(0, 0.515, 0), Vector3(0.58, 0.04, 0.9), _ebony)
	for x: float in [-0.24, 0.24]:
		for z: float in [-0.4, 0.4]:
			_rod([at + Vector3(x * 1.12, 0.02, z * 1.05), at + Vector3(x, 0.52, z)], 0.022, 0.03, _wood)
	var top := at + Vector3(0, 0.59, 0)
	_box(top + Vector3(-0.08, 0.0, 0.1), Vector3(0.28, 0.006, 0.36), _papyrus)
	for line in 7:
		_box(top + Vector3(-0.08, 0.005, -0.02 + line * 0.04), Vector3(0.2, 0.002, 0.007), _ebony)
	for roll: Vector2 in [Vector2(0.16, -0.22), Vector2(0.18, -0.12), Vector2(0.14, -0.3)]:
		var middle := top + Vector3(roll.x - 0.04, 0.03, roll.y)
		_rod([middle + Vector3(-0.16, 0, 0), middle + Vector3(0.12, 0, 0)], 0.032, 0.032, _papyrus, 10)
		_rod([middle + Vector3(-0.03, 0, 0), middle + Vector3(0.0, 0, 0)], 0.036, 0.036, _red, 10)
	var palette := top + Vector3(0.12, 0.012, 0.14)
	_box(palette, Vector3(0.07, 0.024, 0.3), _ebony)
	_turned(palette + Vector3(0, 0.012, -0.1), [Vector2(0.0, 0.004), Vector2(0.022, 0.003)], _red, 12)
	_turned(palette + Vector3(0, 0.012, -0.045), [Vector2(0.0, 0.004), Vector2(0.022, 0.003)], _blue, 12)
	_rod([palette + Vector3(0.012, 0.02, -0.01), palette + Vector3(0.012, 0.02, 0.18)], 0.005, 0.003, _gold, 5)
	var bowl := top + Vector3(-0.1, 0.0, -0.28)
	_turned(bowl, [Vector2(0.03, 0.0), Vector2(0.13, 0.035), Vector2(0.15, 0.08), Vector2(0.135, 0.08)], _alabaster)
	for k in 6:
		var a := TAU * k / 6.0
		var fruit := bowl + Vector3(cos(a) * 0.07, 0.085, sin(a) * 0.07)
		_turned(fruit, [Vector2(0.0, -0.035), Vector2(0.033, -0.015), Vector2(0.035, 0.015), Vector2(0.0, 0.035)],
			_red if k % 2 else _green, 10)
	for k in 2:
		_turned(top + Vector3(-0.14 + k * 0.04, 0.0, 0.36 - k * 0.07), [Vector2(0.09, 0.0), Vector2(0.095, 0.03),
			Vector2(0.05, 0.06), Vector2(0.0, 0.07)], _clay, 14)
	_solid(at + Vector3(0, 0.32, 0), Vector3(0.66, 0.64, 1.0))


## A folding stool with crossed legs and a leather seat.
func _stool(at: Vector3) -> void:
	for z: float in [-0.2, 0.2]:
		for side: float in [-1.0, 1.0]:
			_rod([at + Vector3(side * 0.24, 0.03, z), at + Vector3(0, 0.25, z), at + Vector3(-side * 0.22, 0.46, z)], 0.025, 0.025, _ebony)
	for x: float in [-0.22, 0.22]:
		_rod([at + Vector3(x, 0.46, -0.23), at + Vector3(x, 0.46, 0.23)], 0.028, 0.028, _wood)
		_rod([at + Vector3(x, 0.03, -0.23), at + Vector3(x, 0.03, 0.23)], 0.022, 0.022, _wood)
	var rows: Array = []
	for i in 9:
		var t := i / 8.0 - 0.5
		rows.append([at + Vector3(t * 0.44, 0.40 + t * t * 0.26, -0.21), at + Vector3(t * 0.44, 0.40 + t * t * 0.26, 0.21)])
	_surface(rows, _spot)
	_solid(at + Vector3(0, 0.25, 0), Vector3(0.5, 0.5, 0.5))


## A gabled chest on short legs, panelled in blue and gold.
func _chest(at: Vector3) -> void:
	for x: float in [-0.34, 0.34]:
		for z: float in [-0.19, 0.19]:
			_box(at + Vector3(x, 0.1, z), Vector3(0.06, 0.2, 0.06), _ebony)
	_box(at + Vector3(0, 0.38, 0), Vector3(0.76, 0.38, 0.46), _wood)
	for k in 5:
		_box(at + Vector3(-0.28 + k * 0.14, 0.38, 0.234), Vector3(0.09, 0.27, 0.008), _blue if k % 2 == 0 else _gold)
	for y: float in [0.21, 0.555]:
		_box(at + Vector3(0, y, 0), Vector3(0.8, 0.04, 0.5), _ebony)
	var lid: Array = []
	for i in 9:
		var t := i / 8.0
		var y := 0.57 + sin(t * PI * 0.8) * 0.16
		lid.append([at + Vector3(-0.38, y, lerpf(-0.23, 0.23, t)), at + Vector3(0.38, y, lerpf(-0.23, 0.23, t))])
	_surface(lid, _wood)
	_turned(at + Vector3(0, 0.74, 0.02), [Vector2(0.02, -0.03), Vector2(0.035, 0.01), Vector2(0.0, 0.03)], _gold, 10)
	_solid(at + Vector3(0, 0.35, 0), Vector3(0.82, 0.7, 0.5))


## Wine and oil jars, tall in wooden stands, and a set of alabaster vessels.
func _jars() -> void:
	for jar: Array in [[Vector3(-0.35, 0, -2.78), 0.9], [Vector3(0.35, 0, -2.8), 0.8],
			[Vector3(-2.7, 0, -0.35), 1.0], [Vector3(2.72, 0, 2.05), 0.75]]:
		var at: Vector3 = jar[0]
		var size: float = jar[1]
		_turned(at + Vector3.UP * 0.02, [Vector2(0.03, 0.05 * size), Vector2(0.11 * size, 0.2 * size),
			Vector2(0.21 * size, 0.55 * size), Vector2(0.19 * size, 0.78 * size), Vector2(0.075 * size, 0.88 * size),
			Vector2(0.065 * size, 0.98 * size), Vector2(0.095 * size, 1.01 * size), Vector2(0.06 * size, 1.01 * size)], _clay)
		_turned(at + Vector3.UP * 0.02, [Vector2(0.205 * size, 0.62 * size), Vector2(0.208 * size, 0.68 * size)], _clay_dark)
		_turned(at, [Vector2(0.2 * size, 0.02), Vector2(0.17 * size, 0.2 * size), Vector2(0.13 * size, 0.2 * size)], _wood, 6)
		for side: float in [-1.0, 1.0]:
			_rod([at + Vector3(side * 0.19 * size, 0.7 * size, 0), at + Vector3(side * 0.19 * size, 0.88 * size, 0),
				at + Vector3(side * 0.08 * size, 0.92 * size, 0)], 0.018, 0.018, _clay)
		_solid(at + Vector3(0, 0.45 * size, 0), Vector3(0.36, 0.9 * size, 0.36) * Vector3(size, 1, size))
	for k in 3:
		var at := Vector3(1.4 + k * 0.17, 0.745, -2.72)
		_turned(at, [Vector2(0.025, 0.0), Vector2(0.06, 0.05 + k * 0.012), Vector2(0.035, 0.12 + k * 0.02),
			Vector2(0.055, 0.14 + k * 0.02)], _alabaster, 14)


func _rugs() -> void:
	for rug: Array in [
			[Vector3(-0.1, 0.027, 1.45), Vector2(2.1, 1.2), Surfaces.cloth(Color(0.80, 0.69, 0.46), Color(0.56, 0.16, 0.08), Color(0.08, 0.25, 0.5), true)],
			[Vector3(-1.9, 0.024, 1.4), Vector2(0.7, 2.2), Surfaces.cloth(Color(0.56, 0.16, 0.08), Color(0.80, 0.60, 0.20), Color(0.10, 0.07, 0.04))]]:
		var at: Vector3 = rug[0]
		var size: Vector2 = rug[1]
		var long := size.x > size.y
		var half := size / 2.0
		var corner := func(u: float, v: float) -> Vector3:
			var p := Vector2(lerpf(-half.x, half.x, u), lerpf(-half.y, half.y, v)) if long \
				else Vector2(lerpf(-half.x, half.x, v), lerpf(-half.y, half.y, u))
			return at + Vector3(p.x, 0, p.y)
		_surface([[corner.call(0.0, 0.0), corner.call(0.0, 1.0)], [corner.call(1.0, 0.0), corner.call(1.0, 1.0)]], rug[2])


## A tall stand holding an alabaster oil lamp.
func _lamp_stand(at: Vector3) -> void:
	_turned(at, [Vector2(0.17, 0.02), Vector2(0.14, 0.07), Vector2(0.03, 0.1), Vector2(0.025, 1.0), Vector2(0.06, 1.1)], _bronze, 16)
	_turned(at + Vector3.UP * 1.1, [Vector2(0.03, 0.0), Vector2(0.11, 0.045), Vector2(0.13, 0.09), Vector2(0.11, 0.09)], _alabaster)
	_turned(at + Vector3.UP * 1.2, [Vector2(0.0, -0.02), Vector2(0.032, 0.02), Vector2(0.02, 0.07), Vector2(0.0, 0.13)], _flame, 10)
	_solid(at + Vector3(0, 0.6, 0), Vector3(0.26, 1.2, 0.26))
