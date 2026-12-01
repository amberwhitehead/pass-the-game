extends "res://tests/test_suite.gd"
## The Garden Engine in 3D: the cylindrical vine automaton (spiral, braid, preview,
## wrap), the deterministic ball, the heart and rim outcomes, saves, the camera's
## picking, the scene's focus/plant/grow/drop flow, and the station in room 07.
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
	_vine()
	_outcomes()
	_saves()
	await _scene()
	await _room()
	print("Pachinko: %d checks, %d failures" % [_checks, _failures])
	quit(0 if _failures == 0 else 1)


func _vine() -> void:
	var empty := Model.build_vine([], 0)
	_expect(empty.is_empty(), "An unplanted chamber has no vine")
	var root := Model.build_vine([0], 0)
	_expect(root.size() == 1, "One seed is one root node")
	var first: Dictionary = root[0]
	_expect(int(first.slot) == 0 and int(first.level) == 0 and int(first.ring) == 1 and int(first.dir) == 1,
		"A seed roots at its slot on the outer ring, turning clockwise on even slots")
	_expect(is_equal_approx(Model.position_of(first).y, Model.BASE_Y), "The root sits on the soil")

	for steps in range(1, 5):
		var vine := Model.build_vine([0], steps)
		_expect(vine.size() == steps + 1, "Generation %d adds one joint to a single strand" % steps)
		var top := 0
		for node: Dictionary in vine:
			top = maxi(top, int(node.level))
			var at := Model.position_of(node)
			var radius := Vector2(at.x, at.z).length()
			_expect(absf(radius - Model.RADII[int(node.ring)]) < 0.001, "Every joint stays on its ring")
			_expect(is_equal_approx(at.y, Model.BASE_Y + int(node.level) * Model.PITCH), "and at its level's height")
		_expect(top == steps, "The strand reaches level %d" % steps)

	var braid := Model.build_vine([0], 5)
	var branches := 0
	for node: Dictionary in braid:
		if bool(node.branch):
			branches += 1
	_expect(braid.size() == 7 and branches == 1, "The strand braids once at level four (%d nodes)" % braid.size())
	var twins := 0
	for node: Dictionary in braid:
		if int(node.parent) >= 0 and int(node.level) == 5:
			twins += 1
	_expect(twins == 2, "and splits into two strands")

	var odd := Model.build_vine([3], 3)
	_expect(int(odd[0].dir) == -1, "An odd slot turns anticlockwise")
	var wrapped := Model.build_vine([11], 1)
	var child: Dictionary = wrapped[1]
	_expect(int(child.slot) == 10, "The turn wraps round the twelve slots")
	_expect(Model.build_vine([0, 0, 0], 2).size() == Model.build_vine([0], 2).size(), "A seed cannot be planted twice")

	var m := Model.new()
	m.seeds.assign([3])
	m.steps = 5
	m.rebuild()
	_expect(m.preview.size() == 2, "The next generation is previewed (%d buds)" % m.preview.size())
	var expected_y := Model.BASE_Y + 6 * Model.PITCH
	for at: Vector3 in m.preview:
		_expect(is_equal_approx(at.y, expected_y), "Every preview bud is one level above the vine")
	_expect(m.live_count() == Model.build_vine([3], 5).size(), "The model's vine is the automaton's vine")

	# Changing the seed set recomputes the whole vine rather than patching it.
	m.plant(6)
	var with_six := m.live_count()
	m.lift(6)
	_expect(with_six > m.live_count() and m.seeds.size() == 1, "A lifted seed takes its strand with it")


func _outcomes() -> void:
	var plain := _sim([], 0)
	_expect(plain.pocket() == "rim", "An unplanted drop stays on the rim (%s)" % plain.pocket())
	var low := _sim([3], 0)
	_expect(low.pocket() == "rim", "A bare root does not catch the ball")
	var heart := _sim([1], 7)
	_expect(heart.won(), "Seed 1 at generation seven reaches the seed heart (r=%.2f)" % _radius(heart))
	var other := _sim([11], 11)
	_expect(other.won(), "A fully grown seed 11 does too (r=%.2f)" % _radius(other))
	var repeat := _sim([1], 7)
	_expect(repeat.pocket() == heart.pocket() and absf(repeat.elapsed - heart.elapsed) < 0.0001
		and repeat.ball_pos.distance_to(heart.ball_pos) < 0.0001, "The same vine and drop always land the same way")
	_expect(heart.trail.size() > 3, "The falling ball leaves a trail")
	_expect(heart.bounces > 0, "The ball really touches the vine (%d contacts)" % heart.bounces)

	var chunky := Model.new()
	chunky.seeds.assign([1])
	chunky.steps = 7
	chunky.rebuild()
	chunky.drop()
	while not chunky.is_done():
		chunky.advance(0.25)
	_expect(chunky.pocket() == "heart", "Quarter-second steps give the same result as fixed ones")


func _saves() -> void:
	var m := Model.new()
	m.seeds.assign([1, 3])
	m.steps = 4
	m.rebuild()
	var state: Dictionary = m.save_state()
	var restored := Model.new()
	restored.load_state(state)
	_expect(restored.seeds == m.seeds and restored.steps == 4, "A vine's seeds and generation round-trip")
	_expect(restored.live_count() == m.live_count(), "and rebuild the same vine")
	restored.load_state({"seeds": [99, 2, 2], "steps": 99})
	_expect(restored.seeds == [2] and restored.steps == Model.LEVELS - 1, "A broken save is clamped to the chamber")


func _scene() -> void:
	Input.action_release("interact")
	Input.action_release("secondary")
	var game: Control = load(SCENE).instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	await process_frame
	_expect(game.world != null and game.view.size.x > 0 and game.view.size.y > 0, "The 3D chamber and its viewport are built")
	_expect(game.world.camera != null and game.world.camera.current, "The chamber has a live camera")
	_expect(game.focus.kind == "seed" and int(game.focus.slot) == 2, "The soil ring's front socket starts focused")

	game._shift_focus(1, 0)
	_expect(game.focus.kind == "seed" and int(game.focus.slot) == 3, "Left/right chooses a socket")
	game._shift_focus(0, -1)
	_expect(game.focus.kind == "grow", "Up reaches the grow hoop")
	game._shift_focus(1, 0)
	_expect(game.focus.kind == "drop", "Left/right swaps the two controls")
	game._shift_focus(0, 1)
	_expect(game.focus.kind == "seed", "Down returns to the soil")

	var picked: Dictionary = game.world.nearest_stop(
		game.world.project(Model.socket_position(4) + Vector3(0, 0.10, 0)), 60.0)
	_expect(picked.get("kind", "") == "seed" and int(picked.get("slot", -1)) == 4,
		"The camera picks the socket under a screen point")
	var grow_pick: Dictionary = game.world.nearest_stop(
		game.world.project(game.world.stop_position("grow") + Vector3(0, 0.12, 0)), 60.0)
	_expect(grow_pick.get("kind", "") == "grow", "and the grow hoop")

	# A miss restores the planted chamber.
	game.process_mode = Node.PROCESS_MODE_DISABLED
	game.focus = {"kind": "drop", "slot": 0}
	game._activate()
	_expect(game.phase == "drop", "The lever starts a drop")
	for i in 400:
		game._process(1.0 / 60.0)
		if game.phase == "set":
			break
	_expect(game.phase == "set" and game.model.ball_pos.y > 4.0, "A rim miss puts the ball back in the chute")
	_expect(game.model.seeds.is_empty() and game.model.steps == 0, "and leaves the vine as it was")

	# Seed 1 grown seven times wins through the real scene.
	game.focus = {"kind": "seed", "slot": 1}
	game._activate()
	_expect(game.model.seeds == [1], "The main button plants the focused seed")
	game.focus = {"kind": "grow", "slot": 0}
	for i in 7:
		game._activate()
	_expect(game.model.steps == 7 and game.model.live_count() == Model.build_vine([1], 7).size(),
		"Grow runs the automaton seven generations")
	_expect(game.model.preview.size() > 0, "and keeps the next generation previewed")
	var result := [false]
	game.finished.connect(func(r: Dictionary): result[0] = bool(r.get("won", false)))
	game.focus = {"kind": "drop", "slot": 0}
	game._activate()
	for i in 600:
		game._process(1.0 / 60.0)
		if result[0]:
			break
	_expect(result[0], "The scene's heart win finishes the game")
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
	_expect(station.prompt == "Play Mendel's Pea Garden", "and its prompt names the machine")
	var chamber: Vector3 = room.architecture.rooms.seventh
	_expect((station.global_position - chamber).length() < 3.0, "The cabinet stands in bay seven")
	_expect(room.find_child("PachinkoParlour", true, false) != null, "Brother Gregor's pea garden is dressed")
	var monk: Node = room.get_node_or_null("BrotherGregor")
	_expect(monk != null and monk.npc_name == "Brother Gregor" and "pea" in str(monk.lines).to_lower(),
		"Brother Gregor stands by the beds talking about peas")
	room.queue_free()
	await process_frame


func _sim(seed_slots: Array, steps: int) -> RefCounted:
	var m := Model.new()
	m.seeds.assign(seed_slots)
	m.steps = steps
	m.rebuild()
	m.drop()
	var guard := 0
	while not m.is_done() and guard < 4000:
		m.advance(Model.STEP)
		guard += 1
	return m


func _radius(m: RefCounted) -> float:
	return Vector2(m.ball_pos.x, m.ball_pos.z).length()


func _expect(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		printerr("FAIL: %s" % what)
