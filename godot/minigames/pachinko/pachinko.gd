extends MiniGame
## The Garden Engine (room 07). A pachinko cabinet whose pegs are the live cells of
## Conway's Life. The player plants pegs, steps the garden, and drops the ball into
## the seed vault; the automaton keeps beating while the ball falls, so every seed
## and generation has one fixed result.
##
## Controls: the cursor moves with the stick, D-pad, arrows/WASD or the mouse; the
## main button plants/clears a peg, grows a generation on STEP or resets on RESET,
## and pulls the lever on DROP THE BALL. The second action (R2 / Square / R) grows
## a generation from anywhere, and holding it grows continuously.

const Model := preload("res://minigames/pachinko/pachinko_model.gd")
const Board := preload("res://minigames/pachinko/pachinko_board.gd")

const REPEAT_DELAY := 0.30
const REPEAT_FAST := 0.075
const GROW_EVERY := 0.18
const NOTICE_TIME := 3.6
const WIN_TIME := 1.9
const MISS_TIME := 1.5

var model: RefCounted
var board: Control
var phase := "set"            ## set, drop, won, miss
var _hud: Control
var _snapshot := PackedByteArray()
var _snapshot_gen := 0
var _notice := ""
var _notice_time := 0.0
var _phase_time := 0.0
var _accum := 0.0
var _held := Vector2i.ZERO
var _repeat := 0.0
var _grow := 0.0
var _bounce_sound := 0.0
var _last_bounces := 0


func _ready() -> void:
	use_touch_controls = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	model = Model.new()
	if not resume_state.is_empty():
		model.load_state(resume_state)
	_snapshot = model.cells.duplicate()
	_snapshot_gen = model.generation

	var backdrop := ColorRect.new()
	backdrop.color = Color("07110f")
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)
	# A warm halo behind the cabinet, so the parlour has a light source.
	var glow := ColorRect.new()
	glow.color = Color(0.18, 0.45, 0.32, 0.13)
	glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(glow)

	board = Board.new()
	board.model = model
	add_child(board)
	board.layout(size)

	var hud := preload("res://ui/puzzle_hud.gd").new()
	add_child(hud)
	hud.setup("07", "The Garden Engine",
		"Plant pegs or step the garden, then drop the ball into the seed vault. The garden keeps growing while the ball falls.")
	_hud = hud
	super()
	_say("A seed is waiting. Grow it, or plant pegs of your own.")
	_refresh()


func save_state() -> Dictionary:
	if _done or phase == "won":
		return {}
	if phase != "set":
		return {"gen": _snapshot_gen, "cells": Model.to_text(_snapshot)}
	return model.save_state()


func _process(delta: float) -> void:
	if Sound.settings_open:
		return
	_notice_time = maxf(0.0, _notice_time - delta)
	_move_cursor(delta)
	_hold_to_grow(delta)
	_advance_run(delta)
	_phase_time += delta
	if phase == "won" and _phase_time >= WIN_TIME:
		finish({"won": true, "generation": model.generation})
		return
	if phase == "miss" and _phase_time >= MISS_TIME:
		_restore()
	_refresh()


## Moves the cursor while a direction is held, with a short first delay and a
## steady repeat after it.
func _move_cursor(delta: float) -> void:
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
		board.move(step.x, step.y)
		return
	_repeat -= delta
	if _repeat <= 0.0:
		_repeat = REPEAT_FAST
		board.move(step.x, step.y)


func _hold_to_grow(delta: float) -> void:
	if phase != "set" or not Input.is_action_pressed("secondary"):
		_grow = 0.0
		return
	_grow += delta
	if _grow >= GROW_EVERY:
		_grow = 0.0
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
	if model.is_done():
		_landed()
	if _bounce_sound > 0.0:
		_bounce_sound -= delta
	if model.bounces != _last_bounces:
		_last_bounces = model.bounces
		if _bounce_sound <= 0.0:
			_bounce_sound = 0.07
			Sound.play("dial_turn", self)


func _unhandled_input(event: InputEvent) -> void:
	if Sound.settings_open:
		return
	super(event)
	if _done:
		return
	if event is InputEventMouseMotion:
		var at: Vector2i = board.cell_at(event.position)
		if board.valid(at):
			board.cursor = at
		return
	var clicked := false
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		clicked = true
	elif event is InputEventScreenTouch and event.pressed and event.device != -1:
		clicked = true
	if clicked:
		var at: Vector2i = board.cell_at(event.position)
		if board.valid(at):
			board.cursor = at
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
			_unavailable("The garden can only be stepped before the ball falls.")


func _activate() -> void:
	if phase != "set":
		if phase == "drop":
			_unavailable("The ball is falling.")
		return
	match board.control():
		"step":
			grow()
		"reset":
			reset_garden()
		"drop":
			drop_ball()
		_:
			var at: Vector2i = board.cursor
			if not Model.can_plant(at.x, at.y):
				_unavailable("The chute is fixed. Plant below it.")
				return
			var planted: bool = model.toggle(at.x, at.y)
			Sound.play("place" if planted else "pickup", self)
			board.flash = 0.6
			board.queue_redraw()


func grow() -> void:
	if phase != "set":
		Sound.play("unavailable", self)
		return
	if model.generation >= 60:
		_unavailable("The garden has grown as far as it will go.")
		return
	model.step()
	Sound.play("dial_snap", self)
	board.flash = 1.0
	board.queue_redraw()


func reset_garden() -> void:
	if phase != "set":
		return
	model.reset()
	Sound.play("switch", self)
	_say("A fresh seed. The garden is planted again.")
	board.flash = 1.0
	board.queue_redraw()


func drop_ball() -> void:
	if phase != "set":
		return
	_snapshot = model.cells.duplicate()
	_snapshot_gen = model.generation
	model.drop()
	phase = "drop"
	board.phase = phase
	_phase_time = 0.0
	_accum = 0.0
	_last_bounces = 0
	_bounce_sound = 0.0
	Sound.play("confirm", self)
	_say("The ball is away. The garden grows as it falls.")


func _landed() -> void:
	phase = "won" if model.won() else "miss"
	board.phase = phase
	_phase_time = 0.0
	if phase == "won":
		Sound.play("receiver", self)
		_say("The seed vault opens. The garden has found its ball.")
		return
	Sound.play("unavailable", self)
	match model.pocket():
		"left", "right":
			_say("A gutter. The garden goes back to where you planted it.")
		"stuck":
			_say("The garden holds the ball. Step it and try again.")
		_:
			_say("The ball never settled. Step the garden and try again.")


## After a miss the board returns exactly to its state when the lever was pulled.
func _restore() -> void:
	model.cells = _snapshot.duplicate()
	model.generation = _snapshot_gen
	model.reset_ball()
	phase = "set"
	board.phase = phase
	_phase_time = 0.0
	_accum = 0.0
	board.queue_redraw()
	_refresh()


func _unavailable(why: String) -> void:
	Sound.play("unavailable", self)
	_say(why)


func _say(text: String) -> void:
	_notice = text
	_notice_time = NOTICE_TIME


func _refresh() -> void:
	if _hud == null or board == null:
		return
	var pegs: int = model.live_count()
	var state := "The garden is growing while the ball falls." if phase == "drop" \
		else "Step to generations that suit the vault, or plant your own pegs."
	var readout := "Generation %d   ·   %d pegs\n%s\nMove with the arrows, the stick or the mouse." % [model.generation, pegs, state]
	if _hud.values.text != readout:
		_hud.values.text = readout
	var hint := ""
	if _notice_time > 0.0:
		hint = _notice
	elif phase == "drop":
		hint = "Watch the ball."
	elif phase == "won":
		hint = "The seed vault is open."
	elif phase == "miss":
		hint = "Plant or step, then drop again."
	else:
		match board.control():
			"step":
				hint = "{interact} grow one generation"
			"reset":
				hint = "{interact} reset to the seed"
			"drop":
				hint = "{interact} drop the ball"
			_:
				var at: Vector2i = board.cursor
				if not Model.can_plant(at.x, at.y):
					hint = "The chute is fixed"
				elif model.is_alive(at.x, at.y):
					hint = "{interact} clear this peg"
				else:
					hint = "{interact} plant a peg"
		if hint != "":
			hint += "     {steer} {reach} move"
	_hud.set_hint(hint)


func _back_leaves() -> bool:
	return _done or phase == "won"
