extends Interactable
## The second machine in Brother Gregor's pea garden: a wooden vine loom against the
## west wall. Its plaque opens the L-system game, and its frame keeps the winning
## plant (or a sample Fan) climbing after the loom has been worked.
## Room-local space: the front faces +Z.

const Geometry := preload("res://scenes/escape/hub_geometry.gd")
const Model := preload("res://minigames/lsystem/lsystem_model.gd")
const Art := preload("res://minigames/lsystem/lsystem_art.gd")

const AT := Vector3(-2.72, 0.0, -1.70)
const FRAME_H := 2.45
const PLANT_SCALE := 0.72

var _plant_root: Node3D
var _stem: StandardMaterial3D
var _leaf: StandardMaterial3D
var _pod: StandardMaterial3D


static func build(room: Node3D) -> Node3D:
	var loom := new()
	loom.name = "VineLoom"
	loom.position = AT
	loom.rotation.y = PI / 2.0
	room.add_child(loom)
	return loom


func _ready() -> void:
	super()
	prompt = "Work the vine loom"
	minigame_id = "lsystem"
	_stem = _paint(Color("4f8f3a"), 0.0, 0.02)
	_leaf = _paint(Color("62b34a"), 0.0, 0.03)
	_leaf.cull_mode = BaseMaterial3D.CULL_DISABLED
	_pod = _paint(Color("8ab84f"), 0.0, 0.05)
	_build()
	MiniGames.ended.connect(func(id: String, _result: Dictionary):
		if id == "lsystem":
			_refresh_plant())
	_refresh_plant()


func _build() -> void:
	var wood := _surface(Color("5a3c28"), 0.05, 0.72)
	var wood_dark := _surface(Color("3b281c"), 0.05, 0.8)
	var brass := Geometry.material(Color("a8874c"), 0.7)
	Geometry.box(self, Vector3(0, FRAME_H / 2.0 + 0.10, -0.24), Vector3(1.96, FRAME_H, 0.09), wood_dark)
	for x: float in [-0.92, 0.92]:
		Geometry.box(self, Vector3(x, FRAME_H / 2.0 + 0.10, -0.10), Vector3(0.08, FRAME_H, 0.16), wood)
	Geometry.box(self, Vector3(0, FRAME_H + 0.12, -0.10), Vector3(2.04, 0.10, 0.20), brass)
	# The planter at the foot of the loom.
	Geometry.box(self, Vector3(0, 0.20, 0.16), Vector3(1.80, 0.34, 0.52), wood)
	Geometry.box(self, Vector3(0, 0.38, 0.16), Vector3(1.70, 0.03, 0.44), _paint(Color("2a1c12"), 0.0))
	Geometry.box(self, Vector3(0, 0.05, 0.16), Vector3(1.80, 0.06, 0.52), wood_dark)
	var plaque := Label3D.new()
	plaque.text = "VINE LOOM"
	plaque.font_size = 44
	plaque.pixel_size = 0.0022
	plaque.outline_size = 6
	plaque.modulate = Color("ffe6a3")
	plaque.position = Vector3(0, FRAME_H + 0.02, 0.02)
	add_child(plaque)
	_plant_root = Node3D.new()
	_plant_root.name = "LoomPlant"
	_plant_root.position = Vector3(0, 0.40, 0.18)
	_plant_root.scale = Vector3.ONE * PLANT_SCALE
	add_child(_plant_root)
	var shape := CollisionShape3D.new()
	var volume := BoxShape3D.new()
	volume.size = Vector3(2.05, FRAME_H, 0.55)
	shape.shape = volume
	shape.position = Vector3(0, FRAME_H / 2.0 + 0.1, 0.0)
	add_child(shape)
	var light := OmniLight3D.new()
	light.light_color = Color("ffe0ae")
	light.light_energy = 0.8
	light.omni_range = 2.8
	light.position = Vector3(0, 1.8, 0.8)
	add_child(light)


func _refresh_plant() -> void:
	if _plant_root == null:
		return
	for child in _plant_root.get_children():
		_plant_root.remove_child(child)
		child.queue_free()
	var plant := _winning_plant()
	_plant_root.add_child(Art.build(plant, _stem, _leaf, _pod, false, 0.014))


## The saved winning grammar, or the Fan sample before the loom has been worked.
func _winning_plant() -> Dictionary:
	var m := Model.new()
	if Game.completed_minigames.has("lsystem"):
		var result: Dictionary = Game.completed_minigames["lsystem"]
		m.axiom = str(result.get("axiom", "X")).left(Model.AXIOM_MAX)
		m.x_rule = posmod(int(result.get("x_rule", 0)), Model.X_RULES.size())
		m.f_rule = posmod(int(result.get("f_rule", 0)), Model.F_RULES.size())
		m.angle = posmod(int(result.get("angle", 0)), Model.ANGLES.size())
		m.iterations = clampi(int(result.get("iterations", 1)), 1, Model.ITERATIONS_MAX)
		return m.plant()
	m.target = 0
	return m.ghost()


func _surface(color: Color, metal: float, roughness: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scenes/escape/hub_surface.gdshader")
	mat.set_shader_parameter("base_color", color)
	mat.set_shader_parameter("metalness", metal)
	mat.set_shader_parameter("surface_roughness", roughness)
	return mat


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
