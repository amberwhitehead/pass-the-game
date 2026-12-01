extends Node3D
## Brother Gregor's breeding bench in 3D: a wooden table with four pea stands, the
## selected-parent rings, three brass action plaques (breed, present, fresh stock),
## the specimen card on its lectern, and the monk himself in the background.
##
## The peas are rebuilt from the model's population; the fixed camera looks slightly
## down on the bench, and the game projects the stands and plaques for mouse picking.

const Model := preload("res://minigames/peas/pea_model.gd")
const Art := preload("res://minigames/peas/pea_art.gd")

const PEA_X := [-1.38, -0.46, 0.46, 1.38]
const PEA_Z := 0.05
const PEA_Y := 1.04
const ACTION_X := [-1.05, 0.0, 1.05]
const ACTION_Y := 0.84
const ACTION_Z := 0.79
const ACTIONS := ["breed", "present", "fresh"]
const ACTION_TITLES := ["BREED", "PRESENT", "FRESH STOCK"]

var camera: Camera3D
var _pea_root: Node3D
var _pea_views: Array[Node3D] = []
var _rings: Array[MeshInstance3D] = []
var _plaques: Array[MeshInstance3D] = []
var _plaque_mats: Array[ShaderMaterial] = []
var _brass: StandardMaterial3D
var _dim: StandardMaterial3D
var _focus_mat: StandardMaterial3D
var _parent_a: StandardMaterial3D
var _parent_b: StandardMaterial3D
var _time := 0.0


func _ready() -> void:
	name = "PeaBench"
	_materials()
	_environment()
	_bench()
	_stands()
	_actions()
	_pea_root = Node3D.new()
	_pea_root.name = "PeasOnTheBench"
	add_child(_pea_root)
	_monk()


func _process(delta: float) -> void:
	_time += delta
	for i in _pea_views.size():
		var view := _pea_views[i]
		view.position.y = PEA_Y + 0.02 + sin(_time * 1.7 + i * 1.3) * 0.015
		# Face the bench; only a small sway, so the eyes and spikes stay legible.
		view.rotation.y = sin(_time * 0.9 + i * 1.7) * 0.12


## Rebuilds the four peas, rings, plaques and the specimen card.
func refresh(model: RefCounted) -> void:
	for child in _pea_root.get_children():
		child.queue_free()
	_pea_views.clear()
	for i in model.population.size():
		var view := Art.build(model.population[i])
		view.position = Vector3(PEA_X[i], PEA_Y, PEA_Z)
		_pea_root.add_child(view)
		_pea_views.append(view)
	for i in _rings.size():
		var band := _band_for(model, i)
		_rings[i].material_override = band
	for i in _plaques.size():
		_plaques[i].material_override = _plaque_mats[i]


## The ring material for a stand: focused, parent A, parent B, or quiet.
func _band_for(model: RefCounted, index: int) -> Material:
	if index in model.parents:
		return _parent_a if model.parents[0] == index else _parent_b
	if model.focus == index:
		return _focus_mat
	return _dim


## Moves the focus glow to a stand or an action. The game calls this after changing
## its own focus, then refreshes the rings.
func set_focus(model: RefCounted, band: String, index: int) -> void:
	for i in _rings.size():
		var lit := _band_for(model, i)
		if band == "peas" and i == index and i not in model.parents:
			lit = _focus_mat
		_rings[i].material_override = lit
	for i in _plaques.size():
		_plaques[i].material_override = _focus_mat if (band == "actions" and i == index) else _plaque_mats[i]


## The screen point of a stop in this viewport, for mouse picking.
func nearest_stop(screen: Vector2, reach := 52.0) -> Dictionary:
	var best := {}
	var best_distance := reach
	for i in 4:
		var distance := camera.unproject_position(stop_position("pea", i)).distance_to(screen)
		if distance < best_distance:
			best = {"kind": "pea", "index": i}
			best_distance = distance
	for i in ACTIONS.size():
		var distance := camera.unproject_position(stop_position("action", i)).distance_to(screen)
		if distance < best_distance:
			best = {"kind": "action", "index": i}
			best_distance = distance
	return best


func stop_position(kind: String, index: int) -> Vector3:
	if kind == "pea":
		return Vector3(PEA_X[clampi(index, 0, 3)], PEA_Y + 0.18, PEA_Z)
	return Vector3(ACTION_X[clampi(index, 0, 2)], ACTION_Y + 0.10, ACTION_Z)


func project(point: Vector3) -> Vector2:
	return camera.unproject_position(point)


# --- Furniture ---------------------------------------------------------------------

func _environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("07110f")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("7a8f7c")
	env.ambient_light_energy = 0.5
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-52, -24, 0)
	key.light_color = Color("ffe9c4")
	key.light_energy = 1.15
	add_child(key)
	var fill := OmniLight3D.new()
	fill.position = Vector3(0.0, 1.9, 1.4)
	fill.light_color = Color("ffcf8a")
	fill.light_energy = 1.0
	fill.omni_range = 4.5
	add_child(fill)
	var garden := OmniLight3D.new()
	garden.position = Vector3(-1.4, 1.4, -1.8)
	garden.light_color = Color("8fe6a8")
	garden.light_energy = 0.6
	garden.omni_range = 3.0
	add_child(garden)
	camera = Camera3D.new()
	camera.fov = 40.0
	camera.look_at_from_position(Vector3(0.0, 2.55, 5.35), Vector3(0.0, 1.15, 0.0), Vector3.UP)
	camera.current = true
	add_child(camera)


func _bench() -> void:
	var walnut := _surface(Color("5a3c28"), 0.18, 0.62)
	var dark := _surface(Color("3b281c"), 0.1, 0.75)
	var top := _box(Vector3(0, 0.87, 0), Vector3(3.9, 0.14, 1.5), walnut)
	top.name = "BenchTop"
	for x: float in [-1.7, 1.7]:
		_box(Vector3(x, 0.40, 0.55), Vector3(0.14, 0.78, 0.14), dark)
		_box(Vector3(x, 0.40, -0.55), Vector3(0.14, 0.78, 0.14), dark)
	_box(Vector3(0, 0.42, -0.68), Vector3(3.9, 0.06, 0.06), dark)


func _stands() -> void:
	for i in 4:
		var stand := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.24
		mesh.bottom_radius = 0.27
		mesh.height = 0.10
		mesh.radial_segments = 20
		stand.mesh = mesh
		stand.material_override = _brass
		stand.position = Vector3(PEA_X[i], 0.99, PEA_Z)
		add_child(stand)
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.23
		torus.outer_radius = 0.27
		torus.rings = 32
		torus.ring_segments = 6
		ring.mesh = torus
		ring.material_override = _dim
		ring.position = Vector3(PEA_X[i], 1.04, PEA_Z)
		add_child(ring)
		_rings.append(ring)


func _actions() -> void:
	for i in ACTIONS.size():
		var plaque := _box(Vector3(ACTION_X[i], ACTION_Y, ACTION_Z), Vector3(0.62, 0.24, 0.06), _brass)
		_plaques.append(plaque)
		var mat := _surface(Color("1a2d29"), 0.1, 0.6)
		_plaque_mats.append(mat)
		plaque.material_override = mat
		var label := Label3D.new()
		label.text = ACTION_TITLES[i]
		label.font_size = 32
		label.pixel_size = 0.0024
		label.outline_size = 0
		label.modulate = Color("f0e8d7")
		label.position = Vector3(ACTION_X[i], ACTION_Y, ACTION_Z + 0.035)
		add_child(label)


func _monk() -> void:
	var packed := load("res://assets/characters/mali_scholar.glb") as PackedScene
	if packed == null:
		return
	var monk: Node3D = packed.instantiate()
	monk.position = Vector3(0.0, 0.0, -1.65)
	add_child(monk)
	var anim := monk.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if anim != null and anim.has_animation("idle"):
		anim.play("idle")
	var candle := OmniLight3D.new()
	candle.position = Vector3(-1.6, 1.35, -1.2)
	candle.light_color = Color("ffce88")
	candle.light_energy = 0.7
	candle.omni_range = 2.6
	add_child(candle)
	var monk_light := OmniLight3D.new()
	monk_light.position = Vector3(0.0, 2.25, -1.15)
	monk_light.light_color = Color("ffe0ae")
	monk_light.light_energy = 0.9
	monk_light.omni_range = 2.8
	add_child(monk_light)


# --- Materials and helpers ---------------------------------------------------------

func _materials() -> void:
	_brass = _paint(Color("a8874c"), 0.70)
	_dim = _paint(Color("22302b"), 0.20)
	_focus_mat = _paint(Color("fff4dc"), 0.10, 1.6)
	_parent_a = _paint(Color("ffd36a"), 0.20, 1.2)
	_parent_b = _paint(Color("7fe0d0"), 0.15, 1.0)


func _surface(color: Color, metal: float, roughness: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scenes/escape/hub_surface.gdshader")
	mat.set_shader_parameter("base_color", color)
	mat.set_shader_parameter("metalness", metal)
	mat.set_shader_parameter("surface_roughness", roughness)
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


func _paint(color: Color, metal := 0.0, glow := 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = metal
	mat.roughness = 0.3 if metal > 0.4 else 0.65
	if glow > 0.0:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = glow
	return mat
