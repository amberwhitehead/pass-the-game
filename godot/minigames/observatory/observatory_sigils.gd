extends Node3D
## The five sigils on a dark pane behind the press: a dim empty slot for each one still
## to forge, its green shape and name once forged, and a frame round the current one.

const Math := preload("res://minigames/observatory/observatory_math.gd")

const HEIGHT := 2.98
const SPACING := 0.74
const SKETCH := 0.3
const PANE_Z := -4.17
const PANE := Vector2(4.0, 1.7)
const PANE_AT := Vector3(0, 2.7, PANE_Z)

var forged: Array = []   ## Per sigil, as last drawn.
var _target := -1
var _slots: Array = []   ## Per sigil {sketch, empty, name, frame}
var _gold: StandardMaterial3D
var _dim: StandardMaterial3D
var _bright: StandardMaterial3D


func _ready() -> void:
	name = "SigilWall"
	_gold = _glow(Color(0.45, 1.0, 0.62), 1.5)
	_dim = _glow(Color(0.16, 0.42, 0.34), 1.0)
	_bright = _glow(Color(1.0, 0.42, 0.82), 1.3)
	var pane := MeshInstance3D.new()
	var slab := BoxMesh.new()
	slab.size = Vector3(PANE.x, PANE.y, 0.06)
	pane.mesh = slab
	pane.material_override = _glow(Color(0.012, 0.055, 0.042), 1.0)
	pane.position = PANE_AT
	add_child(pane)
	var holder := Node3D.new()
	holder.position.z = PANE_Z + 0.06
	add_child(holder)
	for i in Math.SIGIL_COUNT:
		_slots.append(_slot(holder, i))


## Seen from behind, the pane would stand between the player and the table.
func face(camera_at: Vector3) -> void:
	visible = camera_at.z > PANE_Z


func _glow(colour: Color, energy: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = colour * minf(1.0, energy)
	return mat


func _slot(holder: Node3D, index: int) -> Dictionary:
	var at := Vector3((index - (Math.SIGIL_COUNT - 1) / 2.0) * SPACING, HEIGHT, 0)
	var sketch := MultiMeshInstance3D.new()
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	var dot := BoxMesh.new()
	dot.size = Vector3(0.03, 0.03, 0.008)
	multi.mesh = dot
	var points := Math.attractor_points(int(Math.sigil(index).shape), 220)
	multi.instance_count = points.size()
	for i in points.size():
		# The attractor seen from above, as on the hall's blackboard.
		multi.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(points[i].x, points[i].z, 0) * SKETCH))
	sketch.multimesh = multi
	sketch.material_override = _gold
	sketch.position = at
	holder.add_child(sketch)
	var empty := _ring(holder, at, SKETCH, 0.014, _dim)
	var frame := _ring(holder, at, SKETCH + 0.05, 0.026, _bright)
	var title := Label3D.new()
	title.position = at + Vector3(0, -0.47, 0.01)
	title.font_size = 48
	title.pixel_size = 0.0036
	holder.add_child(title)
	return {"sketch": sketch, "empty": empty, "frame": frame, "name": title}


func _ring(holder: Node3D, at: Vector3, radius: float, width: float, mat: Material) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.inner_radius = radius - width
	mesh.outer_radius = radius + width
	mesh.rings = 40
	var view := MeshInstance3D.new()
	view.mesh = mesh
	view.material_override = mat
	view.position = at
	view.rotation.x = PI / 2.0
	view.scale.y = 0.3
	holder.add_child(view)
	return view


## `collected` is one bool per sigil; `target` the one being forged.
func show_state(collected: Array, target: int) -> void:
	if collected == forged and target == _target:
		return
	forged = collected.duplicate()
	_target = target
	for i in _slots.size():
		var have := bool(collected[i])
		var slot: Dictionary = _slots[i]
		slot.sketch.visible = have
		slot.empty.visible = not have
		slot.frame.visible = i == target and not have
		slot.name.text = Math.sigil(i).name.trim_prefix("The ") if have else "?"
		slot.name.modulate = Color(0.6, 1.0, 0.72) if have else Color(0.4, 0.75, 0.65)
