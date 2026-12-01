extends Node3D
## "BLOOPS": the jellies' tuning unit, one more piece of the hall's wall machinery. One
## channel per setting, each with a rotary knob, a row of lamp segments and a readout.
## Look at a channel and press to turn it up, second press to turn it down. The last two
## send them all up or home, and put everything back. The front faces local +Z; the
## wall is behind, at -Z; the floor is y = 0.

const Geometry := preload("res://scenes/escape/hub_geometry.gd")
const Sign := preload("res://ui/world_sign.gd")
const Control_ := preload("res://scenes/escape/dj_control.gd")
const Jellyfish := preload("res://scenes/escape/jellyfish.gd")

const ROW := 0.088
const WIDTH := 1.24
const MIDDLE := 1.46          ## Height of the unit's centre.
const SEGMENTS := 12
## Stencilled channel names, where they differ from the setting's own.
const NAMES := {"count": "COUNT", "bloop": "PULSE", "restless": "RESTLESS", "mode": "ORDERS", "reset": "RESET"}

var swarm: Node3D
var rows: Dictionary = {}   ## id -> {control, value, segments}
var _lit: Material
var _off: Material
var _amber: Material
var _knob: Material
var _mark: Material
var _lamps: Array[MeshInstance3D] = []
var _clock := 0.0


func configure(jellies: Node3D) -> void:
	swarm = jellies


func _ready() -> void:
	name = "JellyPanel"
	# The same paint and lamps as the greeble banks either side.
	var body := Geometry.material(Color(0.10, 0.13, 0.15), 0.4)
	var plate := Geometry.material(Color(0.17, 0.21, 0.23), 0.5)
	var black := Geometry.material(Color(0.02, 0.025, 0.03))
	var brass := Geometry.material(Color(0.42, 0.30, 0.15), 0.7)
	_lit = Geometry.material(Color(0.3, 1.0, 0.75), 0.0, 1.4)
	_off = Geometry.material(Color(0.045, 0.1, 0.095))
	_amber = Geometry.material(Color(1.0, 0.65, 0.2), 0.0, 1.5)
	_knob = Geometry.material(Color(0.05, 0.055, 0.06), 0.2)
	_mark = Geometry.material(Color(0.8, 0.84, 0.86), 0.6)
	var ids: Array = Jellyfish.PARAMS.keys() + ["mode", "reset"]
	var height := ids.size() * ROW + 0.26
	var top := MIDDLE + height / 2.0
	Geometry.box(self, Vector3(0, MIDDLE, -0.1), Vector3(WIDTH + 0.12, height + 0.1, 0.18), body)
	Geometry.box(self, Vector3(0, MIDDLE, -0.012), Vector3(WIDTH, height, 0.016), plate)
	for x: float in [-1.0, 1.0]:  # side rails and their bolts
		Geometry.box(self, Vector3(x * (WIDTH / 2.0 + 0.045), MIDDLE, 0.0), Vector3(0.04, height + 0.06, 0.05), black)
		for k in 6:
			Geometry.box(self, Vector3(x * (WIDTH / 2.0 + 0.045), MIDDLE - height / 2.0 + 0.07 + k * (height - 0.14) / 5.0, 0.03), Vector3(0.016, 0.016, 0.01), _mark)
	# Header: a stencil, a few indicator lamps.
	Geometry.box(self, Vector3(0, top - 0.065, 0.0), Vector3(WIDTH - 0.06, 0.1, 0.012), black)
	_label("BLOOPS", Vector3(-WIDTH / 2.0 + 0.07, top - 0.065, 0.012), 0.05, Color(0.63, 0.73, 0.75), HORIZONTAL_ALIGNMENT_LEFT)
	for k in 7:
		_lamps.append(Geometry.box(self, Vector3(WIDTH / 2.0 - 0.09 - k * 0.045, top - 0.065, 0.012), Vector3(0.022, 0.022, 0.012), _amber if k % 3 == 0 else _lit))
	for i in ids.size():
		_row(ids[i], top - 0.165 - i * ROW, black, brass)
	# Vent slats and a conduit under it, down to the floor.
	var foot := MIDDLE - height / 2.0
	for k in 4:
		Geometry.box(self, Vector3(0, foot + 0.022 + k * 0.018, 0.002), Vector3(WIDTH * 0.6, 0.008, 0.012), black)
	for x: float in [-0.4, 0.36, 0.43]:
		Geometry.box(self, Vector3(x, (foot - 0.05) / 2.0, -0.06), Vector3(0.035, foot - 0.05, 0.035), brass if x < 0 else black)
	refresh()


func _label(text: String, at: Vector3, size: float, colour: Color, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label3D:
	var label := Label3D.new()
	Sign.style(label, size, colour)
	label.text = text
	label.horizontal_alignment = align
	label.position = at
	add_child(label)
	return label


func _row(id: String, y: float, black: Material, brass: Material) -> void:
	var strip := Geometry.box(self, Vector3(0, y, 0.0), Vector3(WIDTH - 0.06, ROW - 0.014, 0.012), black)
	var spec: Array = Jellyfish.PARAMS.get(id, [])
	var title: String = NAMES.get(id, str(spec[0]).to_upper() if spec else id.to_upper())
	# The knob (or push button) the hand would go to.
	var knob := Vector3(-WIDTH / 2.0 + 0.075, y, 0.022)
	var turned := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.022
	disc.bottom_radius = 0.027
	disc.height = 0.028
	disc.radial_segments = 14
	turned.mesh = disc
	turned.material_override = _knob if spec else brass
	turned.position = knob
	turned.rotation.x = PI / 2.0
	add_child(turned)
	var pointer := Geometry.box(self, knob + Vector3(0, 0.012, 0.017), Vector3(0.006, 0.022, 0.004), _mark)
	_label(title, Vector3(-WIDTH / 2.0 + 0.135, y, 0.012), 0.034, Color(0.63, 0.73, 0.75), HORIZONTAL_ALIGNMENT_LEFT)
	var value := _label("", Vector3(WIDTH / 2.0 - 0.07, y, 0.012), 0.036, Color(1.0, 0.72, 0.3), HORIZONTAL_ALIGNMENT_RIGHT)
	var segments: Array = []
	if spec:
		for k in SEGMENTS:
			segments.append(Geometry.box(self, Vector3(-0.1 + k * 0.033, y, 0.01), Vector3(0.022, 0.032, 0.006), _off))
	var control := Control_.new()
	control.name = "Row_" + id
	control.position = Vector3(0, y, 0.03)
	var press: Callable
	var second := Callable()
	var words: Callable
	match id:
		"mode":
			press = func() -> bool:
				swarm.set_mode(swarm.mode + 1)
				return true
			words = func() -> Array: return ["Orders: send them %s" % Jellyfish.MODES[(swarm.mode + 1) % Jellyfish.MODES.size()], ""]
		"reset":
			press = func() -> bool:
				swarm.reset()
				return true
			words = func() -> Array: return ["Reset the bloop settings", ""]
		_:
			press = func() -> bool: return swarm.nudge(id, 1)
			second = func() -> bool: return swarm.nudge(id, -1)
			words = func() -> Array: return ["Turn up %s (%s)" % [title.to_lower(), _show(id)], "Turn down %s" % title.to_lower()]
	control.configure(Vector3(WIDTH - 0.06, ROW - 0.006, 0.05), strip, press, second, words)
	control.interacted.connect(refresh)
	add_child(control)
	rows[id] = {"control": control, "value": value, "segments": segments, "knob": pointer, "at": knob}


func _show(id: String) -> String:
	var v: float = swarm.params[id]
	return str(roundi(v)) if id == "count" else "%.2f" % v


func refresh() -> void:
	for id: String in rows:
		var row: Dictionary = rows[id]
		if id == "mode":
			row.value.text = Jellyfish.MODES[swarm.mode].to_upper()
		elif id != "reset":
			row.value.text = _show(id)
			var spec: Array = Jellyfish.PARAMS[id]
			var share: float = clampf((swarm.params[id] - spec[2]) / (spec[3] - spec[2]), 0.0, 1.0)
			var lit := maxi(1, roundi(share * SEGMENTS))
			for k in row.segments.size():
				row.segments[k].material_override = _lit if k < lit else _off
			# The knob's mark swings with the setting.
			var angle := lerpf(2.3, -2.3, share)
			row.knob.position = row.at + Vector3(-sin(angle) * 0.012, cos(angle) * 0.012, 0.017)
			row.knob.rotation.z = angle
		row.control.refresh()


func _process(delta: float) -> void:
	_clock += delta
	for k in _lamps.size():
		_lamps[k].visible = fmod(_clock * (0.6 + k * 0.17) + k * 0.37, 1.0) < 0.7
