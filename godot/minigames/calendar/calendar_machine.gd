extends Node3D
## The Count of Days as an object: a stone court with two great meshing wheels (13
## numbers in bar-and-dot, 20 day signs), three stones to step the days, a rain lever,
## a help stone, and three maize plots that grow when their day is rained on.

const Math := preload("res://minigames/calendar/calendar_math.gd")
const Shapes := preload("res://scenes/escape/hall_atrium_mesh.gd")

const TOP := 0.0                 ## The court's surface.
const NUMBER_AT := Vector3(-1.07, 0.06, -0.55)
const SIGN_AT := Vector3(0.78, 0.06, -0.55)
const NUMBER_R := 0.62
const SIGN_R := 1.12
const CONTROL_R := 2.45
const TINTS := [Color(0.72, 0.22, 0.14), Color(0.16, 0.42, 0.62), Color(0.18, 0.5, 0.32), Color(0.78, 0.55, 0.16)]

var controls: Dictionary = {}    ## id -> Node3D
var _number_wheel: Node3D
var _sign_wheel: Node3D
var _plants: Array = []          ## Per plot {plant, tag, rain}
var _lever: Node3D
var today: Label3D            ## The day at the reading mark, large.
var _number_angle := 0.0
var _sign_angle := 0.0
var _number_goal := 0.0
var _sign_goal := 0.0
var _rain_time := 0.0
var _rain_plot := -1


func build(angles: Dictionary) -> void:
	var stone := _flat(Color(0.52, 0.44, 0.31))
	var pale := _flat(Color(0.74, 0.66, 0.49))
	var dark := _flat(Color(0.27, 0.22, 0.16))
	var jade := _flat(Color(0.2, 0.55, 0.38), 0.15)
	_can(Vector3(0, -0.32, 0), 3.15, 0.6, dark, self, 8)
	_can(Vector3(0, -0.04, 0), 2.95, 0.08, stone, self, 8)
	for k in 28:  # a stepped fret round the rim
		var a := TAU * k / 28.0
		var at := Vector3(cos(a) * 2.82, 0.035, sin(a) * 2.82)
		_box(at, Vector3(0.14, 0.07, 0.3), pale if k % 2 else jade, self).rotation.y = -a
	_number_wheel = _wheel(NUMBER_AT, NUMBER_R, 13, stone, pale, dark)
	_sign_wheel = _wheel(SIGN_AT, SIGN_R, 20, stone, pale, dark)
	for k in 13:
		_numeral(_number_wheel, k)
	for k in 20:
		_glyph(_sign_wheel, k)
	# The reading mark where the two wheels meet.
	var mid := Vector3((NUMBER_AT.x + NUMBER_R + SIGN_AT.x - SIGN_R) / 2.0, 0.28, NUMBER_AT.z)
	for z: float in [-0.2, 0.2]:
		_box(mid + Vector3(0, -0.06, z), Vector3(0.62, 0.035, 0.035), _flat(Color(0.9, 0.7, 0.2), 0.6), self)
	today = Label3D.new()
	today.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	today.font_size = 64
	today.pixel_size = 0.0058
	today.outline_size = 14
	today.modulate = Color(1.0, 0.88, 0.45)
	today.position = mid + Vector3(0, 0.72, 0)
	today.no_depth_test = true
	today.render_priority = 5
	add_child(today)
	for id: String in angles:
		controls[id] = _control(id, angles[id], stone, pale, dark, jade)
	for i in Math.PLOTS.size():
		_plot(i, Vector3(-1.2 + i * 1.2, 0.0, 0.85), dark)


func _flat(colour: Color, glow := 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colour
	mat.roughness = 0.82
	if glow > 0.0:
		mat.emission_enabled = true
		mat.emission = colour
		mat.emission_energy_multiplier = glow
	return mat


func _box(at: Vector3, size: Vector3, mat: Material, parent: Node3D) -> MeshInstance3D:
	var view := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	view.mesh = mesh
	view.material_override = mat
	view.position = at
	parent.add_child(view)
	return view


func _can(at: Vector3, radius: float, height: float, mat: Material, parent: Node3D, sides := 28) -> MeshInstance3D:
	var view := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = 0
	view.mesh = mesh
	view.material_override = mat
	view.position = at
	parent.add_child(view)
	return view


func _text(parent: Node3D, words: String, at: Vector3, size: float, colour: Color) -> Label3D:
	var label := Label3D.new()
	label.text = words
	label.font_size = 48
	label.pixel_size = size / 48.0
	label.modulate = colour
	label.outline_size = 8
	label.position = at
	label.rotation.x = -PI / 2.0
	parent.add_child(label)
	return label


func _wheel(at: Vector3, radius: float, teeth: int, stone: Material, pale: Material, dark: Material) -> Node3D:
	var wheel := Node3D.new()
	wheel.position = at
	add_child(wheel)
	_can(Vector3(0, 0, 0), radius, 0.12, stone, wheel, 48)
	_can(Vector3(0, 0.07, 0), radius * 0.45, 0.05, pale, wheel, 32)
	_can(Vector3(0, 0.11, 0), radius * 0.14, 0.08, dark, wheel, 8)
	for k in teeth:
		var a := TAU * (k + 0.5) / teeth
		_box(Vector3(cos(a) * (radius + 0.045), 0, sin(a) * (radius + 0.045)), Vector3(0.11, 0.1, TAU * radius / teeth * 0.42), pale, wheel).rotation.y = -a
	return wheel


## Number k+1 in bars and dots, standing at its place round the wheel.
func _numeral(wheel: Node3D, k: int) -> void:
	var holder := Node3D.new()
	var a := TAU * k / 13.0
	holder.position = Vector3(cos(a) * NUMBER_R * 0.72, 0.075, sin(a) * NUMBER_R * 0.72)
	holder.rotation.y = -a - PI / 2.0
	wheel.add_child(holder)
	var ink := _flat(Color(0.08, 0.05, 0.03))
	var value := k + 1
	var rows := value / 5 + (1 if value % 5 else 0)
	var z := (rows - 1) * 0.022
	for bar in value / 5:
		_box(Vector3(0, 0, z), Vector3(0.14, 0.02, 0.028), ink, holder)
		z -= 0.044
	for dot in value % 5:
		_can(Vector3((dot - (value % 5 - 1) / 2.0) * 0.042, 0, z), 0.017, 0.02, ink, holder, 8)


func _glyph(wheel: Node3D, k: int) -> void:
	var holder := Node3D.new()
	var a := TAU * k / 20.0
	holder.position = Vector3(cos(a) * SIGN_R * 0.76, 0.075, sin(a) * SIGN_R * 0.76)
	holder.rotation.y = -a - PI / 2.0
	wheel.add_child(holder)
	var tint := _flat(TINTS[k % 4], 0.1)
	_can(Vector3.ZERO, 0.12, 0.02, tint, holder, 12)
	_can(Vector3(0, 0.015, 0), 0.088, 0.012, _flat(Color(0.86, 0.79, 0.6)), holder, 12)
	var ink := _flat(Color(0.08, 0.05, 0.03))
	# Five simple motifs in turn; the name beneath is what to go by.
	match k % 5:
		0:
			for x: float in [-0.03, 0.03]:
				_can(Vector3(x, 0.025, -0.008), 0.018, 0.012, ink, holder, 8)
			_box(Vector3(0, 0.025, 0.032), Vector3(0.085, 0.012, 0.014), ink, holder)
		1:
			_box(Vector3(0, 0.025, -0.028), Vector3(0.09, 0.012, 0.022), ink, holder)
			_box(Vector3(0, 0.025, 0.01), Vector3(0.022, 0.012, 0.06), ink, holder)
		2:
			for z: float in [-0.03, 0.0, 0.03]:
				_box(Vector3(0, 0.025, z), Vector3(0.1 - absf(z), 0.012, 0.014), ink, holder)
		3:
			_box(Vector3(0, 0.025, 0), Vector3(0.05, 0.012, 0.05), ink, holder).rotation.y = PI / 4.0
			_can(Vector3(0, 0.032, 0), 0.012, 0.012, tint, holder, 8)
		4:
			for x: float in [-0.03, 0.0, 0.03]:
				_box(Vector3(x, 0.025, 0), Vector3(0.015, 0.012, 0.075), ink, holder).rotation.y = 0.35
	_text(holder, Math.NAMES[k], Vector3(0, 0.03, 0.155), 0.055, Color(1.0, 0.96, 0.84))


## A raised stone on the rim: press it. The rain one is a lever.
func _control(id: String, angle: float, stone: Material, pale: Material, dark: Material, jade: Material) -> Node3D:
	var root := Node3D.new()
	root.name = id
	root.position = Vector3(cos(angle) * CONTROL_R, 0.0, sin(angle) * CONTROL_R)
	root.rotation.y = PI / 2.0 - angle
	add_child(root)
	_can(Vector3(0, 0.05, 0), 0.3, 0.1, dark, root, 8)
	var words: String = {"day": "1 DAY", "thirteen": "13 DAYS", "twenty": "20 DAYS", "rain": "RAIN", "help": "HELP"}[id]
	if id == "rain":
		_lever = Node3D.new()
		_lever.position = Vector3(0, 0.1, 0)
		root.add_child(_lever)
		_box(Vector3(0, 0.25, 0), Vector3(0.09, 0.5, 0.09), stone, _lever)
		_can(Vector3(0, 0.55, 0), 0.11, 0.16, jade, _lever, 10)
	else:
		var key := _can(Vector3(0, 0.17, 0), 0.22 if id != "help" else 0.18, 0.14, jade if id == "help" else pale, root, 8)
		key.name = "Key"
		var dots: int = {"day": 1, "thirteen": 2, "twenty": 3}.get(id, 0)
		for i in dots:
			_can(Vector3((i - (dots - 1) / 2.0) * 0.1, 0.255, 0), 0.035, 0.03, dark, root, 10)
	_text(root, words, Vector3(0, 0.11, 0.42), 0.13, Color(1.0, 0.93, 0.72))
	return root


## A maize plot with a stela saying which day it waits for.
func _plot(i: int, at: Vector3, dark: Material) -> void:
	var soil := _flat(Color(0.2, 0.12, 0.07))
	_can(at + Vector3(0, 0.04, 0), 0.4, 0.08, soil, self, 10)
	var plant := Node3D.new()
	plant.position = at + Vector3(0, 0.08, 0)
	add_child(plant)
	var green := _flat(Color(0.28, 0.55, 0.16), 0.08)
	var cob := _flat(Color(0.96, 0.76, 0.2), 0.25)
	for stalk: Vector3 in [Vector3(-0.13, 0, 0.03), Vector3(0.12, 0, -0.08), Vector3(0.05, 0, 0.14)]:
		_can(stalk + Vector3(0, 0.34, 0), 0.025, 0.68, green, plant, 6)
		for k in 4:
			var leaf := _box(stalk + Vector3(0, 0.16 + k * 0.13, 0), Vector3(0.34, 0.012, 0.065), green, plant)
			leaf.rotation = Vector3(0, k * 1.9 + stalk.x * 9.0, 0.45)
		_can(stalk + Vector3(0.04, 0.48, 0), 0.04, 0.16, cob, plant, 8)
	plant.scale = Vector3.ONE * 0.16
	var stela := at + Vector3(0, 0.0, 0.56)
	_box(stela + Vector3(0, 0.07, 0), Vector3(0.78, 0.14, 0.16), dark, self)
	var tag := _text(self, Math.label(Math.PLOTS[i]), stela + Vector3(0, 0.155, 0), 0.12, Color(1.0, 0.9, 0.6))
	var rain := Node3D.new()
	rain.position = at
	add_child(rain)
	var water := _flat(Color(0.35, 0.75, 1.0), 0.8)
	for k in 26:
		var drop := _box(Vector3(cos(k * 2.4) * 0.3 * sqrt(k / 26.0), 0.4 + fmod(k * 0.17, 0.9), sin(k * 2.4) * 0.3 * sqrt(k / 26.0)),
			Vector3(0.012, 0.09, 0.012), water, rain)
		drop.set_meta("from", drop.position.y)
	rain.visible = false
	_plants.append({"plant": plant, "tag": tag, "rain": rain})


## Turns the wheels so `day` sits at the reading mark; `snap` skips the motion.
func show_day(day: int, snap := false) -> void:
	today.text = Math.label(day)
	# The number wheel reads on its east side (angle 0), the sign wheel on its west (PI).
	var number_goal := TAU * posmod(day, 13) / 13.0
	var sign_goal := TAU * posmod(day, 20) / 20.0 - PI
	# Always turn forward.
	_number_goal = _number_angle + fposmod(number_goal - _number_angle, TAU)
	_sign_goal = _sign_angle + fposmod(sign_goal - _sign_angle, TAU)
	if snap:
		_number_angle = number_goal
		_number_goal = number_goal
		_sign_angle = sign_goal
		_sign_goal = sign_goal
		_apply()


func grown(i: int) -> float:
	return (_plants[i].plant as Node3D).scale.y


## Plot `i`'s maize: 0 a sprout, 1 grown. `water` shows the shower that does it.
func grow(i: int, water := true, snap := false) -> void:
	var entry: Dictionary = _plants[i]
	(entry.tag as Label3D).modulate = Color(0.55, 1.0, 0.55)
	if snap:
		(entry.plant as Node3D).scale = Vector3.ONE
		return
	if water:
		_rain_plot = i
		_rain_time = 1.8
		(entry.rain as Node3D).visible = true
	create_tween().tween_property(entry.plant, "scale", Vector3.ONE, 1.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func press(id: String) -> void:
	var root: Node3D = controls[id]
	var tween := create_tween()
	if id == "rain":
		tween.tween_property(_lever, "rotation:x", -0.7, 0.15)
		tween.tween_property(_lever, "rotation:x", 0.0, 0.35)
	else:
		var key: Node3D = root.get_node("Key")
		tween.tween_property(key, "position:y", 0.11, 0.08)
		tween.tween_property(key, "position:y", 0.17, 0.12)


func _apply() -> void:
	_number_wheel.rotation.y = _number_angle
	_sign_wheel.rotation.y = _sign_angle


func _process(delta: float) -> void:
	_number_angle = move_toward(_number_angle, _number_goal, delta * 5.0)
	_sign_angle = move_toward(_sign_angle, _sign_goal, delta * 5.0)
	_apply()
	if _rain_time > 0.0:
		_rain_time -= delta
		var rain: Node3D = _plants[_rain_plot].rain
		for drop: Node3D in rain.get_children():
			drop.position.y -= delta * 1.9
			if drop.position.y < 0.1:
				drop.position.y += 1.1
		rain.visible = _rain_time > 0.0
