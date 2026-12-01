extends Node3D
## The Garden Engine's 3D chamber: a brass trellis cage, the seed heart in the floor,
## the glowing vine and the ball. Builds all the static furniture once; `refresh()`
## redraws the vine, ghosts, buds and ball from the model.
##
## The camera is fixed and looks slightly down into the cage. Stops (the eight seed
## sockets, the grow hoop and the drop lever) expose world positions the game projects
## to the screen for mouse picking.

const Model := preload("res://minigames/pachinko/pachinko_model.gd")

const BASE_R := 1.95
const FLOOR_Y := 0.12
const CAGE_TOP := 4.38
const POSTS := 8
const GROW_POS := Vector3(-2.25, 0.60, 0.60)
const DROP_POS := Vector3(2.25, 0.60, 0.60)

var camera: Camera3D
var _vine_root: Node3D
var _bud_root: Node3D
var _ball: MeshInstance3D
var _trail: MultiMeshInstance3D
var _focus: Node3D
var _heart_mat: StandardMaterial3D
var _vine_mat: StandardMaterial3D
var _leaf_mat: StandardMaterial3D
var _pod_mat: StandardMaterial3D
var _brass: StandardMaterial3D
var _gold: StandardMaterial3D
var _dim: StandardMaterial3D
var _time := 0.0
var dropping := false

var _ball_mesh: SphereMesh
var _joint_mesh: SphereMesh
var _ghost_mesh: SphereMesh
var _segment_mesh: CylinderMesh
var _leaf_mesh: QuadMesh
var _pod_mesh: SphereMesh


func _ready() -> void:
	name = "GardenChamber"
	_materials()
	_meshes()
	_environment()
	_cage()
	_base()
	_controls()
	_vine_root = Node3D.new()
	_vine_root.name = "Vine"
	add_child(_vine_root)
	_bud_root = Node3D.new()
	_bud_root.name = "Buds"
	add_child(_bud_root)
	_ball = MeshInstance3D.new()
	_ball.mesh = _ball_mesh
	_ball.material_override = _mat(Color("86c95a"), 0.0, 0.12, 0.5)
	_ball.name = "Ball"
	add_child(_ball)
	_trail = MultiMeshInstance3D.new()
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.mesh = _ghost_mesh
	_trail.multimesh = multi
	_trail.material_override = _mat(Color("7fe0ba"), 0.0, 1.0, 1.0, true)
	_trail.material_override.vertex_color_use_as_albedo = true
	_trail.material_override.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	add_child(_trail)
	_focus = _make_focus()
	add_child(_focus)


func _process(delta: float) -> void:
	_time += delta
	_focus.rotate_y(delta * 1.6)
	_heart_mat.emission_energy_multiplier = 1.15 + 0.25 * sin(_time * 2.2)
	_vine_mat.emission_energy_multiplier = 0.9 + 0.18 * sin(_time * 1.7)
	_leaf_mat.emission_energy_multiplier = 0.22 + 0.06 * sin(_time * 2.6)


## Rebuilds everything that depends on the model: vine, next-generation ghosts, seed
## buds and the ball with its trail.
func refresh(model: RefCounted) -> void:
	for child in _vine_root.get_children():
		child.queue_free()
	for child in _bud_root.get_children():
		child.queue_free()
	for i in model.nodes.size():
		var node: Dictionary = model.nodes[i]
		var at: Vector3 = model.node_positions[i]
		_joint(at, 0.052 + (0.008 if int(node.level) == 0 else 0.0))
		var parent := int(node.parent)
		if parent >= 0 and parent < model.node_positions.size():
			_segment(model.node_positions[parent], at)
		if i % 2 == 0:
			_leaf(at, TAU * float(node.slot) / Model.SLOTS, i)
		if i % 3 == 0:
			_pod(at, TAU * float(node.slot) / Model.SLOTS)
	if not dropping:
		for at: Vector3 in model.preview:
			var ghost := MeshInstance3D.new()
			ghost.mesh = _ghost_mesh
			ghost.material_override = _mat(Color("d8ffe6"), 0.0, 0.4, 0.35, true)
			ghost.position = at
			ghost.set_meta("ghost", true)
			_vine_root.add_child(ghost)
	for slot in model.seeds:
		var bud := MeshInstance3D.new()
		bud.mesh = _joint_mesh
		bud.material_override = _mat(Color("8dffb9"), 0.0, 2.0)
		bud.position = Model.socket_position(slot) + Vector3(0, 0.10, 0)
		bud.scale = Vector3.ONE * 0.8
		_bud_root.add_child(bud)
	_ball.position = model.ball_pos
	_ball.visible = true
	_trail_points(model.trail, model.ball_active)


## Hides the focus ring and the next-generation buds while the ball is in play.
func set_dropping(value: bool) -> void:
	dropping = value
	if _focus != null:
		_focus.visible = not value
	for child in _vine_root.get_children():
		if child.has_meta("ghost"):
			child.visible = not value


## Just the ball and its trail, for the running drop.
func update_ball(model: RefCounted) -> void:
	_ball.position = model.ball_pos
	_trail_points(model.trail, model.ball_active)


func set_focus(kind: String, slot := 0) -> void:
	var at := stop_position(kind, slot)
	_focus.position = at + Vector3(0, 0.16, 0)


## Where a stop lives in the chamber, for the focus ring.
func stop_position(kind: String, slot := 0) -> Vector3:
	match kind:
		"seed":
			return Model.socket_position(slot)
		"grow":
			return GROW_POS
		"drop":
			return DROP_POS
	return Vector3.ZERO


## The screen point of each stop in the SubViewport's camera, for mouse picking.
func nearest_stop(screen: Vector2, reach := 42.0) -> Dictionary:
	var best := {}
	var best_distance := reach
	for slot in Model.SLOTS:
		var point := camera.unproject_position(Model.socket_position(slot) + Vector3(0, 0.10, 0))
		var distance := point.distance_to(screen)
		if distance < best_distance:
			best = {"kind": "seed", "slot": slot}
			best_distance = distance
	for kind: String in ["grow", "drop"]:
		var point := camera.unproject_position(stop_position(kind) + Vector3(0, 0.12, 0))
		var distance := point.distance_to(screen)
		if distance < best_distance:
			best = {"kind": kind, "slot": 0}
			best_distance = distance
	return best


## Which screen point a world-space test should use, exposed for tests.
func project(point: Vector3) -> Vector2:
	return camera.unproject_position(point)


# --- Static furniture --------------------------------------------------------------

func _environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("050f0d")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("6d9084")
	env.ambient_light_energy = 0.42
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-58, -28, 0)
	key.light_color = Color("ffeed2")
	key.light_energy = 1.15
	add_child(key)
	var fill := OmniLight3D.new()
	fill.position = Vector3(0.0, 1.35, 1.1)
	fill.light_color = Color("ffd38a")
	fill.light_energy = 1.3
	fill.omni_range = 4.2
	add_child(fill)
	var back := OmniLight3D.new()
	back.position = Vector3(-0.6, 3.4, -2.4)
	back.light_color = Color("63f0c0")
	back.light_energy = 0.8
	back.omni_range = 4.5
	add_child(back)
	camera = Camera3D.new()
	camera.fov = 44.0
	camera.position = Vector3(0.0, 2.9, 8.6)
	camera.look_at(Vector3(0.0, 1.5, 0.0), Vector3.UP)
	camera.current = true
	add_child(camera)


func _cage() -> void:
	# Eight brass posts and rings: an open cage the ball can be seen through.
	for i in POSTS:
		var angle := TAU * i / POSTS
		var at := Vector3(cos(angle) * 1.74, CAGE_TOP / 2.0 + FLOOR_Y, sin(angle) * 1.74)
		_part(_cylinder(0.032), at, _brass, Vector3(1, CAGE_TOP - FLOOR_Y, 1))
	for y: float in [FLOOR_Y + 0.08, 1.55, 3.0, CAGE_TOP]:
		var ring := TorusMesh.new()
		ring.inner_radius = 1.70
		ring.outer_radius = 1.77
		ring.rings = 64
		ring.ring_segments = 8
		var view := MeshInstance3D.new()
		view.mesh = ring
		view.material_override = _brass if y > 1.0 else _dim
		view.position = Vector3(0, y, 0)
		add_child(view)
	# The drop chute at the ball's spawn.
	var chute := MeshInstance3D.new()
	var tube := CylinderMesh.new()
	tube.top_radius = 0.19
	tube.bottom_radius = 0.14
	tube.height = 0.34
	tube.radial_segments = 16
	chute.mesh = tube
	chute.material_override = _brass
	chute.position = Vector3(cos(Model.SPAWN_ANGLE) * Model.SPAWN_R, Model.SPAWN_Y + 0.16,
		sin(Model.SPAWN_ANGLE) * Model.SPAWN_R)
	add_child(chute)


func _base() -> void:
	var disc := MeshInstance3D.new()
	var shape := CylinderMesh.new()
	shape.top_radius = BASE_R
	shape.bottom_radius = BASE_R - 0.05
	shape.height = 0.16
	shape.radial_segments = 64
	disc.mesh = shape
	disc.material_override = _dim
	disc.position = Vector3(0, 0.04, 0)
	add_child(disc)
	# The seed heart: a gold ring round a dark well.
	var ring := TorusMesh.new()
	ring.inner_radius = 0.66
	ring.outer_radius = 0.82
	ring.rings = 48
	ring.ring_segments = 12
	var heart := MeshInstance3D.new()
	heart.mesh = ring
	heart.material_override = _heart_mat
	heart.position = Vector3(0, FLOOR_Y + 0.015, 0)
	add_child(heart)
	var well := MeshInstance3D.new()
	var well_shape := CylinderMesh.new()
	well_shape.top_radius = 0.62
	well_shape.bottom_radius = 0.5
	well_shape.height = 0.12
	well_shape.radial_segments = 32
	well.mesh = well_shape
	well.material_override = _mat(Color("03110c"), 0.0, 0.5)
	well.position = Vector3(0, FLOOR_Y - 0.02, 0)
	add_child(well)
	# Peas waiting in the mother pod.
	for i in 4:
		var angle := TAU * i / 4.0 + 0.55
		var pea := MeshInstance3D.new()
		var pea_mesh := SphereMesh.new()
		pea_mesh.radius = 0.085
		pea_mesh.height = 0.17
		pea_mesh.radial_segments = 12
		pea_mesh.rings = 6
		pea.mesh = pea_mesh
		pea.material_override = _pod_mat
		pea.position = Vector3(cos(angle) * 0.33, FLOOR_Y + 0.035, sin(angle) * 0.33)
		add_child(pea)
	# Three quiet rim cups: the misses that never reach the heart.
	for i in 3:
		var angle := TAU * i / 3.0
		var cup := MeshInstance3D.new()
		var cup_shape := TorusMesh.new()
		cup_shape.inner_radius = 0.12
		cup_shape.outer_radius = 0.19
		cup_shape.rings = 24
		cup_shape.ring_segments = 8
		cup.mesh = cup_shape
		cup.material_override = _dim
		cup.position = Vector3(cos(angle) * 1.42, FLOOR_Y + 0.012, sin(angle) * 1.42)
		add_child(cup)
	# Soil sockets for the eight seeds.
	for slot in Model.SLOTS:
		var at := Model.socket_position(slot)
		var socket := MeshInstance3D.new()
		var socket_shape := CylinderMesh.new()
		socket_shape.top_radius = 0.11
		socket_shape.bottom_radius = 0.14
		socket_shape.height = 0.06
		socket_shape.radial_segments = 16
		socket.mesh = socket_shape
		socket.material_override = _brass
		socket.position = Vector3(at.x, FLOOR_Y + 0.02, at.z)
		add_child(socket)
		var hole := MeshInstance3D.new()
		var hole_shape := CylinderMesh.new()
		hole_shape.top_radius = 0.065
		hole_shape.height = 0.07
		hole_shape.radial_segments = 12
		hole.mesh = hole_shape
		hole.material_override = _mat(Color("05130e"), 0.0, 0.0)
		hole.position = Vector3(at.x, FLOOR_Y + 0.03, at.z)
		add_child(hole)


func _controls() -> void:
	# Two control stands flank the cage, well clear of the soil sockets on screen.
	for pos: Vector3 in [GROW_POS, DROP_POS]:
		var stand := MeshInstance3D.new()
		var post := CylinderMesh.new()
		post.top_radius = 0.20
		post.bottom_radius = 0.25
		post.height = 0.52
		post.radial_segments = 16
		stand.mesh = post
		stand.material_override = _dim
		stand.position = pos + Vector3(0, -0.33, 0)
		add_child(stand)
		var cap := MeshInstance3D.new()
		var plate := CylinderMesh.new()
		plate.top_radius = 0.27
		plate.bottom_radius = 0.27
		plate.height = 0.04
		plate.radial_segments = 16
		cap.mesh = plate
		cap.material_override = _brass
		cap.position = pos + Vector3(0, -0.07, 0)
		add_child(cap)
	# Grow: a green hoop on the left stand.
	var grow_stand := MeshInstance3D.new()
	grow_stand.mesh = _cylinder(0.035)
	grow_stand.material_override = _brass
	grow_stand.position = GROW_POS + Vector3(0, -0.18, 0)
	grow_stand.scale = Vector3(1, 0.36, 1)
	add_child(grow_stand)
	var hoop := MeshInstance3D.new()
	var hoop_shape := TorusMesh.new()
	hoop_shape.inner_radius = 0.11
	hoop_shape.outer_radius = 0.16
	hoop_shape.rings = 24
	hoop_shape.ring_segments = 10
	hoop.mesh = hoop_shape
	hoop.material_override = _mat(Color("62f0a8"), 0.0, 1.6)
	hoop.rotation.x = PI / 2.0
	hoop.position = GROW_POS
	add_child(hoop)
	# Drop: the red-knobbed lever.
	var post := MeshInstance3D.new()
	post.mesh = _cylinder(0.045)
	post.material_override = _brass
	post.position = DROP_POS + Vector3(0, -0.18, 0)
	post.scale = Vector3(1, 0.36, 1)
	add_child(post)
	var knob := MeshInstance3D.new()
	var knob_shape := SphereMesh.new()
	knob_shape.radius = 0.10
	knob_shape.height = 0.20
	knob_shape.radial_segments = 16
	knob_shape.rings = 8
	knob.mesh = knob_shape
	knob.material_override = _mat(Color("c3382a"), 0.1, 0.3)
	knob.position = DROP_POS
	add_child(knob)


# --- Dynamic pieces ----------------------------------------------------------------

func _joint(at: Vector3, radius: float) -> void:
	var view := MeshInstance3D.new()
	view.mesh = _joint_mesh
	view.material_override = _vine_mat
	view.position = at
	view.scale = Vector3.ONE * (radius / 0.072)
	_vine_root.add_child(view)


func _segment(a: Vector3, b: Vector3) -> void:
	var length := a.distance_to(b)
	if length < 0.001:
		return
	var direction := (b - a).normalized()
	var view := MeshInstance3D.new()
	view.mesh = _segment_mesh
	view.material_override = _vine_mat
	var basis := Basis(Quaternion(Vector3.UP, direction)).scaled(Vector3(1.0, length, 1.0))
	view.transform = Transform3D(basis, (a + b) / 2.0)
	_vine_root.add_child(view)


func _leaf(at: Vector3, angle: float, index: int) -> void:
	var view := MeshInstance3D.new()
	view.mesh = _leaf_mesh
	view.material_override = _leaf_mat
	view.position = at + Vector3(cos(angle) * 0.12, 0.015, sin(angle) * 0.12)
	view.rotation = Vector3(-0.55, PI / 2.0 - angle + float(index % 5) * 0.22, 0.25)
	_vine_root.add_child(view)


func _pod(at: Vector3, angle: float) -> void:
	var view := MeshInstance3D.new()
	view.mesh = _pod_mesh
	view.material_override = _pod_mat
	view.position = at + Vector3(cos(angle) * 0.075, -0.01, sin(angle) * 0.075)
	view.rotation = Vector3(0.35, -angle, 0.25)
	view.scale = Vector3(0.75, 1.45, 0.6)
	_vine_root.add_child(view)


func _trail_points(points: PackedVector3Array, active: bool) -> void:
	_trail.visible = active and points.size() > 1
	var multi := _trail.multimesh
	multi.instance_count = points.size() if _trail.visible else 0
	if not _trail.visible:
		return
	for i in points.size():
		multi.set_instance_transform(i, Transform3D(Basis.IDENTITY, points[i]))
		var fade := float(i + 1) / float(points.size())
		multi.set_instance_color(i, Color(0.35, 0.88, 0.66, 0.10 + fade * 0.55))


func _make_focus() -> Node3D:
	var pivot := Node3D.new()
	pivot.name = "Focus"
	var ring := MeshInstance3D.new()
	var shape := TorusMesh.new()
	shape.inner_radius = 0.16
	shape.outer_radius = 0.205
	shape.rings = 32
	shape.ring_segments = 8
	ring.mesh = shape
	ring.material_override = _gold
	pivot.add_child(ring)
	var glow := OmniLight3D.new()
	glow.light_color = Color("ffe6a3")
	glow.light_energy = 0.7
	glow.omni_range = 0.9
	pivot.add_child(glow)
	return pivot


# --- Helpers -----------------------------------------------------------------------

func _materials() -> void:
	_brass = _mat(Color("a8874c"), 0.72, 0.0)
	_dim = _mat(Color("1a2926"), 0.25, 0.0)
	_gold = _mat(Color("ffd36a"), 0.3, 1.8)
	_heart_mat = _mat(Color("ffcf6a"), 0.2, 1.3)
	_vine_mat = _mat(Color("58e08e"), 0.0, 1.0)
	_leaf_mat = _mat(Color("7fe6a3"), 0.0, 0.25)
	_leaf_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_pod_mat = _mat(Color("95d35f"), 0.0, 0.35)


func _meshes() -> void:
	_joint_mesh = SphereMesh.new()
	_joint_mesh.radius = 0.072
	_joint_mesh.height = 0.144
	_joint_mesh.radial_segments = 12
	_joint_mesh.rings = 6
	_ghost_mesh = SphereMesh.new()
	_ghost_mesh.radius = 0.05
	_ghost_mesh.height = 0.10
	_ghost_mesh.radial_segments = 8
	_ghost_mesh.rings = 4
	_ball_mesh = SphereMesh.new()
	_ball_mesh.radius = Model.BALL_R
	_ball_mesh.height = Model.BALL_R * 2.0
	_ball_mesh.radial_segments = 20
	_ball_mesh.rings = 12
	_segment_mesh = CylinderMesh.new()
	_segment_mesh.top_radius = Model.SEG_R
	_segment_mesh.bottom_radius = Model.SEG_R
	_segment_mesh.height = 1.0
	_segment_mesh.radial_segments = 8
	_leaf_mesh = QuadMesh.new()
	_leaf_mesh.size = Vector2(0.23, 0.13)
	_pod_mesh = SphereMesh.new()
	_pod_mesh.radius = 0.045
	_pod_mesh.height = 0.12
	_pod_mesh.radial_segments = 10
	_pod_mesh.rings = 5


func _mat(color: Color, metal := 0.0, glow := 0.0, alpha := 1.0, unshaded := false) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color, alpha)
	mat.metallic = metal
	mat.roughness = 0.34 if metal > 0.4 else 0.7
	if glow > 0.0:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = glow
	if alpha < 1.0:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if unshaded:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return mat


func _cylinder(radius: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = 1.0
	mesh.radial_segments = 10
	return mesh


func _part(mesh: Mesh, at: Vector3, mat: Material, scale := Vector3.ONE) -> MeshInstance3D:
	var view := MeshInstance3D.new()
	view.mesh = mesh
	view.material_override = mat
	view.position = at
	view.scale = scale
	add_child(view)
	return view
