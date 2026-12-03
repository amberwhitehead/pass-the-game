extends MiniGame
## The Pea Studbook (room 07). Brother Tansy wants three specimens. Each bed holds
## four peas; choose two parents and breed, inspect the four children, and present a
## pea that matches the card. The pod is not random: it holds all four Punnett corners.
##
## Controls: left/right chooses a pea or one of the three brass actions; up/down moves
## between the peas and the actions; the main button selects/deselects a parent or
## performs the focused action. The mouse can pick peas and actions directly.

const Model := preload("res://minigames/peas/pea_model.gd")
const World := preload("res://minigames/peas/pea_world.gd")

const REPEAT_DELAY := 0.28
const REPEAT_FAST := 0.08
const NOTICE_TIME := 4.2
const WIN_TIME := 2.2

var model: RefCounted
var world: Node3D
var view: SubViewport
var container: SubViewportContainer
var band := "peas"
var pea_focus := 0
var action := 0
var phase := "play"

var _hud: Control
var _notice := ""
var _notice_time := 0.0
var _phase_time := 0.0
var _held := Vector2i.ZERO
var _repeat := 0.0


func _ready() -> void:
	use_touch_controls = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	var backdrop := ColorRect.new()
	backdrop.color = Color("060d0b")
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)

	container = SubViewportContainer.new()
	container.stretch = true
	container.anchor_left = 0.47
	container.anchor_right = 1.0
	container.anchor_top = 0.0
	container.anchor_bottom = 1.0
	container.offset_left = 0.0
	container.offset_top = 12.0
	container.offset_right = 0.0
	container.offset_bottom = -84.0
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(container)
	container.resized.connect(_fit_view)
	view = SubViewport.new()
	view.own_world_3d = true
	view.handle_input_locally = false
	view.size = Vector2i(720, 720)
	container.add_child(view)
	_fit_view.call_deferred()
	world = World.new()
	view.add_child(world)

	model = Model.new()
	if not resume_state.is_empty():
		model.load_state(resume_state)
		band = str(resume_state.get("band", "peas"))
		action = clampi(int(resume_state.get("action", 0)), 0, 2)
		pea_focus = clampi(int(resume_state.get("focus", 0)), 0, 3)
	model.focus = pea_focus
	world.refresh(model)
	world.set_focus(model, band, _stop_index())

	var hud := preload("res://ui/puzzle_hud.gd").new()
	add_child(hud)
	hud.setup("07", "The Pea Studbook",
		"Brother Tansy wants three specimens. Pick two parents and breed; the pod always shows all four corners. Present a pea that matches the card.")
	_hud = hud
	super()
	_say("Three specimens, child. The card names the first; read the alleles and choose two parents. The eyes watch the rabbits; the spikes settle the argument.")
	_refresh()


func save_state() -> Dictionary:
	if phase == "won":
		return {}
	model.focus = pea_focus
	var state: Dictionary = model.save_state()
	state["band"] = band
	state["action"] = action
	return state


func _process(delta: float) -> void:
	if Sound.settings_open:
		return
	_notice_time = maxf(0.0, _notice_time - delta)
	_move_focus(delta)
	if phase == "won":
		_phase_time += delta
		if _phase_time >= WIN_TIME:
			finish({"won": true})
			return
	_refresh()


func _notification(what: int) -> void:
	if view == null:
		return
	if what == NOTIFICATION_DISABLED:
		view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	elif what == NOTIFICATION_ENABLED:
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS


func _move_focus(delta: float) -> void:
	if phase != "play":
		return
	var x := Input.get_axis("move_left", "move_right") + Input.get_axis("strafe_left", "strafe_right")
	var y := Input.get_axis("move_up", "move_down")
	var step := Vector2i.ZERO
	if absf(x) > 0.5 or absf(y) > 0.5:
		if absf(x) >= absf(y):
			step = Vector2i(int(signf(x)), 0)
		else:
			step = Vector2i(0, int(signf(y)))
	if step == Vector2i.ZERO:
		_held = Vector2i.ZERO
		_repeat = 0.0
		return
	if step != _held:
		_held = step
		_repeat = REPEAT_DELAY
		_shift(step.x, step.y)
		return
	_repeat -= delta
	if _repeat <= 0.0:
		_repeat = REPEAT_FAST
		_shift(step.x, step.y)


func _shift(dx: int, dy: int) -> void:
	if band == "peas":
		if dx != 0:
			pea_focus = posmod(pea_focus + dx, 4)
		elif dy < 0:
			band = "actions"
			action = 0
	else:
		if dx != 0:
			action = posmod(action + dx, 3)
		elif dy > 0:
			band = "peas"
	model.focus = pea_focus
	world.set_focus(model, band, _stop_index())
	_refresh()


func _stop_index() -> int:
	return pea_focus if band == "peas" else action


func _unhandled_input(event: InputEvent) -> void:
	if Sound.settings_open:
		return
	super(event)
	if _done:
		return
	if event is InputEventMouseMotion:
		var at := _stop_at(event.position)
		if not at.is_empty() and _matches_focus(at):
			return
		if not at.is_empty():
			band = "peas" if str(at.get("kind", "")) == "pea" else "actions"
			pea_focus = int(at.get("index", 0)) if band == "peas" else pea_focus
			action = int(at.get("index", 0)) if band == "actions" else action
			model.focus = pea_focus
			world.set_focus(model, band, _stop_index())
			_refresh()
		return
	var clicked := false
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		clicked = true
	elif event is InputEventScreenTouch and event.pressed and event.device != -1:
		clicked = true
	if clicked:
		var at := _stop_at(event.position)
		if not at.is_empty():
			band = "peas" if str(at.get("kind", "")) == "pea" else "actions"
			if band == "peas":
				pea_focus = int(at.get("index", 0))
			else:
				action = int(at.get("index", 0))
			model.focus = pea_focus
			world.set_focus(model, band, _stop_index())
			_activate()
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("interact") and not event.is_echo():
		get_viewport().set_input_as_handled()
		_activate()


func _activate() -> void:
	if phase != "play":
		return
	model.focus = pea_focus
	if band == "peas":
		model.toggle_parent(pea_focus)
		Sound.play("confirm", self)
		world.refresh(model)
		world.set_focus(model, band, _stop_index())
		return
	match action:
		0:
			if model.breed():
				Sound.play("card_shuffle", self)
				_say("The pod holds every corner of the square. Read them, child.")
				pea_focus = model.focus
				world.refresh(model)
				world.set_focus(model, band, _stop_index())
			else:
				_unavailable("Two parents, child. Choose two different peas.")
		1:
			var g: int = int(model.population[clampi(pea_focus, 0, model.population.size() - 1)])
			if not model.matches(g):
				Sound.play("unavailable", self)
				_say("Not this one. " + model.missing_of(g))
			elif model.present():
				if model.finished:
					phase = "won"
					_phase_time = 0.0
					Sound.play("victory", self)
					_say("Three specimens! The studbook is complete; the garden is yours.")
				else:
					Sound.play("confirm", self)
					_say("Into the ledger with it. Here is the next card.")
					pea_focus = model.focus
					world.refresh(model)
					world.set_focus(model, band, _stop_index())
		2:
			model.fresh()
			Sound.play("switch", self)
			_say("Fresh stock from the seed bank. Begin again.")
			pea_focus = model.focus
			world.refresh(model)
			world.set_focus(model, band, _stop_index())


func _matches_focus(at: Dictionary) -> bool:
	return (str(at.get("kind", "")) == "pea" and band == "peas" and int(at.get("index", -1)) == pea_focus) \
		or (str(at.get("kind", "")) == "action" and band == "actions" and int(at.get("index", -1)) == action)


func _stop_at(screen_position: Vector2) -> Dictionary:
	if container == null or container.size.x <= 0.0 or container.size.y <= 0.0:
		return {}
	return world.nearest_stop(screen_position - container.position, 52.0)


func _fit_view() -> void:
	if container == null or view == null:
		return
	var wanted := Vector2i(maxi(int(container.size.x), 320), maxi(int(container.size.y), 320))
	if view.size != wanted:
		view.size = wanted


func _unavailable(why: String) -> void:
	Sound.play("unavailable", self)
	_say(why)


func _say(text: String) -> void:
	_notice = text
	_notice_time = NOTICE_TIME


func _refresh() -> void:
	if _hud == null or world == null:
		return
	var bed: Dictionary = model.current_bed()
	var focused: int = int(model.population[clampi(pea_focus, 0, model.population.size() - 1)])
	var lines: Array[String] = []
	lines.append("SPECIMEN %d OF 3  ·  %s" % [model.bed + 1, str(bed.name).to_upper()])
	lines.append("Needs: %s" % Model.need_text(bed.need))
	lines.append("Pea %d: %s" % [pea_focus + 1, Model.geno(focused)])
	lines.append(Model.describe(focused))
	if model.parents.is_empty():
		lines.append("Parents: none")
	else:
		var names: Array[String] = []
		for i in model.parents.size():
			var index := int(model.parents[i])
			names.append("%s #%d %s" % ["A" if i == 0 else "B", index + 1, Model.geno(model.population[index])])
		lines.append("Parents: " + "  ·  ".join(names))
	var readout := "\n".join(lines)
	if _hud.values.text != readout:
		_hud.values.text = readout

	var hint := ""
	if _notice_time > 0.0:
		hint = _notice
	elif phase == "won":
		hint = "The studbook is complete."
	elif band == "peas":
		hint = "{interact} %s   {steer} pea   {reach} bench" % [
			"deselect parent" if pea_focus in model.parents else "select as parent"]
	else:
		match action:
			0:
				hint = "{interact} breed the pair"
			1:
				hint = "{interact} present this pea"
			2:
				hint = "{interact} take fresh stock"
		hint += "   {steer} choose   {reach} peas"
	_hud.set_hint(hint)


func _back_leaves() -> bool:
	return false
