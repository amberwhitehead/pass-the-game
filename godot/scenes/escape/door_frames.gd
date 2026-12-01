extends RefCounted
## Each chamber's door frame, made the way its room is made. The Brothers keep their own
## walnut one (brothers_room.gd).
##
## Frame space: the floor is y = 0, the wall line is z = 0 and +Z faces the hall. The
## opening is 3.2 wide and 3.5 high. Every style has the same two posts to bump into;
## all else is dressing that stays clear of the way through and below the sign (y 3.73).

const Geometry := preload("res://scenes/escape/hub_geometry.gd")
const Shapes := preload("res://scenes/escape/hall_atrium_mesh.gd")

const POST_X := 1.5


static func build(frame: Node3D, id: String, accent: Color) -> void:
	var posts := StaticBody3D.new()
	posts.name = "DoorpostCollision"
	frame.add_child(posts)
	for side: float in [-1.0, 1.0]:
		var shape := CollisionShape3D.new()
		var bounds := BoxShape3D.new()
		bounds.size = Vector3(0.2, 3.5, 0.42)
		shape.shape = bounds
		shape.position = Vector3(side * POST_X, 1.75, 0)
		posts.add_child(shape)
	var dressing := Node3D.new()
	dressing.name = "DoorFrame"
	dressing.set_meta("style", id)
	frame.add_child(dressing)
	match id:
		"egypt":
			_egypt(dressing)
		"future_north":
			_bulkhead(dressing)
		"challenge1":
			_machine_room(dressing)
		"challenge2":
			_maya(dressing)
		"seventh":
			_fitting_out(dressing)
		"eighth":
			_grown(dressing, accent)
		"roman":
			_roman(dressing)


static func _flat(colour: Color, metal := 0.0, glow := 0.0) -> StandardMaterial3D:
	return Geometry.material(colour, metal, glow)


static func _box(parent: Node3D, at: Vector3, size: Vector3, mat: Material, turn := 0.0) -> MeshInstance3D:
	var view := Geometry.box(parent, at, size, mat)
	view.rotation.z = turn
	return view


static func _rod(parent: Node3D, path: Array, radius: float, mat: Material, sides := 10) -> void:
	parent.add_child(Shapes.surface(Shapes.tube(path, [Vector2(radius, radius)], sides), mat))


## A post that narrows upward: from x0..x1 at the foot to x2..x3 at the head.
static func _batter(parent: Node3D, foot: Vector2, head: Vector2, height: float, depth: float, mat: Material) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var d := depth / 2.0
	var low: Array = [Vector3(foot.x, 0, d), Vector3(foot.y, 0, d), Vector3(foot.y, 0, -d), Vector3(foot.x, 0, -d)]
	var high: Array = [Vector3(head.x, height, d), Vector3(head.y, height, d), Vector3(head.y, height, -d), Vector3(head.x, height, -d)]
	var faces: Array = [[high[0], high[1], high[2], high[3]]]
	for i in 4:
		var j := (i + 1) % 4
		faces.append([low[i], low[j], high[j], high[i]])
	for face: Array in faces:  # Corners run anticlockwise seen from outside.
		for k: int in [0, 2, 1, 0, 3, 2]:
			tool.add_vertex(face[k])
	tool.generate_normals()
	var view := MeshInstance3D.new()
	view.mesh = tool.commit()
	view.material_override = mat
	parent.add_child(view)


## A sandstone pylon: sloping jambs, painted bands, a rolled moulding and a flaring cornice.
static func _egypt(at: Node3D) -> void:
	var stone := Geometry.surface(Color(0.66, 0.52, 0.32), 0.0, 0.9)
	var pale := _flat(Color(0.74, 0.62, 0.42))
	var ochre := _flat(Color(0.55, 0.17, 0.07))
	var blue := _flat(Color(0.08, 0.22, 0.45))
	var green := _flat(Color(0.10, 0.34, 0.24))
	var gold := _flat(Color(0.82, 0.60, 0.16), 0.6)
	for side: float in [-1.0, 1.0]:
		var foot := Vector2(1.39, 1.86) if side > 0 else Vector2(-1.86, -1.39)
		var head := Vector2(1.39, 1.72) if side > 0 else Vector2(-1.72, -1.39)
		_batter(at, foot, head, 3.42, 0.44, stone)
		_rod(at, [Vector3(side * 1.86, 0, 0.23), Vector3(side * 1.72, 3.45, 0.23)], 0.04, pale)
		for k in 3:
			var y := 0.5 + k * 1.05
			var width := 0.34 - k * 0.04
			for band: Array in [[0.0, blue], [0.06, gold], [0.12, ochre], [0.18, green]]:
				_box(at, Vector3(side * (1.55 - k * 0.012), y + band[0], 0.225), Vector3(width, 0.045, 0.015), band[1])
		# Columns of inked signs between the bands.
		for row in 9:
			var y := 0.82 + row * 0.105 + (0.55 if row > 4 else 0.0)
			_box(at, Vector3(side * 1.54, y, 0.225), Vector3(0.1 - (row % 3) * 0.022, 0.045, 0.008), [ochre, blue, green][row % 3], 0.5 if row % 4 == 1 else 0.0)
	_rod(at, [Vector3(-1.75, 3.47, 0.23), Vector3(1.75, 3.47, 0.23)], 0.045, pale)
	for k in 4:  # the cavetto cornice, stepping out as it rises
		_box(at, Vector3(0, 3.53 + k * 0.05, 0.02 + k * 0.025), Vector3(3.5 + k * 0.07, 0.052, 0.42 + k * 0.05), stone)
	for i in 29:
		_box(at, Vector3(-1.68 + i * 0.12, 3.6, 0.3), Vector3(0.05, 0.13, 0.012), [blue, ochre, green][i % 3])
	_box(at, Vector3(0, 0.014, 0), Vector3(2.8, 0.016, 0.42), pale)


## The ship's bulkhead hatch: scarred plate, bolts, rams, hazard paint and loose cable.
static func _bulkhead(at: Node3D) -> void:
	var plate := Geometry.surface(Color(0.22, 0.23, 0.22), 0.7, 0.5)
	var rust := _flat(Color(0.32, 0.15, 0.07), 0.4)
	var bolt := _flat(Color(0.5, 0.52, 0.5), 0.8)
	var yellow := _flat(Color(0.75, 0.55, 0.05))
	var black := _flat(Color(0.02, 0.02, 0.022))
	var chrome := _flat(Color(0.65, 0.68, 0.7), 0.9)
	for side: float in [-1.0, 1.0]:
		_box(at, Vector3(side * 1.57, 1.72, 0), Vector3(0.34, 3.44, 0.42), plate)
		_box(at, Vector3(side * 1.405, 1.55, 0.02), Vector3(0.05, 3.1, 0.46), black)  # the seal
		# The corners of the hatch are cut across.
		_box(at, Vector3(side * 1.22, 3.28, 0), Vector3(0.62, 0.22, 0.40), plate, -side * PI / 4.0)
		for k in 9:
			_box(at, Vector3(side * 1.68, 0.2 + k * 0.38, 0.22), Vector3(0.055, 0.055, 0.03), bolt)
		for k in 5:
			_box(at, Vector3(side * 1.56, 0.1 + k * 0.13, 0.215), Vector3(0.3, 0.065, 0.008), yellow if k % 2 == 0 else black)
		_rod(at, [Vector3(side * 1.55, 0.85, 0.28), Vector3(side * 1.55, 1.75, 0.28)], 0.055, rust)
		_rod(at, [Vector3(side * 1.55, 1.75, 0.28), Vector3(side * 1.55, 2.5, 0.28)], 0.03, chrome)
		for y: float in [0.85, 2.5]:
			_box(at, Vector3(side * 1.55, y, 0.25), Vector3(0.16, 0.09, 0.09), black)
		_box(at, Vector3(side * 1.56, 2.8, 0.22), Vector3(0.18, 0.26, 0.02), rust, side * 0.05)
	_box(at, Vector3(0, 3.57, 0), Vector3(3.48, 0.24, 0.44), plate)
	for i in 14:
		_box(at, Vector3(-1.56 + i * 0.24, 3.57, 0.23), Vector3(0.05, 0.05, 0.03), bolt)
	for strand: Array in [[0.0, rust], [0.07, black], [0.13, _flat(Color(0.1, 0.35, 0.8))]]:
		var drop: float = strand[0]
		_rod(at, [Vector3(-1.72, 2.9 - drop, 0.25), Vector3(-1.55, 3.55 - drop, 0.3), Vector3(-0.7, 3.5 - drop, 0.28),
			Vector3(0.2, 3.62 - drop, 0.27), Vector3(1.2, 3.46 - drop, 0.3), Vector3(1.74, 3.1 - drop, 0.24)], 0.016, strand[1], 6)
	_box(at, Vector3(0, 0.012, 0), Vector3(2.8, 0.02, 0.4), plate)


## Painted channel steel from a 1950s machine room: rivets, chevrons and caged lamps.
static func _machine_room(at: Node3D) -> void:
	var blue := _flat(Color(0.15, 0.29, 0.41), 0.35)
	var deep := _flat(Color(0.08, 0.16, 0.24), 0.35)
	var cream := _flat(Color(0.80, 0.76, 0.62))
	var chrome := _flat(Color(0.7, 0.73, 0.76), 0.9)
	var yellow := _flat(Color(0.82, 0.62, 0.05))
	var black := _flat(Color(0.03, 0.03, 0.035))
	for side: float in [-1.0, 1.0]:
		_box(at, Vector3(side * 1.55, 1.75, 0), Vector3(0.3, 3.5, 0.36), blue)
		for flange: float in [1.415, 1.695]:
			_box(at, Vector3(side * flange, 1.75, 0.01), Vector3(0.05, 3.5, 0.44), deep)
			for k in 14:
				_box(at, Vector3(side * flange, 0.15 + k * 0.25, 0.232), Vector3(0.022, 0.022, 0.014), chrome)
		for k in 7:
			_box(at, Vector3(side * 1.555, 0.12 + k * 0.1, 0.184), Vector3(0.23, 0.05, 0.006), yellow if k % 2 == 0 else black)
		_box(at, Vector3(side * 1.555, 1.35, 0.2), Vector3(0.19, 0.3, 0.05), cream)
		for k in 2:
			_box(at, Vector3(side * 1.555, 1.42 - k * 0.13, 0.232), Vector3(0.05, 0.05, 0.02), _flat(Color(0.75, 0.1, 0.06)) if k else black)
		_rod(at, [Vector3(side * 1.555, 1.5, 0.2), Vector3(side * 1.555, 3.35, 0.2)], 0.018, chrome, 8)
		# A caged lamp.
		var lamp := Vector3(side * 1.55, 3.28, 0.27)
		at.add_child(Shapes.surface(Shapes.lathe(lamp + Vector3.DOWN * 0.09, [Vector2(0.0, 0.002), Vector2(0.065, 0.01), Vector2(0.055, 0.12), Vector2(0.0, 0.17)], 14), _flat(Color(1.0, 0.5, 0.1), 0.0, 1.2)))
		for x: float in [-0.065, 0.065]:
			_box(at, lamp + Vector3(x, -0.005, 0.02), Vector3(0.009, 0.2, 0.009), chrome)
		_box(at, lamp + Vector3(0, 0.0, 0.085), Vector3(0.15, 0.009, 0.009), chrome)
	_box(at, Vector3(0, 3.57, 0), Vector3(3.42, 0.2, 0.4), blue)
	for y: float in [3.48, 3.66]:
		_box(at, Vector3(0, y, 0.01), Vector3(3.46, 0.035, 0.46), deep)
	_box(at, Vector3(0, 3.57, 0.205), Vector3(2.6, 0.03, 0.008), cream)
	_box(at, Vector3(0, 0.012, 0), Vector3(2.8, 0.018, 0.4), chrome)
	for k in 5:
		_box(at, Vector3(0, 0.023, -0.14 + k * 0.07), Vector3(2.75, 0.006, 0.018), black)


## Dressed stone with carved blocks and the stepped, corbelled head of a Maya vault.
static func _maya(at: Node3D) -> void:
	var stone := Geometry.surface(Color(0.47, 0.46, 0.38), 0.0, 0.95)
	var shade := _flat(Color(0.24, 0.24, 0.19))
	var pale := _flat(Color(0.62, 0.60, 0.48))
	var jade := _flat(Color(0.12, 0.52, 0.37), 0.1)
	var red := _flat(Color(0.52, 0.13, 0.08))
	for side: float in [-1.0, 1.0]:
		_box(at, Vector3(side * 1.57, 1.75, 0), Vector3(0.36, 3.5, 0.42), stone)
		_box(at, Vector3(side * 1.57, 0.14, 0.02), Vector3(0.46, 0.28, 0.48), stone)
		for k in 7:
			var middle := Vector3(side * 1.57, 0.52 + k * 0.37, 0.22)
			_box(at, middle, Vector3(0.29, 0.31, 0.03), pale)
			_box(at, middle + Vector3(0, 0, 0.018), Vector3(0.21, 0.23, 0.012), shade)
			# Every glyph its own: a face, bars and dots, or a knot.
			match (k + int(side > 0.0)) % 3:
				0:
					for x: float in [-0.045, 0.045]:
						_box(at, middle + Vector3(x, 0.035, 0.032), Vector3(0.05, 0.045, 0.016), pale)
					_box(at, middle + Vector3(0, -0.055, 0.032), Vector3(0.13, 0.04, 0.016), red)
				1:
					for i in 3:
						_box(at, middle + Vector3(-0.055 + i * 0.055, 0.06, 0.032), Vector3(0.035, 0.035, 0.016), jade)
					for i in 2:
						_box(at, middle + Vector3(0, -0.01 - i * 0.065, 0.032), Vector3(0.16, 0.035, 0.016), pale)
				2:
					_box(at, middle + Vector3(0, 0, 0.032), Vector3(0.12, 0.12, 0.016), jade, PI / 4.0)
					_box(at, middle + Vector3(0, 0, 0.044), Vector3(0.055, 0.055, 0.012), red)
		for step in 3:  # corbels stepping in under the lintel
			var width := 0.42 - step * 0.13
			_box(at, Vector3(side * (1.39 - width / 2.0), 3.39 - step * 0.13, 0), Vector3(width, 0.13, 0.36), stone)
	_box(at, Vector3(0, 3.57, 0), Vector3(3.62, 0.24, 0.46), stone)
	_box(at, Vector3(0, 3.7, 0.02), Vector3(3.74, 0.05, 0.52), shade)
	for i in 17:
		var x := -1.6 + i * 0.2
		_box(at, Vector3(x, 3.57, 0.235), Vector3(0.14, 0.16, 0.016), pale)
		_box(at, Vector3(x, 3.57, 0.248), Vector3(0.065, 0.065, 0.012), jade if i % 2 == 0 else red, PI / 4.0 if i % 3 == 0 else 0.0)
	_box(at, Vector3(0, 0.014, 0), Vector3(2.8, 0.018, 0.42), stone)


## A bay nobody has fitted out yet: bare studwork, ply, tape and a cable left hanging.
static func _fitting_out(at: Node3D) -> void:
	var zinc := _flat(Color(0.55, 0.58, 0.6), 0.8)
	var ply := Geometry.surface(Color(0.62, 0.46, 0.26), 0.0, 0.85)
	var edge := _flat(Color(0.36, 0.25, 0.13))
	var tape := _flat(Color(0.2, 0.45, 0.85))
	var orange := _flat(Color(0.9, 0.36, 0.05))
	var white := _flat(Color(0.85, 0.86, 0.84))
	for side: float in [-1.0, 1.0]:
		for x: float in [1.42, 1.66]:
			_box(at, Vector3(side * x, 1.75, 0), Vector3(0.045, 3.5, 0.4), zinc)
		for k in 4:
			_box(at, Vector3(side * 1.54, 0.04 + k * 1.15, 0), Vector3(0.26, 0.045, 0.38), zinc)
		_box(at, Vector3(side * 1.54, 1.75, 0.0), Vector3(0.025, 1.7, 0.02), zinc, side * 0.13)
		_box(at, Vector3(side * 1.43, 1.5, 0.208), Vector3(0.07, 0.34, 0.006), tape, 0.04)
	_box(at, Vector3(-1.55, 0.62, 0.215), Vector3(0.34, 1.2, 0.03), ply, 0.02)  # one sheet up
	_box(at, Vector3(0, 3.57, 0), Vector3(3.4, 0.2, 0.4), ply)
	for y: float in [3.505, 3.635]:
		_box(at, Vector3(0, y, 0.205), Vector3(3.4, 0.012, 0.006), edge)
	for i in 8:
		_box(at, Vector3(-1.5 + i * 0.43, 3.57, 0.208), Vector3(0.018, 0.018, 0.008), zinc)
	_rod(at, [Vector3(1.0, 3.48, 0.18), Vector3(1.22, 3.05, 0.24), Vector3(1.38, 2.9, 0.26), Vector3(1.52, 3.0, 0.24)], 0.014, orange, 6)
	_box(at, Vector3(1.55, 3.03, 0.24), Vector3(0.09, 0.07, 0.05), white)
	for x: float in [-1.72, 1.72]:  # marker cones against the posts
		at.add_child(Shapes.surface(Shapes.lathe(Vector3(x, 0, 0.34), [Vector2(0.11, 0.0), Vector2(0.09, 0.03), Vector2(0.015, 0.46), Vector2(0.0, 0.47)], 14), orange))
		at.add_child(Shapes.surface(Shapes.lathe(Vector3(x, 0, 0.34), [Vector2(0.063, 0.19), Vector2(0.046, 0.28)], 14), white))
	_box(at, Vector3(0, 0.012, 0.02), Vector3(2.8, 0.008, 0.1), tape)


## The visitors grew theirs: a smooth ribbed arch with lamps in the skin.
static func _grown(at: Node3D, accent: Color) -> void:
	var skin := _flat(Color(0.09, 0.2, 0.17), 0.65)
	var rib := _flat(Color(0.22, 0.46, 0.27), 0.45)
	var glow := _flat(accent, 0.0, 0.55)
	var sap := _flat(Color(0.25, 0.8, 0.45), 0.0, 0.7)
	var half: Array = [Vector3(1.57, 0.0, 0), Vector3(1.55, 1.2, 0), Vector3(1.6, 2.4, 0), Vector3(1.42, 3.15, 0), Vector3(0.85, 3.52, 0), Vector3(0, 3.62, 0)]
	for side: float in [-1.0, 1.0]:
		var path: Array = half.map(func(p: Vector3) -> Vector3: return Vector3(p.x * side, p.y, p.z))
		at.add_child(Shapes.surface(Shapes.tube(path, [Vector2(0.2, 0.2), Vector2(0.14, 0.17), Vector2(0.17, 0.19), Vector2(0.15, 0.18), Vector2(0.11, 0.16), Vector2(0.09, 0.15)], 14), skin))
		var vein: Array = path.map(func(p: Vector3) -> Vector3: return p + Vector3(side * 0.07, 0.02, 0.17))
		_rod(at, vein, 0.03, rib, 8)
		var inner: Array = path.map(func(p: Vector3) -> Vector3: return p + Vector3(-side * 0.05, -0.02, 0.19))
		_rod(at, inner, 0.012, glow, 6)
		for i in range(1, 5):
			var node: Vector3 = (path[i - 1] as Vector3).lerp(path[i], 0.5)
			var r := 0.07 - i * 0.008
			at.add_child(Shapes.surface(Shapes.lathe(node + Vector3(0, -r, 0.16), [Vector2(0.0, 0.0), Vector2(r, r * 0.5), Vector2(r, r * 1.5), Vector2(0.0, r * 2.0)], 10), sap))
		for k in 3:  # roots spreading at the foot
			_rod(at, [Vector3(side * 1.58, 0.42 - k * 0.08, 0.05), Vector3(side * (1.7 + k * 0.05), 0.12, 0.22 - k * 0.14), Vector3(side * (1.84 + k * 0.03), 0.01, 0.34 - k * 0.26)], 0.04, skin, 8)
	at.add_child(Shapes.surface(Shapes.lathe(Vector3(0, 3.46, 0.14), [Vector2(0.0, 0.0), Vector2(0.11, 0.08), Vector2(0.09, 0.2), Vector2(0.0, 0.27)], 14), glow))
	_box(at, Vector3(0, 0.012, 0), Vector3(2.8, 0.012, 0.3), skin)


## Two fluted marble columns carrying an entablature.
static func _roman(at: Node3D) -> void:
	var marble := Geometry.surface(Color(0.74, 0.71, 0.65), 0.0, 0.5)
	var shadow := _flat(Color(0.45, 0.43, 0.39))
	var red := _flat(Color(0.5, 0.09, 0.06))
	var bronze := _flat(Color(0.55, 0.38, 0.16), 0.8)
	for side: float in [-1.0, 1.0]:
		var foot := Vector3(side * 1.58, 0, 0.05)
		_box(at, foot + Vector3(0, 0.09, 0), Vector3(0.46, 0.18, 0.5), marble)
		at.add_child(Shapes.surface(Shapes.lathe(foot, [Vector2(0.21, 0.18), Vector2(0.22, 0.24), Vector2(0.175, 0.3),
			Vector2(0.17, 1.4), Vector2(0.148, 3.18), Vector2(0.19, 3.24), Vector2(0.21, 3.34)], 24), marble))
		for i in 11:
			var angle := -1.5 + i * 0.3
			var out := Vector3(sin(angle), 0, cos(angle))
			_rod(at, [foot + out * 0.171 + Vector3.UP * 0.36, foot + out * 0.149 + Vector3.UP * 3.14], 0.008, shadow, 5)
		_box(at, foot + Vector3(0, 3.4, 0), Vector3(0.46, 0.11, 0.48), marble)
	_box(at, Vector3(0, 3.53, 0.02), Vector3(3.62, 0.15, 0.46), marble)
	_box(at, Vector3(0, 3.625, 0.03), Vector3(3.66, 0.045, 0.5), red)
	_box(at, Vector3(0, 3.685, 0.05), Vector3(3.78, 0.075, 0.56), marble)
	for i in 15:
		_box(at, Vector3(-1.68 + i * 0.24, 3.53, 0.26), Vector3(0.055, 0.055, 0.02), bronze, PI / 4.0)
	_box(at, Vector3(0, 0.014, 0), Vector3(2.8, 0.018, 0.42), marble)
