extends RefCounted
## Smooth shapes for the hall's atrium: the pill outline, swept and lathed surfaces,
## tubes and leaves. Everything is curved and smooth-shaded.

const HALF_STRAIGHT := 3.8   ## Half the straight part of the pill, along X.
const RADIUS := 5.5          ## Radius of its ends, and half its width along Z.


static func perimeter(half := HALF_STRAIGHT, radius := RADIUS) -> float:
	return half * 4.0 + TAU * radius


## The point `s` metres round the pill, and the direction from it into the opening.
static func outline(s: float, half := HALF_STRAIGHT, radius := RADIUS) -> Array:
	s = fposmod(s, perimeter(half, radius))
	var straight := half * 2.0
	var arc := PI * radius
	if s < straight:  # north side, heading east
		return [Vector3(-half + s, 0, -radius), Vector3(0, 0, 1)]
	s -= straight
	if s < arc:  # east end
		var a := -PI / 2.0 + s / radius
		var out := Vector3(cos(a), 0, sin(a))
		return [Vector3(half, 0, 0) + out * radius, -out]
	s -= arc
	if s < straight:  # south side, heading west
		return [Vector3(half - s, 0, radius), Vector3(0, 0, -1)]
	s -= straight
	var b := PI / 2.0 + s / radius
	var west := Vector3(cos(b), 0, sin(b))
	return [Vector3(-half, 0, 0) + west * radius, -west]


## A smooth surface through a grid of points (rows[i][j]), with UVs 0..1.
static func surface(rows: Array, mat: Material) -> MeshInstance3D:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0)
	var width: int = rows[0].size()
	for i in rows.size():
		for j in width:
			tool.set_uv(Vector2(float(i) / (rows.size() - 1), float(j) / (width - 1)))
			tool.add_vertex(rows[i][j])
	for i in rows.size() - 1:
		for j in width - 1:
			var a := i * width + j
			var b := a + width
			for index in [a, b, b + 1, a, b + 1, a + 1]:
				tool.add_index(index)
	tool.generate_normals()
	var view := MeshInstance3D.new()
	view.mesh = tool.commit()
	view.material_override = mat
	return view


## Rows for a profile of (inward, height) pairs swept round part of the pill.
## `reach` scales the inward distance by position, for lobed edges.
static func sweep(from: float, to: float, steps: int, profile: Array, reach := Callable(),
		half := HALF_STRAIGHT, radius := RADIUS) -> Array:
	var rows: Array = []
	for i in steps + 1:
		var s := lerpf(from, to, float(i) / steps)
		var at := outline(s, half, radius)
		var scale: float = reach.call(s) if reach.is_valid() else 1.0
		var row: Array = []
		for point: Vector2 in profile:
			row.append((at[0] as Vector3) + (at[1] as Vector3) * point.x * scale + Vector3.UP * point.y)
		rows.append(row)
	return rows


## Rows for a profile of (radius, height) pairs turned about a vertical axis.
static func lathe(centre: Vector3, profile: Array, sides := 24) -> Array:
	var rows: Array = []
	for i in sides + 1:
		var a := TAU * i / sides
		var row: Array = []
		for point: Vector2 in profile:
			row.append(centre + Vector3(cos(a) * point.x, point.y, sin(a) * point.x))
		rows.append(row)
	return rows


## Rows for a tube along `path`, its half-width and half-height given per point.
static func tube(path: Array, radii: Array, sides: int) -> Array:
	var rows: Array = []
	for i in path.size():
		var along: Vector3 = (path[mini(path.size() - 1, i + 1)] - path[maxi(0, i - 1)]).normalized()
		var side := along.cross(Vector3.UP if absf(along.y) < 0.95 else Vector3.RIGHT).normalized()
		var other := side.cross(along)
		var radius: Vector2 = radii[mini(i, radii.size() - 1)]
		var row: Array = []
		for k in sides + 1:
			var a := TAU * k / sides
			row.append(path[i] + side * cos(a) * radius.x + other * sin(a) * radius.y)
		rows.append(row)
	return rows


## A leaf hanging from its stalk toward -Y: curved along its length and cupped across.
## `shape` 0 is a broad heart, 1 a small oval, 2 a long strap.
static func leaf(shape: int) -> ArrayMesh:
	var length: float = [0.19, 0.13, 0.34][shape]
	var wide: float = [0.072, 0.036, 0.024][shape]
	var rows: Array = []
	const ALONG := 6
	for i in ALONG + 1:
		var t := float(i) / ALONG
		var spread := sin(PI * minf(1.0, t * 0.92 + 0.04))
		if shape == 0:
			spread *= 1.25 - t * 0.55
		var bend := t * t * length * (0.55 if shape == 2 else 0.28)
		var row: Array = []
		for side: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
			row.append(Vector3(side * wide * spread, -t * length,
				bend + absf(side) * wide * spread * 0.45))
		rows.append(row)
	return surface(rows, null).mesh as ArrayMesh
