extends MiniGame
## The Garden Engine (room 07), in 3D. A brass cage holds a vine grown by a local,
## deterministic automaton. Plant up to three seeds in the soil ring; every step grows
## the spiral one level and shows the next generation in white. Drop the ball into the
## golden seed heart at the centre of the floor; the rim cups are misses.
##
## Controls: the seed ring and the two controls (grow, drop) are picked with the mouse
## or stepped through with the stick/D-pad/arrows; the main button plants, grows or
## drops. Up/down moves between the soil and the controls, left/right chooses.
## The second action (R2 / Square / R) grows a generation from anywhere, and holding
## either it or the main button on GROW grows continuously.

const Model := preload("res://minigames/pachinko/pachinko_model.gd")
const World := preload("res://minigames/pachinko/pachinko_world.gd")

const REPEAT_DELAY := 0.30
const REPEAT_FAST := 0.08
const GROW_EVERY := 0.18
const NOTICE_TIME := 4.0
const WIN_TIME := 2.1
const MISS_TIME := 1.6

var model: RefCounted
var world: Node3D
var view: SubViewport
var container: SubViewportContainer
var phase := "set"                 ## set, drop, won, miss
var focus := {"kind": "seed", "slot": 2}

var _hud: Control
var _snapshot: Dictionary = {}
var _notice := ""
var _notice_time := 0.0
var _phase_time := 0.0
var _accum := 0.0
var _held := Vector2i.ZERO
var _repeat := 0.0
var _grow_hold := 0.0
var _bounce_sound := 0.0
var _last_bounces := 0


func _ready() -> void:
	use_touch_controls = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	var backdrop := ColorRect.new()
	backdrop.color = Color("050c0b")
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)

	container = SubViewportContainer.new()
	container.stretch = true
	# The cage lives to the right of the readout, above the hint footer.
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
	world.refresh(model)
	world.set_focus(focus.kind, focus.slot)

	var hud := preload("res://ui/puzzle_hud.gd").new()
	add_child(hud)
	hud.setup("07", "Mendel's Pea Garden",
		"Brother Gregor's trellis. Plant up to three peas in the soil ring; every step grows the vines. White buds show the next generation. Drop the pea into the golden mother pod.")
	_hud = hud
	super()
	_say("Brother Gregor's peas. Plant a pea in the soil; the white buds are what grows next.")
	_refresh()


func save_state() -> Dictionary:
	if phase == "won":
		return {}
	if phase != "set":
		return _snapshot.duplicate(true)
	return model.save_state()


func _process(delta: float) -> void:
	if Sound.settings_open:
		return
	_notice_time = maxf(0.0, _notice_time - delta)
	_move_focus(delta)
	_auto_grow(delta)
	_advance_run(delta)
	_phase_time += delta
	if phase == "won" and _phase_time >= WIN_TIME:
		finish({"won": true, "generation": model.steps})
		return
	if phase == "miss" and _phase_time >= MISS_TIME:
		_restore()
	_refresh()


func _notification(what: int) -> void:
	if view == null:
		return
	if what == NOTIFICATION_DISABLED:
		view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	elif what == NOTIFICATION_ENABLED:
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS


func _move_focus(delta: float) -> void:
	if phase != "set":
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
		_shift_focus(step.x, step.y)
		return
	_repeat -= delta
	if _repeat <= 0.0:
		_repeat = REPEAT_FAST
		_shift_focus(step.x, step.y)


## Left/right chooses in the current band; up/down moves between the soil and the
## two brass controls, so the vine and the lever are never far away.
func _shift_focus(dx: int, dy: int) -> void:
	if focus.kind == "seed":
		if dx != 0:
			focus = {"kind": "seed", "slot": posmod(int(focus.slot) + dx, Model.SLOTS)}
		elif dy < 0:
			focus = {"kind": "grow", "slot": 0}
	else:
		if dx != 0:
			focus = {"kind": "drop" if focus.kind == "grow" else "grow", "slot": 0}
		elif dy > 0:
			focus = {"kind": "seed", "slot": 2}
	world.set_focus(focus.kind, focus.slot)


func _auto_grow(delta: float) -> void:
	if phase != "set":
		_grow_hold = 0.0
		return
	var holding: bool = Input.is_action_pressed("secondary") \
		or (focus.kind == "grow" and Input.is_action_pressed("interact"))
	if not holding:
		_grow_hold = 0.0
		return
	_grow_hold += delta
	if _grow_hold >= GROW_EVERY:
		_grow_hold = 0.0
		grow()


func _advance_run(delta: float) -> void:
	if phase != "drop":
		return
	_accum += delta
	var guard := 0
	while _accum >= Model.STEP and phase == "drop" and guard < 24:
		model.advance(Model.STEP)
		_accum -= Model.STEP
		guard += 1
	world.update_ball(model)
	if model.is_done():
		_landed()
	if _bounce_sound > 0.0:
		_bounce_sound -= delta
	if model.bounces != _last_bounces:
		_last_bounces = model.bounces
		if _bounce_sound <= 0.0:
			_bounce_sound = 0.08
			Sound.play("dial_turn", self)


func _unhandled_input(event: InputEvent) -> void:
	if Sound.settings_open:
		return
	super(event)
	if _done:
		return
	if event is InputEventMouseMotion:
		var at := _stop_at(event.position)
		if not at.is_empty() and at != focus:
			focus = at
			world.set_focus(focus.kind, focus.slot)
		return
	var clicked := false
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		clicked = true
	elif event is InputEventScreenTouch and event.pressed and event.device != -1:
		clicked = true
	if clicked:
		var at := _stop_at(event.position)
		if not at.is_empty():
			focus = at
			world.set_focus(focus.kind, focus.slot)
			_activate()
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("interact") and not event.is_echo():
		get_viewport().set_input_as_handled()
		_activate()
	elif event.is_action_pressed("secondary") and not event.is_echo():
		get_viewport().set_input_as_handled()
		if phase == "set":
			grow()
		else:
			_unavailable("The vine can only be grown before the ball falls.")


func _activate() -> void:
	if phase != "set":
		if phase == "drop":
			_unavailable("The ball is falling.")
		return
	match str(focus.kind):
		"grow":
			grow()
		"drop":
			drop_ball()
		_:
			var slot := int(focus.slot)
			if slot in model.seeds:
				model.lift(slot)
				Sound.play("pickup", self)
				world.refresh(model)
			elif model.seeds.size() >= Model.MAX_SEEDS:
				_unavailable("Three peas to a bed. Even I have rules.")
			else:
				model.plant(slot)
				Sound.play("place", self)
				world.refresh(model)


func grow() -> void:
	if phase != "set":
		_unavailable("The vine can only be grown before the ball falls.")
		return
	if not model.grow():
		_unavailable("The trellis is full, child.")
		return
	Sound.play("dial_snap", self)
	world.refresh(model)


func drop_ball() -> void:
	if phase != "set":
		return
	_snapshot = model.save_state()
	model.drop()
	phase = "drop"
	world.set_dropping(true)
	_phase_time = 0.0
	_accum = 0.0
	_last_bounces = 0
	_bounce_sound = 0.0
	Sound.play("confirm", self)
	_say("The pea is away. Let us see what it inherits.")


func _landed() -> void:
	phase = "won" if model.won() else "miss"
	_phase_time = 0.0
	if phase == "won":
		Sound.play("receiver", self)
		_say("A true-breeding pea! Into the ledger with it.")
		return
	Sound.play("unavailable", self)
	match model.pocket():
		"rim":
			_say("The compost gets that one. Plant again.")
		"stuck":
			_say("The tendril has caught it. Write that down.")
		_:
			_say("The pea never settled. Count it as a mystery.")


func _restore() -> void:
	model.load_state(_snapshot)
	phase = "set"
	_phase_time = 0.0
	_accum = 0.0
	world.set_dropping(false)
	world.refresh(model)
	world.set_focus(focus.kind, focus.slot)
	_refresh()


func _unavailable(why: String) -> void:
	Sound.play("unavailable", self)
	_say(why)


func _say(text: String) -> void:
	_notice = text
	_notice_time = NOTICE_TIME


## The 3D view is exactly the container's rectangle, so root screen points map to it
## by subtracting its corner.
func _stop_at(screen_position: Vector2) -> Dictionary:
	if container == null or container.size.x <= 0.0 or container.size.y <= 0.0:
		return {}
	return world.nearest_stop(screen_position - container.position, 42.0)


func _fit_view() -> void:
	if container == null or view == null:
		return
	var wanted := Vector2i(maxi(int(container.size.x), 320), maxi(int(container.size.y), 320))
	if view.size != wanted:
		view.size = wanted


func _refresh() -> void:
	if _hud == null or world == null:
		return
	var readout := "Generation %d   ·   %d vine joints   ·   %d peas\nWhite buds show the next generation." % [
		model.steps, model.live_count(), model.seeds.size()]
	if _hud.values.text != readout:
		_hud.values.text = readout
	var hint := ""
	if _notice_time > 0.0:
		hint = _notice
	elif phase == "drop":
		hint = "Watch the ball."
	elif phase == "won":
		hint = "The mother pod is open."
	elif phase == "miss":
		hint = "Shape the vine, then drop again."
	elif focus.kind == "seed":
		if int(focus.slot) in model.seeds:
			hint = "{interact} lift this pea"
		elif model.seeds.size() >= Model.MAX_SEEDS:
			hint = "The soil is full"
		else:
			hint = "{interact} plant a pea"
		hint += "     {steer} seed     {reach} vine"
	elif focus.kind == "grow":
		hint = "{interact} grow the vines     {steer} drop     {reach} soil"
	else:
		hint = "{interact} drop the pea     {steer} grow     {reach} soil"
	_hud.set_hint(hint)


func _back_leaves() -> bool:
	return false
