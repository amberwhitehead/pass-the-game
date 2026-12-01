extends RefCounted
## Extra machinery on the walls of the hall's western bay: cabinets, vent grilles,
## junction boxes with their lamps, conduit runs and little readouts. All of it hugs the
## walls, above head height or clear of the doorways, the cards and the secret panels.

const Geometry := preload("res://scenes/escape/hub_geometry.gd")
const Shapes := preload("res://scenes/escape/hall_atrium_mesh.gd")

## Stretches of wall to dress: [point on the wall face, along it, out from it, from, to,
## and (over a sign) the only levels to use].
const UPPER := [
	[Vector3(0, 0, -7.82), Vector3.RIGHT, Vector3.BACK, -17.7, -14.9],
	[Vector3(0, 0, -7.82), Vector3.RIGHT, Vector3.BACK, -11.1, -9.0],
	[Vector3(0, 0, -7.82), Vector3.RIGHT, Vector3.BACK, 5.4, 5.8],
	[Vector3(0, 0, -7.82), Vector3.RIGHT, Vector3.BACK, 5.8, 10.6, [4.78, 5.22]],  # above the hall's name
	[Vector3(0, 0, 7.82), Vector3.RIGHT, Vector3.FORWARD, -17.7, -15.9],
	[Vector3(0, 0, 7.82), Vector3.RIGHT, Vector3.FORWARD, -12.0, -9.0],
	[Vector3(-17.84, 0, 0), Vector3.BACK, Vector3.RIGHT, -7.6, -2.2],
	[Vector3(-17.84, 0, 0), Vector3.BACK, Vector3.RIGHT, 2.2, 7.6],
]
## Floor cabinets on the west wall, between the things already mounted there: [z, width].
const CABINETS := [[-6.7, 1.4], [-2.7, 0.8], [2.8, 0.9], [3.85, 0.9], [6.8, 1.4]]

var _root: Node3D
var _random := RandomNumberGenerator.new()
var _batches: Dictionary = {}


static func build(hall: Node3D) -> void:
	var dresser := new()
	dresser._build(hall)


func _build(hall: Node3D) -> void:
	_random.seed = 1986
	_root = Node3D.new()
	_root.name = "WestBayGreebles"
	hall.add_child(_root)
	var body := Geometry.material(Color(0.10, 0.13, 0.15), 0.4)
	var plate := Geometry.material(Color(0.17, 0.21, 0.23), 0.5)
	var black := Geometry.material(Color(0.02, 0.025, 0.03))
	var brass := Geometry.material(Color(0.42, 0.30, 0.15), 0.7)
	var lamps := [Geometry.material(Color(0.3, 1.0, 0.75), 0.0, 1.5), Geometry.material(Color(1.0, 0.65, 0.2), 0.0, 1.5),
		Geometry.material(Color(0.4, 0.8, 1.0), 0.0, 1.5), Geometry.material(Color(1.0, 0.3, 0.2), 0.0, 1.5)]
	for stretch: Array in UPPER:
		var face: Vector3 = stretch[0]
		var along: Vector3 = stretch[1]
		var out: Vector3 = stretch[2]
		var put := func(at: float, y: float, depth: float, size: Vector3, mat: Material) -> void:
			var turned := size if absf(along.x) > 0.5 else Vector3(size.z, size.y, size.x)
			_box(face + along * at + out * depth + Vector3.UP * y, turned, mat)
		var from: float = stretch[3]
		var to: float = stretch[4]
		var over_sign := stretch.size() > 5
		for level: float in (stretch[5] if over_sign else [3.75, 4.55, 5.2]):
			var cursor := from + 0.05
			while cursor < to - 0.3:
				var width := minf(_random.randf_range(0.35, 1.1), to - cursor - 0.05)
				var height := _random.randf_range(0.28, 0.38 if over_sign else 0.55)
				var depth := _random.randf_range(0.07, 0.2)
				var middle := cursor + width / 2.0
				put.call(middle, level, depth / 2.0, Vector3(width - 0.04, height, depth), body if _random.randf() < 0.6 else plate)
				match _random.randi() % 4:
					0:  # vent slats
						for k in int(height / 0.07):
							put.call(middle, level - height / 2.0 + 0.05 + k * 0.07, depth + 0.008, Vector3(width * 0.7, 0.022, 0.016), black)
					1:  # a bank of lamps
						for k in int((width - 0.12) / 0.07):
							put.call(cursor + 0.09 + k * 0.07, level + height * 0.2, depth + 0.008, Vector3(0.025, 0.025, 0.014), lamps[_random.randi() % 4])
						put.call(middle, level - height * 0.2, depth + 0.008, Vector3(width * 0.6, 0.05, 0.016), black)
					2:  # a readout
						put.call(middle, level, depth + 0.006, Vector3(width * 0.62, height * 0.55, 0.012), black)
						for k in 3:
							put.call(middle - width * 0.08, level - 0.07 + k * 0.07, depth + 0.015,
								Vector3(width * _random.randf_range(0.15, 0.4), 0.014, 0.006), lamps[0])
					3:  # a hand switch
						put.call(middle, level, depth + 0.02, Vector3(0.09, height * 0.6, 0.04), brass)
						put.call(middle, level + height * 0.18, depth + 0.07, Vector3(0.05, 0.05, 0.09), lamps[3])
				cursor += width
		var low := face + along * from + out * 0.12
		var high := face + along * to + out * 0.12
		for y: float in ([5.0] if over_sign else [3.38, 4.15, 4.9]):
			_pipe(low + Vector3.UP * y, high + Vector3.UP * y, 0.035 if y != 4.15 else 0.06, brass if y == 4.15 else plate)
		var drop := from + 0.4
		while drop < to - 0.2 and not over_sign:
			_pipe(face + along * drop + out * 0.07 + Vector3.UP * 3.3, face + along * drop + out * 0.07 + Vector3.UP * 5.45, 0.022, black)
			drop += 1.5
	for cabinet: Array in CABINETS:
		var z: float = cabinet[0]
		var width: float = cabinet[1]
		_box(Vector3(-17.7, 1.45, z), Vector3(0.28, 2.9, width), body)
		for row in 8:
			var y := 0.25 + row * 0.34
			_box(Vector3(-17.545, y, z), Vector3(0.03, 0.27, width - 0.14), plate if row % 3 else black)
			for k in int((width - 0.3) / 0.12):
				if _random.randf() < 0.45:
					_box(Vector3(-17.52, y + 0.06, z - width / 2.0 + 0.2 + k * 0.12), Vector3(0.012, 0.03, 0.04), lamps[_random.randi() % 4])
				else:
					_box(Vector3(-17.52, y - 0.04, z - width / 2.0 + 0.2 + k * 0.12), Vector3(0.012, 0.016, 0.08), black)
	_emit()


func _box(at: Vector3, size: Vector3, mat: Material) -> void:
	if not _batches.has(mat):
		_batches[mat] = []
	_batches[mat].append(Transform3D(Basis.from_scale(size), at))


func _pipe(from: Vector3, to: Vector3, radius: float, mat: Material) -> void:
	_root.add_child(Shapes.surface(Shapes.tube([from, to], [Vector2(radius, radius)], 8), mat))


func _emit() -> void:
	var unit := BoxMesh.new()
	for mat: Material in _batches:
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = unit
		multi.instance_count = _batches[mat].size()
		for i in _batches[mat].size():
			multi.set_instance_transform(i, _batches[mat][i])
		var view := MultiMeshInstance3D.new()
		view.multimesh = multi
		view.material_override = mat
		_root.add_child(view)
