extends Node3D
## A free-standing tuning desk for the jellyfish: one row per setting, each showing its
## value and a bar. Look at a row and press to turn it up, second press to turn it down.
## The last two rows send them all up or home, and put everything back.
## The front faces local +Z; the floor is y = 0.

const Geometry := preload("res://scenes/escape/hub_geometry.gd")
const Sign := preload("res://ui/world_sign.gd")
const Control_ := preload("res://scenes/escape/dj_control.gd")
const Jellyfish := preload("res://scenes/escape/jellyfish.gd")

const ROW := 0.078
const WIDTH := 0.92
const TILT := -0.32

var swarm: Node3D
var rows: Dictionary = {}   ## id -> {control, value, bar}
var _board: Node3D
var _lit: StandardMaterial3D
var _dim: StandardMaterial3D


func configure(jellies: Node3D) -> void:
	swarm = jellies


func _ready() -> void:
	name = "JellyPanel"
	var body := Geometry.material(Color("16262b"), .3)
	var brass := Geometry.material(Color("b8955a"), .75)
	var face := Geometry.material(Color("0b1618"), 0.0, .2)
	_lit = Geometry.material(Color(0.3, 0.95, 0.85), 0.0, 1.3)
	_dim = Geometry.material(Color(0.09, 0.16, 0.17))
	Geometry.box(self, Vector3(0, .03, 0), Vector3(.7, .06, .42), body)
	Geometry.box(self, Vector3(0, .5, -.04), Vector3(.24, .9, .16), body, true)
	var ids: Array = Jellyfish.PARAMS.keys() + ["mode", "reset"]
	var height := ids.size() * ROW + 0.14
	_board = Node3D.new()
	_board.position = Vector3(0, 0.9 + height / 2.0, 0.02)
	_board.rotation.x = TILT
	add_child(_board)
	Geometry.box(_board, Vector3(0, 0, -.035), Vector3(WIDTH + .05, height + .05, .04), brass)
	Geometry.box(_board, Vector3(0, 0, -.01), Vector3(WIDTH, height, .02), face)
	_label("JELLYFISH", Vector3(0, height / 2.0 - 0.055, .004), .044, Sign.GOLD)
	for i in ids.size():
		_row(ids[i], height / 2.0 - 0.14 - i * ROW)
	refresh()


func _label(text: String, at: Vector3, size: float, colour: Color, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label3D:
	var label := Label3D.new()
	Sign.style(label, size, colour)
	label.text = text
	label.horizontal_alignment = align
	label.position = at
	_board.add_child(label)
	return label


func _row(id: String, y: float) -> void:
	var holder := Node3D.new()
	holder.position = Vector3(0, y, 0)
	_board.add_child(holder)
	var strip := Geometry.box(holder, Vector3(0, 0, .002), Vector3(WIDTH - .04, ROW - .012, .006), _dim)
	var spec: Array = Jellyfish.PARAMS.get(id, [])
	var title: String = spec[0] if spec else ("Send them" if id == "mode" else "Reset all")
	_label(title, Vector3(-WIDTH / 2.0 + .05, y, .012), .036, Sign.PAPER, HORIZONTAL_ALIGNMENT_LEFT)
	var value := _label("", Vector3(WIDTH / 2.0 - .05, y, .012), .036, Sign.GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	var bar: MeshInstance3D
	if spec:
		Geometry.box(holder, Vector3(.07, 0, .007), Vector3(.28, .014, .002), Geometry.material(Color(0.02, 0.04, 0.045)))
		bar = Geometry.box(holder, Vector3(.07, 0, .009), Vector3(.28, .022, .003), _lit)
	var control := Control_.new()
	control.name = "Row_" + id
	control.transform = _board.transform * Transform3D(Basis.IDENTITY, Vector3(0, y, .015))
	var press: Callable
	var second := Callable()
	var words: Callable
	match id:
		"mode":
			press = func() -> bool:
				swarm.set_mode(swarm.mode + 1)
				return true
			words = func() -> Array: return ["Send them: %s" % Jellyfish.MODES[(swarm.mode + 1) % Jellyfish.MODES.size()], ""]
		"reset":
			press = func() -> bool:
				swarm.reset()
				return true
			words = func() -> Array: return ["Reset the jellyfish settings", ""]
		_:
			press = func() -> bool: return swarm.nudge(id, 1)
			second = func() -> bool: return swarm.nudge(id, -1)
			words = func() -> Array: return ["More %s (%s)" % [title.to_lower(), _show(id)], "Less %s" % title.to_lower()]
	control.configure(Vector3(WIDTH - .04, ROW - .008, .03), strip, press, second, words)
	control.interacted.connect(refresh)
	add_child(control)
	rows[id] = {"control": control, "value": value, "bar": bar}


func _show(id: String) -> String:
	var v: float = swarm.params[id]
	return str(roundi(v)) if id == "count" else "%.2f" % v


func refresh() -> void:
	for id: String in rows:
		var row: Dictionary = rows[id]
		if id == "mode":
			row.value.text = Jellyfish.MODES[swarm.mode]
		elif id != "reset":
			row.value.text = _show(id)
			var spec: Array = Jellyfish.PARAMS[id]
			var share: float = clampf((swarm.params[id] - spec[2]) / (spec[3] - spec[2]), 0.02, 1.0)
			row.bar.scale.x = share
			row.bar.position.x = .07 - .14 * (1.0 - share)
		row.control.refresh()
