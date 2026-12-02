extends Node3D
## The Vine Loom's terrarium preview: a wooden frame and planter with the player's
## green plant in front and the card's target silhouette in translucent gold behind.

const Art := preload("res://minigames/lsystem/lsystem_art.gd")
const FIT_WIDTH := 2.2

var camera: Camera3D
var _plant_root: Node3D
var _ghost_root: Node3D
var _stem: StandardMaterial3D
var _leaf: StandardMaterial3D
var _pod: StandardMaterial3D
var _ghost_mat: StandardMaterial3D
var _ghost_leaf: StandardMaterial3D
var _ghost_pod: StandardMaterial3D
var _ghost_key := -1
var _fit := 0.0
var _center := 0.0


func _ready() -> void:
	_environment()
	_frame()
	_plant_root = Node3D.new()
	_plant_root.name = "Plant"
	_plant_root.position = Vector3(0, 0.34, 0.03)
	add_child(_plant_root)
	_ghost_root = Node3D.new()
	_ghost_root.name = "TargetGhost"
	_ghost_root.position = Vector3(0, 0.34, -0.14)
	add_child(_ghost_root)


func refresh(model: RefCounted) -> void:
	# Remove the old art at once: queue_free alone leaves it in the tree for the
	# rest of the frame, so a fast edit would draw the old and new stems together.
	var ghost: Dictionary = model.ghost()
	# The card fixes the frame. Its ghost supplies the scale and centre for both
	# plants, so the gold branches stay put while the cutting changes and a
	# matching cutting lands exactly on them. The ghost art itself only changes
	# when the card does.
	if int(model.target) != _ghost_key:
		_ghost_key = int(model.target)
		_fit = minf(Art.FIT_HEIGHT / maxf(float(ghost.height), 0.001),
			FIT_WIDTH / maxf(float(ghost.spread), 0.001))
		_center = (float(ghost.min_x) + float(ghost.max_x)) / 2.0
		for child in _ghost_root.get_children():
			_ghost_root.remove_child(child)
			child.queue_free()
		_ghost_root.add_child(Art.build(ghost, _ghost_mat, _ghost_leaf, _ghost_pod, true, 0.016,
			_fit, _center))
	for child in _plant_root.get_children():
		_plant_root.remove_child(child)
		child.queue_free()
	_plant_root.add_child(Art.build(model.plant(), _stem, _leaf, _pod, false, 0.016, _fit, _center))


func _environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("07100d")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("7d9182")
	env.ambient_light_energy = 0.5
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-50, -25, 0)
	key.light_color = Color("ffe9c6")
	key.light_energy = 1.15
	add_child(key)
	var fill := OmniLight3D.new()
	fill.position = Vector3(0.0, 1.9, 1.6)
	fill.light_color = Color("ffd9a0")
	fill.light_energy = 1.0
	fill.omni_range = 4.5
	add_child(fill)
	var garden := OmniLight3D.new()
	garden.position = Vector3(-0.8, 1.2, -0.5)
	garden.light_color = Color("8fe6a8")
	garden.light_energy = 0.55
	garden.omni_range = 3.0
	add_child(garden)
	camera = Camera3D.new()
	camera.fov = 38.0
	camera.look_at_from_position(Vector3(0.0, 1.55, 4.75), Vector3(0.0, 1.30, 0.0), Vector3.UP)
	camera.current = true
	add_child(camera)
	_stem = _paint(Color("4f8f3a"), 0.0, 0.02)
	_leaf = _paint(Color("62b34a"), 0.0, 0.03)
	_leaf.cull_mode = BaseMaterial3D.CULL_DISABLED
	_pod = _paint(Color("8ab84f"), 0.0, 0.05)
	_ghost_mat = _paint(Color("ffd36a"), 0.0, 0.5, 0.30, true)
	_ghost_leaf = _paint(Color("ffcf6a"), 0.0, 0.2, 0.12, true)
	_ghost_pod = _ghost_mat


func _frame() -> void:
	var wood := _paint(Color("5a3c28"), 0.05)
	var wood_dark := _paint(Color("3b281c"), 0.05)
	var brass := _paint(Color("a8874c"), 0.7)
	var soil := _paint(Color("2a1c12"), 0.0)
	_box(Vector3(0, 1.55, -0.32), Vector3(2.75, 3.05, 0.08), wood_dark)
	_box(Vector3(0, 3.03, -0.28), Vector3(2.85, 0.10, 0.16), brass)
	for x: float in [-1.30, 1.30]:
		_box(Vector3(x, 1.55, -0.28), Vector3(0.09, 3.05, 0.14), wood)
	_box(Vector3(0, 0.22, 0.02), Vector3(2.20, 0.34, 0.62), wood)
	_box(Vector3(0, 0.40, 0.02), Vector3(2.10, 0.03, 0.54), soil)
	_box(Vector3(0, 0.05, 0.02), Vector3(2.20, 0.06, 0.62), wood_dark)
	var plaque := Label3D.new()
	plaque.text = "VINE LOOM"
	plaque.font_size = 44
	plaque.pixel_size = 0.0024
	plaque.outline_size = 6
	plaque.modulate = Color("ffe6a3")
	plaque.position = Vector3(0, 2.88, -0.27)
	add_child(plaque)


func _paint(color: Color, metal := 0.0, glow := 0.0, alpha := 1.0, unshaded := false) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color, alpha)
	mat.metallic = metal
	mat.roughness = 0.35 if metal > 0.4 else 0.65
	if glow > 0.0:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = glow
	if alpha < 1.0:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if unshaded:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return mat


func _box(at: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var view := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	view.mesh = mesh
	view.material_override = mat
	view.position = at
	add_child(view)
	return view
