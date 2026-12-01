extends "res://tests/test_suite.gd"
## Real-interface exploration of the Observatory: drives the actual minigame through
## its input actions and _unhandled_input, and checks the observable contract.
const OMath := preload("res://minigames/observatory/observatory_math.gd")

var _checks := 0
var _failures := 0
var _game: Node
var _puzzle: Node


func _initialize() -> void:
	_run.call_deferred()


func _expect(cond: bool, msg: String) -> void:
	_checks += 1
	if not cond:
		_failures += 1
		print("FAIL: " + msg)


func _key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.pressed = true
	e.keycode = code
	e.physical_keycode = code
	return e


func _open(resume := {}) -> Node:
	_puzzle = load("res://minigames/observatory/observatory.tscn").instantiate()
	_puzzle.resume_state = resume
	root.add_child(_puzzle)
	current_scene = _puzzle
	return _puzzle


func _close() -> void:
	if is_instance_valid(_puzzle):
		_puzzle.queue_free()
	_puzzle = null


func _index(id: String) -> int:
	for i in _puzzle._controls.size():
		if _puzzle._controls[i].id == id:
			return i
	return -1


func _run() -> void:
	Engine.max_fps = 120
	Engine.time_scale = 4.0
	root.size = Vector2i(1280, 720)
	_game = root.get_node("Game")
	_game.flags.clear()
	_game.completed_minigames.clear()
	_game.collected_cards.clear()

	# --- 1. grab + turn every control through real input ---
	_expect(InputMap.has_action("interact"), "the interact action exists")
	_expect(_key(KEY_E).is_action_pressed("interact"), "E matches the interact action")
	_open()
	await physics_frame
	_puzzle._theta = 3.1  # Focus: a knob, not a button
	_puzzle._update_camera(0.0)
	await process_frame
	_expect(_puzzle._focus >= 0, "a control is focused when the camera faces it")
	var first_focus: int = _puzzle._focus
	_puzzle._unhandled_input(_key(KEY_E))
	_expect(_puzzle._grabbed == first_focus, "E grabs the focused control")
	var before: float = float(_puzzle._controls[first_focus].get("value", 0.0))
	var theta_before: float = _puzzle._theta
	Input.action_press("strafe_right")
	for i in 20:
		_puzzle._process(0.03)
	Input.action_release("strafe_right")
	_expect(float(_puzzle._controls[first_focus].get("value", 0.0)) > before, "D turns the held control up")
	_expect(is_equal_approx(_puzzle._theta, theta_before), "and the view stays put while holding it")
	_expect(_puzzle._grabbed == first_focus, "the grab survives turning")
	_puzzle._unhandled_input(_key(KEY_E))
	_expect(_puzzle._grabbed < 0, "E releases the grabbed control")
	Input.action_press("strafe_right")
	for i in 10:
		_puzzle._process(0.03)
	Input.action_release("strafe_right")
	_expect(not is_equal_approx(_puzzle._theta, theta_before), "D walks round the table when nothing is held")
	_close()

	# --- 1b. the sigil dial steps one detent per short hold ---
	_open()
	await physics_frame
	_puzzle._theta = 4.95
	_puzzle._update_camera(0.0)
	var si := -1
	for i in _puzzle._controls.size():
		if _puzzle._controls[i].id == "sigil":
			si = i
	_expect(_puzzle._focus == si, "the sigil dial can be focused")
	_puzzle._grabbed = si
	_puzzle._controls[si]["value"] = 0.0
	_puzzle._sigil_target = 0
	Input.action_press("move_right")
	for i in 12:
		_puzzle._process(0.05)
	Input.action_release("move_right")
	_expect(_puzzle._sigil_target > 0, "holding right steps the sigil dial to another sigil")
	_close()

	# --- 2. focus will not come fully sharp until the aim is true ---
	_open()
	await physics_frame
	var s = OMath.sigil(0)
	_puzzle._grabbed = _index("focus")
	Input.action_press("move_right")
	for i in 200:
		_puzzle._process(0.03)
	Input.action_release("move_right")
	_expect(_puzzle._focusv < float(s.focus) - 0.1 and not _puzzle._crank_ready(), "off aim, Focus stops short (%.2f)" % _puzzle._focusv)
	_puzzle._controls[_index("az")].value = s.az
	_puzzle._controls[_index("el")].value = s.el
	_puzzle._sync_state_from_controls()
	Input.action_press("move_right")
	for i in 200:
		_puzzle._process(0.03)
	Input.action_release("move_right")
	_expect(is_equal_approx(_puzzle._focusv, 1.0), "on aim, Focus turns all the way up")
	# moving the aim knocks the focus loose
	_puzzle._grabbed = _index("az")
	_puzzle._controls[_index("az")].value = s.az
	var sharp: float = _puzzle._focusv
	Input.action_press("move_right")
	for i in 4:
		_puzzle._process(0.03)
	Input.action_release("move_right")
	_expect(_puzzle._az != s.az and _puzzle._focusv < sharp, "turning Azimuth loses a little focus (%.3f)" % (sharp - _puzzle._focusv))
	_close()

	# --- 3. the wheel is locked until aim and focus are right ---
	_open()
	await physics_frame
	var wheel := _index("crank")
	_puzzle._grabbed = wheel
	Input.action_press("move_right")
	for i in 40:
		_puzzle._process(0.05)
	Input.action_release("move_right")
	_expect(_puzzle._layer == 0 and _puzzle._controls[wheel].value == 0.0, "the wheel will not turn while unresolved")
	_puzzle._az = s.az
	_puzzle._el = s.el
	_puzzle._focusv = s.focus
	_expect(_puzzle._crank_ready(), "it is ready once aimed and sharp")
	_puzzle._grabbed = wheel
	Input.action_press("move_right")
	for i in 400:
		_puzzle._process(0.03)
		if _puzzle._collected[0]:
			break
	Input.action_release("move_right")
	_expect(_puzzle._collected[0] and _puzzle._grabbed < 0, "spinning the wheel stamps the sigil and lets go")
	_close()

	# --- 4. Reset starts the current sigil again; Help explains ---
	_game.collected_cards.clear()
	_open()
	await physics_frame
	_puzzle._collected[1] = true
	_puzzle._az = 0.7
	_puzzle._layer = 2
	_puzzle._theta = 3.5
	_puzzle._update_camera(0.0)
	_puzzle._unhandled_input(_key(KEY_E))
	_expect(_puzzle._az == 0.0 and _puzzle._layer == 0 and _puzzle._collected[1], "Reset clears the aim and plate, keeping forged sigils")
	_puzzle._process(0.02)
	var sheet: Control = _puzzle._hud.values.get_parent()
	_expect(not sheet.visible and not _puzzle._marker.visible, "no cheat sheet or marker until asked")
	_expect(not "▶" in _puzzle._hud.hint.text and not "Next" in _puzzle._hud.hint.text, "and the hint gives no advice")
	_puzzle._theta = 3.75
	_puzzle._update_camera(0.0)
	_puzzle._unhandled_input(_key(KEY_E))
	_puzzle._process(0.02)
	_expect(sheet.visible and _puzzle._marker.visible and "Azimuth" in _puzzle._hud.values.text, "Help shows the sheet and marker")
	var kept: Dictionary = _puzzle.save_state()
	_expect(kept.help, "and stays on across a visit")
	_puzzle._update_camera(0.0)
	_puzzle._unhandled_input(_key(KEY_E))
	_puzzle._process(0.02)
	_expect(not sheet.visible and not _puzzle._marker.visible, "Help again hides them")
	_expect(_puzzle._model.get_node_or_null("ValveA") == null and _puzzle._controls.size() == 7, "no valves: seven controls remain")
	# No aim can put the sensor head into the deck.
	var head: Node3D = _puzzle._telescope.get_child(1)
	var lowest := 10.0
	for az in [-3.0, -1.5, 0.0, 1.5, 3.0]:
		for el in [-1.2, -0.6, 0.0, 0.6, 1.2]:
			_puzzle._telescope.rotation = Vector3(el, -az, 0)
			lowest = minf(lowest, head.global_position.y)
	_expect(lowest - 0.16 > 0.25, "the sensor head clears the deck at every aim (%.2f)" % lowest)
	for c in _puzzle._controls:
		var node: Node3D = _puzzle._control_nodes.get(c.id)
		_expect(node != null and node.visible, "%s is on the machine" % c.label)
	_close()

	# --- 4c. the guide leads a player who does only what it says ---
	_open()
	await physics_frame
	var Guide := preload("res://minigames/observatory/observatory_guide.gd")
	_puzzle.help_on = true
	for step in 400:
		var state: Dictionary = _puzzle.guide_state()
		var want: String = Guide.next(state)
		if want == "crank":
			break
		var error: float = Guide.error(want, state)
		var c: Dictionary = _puzzle._controls[_index(want)]
		var was: float = c.value
		c.value = clampf(was + signf(error) * minf(0.05, absf(error)), float(c.min), float(c.max))
		_puzzle._sync_state_from_controls()
		_puzzle._settle_focus(absf(float(c.value) - was) if want in ["az", "el"] else 0.0)
	_expect(_puzzle._crank_ready(), "following the turn advice unlocks the wheel")
	_puzzle._process(0.05)
	_expect(_puzzle._hud.values.text.contains("Azimuth: ✓") and _puzzle._hud.values.text.contains("Focus: ✓"),
		"and the checklist ticks it off")
	_expect(_puzzle._marker.visible, "a marker shows the next control")
	_close()

	# --- 5. save/resume round-trip mid-forge ---
	_open()
	await physics_frame
	_puzzle._sigil_target = 2
	_puzzle._az = 0.7
	_puzzle._el = -0.3
	_puzzle._focusv = 0.8
	_puzzle._layer = 2
	var saved: Dictionary = _puzzle.save_state()
	_close()
	_open(saved)
	await physics_frame
	_expect(int(_puzzle._sigil_target) == 2, "resume restores the selected sigil")
	_expect(absf(_puzzle._az - 0.7) < 0.001 and absf(_puzzle._el + 0.3) < 0.001, "resume restores the aim")
	_expect(absf(_puzzle._focusv - 0.8) < 0.001, "resume restores focus")
	_expect(int(_puzzle._layer) == 2, "resume restores layer progress")
	_close()

	# --- 6. full run: all sigils collected grants every card and wins ---
	_open()
	await physics_frame
	for i in OMath.SIGIL_COUNT:
		var sig = OMath.sigil(i)
		_puzzle._sigil_target = i
		_puzzle._az = sig.az; _puzzle._el = sig.el; _puzzle._focusv = sig.focus
		_puzzle._layer = 0
		for j in OMath.LAYERS:
			_puzzle._advance_layer()
	for i in OMath.SIGIL_COUNT:
		_expect(_puzzle._collected[i], "sigil %d collected in a full run" % i)
		_expect(_game.collected_cards.has(OMath.sigil(i).card), "sigil %d grants its card" % i)
	_puzzle._process(0.1)
	_expect(_puzzle._solved, "all sigils solve the game")
	_close()

	print("Observatory explore: %d checks, %d failures" % [_checks, _failures])
	quit(0 if _failures == 0 else 1)