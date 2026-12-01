extends Interactable
## One sugar cube lying about. Its origin is on the floor.

signal picked

const SIZE := 0.1

var placed := false


func _init() -> void:
	prompt = "Take the sugar cube"


func _ready() -> void:
	super()
	collision_layer = 1
	collision_mask = 0
	monitoring = false
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3.ONE * (SIZE + 0.08)
	shape.shape = box
	shape.position.y = SIZE / 2.0
	add_child(shape)
	var visual := build_visual()
	visual.rotation.y = fposmod(position.x * 3.7 + position.z * 1.9, TAU)
	add_child(visual)


## A white, faintly glittering cube sitting on y = 0; `ghost` for the placing preview.
static func build_visual(ghost := false) -> Node3D:
	var root := Node3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.97, 0.95, 0.9, 0.35 if ghost else 1.0)
	mat.emission_enabled = true
	mat.emission = Color(0.9, 0.88, 0.8)
	mat.emission_energy_multiplier = 0.35
	mat.roughness = 0.35
	if ghost:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var cube := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE * SIZE
	cube.mesh = mesh
	cube.material_override = mat
	cube.position.y = SIZE / 2.0
	root.add_child(cube)
	if not ghost:
		var glint := StandardMaterial3D.new()
		glint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glint.albedo_color = Color.WHITE
		# Crystals catching the light, each just proud of a face.
		var h := SIZE / 2.0
		for at: Vector3 in [Vector3(0.02, SIZE, 0.015), Vector3(-0.028, SIZE, -0.02), Vector3(h, 0.07, 0.012), Vector3(-0.016, 0.042, h)]:
			var speck := MeshInstance3D.new()
			var dot := BoxMesh.new()
			dot.size = Vector3.ONE * 0.012
			speck.mesh = dot
			speck.material_override = glint
			speck.position = at
			root.add_child(speck)
	return root


func interact(_player: Node3D) -> void:
	picked.emit()
	interacted.emit()


func get_focus_position() -> Vector3:
	return global_position + Vector3.UP * SIZE / 2.0
