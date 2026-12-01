extends RefCounted
## A mug. On the break room's rack they carry jokes; in people's hands they are plain or
## simply striped. Built standing on y = 0, its printed face toward +Z, handle toward +X.

const Geometry := preload("res://scenes/escape/hub_geometry.gd")
const Shapes := preload("res://scenes/escape/hall_atrium_mesh.gd")

const RADIUS := 0.085
const HEIGHT := 0.18
const WRAP := 1.95       ## Radians of the mug the widest line may cover.
## Glaze and the ink that reads on it.
const GLAZES := [[Color(0.93, 0.9, 0.83), Color(0.1, 0.1, 0.12)], [Color(0.62, 0.14, 0.1), Color(1.0, 0.94, 0.8)],
	[Color(0.1, 0.25, 0.45), Color(0.92, 0.96, 1.0)], [Color(0.9, 0.68, 0.16), Color(0.16, 0.08, 0.02)],
	[Color(0.14, 0.36, 0.26), Color(0.92, 1.0, 0.9)], [Color(0.08, 0.08, 0.09), Color(0.55, 1.0, 0.65)],
	[Color(0.5, 0.35, 0.6), Color(1.0, 0.96, 1.0)]]
## Designs for carried mugs: no words.
const SIMPLE := ["plain", "stripe", "two_stripes", "dots", "band"]


static func build(words: String, pick := 0, design := "plain") -> Node3D:
	var mug := Node3D.new()
	mug.name = "Mug"
	var glaze: Array = GLAZES[pick % GLAZES.size()]
	var body := Geometry.material(glaze[0], 0.1)
	var ink := Geometry.material(glaze[1])
	_can(mug, Vector3.ZERO, RADIUS, HEIGHT, body)
	_can(mug, Vector3(0, HEIGHT - .004, 0), RADIUS - .014, .006, Geometry.material(Color(0.12, 0.06, 0.03)))
	var handle: Array = []
	for i in 9:
		var a := -PI / 2.0 + PI * i / 8.0
		handle.append(Vector3(RADIUS - .006 + cos(a) * .05, HEIGHT / 2.0 + sin(a) * .055, 0))
	mug.add_child(Shapes.surface(Shapes.tube(handle, [Vector2(0.012, 0.012)], 6), body))
	if words != "":
		mug.set_meta("words", words)
		var print := MeshInstance3D.new()
		print.name = "Print"
		print.mesh = _wrapped(words)
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.albedo_color = glaze[1]
		print.material_override = paint
		mug.add_child(print)
		return mug
	match design:
		"stripe":
			_can(mug, Vector3(0, HEIGHT * .45, 0), RADIUS + .002, .035, ink)
		"two_stripes":
			for y: float in [.32, .62]:
				_can(mug, Vector3(0, HEIGHT * y, 0), RADIUS + .002, .018, ink)
		"dots":
			for k in 12:
				var a := TAU * k / 12.0
				Geometry.box(mug, Vector3(sin(a) * RADIUS, HEIGHT * (.35 if k % 2 else .65), cos(a) * RADIUS), Vector3.ONE * .018, ink)
		"band":
			_can(mug, Vector3(0, HEIGHT - .045, 0), RADIUS + .002, .045, ink)
	return mug


## The words as flat lettering bent round the mug: as big as fits within WRAP radians of
## the front, centred, just proud of the glaze.
static func _wrapped(words: String) -> ArrayMesh:
	var text := TextMesh.new()
	text.text = words
	text.font_size = 48
	text.depth = 0.0
	text.curve_step = 1.0
	text.line_spacing = -6.0
	var longest := 1.0
	var lines := words.split("\n")
	for line: String in lines:
		longest = maxf(longest, ThemeDB.fallback_font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 48).x)
	text.pixel_size = minf(minf(RADIUS * WRAP / longest, (HEIGHT - .022) / (lines.size() * 60.0)), 0.038 / 48.0)
	var arrays := text.get_mesh_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	for i in points.size():
		var angle := points[i].x / RADIUS
		var out := Vector3(sin(angle), 0, cos(angle))
		points[i] = out * (RADIUS + .0045) + Vector3(0, points[i].y + HEIGHT / 2.0, 0)
		normals[i] = out
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TANGENT] = null
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


static func _can(parent: Node3D, at: Vector3, radius: float, height: float, mat: Material) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 36
	var view := MeshInstance3D.new()
	view.mesh = mesh
	view.material_override = mat
	view.position = at + Vector3.UP * height / 2.0
	parent.add_child(view)
