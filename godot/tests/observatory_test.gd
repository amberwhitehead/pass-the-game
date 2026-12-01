extends "res://tests/test_suite.gd"
const OMath := preload("res://minigames/observatory/observatory_math.gd")
## Scene-level smoke test for the Observatory's Aetheric Sigil Press.
var _checks := 0
var _failures := 0
var _game: Node
var _puzzle: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Engine.max_fps = 120
	Engine.time_scale = 4.0
	root.size = Vector2i(1280, 720)
	_game = root.get_node("Game")
	_game.flags.clear()
	_game.completed_minigames.clear()
	_game.collected_cards.clear()
	_puzzle = load("res://minigames/observatory/observatory.tscn").instantiate()
	root.add_child(_puzzle)
	current_scene = _puzzle
	await physics_frame
	_expect(not _puzzle._solved, "Observatory starts unsolved")
	_expect(_puzzle._count_collected() == 0, "No sigils collected at start")

	# Forge the first sigil: aim, sharpen, and turn the press wheel four times.
	var s = OMath.sigil(0)
	_aim(0)
	for i in OMath.LAYERS - 1:
		_puzzle._advance_layer()
	_expect(_puzzle._layer == OMath.LAYERS - 1 and not _puzzle._collected[0], "Three turns build the plate")
	_puzzle._advance_layer()
	_expect(_puzzle._collected[0] and _puzzle._layer == 0, "The fourth turn stamps the sigil by itself")
	_expect(_game.collected_cards.has(s.card), "Sigil grants its bonus card")
	_expect(_puzzle._stamp_phase != "idle", "The press stamps")
	var platen_start: float = _puzzle._press_platen.position.y if _puzzle._press_platen else 0.0
	for i in 12:
		_puzzle._process(0.05)
	var platen_now: float = _puzzle._press_platen.position.y if _puzzle._press_platen else 0.0
	_expect(absf(platen_now - platen_start) > 0.01, "The platen moves during the stamp")
	_expect(_puzzle._sigil_wall.forged[0] and not _puzzle._sigil_wall.forged[1], "The sigil appears on the wall behind the press")

	# Collect remaining sigils.
	for i in range(1, OMath.SIGIL_COUNT):
		_aim(i)
		for j in OMath.LAYERS:
			_puzzle._advance_layer()
		_expect(_puzzle._collected[i], "Sigil %d collected" % i)

	_puzzle._process(0.1)
	_expect(_puzzle._solved, "All sigils collected solves the game")
	var won := [false]
	_puzzle.finished.connect(func(result: Dictionary): won[0] = bool(result.get("won", false)))
	_expect(not _puzzle._done, "The last sigil is shown before the game closes")
	_puzzle._process(_puzzle.FINALE)
	_expect(won[0], "Then the game is won")
	print("Observatory: %d checks, %d failures" % [_checks, _failures])
	quit(0 if _failures == 0 else 1)


func _aim(index: int) -> void:
	var s = OMath.sigil(index)
	_puzzle._sigil_target = index
	_puzzle._az = s.az
	_puzzle._el = s.el
	_puzzle._focusv = s.focus
	_puzzle._layer = 0
	for c in _puzzle._controls:
		match c.id:
			"sigil": c.value = float(index)
			"az": c.value = s.az
			"el": c.value = s.el
			"focus": c.value = s.focus


func _expect(cond: bool, msg: String) -> void:
	_checks += 1
	if not cond:
		_failures += 1
		print("FAIL: " + msg)


func _key() -> void:
	pass