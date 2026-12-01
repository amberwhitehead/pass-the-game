extends MiniGame
## The Count of Days. Walk round the stone court, step the calendar with the 1, 13 and 20
## day stones, and pull the rain lever on the day each maize plot waits for. The plots
## can be watered in any order; all three harvested wins. HELP shows what the stones do and which to press (calendar_math.gd).
##
## Controls match the other tables: A/D or the stick walks round; interact presses.

const Math := preload("res://minigames/calendar/calendar_math.gd")
const Machine := preload("res://minigames/calendar/calendar_machine.gd")
const PadLabels := preload("res://autoload/pad_labels.gd")
## Control -> where it stands round the court (PI/2 is the near side).
const ANGLES := {"day": 2.2, "thirteen": 1.83, "twenty": 1.31, "rain": 0.9, "help": 2.85}
const NAMES := {"day": "1 day stone", "thirteen": "13 day stone", "twenty": "20 day stone", "rain": "rain lever", "help": "Help stone"}
const CAM_R := 5.3
const CAM_H := 4.3
const ORBIT_SPEED := 1.1
const FOCUS_ARC := 0.19
const FINALE := 2.8

var day := 0
var plot := 0              ## How many plots are grown; PLOTS.size() when all are.
var grown: Array[bool] = [false, false, false]
var help_on := false
var _theta := PI / 2.0
var _focus := ""
var _solved := false
var _finale := 0.0
var _notice := ""
var _notice_time := 0.0
var _machine: Node3D
var _camera: Camera3D
var _marker: MeshInstance3D
var _hud: Control
var _time := 0.0


func _ready() -> void:
	use_touch_controls = true
	_build_world()
	var hud := preload("res://ui/puzzle_hud.gd").new()
	add_child(hud)
	hud.setup("05", "The Count of Days", "Rain each maize plot on its own day. HELP shows how.")
	(hud.values.get_parent().get_parent() as Control).size.x = 400
	_hud = hud
	super()
	day = posmod(int(resume_state.get("day", 0)), Math.CYCLE)
	if resume_state.has("grown"):
		for i in mini(Math.PLOTS.size(), (resume_state.grown as Array).size()):
			grown[i] = bool(resume_state.grown[i])
	else:  # Saved when they were watered in order: that many, from the first.
		for i in clampi(int(resume_state.get("plot", 0)), 0, Math.PLOTS.size() - 1):
			grown[i] = true
	plot = grown.count(true)
	help_on = bool(resume_state.get("help", false))
	_machine.show_day(day, true)
	for i in Math.PLOTS.size():
		if grown[i]:
			_machine.grow(i, false, true)
	_update_camera()
	_refresh()


func save_state() -> Dictionary:
	if _solved:
		return {}
	return {"day": day, "grown": grown.duplicate(), "help": help_on}


func _build_world() -> void:
	var container := SubViewportContainer.new()
	container.stretch = true
	container.set_anchors_preset(Control.PRESET_FULL_RECT)
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(container)
	var view := SubViewport.new()
	view.own_world_3d = true
	view.handle_input_locally = false
	view.size = Vector2i(1280, 720)
	container.add_child(view)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.015, 0.045, 0.04)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.62, 0.55)
	env.ambient_light_energy = 0.7
	var world := WorldEnvironment.new()
	world.environment = env
	view.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, 28, 0)
	sun.light_color = Color(1.0, 0.92, 0.76)
	sun.light_energy = 0.95
	view.add_child(sun)
	_machine = Machine.new()
	view.add_child(_machine)
	_machine.build(ANGLES)
	_camera = Camera3D.new()
	_camera.fov = 50
	view.add_child(_camera)
	_marker = MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.17
	cone.bottom_radius = 0.0
	cone.height = 0.3
	_marker.mesh = cone
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.4, 1.0, 0.85, 0.8)
	mat.emission_enabled = true
	mat.emission = Color(0.3, 0.95, 0.8)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.no_depth_test = true
	_marker.material_override = mat
	view.add_child(_marker)


func _process(delta: float) -> void:
	if Sound.settings_open:
		return
	_time += delta
	_notice_time = maxf(0.0, _notice_time - delta)
	if _finale > 0.0:
		_finale -= delta
		if _finale <= 0.0:
			finish({"won": true})
	var steer := clampf(Input.get_axis("move_left", "move_right") + Input.get_axis("strafe_left", "strafe_right"), -1.0, 1.0)
	_theta -= steer * ORBIT_SPEED * delta
	_update_camera()
	_refresh()


func _update_camera() -> void:
	_focus = ""
	var best := FOCUS_ARC
	for id: String in ANGLES:
		var off := absf(angle_difference(_theta, ANGLES[id]))
		if off < best:
			best = off
			_focus = id
	_camera.position = Vector3(cos(_theta) * CAM_R, CAM_H, sin(_theta) * CAM_R)
	_camera.look_at(Vector3(0, -0.1, 0.1), Vector3.UP)


func _unhandled_input(event: InputEvent) -> void:
	if Sound.settings_open:
		return
	super(event)
	if _done or _solved:
		return
	var pressed := event.is_action_pressed("interact")
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		pressed = true
	if not pressed:
		return
	get_viewport().set_input_as_handled()
	if _focus == "":
		Sound.play("unavailable", self)
		_say("Walk round to a stone first.")
		return
	use(_focus)


func use(id: String) -> void:
	_machine.press(id)
	if id == "help":
		help_on = not help_on
		_notice_time = 0.0
		Sound.play("dial_grab", self)
	elif id == "rain":
		_rain()
	else:
		day = posmod(day + int(Math.STONES[id]), Math.CYCLE)
		_machine.show_day(day)
		_notice_time = 0.0
		Sound.play("dial_snap", self)
	_refresh()


func _rain() -> void:
	if plot >= Math.PLOTS.size():
		return
	var thirsty := Math.PLOTS.find(day)
	if thirsty >= 0 and grown[thirsty]:
		Sound.play("unavailable", self)
		_say("That plot is already watered. Still waiting: %s." % _waiting())
		return
	if thirsty < 0:
		Sound.play("unavailable", self)
		_say("No rain on %s. The maize waits for %s." % [Math.label(day), _waiting()])
		return
	_machine.grow(thirsty)
	grown[thirsty] = true
	plot += 1
	Sound.play("confirm", self)
	Sound.play("reward_rise", self)
	if plot >= Math.PLOTS.size():
		_solved = true
		_finale = FINALE
		_say("Three harvests. The count is kept.")
	else:
		_say("The maize rises. Still waiting: %s." % _waiting())


## The days of the plots not yet watered, as words.
func _waiting() -> String:
	var days: Array = []
	for i in Math.PLOTS.size():
		if not grown[i]:
			days.append(Math.label(Math.PLOTS[i]))
	return ", ".join(days)


## The unwatered plot the fewest presses away (the one the cheat sheet works towards).
func _nearest() -> int:
	var best := -1
	var cost := 9999
	for i in Math.PLOTS.size():
		if grown[i]:
			continue
		var plan := Math.plan(day, Math.PLOTS[i])
		var presses: int = plan.day + plan.thirteen + plan.twenty
		if presses < cost:
			cost = presses
			best = i
	return best


func _say(text: String) -> void:
	_notice = text
	_notice_time = 4.0


## Which stone the cheat sheet would press now.
func next_stone() -> String:
	if plot >= Math.PLOTS.size():
		return ""
	var plan := Math.plan(day, Math.PLOTS[_nearest()])
	for id: String in ["twenty", "thirteen", "day"]:
		if plan[id] > 0:
			return id
	return "rain"


func _sheet() -> String:
	if plot >= Math.PLOTS.size():
		return "All three plots are grown."
	var target: int = Math.PLOTS[_nearest()]
	var plan := Math.plan(day, target)
	var steps: Array = []
	for id: String in ["twenty", "thirteen", "day"]:
		if plan[id] > 0:
			steps.append("%s ×%d" % [NAMES[id], plan[id]])
	return "\n".join(["Any plot first. Waiting: %s." % _waiting(),
		"Nearest: %s." % Math.label(target),
		"The wheels read %s." % Math.label(day),
		"1 day turns both wheels one step.",
		"13 days keeps the number, turns the name.",
		"20 days keeps the name, turns the number.",
		"Then pull the rain lever.",
		"One way: %s" % (", ".join(steps) if steps else "pull the rain lever now"),
		"Press HELP again to hide this."])


func _refresh() -> void:
	if _hud == null:
		return
	(_hud.values.get_parent() as Control).visible = true
	var next := next_stone()
	_hud.values.text = _sheet() if help_on else "Today: %s\n%d of %d plots grown. Waiting: %s" % [Math.label(day),
		plot, Math.PLOTS.size(), _waiting() if plot < Math.PLOTS.size() else "none"]
	var hint := "{steer} walk round the court"
	if _notice_time > 0.0:
		hint = _notice
	elif _focus != "":
		hint = "{interact} %s %s     {steer} walk round" % ["pull the" if _focus == "rain" else "press the", NAMES[_focus]]
	_hud.set_hint(hint)
	_marker.visible = help_on and next != "" and not _solved
	if _marker.visible:
		var at: Vector3 = (_machine.controls[next] as Node3D).position
		_marker.position = at + Vector3.UP * (1.0 + sin(_time * 4.0) * 0.06)


func _back_leaves() -> bool:
	return _solved
