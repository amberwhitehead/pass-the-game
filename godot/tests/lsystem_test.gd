extends "res://tests/test_suite.gd"
## The Vine Loom: expansion and turtle, the three target silhouettes and their metric
## cards, the grammar's edits and saves, the scene's editor/presentation path to three
## specimens, and the loom standing in room 07's pea garden.
## Run: python3 tools/run_tests.py lsystem

const ROOM := "res://scenes/room/room.tscn"
const SCENE := "res://minigames/lsystem/lsystem.tscn"
const Model := preload("res://minigames/lsystem/lsystem_model.gd")
const Art := preload("res://minigames/lsystem/lsystem_art.gd")

var _checks := 0
var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	_grammar()
	_targets()
	_heat()
	_play()
	_saves()
	await _scene()
	await _resume()
	await _room()
	print("L-system: %d checks, %d failures" % [_checks, _failures])
	quit(0 if _failures == 0 else 1)


func _grammar() -> void:
	_expect(Model.expand("X", 0, 0, 1) == Model.X_RULES[0].body, "One generation substitutes the X production")
	_expect(Model.expand("F", 0, 1, 1) == Model.F_RULES[1].body, "and the F production")
	var twice := Model.expand("X", 0, 0, 2)
	_expect(twice.length() > Model.expand("X", 0, 0, 1).length(), "Two generations expand again")

	var upright := Model.turtle("F", 30.0)
	_expect(int(upright.segments.size()) == 1 and is_equal_approx(float(upright.height), 1.0)
		and is_equal_approx(float(upright.spread), 0.0) and int(upright.branches) == 0,
		"F draws one upright stem")
	_expect(int(upright.tips_count) == 1, "and ends in one tip")

	var elbow := Model.turtle("F+F", 90.0)
	_expect(int(elbow.segments.size()) == 2 and is_equal_approx(float(elbow.height), 1.0)
		and is_equal_approx(float(elbow.spread), 1.0), "A right-angle turn draws across")

	var weeping := Model.turtle("F++FF", 90.0)
	_expect(is_equal_approx(float(weeping.height), 2.0) and is_equal_approx(float(weeping.min_y), -1.0),
		"A downward branch is part of the bounding height and floor")

	var branched := Model.turtle("F[+F]F", 90.0)
	_expect(int(branched.branches) == 1 and int(branched.tips_count) == 2, "Brackets branch and make two tips")
	var paths: Array = branched.paths
	_expect(paths.size() == 2, "A bracket opens one connected child branch")
	var root_points: Array = paths[0].points
	var child_points: Array = paths[1].points
	_expect((root_points[0] as Vector2).distance_to(Vector2.ZERO) < 0.001
		and (root_points[2] as Vector2).distance_to(Vector2(0, 2)) < 0.001,
		"The root path runs from the base to its tip")
	_expect((child_points[0] as Vector2).distance_to(root_points[1]) < 0.001
		and (child_points[1] as Vector2).distance_to(Vector2(-1, 1)) < 0.001,
		"The child starts on its parent stem and ends at its own tip")
	_expect(int(paths[1]["depth"]) == 1, "and is one level deep")
	var tips: PackedVector2Array = branched.tips
	_expect(tips[0].distance_to(Vector2(-1, 1)) < 0.001, "The branch tip is the end of the shoot, not its base")
	_expect(tips[1].distance_to(Vector2(0, 2)) < 0.001, "and the final tip is the top of the stem")

	var m := Model.new()
	_expect(m.axiom == "X" and m.add_symbol("F") and m.axiom == "XF", "A cutting grows by appending symbols")
	m.add_symbol("+"); m.add_symbol("X")
	_expect(m.backspace() and m.axiom == "XF+", "and shortens with DEL")
	_expect(m.add_symbol("Q") == false, "Unknown symbols are refused")
	m.cycle_x(1); m.cycle_f(-1); m.cycle_angle(1); m.cycle_iterations(2)
	_expect(m.x_rule == 1 and m.f_rule == Model.F_RULES.size() - 1 and m.angle == 1 and m.iterations == 3,
		"The rule, angle and iteration dials cycle")


func _targets() -> void:
	var heights: Array[float] = []
	var spreads: Array[float] = []
	for i in Model.TARGETS.size():
		var m := Model.new()
		m.target = i
		var data: Dictionary = m.target_data()
		var ghost: Dictionary = m.ghost()
		var need: Dictionary = m.need()
		_expect(float(ghost.height) >= float(need.height_min) and float(ghost.height) <= float(need.height_max),
			"%s's ghost meets its own height card" % data.name)
		_expect(float(ghost.spread) >= float(need.spread_min) and float(ghost.spread) <= float(need.spread_max),
			"%s's ghost meets its spread card" % data.name)
		_expect(int(ghost.branches) >= int(need.branches_min) and int(ghost.branches) <= int(need.branches_max),
			"%s's ghost meets its branch card" % data.name)
		# Copy the ghost's grammar into the player's loom.
		m.axiom = str(data.axiom)
		m.x_rule = int(data.x_rule)
		m.f_rule = int(data.f_rule)
		m.angle = int(data.angle)
		m.iterations = int(data.iterations)
		_expect(m.matches(), "The %s card can be matched by its own grammar" % data.name)
		_expect(m.missing_text().is_empty(), "A match has nothing missing")
		heights.append(float(ghost.height))
		spreads.append(float(ghost.spread))
	_expect(heights[0] != heights[1] or spreads[0] != spreads[1], "The first two cards ask for different plants")
	_expect(spreads[2] > spreads[0] and spreads[2] > spreads[1], "The Crown is the broadest card")

	var fresh := Model.new()
	fresh.target = 0
	_expect(not fresh.matches(), "A bare X with the first rules does not match the first card")
	_expect(not fresh.missing_text().is_empty(), "and the monk can say what it wants")


func _heat() -> void:
	var m := Model.new()
	_expect(m.heat() < 0.2, "A bare cutting reads cold")

	var near := Model.new()
	near.target = 0
	var first: Dictionary = near.target_data()
	near.axiom = str(first.axiom)
	near.x_rule = int(first.x_rule)
	near.f_rule = int(first.f_rule)
	near.angle = (int(first.angle) + 1) % Model.ANGLES.size()
	near.iterations = int(first.iterations)
	_expect(near.heat() > 0.0 and near.heat() < 1.0, "A near cutting is warmer than bare, but not exact")

	for i in Model.TARGETS.size():
		m.target = i
		var data: Dictionary = m.target_data()
		m.axiom = str(data.axiom)
		m.x_rule = int(data.x_rule)
		m.f_rule = int(data.f_rule)
		m.angle = int(data.angle)
		m.iterations = int(data.iterations)
		_expect(m.heat() > 0.99, "The %s card's own grammar reads hot" % data.name)


func _play() -> void:
	var m := Model.new()
	for i in Model.PRESENTS_NEEDED:
		m.target = i
		var data: Dictionary = m.target_data()
		m.axiom = str(data.axiom)
		m.x_rule = int(data.x_rule)
		m.f_rule = int(data.f_rule)
		m.angle = int(data.angle)
		m.iterations = int(data.iterations)
		_expect(m.present(), "Presenting %s advances the card" % data.name)
	_expect(m.finished and m.won(), "Three presented specimens finish the loom")
	_expect(not m.present(), "and a finished loom refuses more presenting")


func _saves() -> void:
	var m := Model.new()
	m.axiom = "F[+X]"; m.x_rule = 2; m.f_rule = 1; m.angle = 3; m.iterations = 2; m.target = 1
	m.presented = 2
	var state: Dictionary = m.save_state()
	var other := Model.new()
	other.load_state(state)
	_expect(other.axiom == "F[+X]" and other.x_rule == 2 and other.f_rule == 1 and other.angle == 3
		and other.iterations == 2 and other.target == 1 and other.presented == 2,
		"A cutting, its dials and its ledger round-trip")
	other.load_state({"axiom": "Q++", "x_rule": 99, "f_rule": -1, "angle": 99, "iterations": 9, "target": 9})
	_expect(other.axiom == "X" and other.x_rule == 0 and other.f_rule == 2 and other.angle == 4
		and other.iterations == Model.ITERATIONS_MAX and other.target == Model.TARGETS.size() - 1,
		"A broken save is clamped and an invalid cutting resets")


func _scene() -> void:
	var game: Control = load(SCENE).instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	await process_frame
	_expect(game.world != null and game.view.size.x > 0, "The terrarium and its viewport are built")
	_expect(game.world.get_node_or_null("Plant") != null and game.world.get_node_or_null("TargetGhost") != null,
		"The player's plant and the card's ghost both stand in the loom")
	_expect(game.model.target == 0 and game.model.axiom == "X", "The loom opens on the first card and a bare cutting")
	_expect(str(game._target_label.text).contains("OF 6"), "The card deck offers six specimens")
	_expect(game._heat_bar != null and game._heat_label != null, "The editor has a loom-heat gauge")
	_expect(game._heat_bar.value < 30.0, "A bare cutting starts cold on the gauge")
	_expect(_art_top(game.world.get_node("TargetGhost")) > _art_top(game.world.get_node("Plant")) + 1.0,
		"The ghost and the cutting share one scale, so their heights compare")

	# The symbol buttons feed the cutting.
	var symbol_button: Button = null
	var clear_button: Button = null
	var del_button: Button = null
	for child in game._panel.find_children("*", "Button", true, false):
		var button := child as Button
		if button.text == "F":
			symbol_button = button
		elif button.text == "CLEAR":
			clear_button = button
		elif button.text == "DEL":
			del_button = button
	_expect(symbol_button != null and clear_button != null and del_button != null,
		"The editor has symbol, clear and delete buttons")
	if symbol_button != null:
		symbol_button.pressed.emit()
		_expect(game.model.axiom == "XF", "Pressing F appends to the cutting")
	if clear_button != null:
		clear_button.pressed.emit()
		_expect(game.model.axiom == "X", "CLEAR plants a fresh cutting")
	var next_button: Button = null
	for child in game._panel.find_children("*", "Button", true, false):
		if (child as Button).text == "NEW CARD":
			next_button = child
	_expect(next_button != null, "The panel has a new-card button")
	if next_button != null:
		next_button.pressed.emit()
		await process_frame
		_expect(game.model.target == 1, "NEW CARD browses to the next specimen")
		game.model.target = 0
		game._refresh()
		await process_frame
	if del_button != null:
		del_button.pressed.emit()
		del_button.pressed.emit()
		_expect(game.model.axiom.is_empty(), "DEL removes the last symbol")
		_expect(str(game._status_label.text).contains("already empty"),
			"and DEL on an empty cutting says so instead of doing nothing")
	game._present()
	_expect(str(game._status_label.text).contains("Not yet"), "A failed present says not yet")

	game.process_mode = Node.PROCESS_MODE_DISABLED
	var result := [false, {}]
	game.finished.connect(func(r: Dictionary):
		result[0] = bool(r.get("won", false))
		result[1] = r)
	for i in Model.PRESENTS_NEEDED:
		game.model.target = i
		var data: Dictionary = game.model.target_data()
		game.model.axiom = str(data.axiom)
		game.model.x_rule = int(data.x_rule)
		game.model.f_rule = int(data.f_rule)
		game.model.angle = int(data.angle)
		game.model.iterations = int(data.iterations)
		game._refresh()
		await process_frame
		if i == 0:
			_expect(game._heat_bar.value > 95.0, "A matching cutting fills the heat gauge")
			_expect(str(game._hint_label.text).contains("matches"), "and the live hint says it can be presented")
			_expect(not str(game._status_label.text).contains("Not yet"),
				"the failed-present status clears when the cutting matches")
			var player_stems := _stem_transforms(game.world.get_node("Plant"))
			var ghost_stems := _stem_transforms(game.world.get_node("TargetGhost"))
			_expect(player_stems.size() > 0 and player_stems.size() == ghost_stems.size(),
				"A matching cutting and its ghost have the same stems")
			var overlays := player_stems.size() == ghost_stems.size()
			if overlays:
				for s_i in player_stems.size():
					if not player_stems[s_i].is_equal_approx(ghost_stems[s_i]):
						overlays = false
			_expect(overlays, "and every stem maps onto the card's stem")
			var saved_angle: int = game.model.angle
			game.model.cycle_angle(1)
			game._refresh()
			await process_frame
			var moved_ghost := _stem_transforms(game.world.get_node("TargetGhost"))
			var fixed := ghost_stems.size() == moved_ghost.size()
			if fixed:
				for s_i in ghost_stems.size():
					if not ghost_stems[s_i].is_equal_approx(moved_ghost[s_i]):
						fixed = false
			_expect(fixed, "The card's ghost stays fixed while the cutting changes")
			game.model.angle = saved_angle
			game._refresh()
			await process_frame
		game._present()
		if i < Model.PRESENTS_NEEDED - 1:
			_expect(game.model.target == i + 1, "The scene advances to card %d" % (i + 2))
	_expect(game.phase == "won", "Three presented plants win the loom")
	_expect(game._first_symbol.disabled, "The finished loom disables its editor")
	_expect(game.model.target == Model.PRESENTS_NEEDED - 1, "The finished loom rests on its last presented card")
	_expect(str(game._target_label.text).contains("LEDGER COMPLETE"), "and the panel closes the ledger")
	for i in 240:
		game._process(1.0 / 60.0)
		if result[0]:
			break
	_expect(result[0], "and the scene finishes with the win")
	_expect(str(result[1].get("axiom", "")).length() > 0 and result[1].has("x_rule"),
		"The win keeps the grammar for the loom in the room")
	game.queue_free()
	await process_frame


func _resume() -> void:
	var game: Control = load(SCENE).instantiate()
	game.resume_state = {"axiom": "F[+X]", "x_rule": 2, "f_rule": 1, "angle": 3,
		"iterations": 2, "target": 1}
	root.add_child(game)
	current_scene = game
	await process_frame
	await process_frame
	_expect(game.model.target == 1 and game.model.axiom == "F[+X]" and game.model.x_rule == 2
		and game.model.f_rule == 1 and game.model.angle == 3 and game.model.iterations == 2,
		"A resumed loom restores the card and the cutting")
	_expect(game._heat_bar.value > 0.0 and str(game._target_label.text).contains("CANDELABRA"),
		"and shows the resumed card with its heat")
	game.queue_free()
	await process_frame


func _room() -> void:
	Game.completed_minigames["lsystem"] = {"axiom": "X+F", "x_rule": 0, "f_rule": 0,
		"angle": 1, "iterations": 3}
	var room: Node3D = load(ROOM).instantiate()
	root.add_child(room)
	current_scene = room
	for i in 4:
		await physics_frame
	var loom := room.find_child("VineLoom", true, false) as Interactable
	_expect(loom != null and loom.minigame_id == "lsystem", "The Vine Loom stands in room 07")
	_expect(loom != null and loom.prompt == "Work the vine loom", "and its prompt names it")
	var chamber: Vector3 = room.architecture.rooms.seventh
	_expect(loom != null and (loom.global_position - chamber).length() < 4.0, "The loom is inside the pea garden")
	_expect(room.find_child("PeaGarden", true, false) != null, "and shares the room with Brother Gregor's beds")
	var plant_node := room.find_child("LoomPlant", true, false)
	_expect(plant_node != null, "The loom shows a plant")
	var m := Model.new()
	m.axiom = "X+F"; m.x_rule = 0; m.f_rule = 0; m.angle = 1; m.iterations = 3
	var dummy := StandardMaterial3D.new()
	var expected := Art.build(m.plant(), dummy, dummy, dummy, false, 0.014)
	var room_stems := _stem_transforms(plant_node)
	var expected_stems := _stem_transforms(expected)
	var same := room_stems.size() > 0 and room_stems.size() == expected_stems.size()
	if same:
		for s_i in room_stems.size():
			if not room_stems[s_i].is_equal_approx(expected_stems[s_i]):
				same = false
	_expect(same, "The loom builds the saved winning plant")
	expected.free()
	# A later win rebuilds it from the new grammar.
	Game.completed_minigames["lsystem"] = {"axiom": "X+[X]", "x_rule": 1, "f_rule": 1,
		"angle": 1, "iterations": 2}
	MiniGames.ended.emit("lsystem", {})
	await process_frame
	var m2 := Model.new()
	m2.axiom = "X+[X]"; m2.x_rule = 1; m2.f_rule = 1; m2.angle = 1; m2.iterations = 2
	var expected2 := Art.build(m2.plant(), dummy, dummy, dummy, false, 0.014)
	var room_stems2 := _stem_transforms(plant_node)
	var expected_stems2 := _stem_transforms(expected2)
	var same2 := room_stems2.size() > 0 and room_stems2.size() == expected_stems2.size()
	if same2:
		for s_i in room_stems2.size():
			if not room_stems2[s_i].is_equal_approx(expected_stems2[s_i]):
				same2 = false
	_expect(same2, "and rebuilds it after another win")
	expected2.free()
	room.queue_free()
	await process_frame


func _stem_transforms(root: Node) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for child in root.find_children("*", "MeshInstance3D", true, false):
		var view := child as MeshInstance3D
		if view.mesh is CylinderMesh and view.has_meta("loom_stem"):
			out.append(view.transform)
	return out


func _art_top(root: Node) -> float:
	var top := -INF
	for child in root.find_children("*", "MeshInstance3D", true, false):
		top = maxf(top, (child as Node3D).position.y)
	return top


func _expect(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		printerr("FAIL: %s" % what)
