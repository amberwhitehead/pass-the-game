extends "res://tests/test_suite.gd"
## The Garden Engine: Life's rules on the board, the fixed chute, deterministic drops,
## a seed and a painted pattern that reach the seed vault, saves, the scene's cursor
## and flow, and the station standing in room 07.
## Run: python3 tools/run_tests.py pachinko

const ROOM := "res://scenes/room/room.tscn"
const SCENE := "res://minigames/pachinko/pachinko.tscn"
const Model := preload("res://minigames/pachinko/pachinko_model.gd")

var _checks := 0
var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	_rules()
	_runs()
	_saves()
	await _scene()
	await _room()
	print("Pachinko: %d checks, %d failures" % [_checks, _failures])
	quit(0 if _failures == 0 else 1)


func _rules() -> void:
	var m := Model.new()
	m.cells = _empty()
	# A blinker: three in a row turns to three in a column.
	for col in [3, 4, 5]:
		m.cells[Model.index_of(col, 5)] = 1
	m.step()
	_expect(not m.is_alive(3, 5) and not m.is_alive(5, 5), "A blinker's row cells die")
	_expect(m.is_alive(4, 4) and m.is_alive(4, 5) and m.is_alive(4, 6), "and its middle becomes a column")
	_expect(m.generation == 1, "A step counts one generation")
	# The board's hard edges: a pattern cannot wrap round.
	m.cells = _empty()
	for col in [0, 8]:
		m.cells[Model.index_of(col, 0)] = 1
	m.step()
	_expect(not m.is_alive(8, 0) and not m.is_alive(0, 0), "The board's edges do not wrap")
	# The chute is fixed: its cells never take a planted or grown peg.
	_expect(not Model.can_plant(Model.CHUTE_COL, 0) and not Model.can_plant(Model.CHUTE_COL, Model.CHUTE_ROWS - 1),
		"The chute refuses pegs")
	_expect(Model.can_plant(Model.CHUTE_COL, Model.CHUTE_ROWS), "and accepts them below the guide")
	m.cells = _empty()
	for col in [1, 2, 3]:
		m.cells[Model.index_of(col, 0)] = 1
	m.step()
	_expect(m.is_alive(Model.CHUTE_COL, 0), "Growth is not clipped by the chute cells")
	_expect(not m.toggle(Model.CHUTE_COL, 1), "Toggling inside the chute does nothing")


func _runs() -> void:
	var m := Model.new()
	_expect(m.generation == 0 and m.live_count() == 5, "The seed is five live cells at generation zero")
	var first := _sim(Model.new())
	_expect(first.pocket() == "left", "An untouched seed drains to the left gutter (%s)" % first.pocket())
	_expect(first.elapsed > 0.5 and first.elapsed < 3.0, "A drop is over in a short, finite time")
	# Determinism: the same board and generation has one result.
	var again := _sim(Model.new())
	_expect(again.pocket() == first.pocket() and absf(again.elapsed - first.elapsed) < 0.0001,
		"The same seed always lands the same way")

	# Growing the seed to generation eleven opens the vault without painting.
	var grown := Model.new()
	for i in 11:
		grown.step()
	_expect(grown.generation == 11 and grown.live_count() > 5, "Step eleven grows the seed into a fuller garden")
	_expect(grown.won() == false, "The board is not won until the ball is dropped")
	var grown_run := _sim(grown)
	_expect(grown_run.pocket() == "jackpot", "Generation eleven reaches the seed vault (%s)" % grown_run.pocket())

	# A small painted deflector also reaches it.
	var painted := Model.new()
	painted.toggle(2, 3)
	painted.toggle(4, 4)
	var painted_run := _sim(painted)
	_expect(painted_run.pocket() == "jackpot", "Two planted pegs can reach the vault (%s)" % painted_run.pocket())
	# The simulation does not depend on how the time is handed to it.
	var chunky := Model.new()
	chunky.drop()
	while not chunky.is_done():
		chunky.advance(0.25)
	_expect(chunky.pocket() == first.pocket(), "Quarter-second steps give the same result as fixed ones")


func _saves() -> void:
	var m := Model.new()
	for i in 4:
		m.step()
	m.toggle(2, 4)
	var state: Dictionary = m.save_state()
	var other := Model.new()
	other.load_state(state)
	_expect(other.generation == 4 and other.cells == m.cells, "A garden's cells and generation round-trip")
	other.load_state({"gen": 3, "cells": "not a board"})
	_expect(other.generation == 0 and other.cells == Model.seed_cells(), "A broken saved garden falls back to the seed")


func _scene() -> void:
	var game: Control = load(SCENE).instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	_expect(game.board != null and game.model != null, "The cabinet builds its board and model")
	_expect(game.board._grid.size.x > 10.0, "The board is laid out at the window size")
	# Cursor movement on the grid and into the bars.
	game.board.cursor = Vector2i(4, 4)
	game.board.move(-1, 0)
	_expect(game.board.cursor == Vector2i(3, 4), "The cursor walks the grid")
	for i in 4:
		game.board.move(0, -1)
	_expect(game.board.cursor.y == 0, "and reaches the top row")
	game.board.move(0, -1)
	_expect(game.board.cursor.y == -1 and game.board.cursor.x == 0, "then the STEP bar")
	game.board.move(0, 1)
	_expect(game.board.cursor == Vector2i(2, 0), "and returns to the grid under it")
	game.board.cursor = Vector2i(4, 11)
	game.board.move(0, 1)
	_expect(game.board.control() == "drop", "The bottom edge reaches the drop lever")
	game.board.cursor = Vector2i(2, 0)
	game._activate()
	_expect(not game.model.is_alive(2, 0), "The fixed chute cannot be planted")
	game.board.cursor = Vector2i(2, 4)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = game.board._grid.position + Vector2(2.5, 4.5) * game.board._scale
	game._unhandled_input(click)
	_expect(game.model.is_alive(2, 4), "A mouse click plants the peg under the pointer")
	game._activate()
	_expect(not game.model.is_alive(2, 4), "and clears it again")
	game.board.cursor = Vector2i(0, -1)
	var before: int = game.model.generation
	game._activate()
	_expect(game.model.generation == before + 1, "STEP grows the garden")
	game.board.cursor = Vector2i(1, -1)
	game._activate()
	_expect(game.model.generation == 0, "RESET plants the seed again")

	# A miss returns the board to its launch state.
	game.process_mode = Node.PROCESS_MODE_DISABLED
	game.drop_ball()
	_expect(game.phase == "drop" and not game.model.is_alive(0, 0), "The lever starts a drop")
	for i in 300:
		game._process(1.0 / 60.0)
		if game.phase == "set":
			break
	_expect(game.phase == "set" and game.model.generation == 0 and game.model.ball_pos.y < 1.0,
		"A gutter restores the garden and puts the ball back in the chute")

	# Growing to the winning generation and dropping opens the vault.
	var result := [false]
	game.finished.connect(func(r: Dictionary): result[0] = bool(r.get("won", false)))
	for i in 11:
		game.grow()
	_expect(game.model.generation == 11, "The scene can grow to generation eleven")
	game.drop_ball()
	for i in 500:
		game._process(1.0 / 60.0)
		if result[0]:
			break
	_expect(result[0], "Generation eleven wins through the scene")
	game.queue_free()
	await process_frame


func _room() -> void:
	var room: Node3D = load(ROOM).instantiate()
	root.add_child(room)
	current_scene = room
	for i in 4:
		await physics_frame
	var station: Node3D = room.get_node("Challenge7")
	_expect(station.minigame_id == "pachinko", "Room 07's station launches the Garden Engine")
	_expect(station.prompt == "Play the Garden Engine", "and its prompt names the machine")
	var chamber: Vector3 = room.architecture.rooms.seventh
	var local: Vector3 = station.global_position - chamber
	_expect(local.length() < 3.0, "The cabinet stands in bay seven")
	_expect(room.find_child("PachinkoParlour", true, false) != null, "The parlour's neon and prizes are built")
	room.queue_free()
	await process_frame


func _empty() -> PackedByteArray:
	var board := PackedByteArray()
	board.resize(Model.COLS * Model.ROWS)
	return board


func _sim(model: RefCounted) -> RefCounted:
	model.drop()
	var guard := 0
	while not model.is_done() and guard < 4000:
		model.advance(Model.STEP)
		guard += 1
	return model


func _expect(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		printerr("FAIL: %s" % what)
