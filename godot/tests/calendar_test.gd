extends "res://tests/test_suite.gd"
## The Count of Days: the engine is dead until fed jellies fly its coils, one notch each;
## then the game plays, is solvable by its own advice, resumes, and wins.
## Run: python3 tools/run_tests.py calendar

const ROOM := "res://scenes/room/room.tscn"
const Math := preload("res://minigames/calendar/calendar_math.gd")
var _checks := 0
var _failures := 0
var _game: Node
var _room: Node3D


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_game = root.get_node("Game")
	_game.flags.clear()
	_game.completed_minigames.clear()
	_rules()
	await _engine()
	await _play()
	_game.flags.clear()
	_game.completed_minigames.clear()
	print("Calendar: %d checks, %d failures" % [_checks, _failures])
	quit(0 if _failures == 0 else 1)


func _rules() -> void:
	_expect(Math.label(0) == "1 Imix" and Math.label(13) == "1 Ix" and Math.label(20) == "8 Imix", "13 days keeps the number; 20 keeps the name")
	var most := 0
	for from in [0, 7, 100]:
		for to in 260:
			var plan := Math.plan(from, to)
			_checks += 0
			if posmod(from + plan.day + plan.thirteen * 13 + plan.twenty * 20, 260) != to:
				_expect(false, "The plan from %d reaches %d" % [from, to])
			most = maxi(most, plan.day + plan.thirteen + plan.twenty)
	_expect(most <= 18, "No day is more than eighteen presses away (%d)" % most)
	var at := 0
	for target: int in Math.PLOTS:
		var plan := Math.plan(at, target)
		_expect(plan.day + plan.thirteen + plan.twenty <= 9, "Plot day %s is a short way off %s" % [Math.label(target), plan])
		at = target


func _engine() -> void:
	_room = load(ROOM).instantiate()
	root.add_child(_room)
	current_scene = _room
	for i in 6:
		await physics_frame
	var station: Node3D = _room.get_node("Challenge2")
	var player: Node3D = _room.get_node("Player")
	var jellies: Node3D = _room.get_node("Jellyfish")
	var sugar: Node3D = _room.get_node("Sugar")
	var chamber: Vector3 = _room.architecture.rooms.challenge2
	_expect(not station.ready_to_play() and station.prompt == "Examine the calendar engine", "The engine starts without charge")
	station.interact(player)
	await physics_frame
	_expect(not root.get_node("MiniGames").is_running(), "and says it is not ready instead of opening")
	for i in 3:
		var coil: Node3D = station.get_node("Coil%d" % i)
		_expect(coil.global_position.y - station.COIL_R > 1.7, "Coil %d is above head height" % i)
		_expect(coil.global_position.z < station.global_position.z and coil.global_position.z > chamber.z - 3.2, "and in front of the engine")

	jellies.set_process(false)
	sugar.cubes[0] = {"where": chamber + Vector3(-1.4, 0, -0.6), "state": "placed"}
	sugar.nodes[0].queue_free()
	sugar._stand(0)
	sugar.feed_jellies()
	var threaded := {}
	var spent: Array = []     # jellies that have given their notch
	var last := [0]
	var wrong := [0]
	jellies.passed_hoop.connect(func(hoop: int, jelly: Dictionary):
		threaded[hoop] = true
		var rise: int = station.charge - last[0]
		var new: bool = not spent.any(func(j: Dictionary) -> bool: return is_same(j, jelly) )
		if rise != 0 and (rise != 1 or not new):
			wrong[0] += 1
		if rise == 1:
			spent.append(jelly)
		last[0] = station.charge)
	for step in 4000:
		jellies.step(1.0 / 30.0)
		if station.ready_to_play():
			break
	_expect(threaded.size() >= 2, "Fed jellies fly the coils (%s)" % str(threaded.keys()))
	_expect(wrong[0] == 0 and station.charge == station.NEEDED, "Charge rises a notch per jelly to full (%d)" % station.charge)
	_expect(station.prompt == "Play the Count of Days" and station._state.text == "READY", "Then it can be played")
	_expect(_game.get_flag("calendar_charge") == station.NEEDED, "and the charge is kept")
	_room.queue_free()
	await process_frame


func _play() -> void:
	var puzzle: Node = load("res://minigames/calendar/calendar.tscn").instantiate()
	root.add_child(puzzle)
	current_scene = puzzle
	await physics_frame
	var result := [false]
	puzzle.finished.connect(func(r: Dictionary): result[0] = bool(r.get("won", false)))
	# The real input: face the 1 day stone and press.
	puzzle._theta = puzzle.ANGLES.day
	puzzle._update_camera()
	var key := InputEventAction.new()
	key.action = "interact"
	key.pressed = true
	puzzle._unhandled_input(key)
	_expect(puzzle.day == 1 and Math.label(puzzle.day) == "2 Ik'", "Pressing the day stone turns both wheels one step")
	puzzle.use("rain")
	_expect(puzzle.plot == 0 and "waits for" in puzzle._notice, "Rain on the wrong day says why")
	# Any plot may be watered first: go to the last one.
	var order := Math.PLOTS.size() - 1
	puzzle.day = Math.PLOTS[order]
	puzzle.use("rain")
	_expect(puzzle.grown[order] and puzzle.plot == 1 and not puzzle._solved, "The last plot can be watered first")
	puzzle.use("rain")
	_expect(puzzle.plot == 1 and "already" in puzzle._notice, "Watering it again says so")
	puzzle.day = 1
	puzzle._process(0.02)
	_expect(not puzzle._marker.visible and not "One way" in puzzle._hud.values.text, "No advice until asked")
	puzzle.use("help")
	_expect(puzzle._marker.visible and "One way" in puzzle._hud.values.text, "Help shows a way and marks a stone")
	for i in 30:
		if puzzle.next_stone() != "rain":
			puzzle.use(puzzle.next_stone())
		else:
			break
	puzzle.use("rain")
	_expect(puzzle.plot == 2 and puzzle.grown.count(true) == 2, "Following it waters another plot")
	for i in 30:
		puzzle._machine._process(0.1)
	var saved: Dictionary = puzzle.save_state()
	puzzle.queue_free()
	await process_frame
	puzzle = load("res://minigames/calendar/calendar.tscn").instantiate()
	puzzle.resume_state = saved
	root.add_child(puzzle)
	puzzle.finished.connect(func(r: Dictionary): result[0] = bool(r.get("won", false)))
	await physics_frame
	var both: Array = []
	for i in 3:
		if puzzle.grown[i]:
			both.append(i)
	_expect(puzzle.plot == 2 and puzzle.grown == saved.grown and puzzle._machine.grown(both[0]) == 1.0 and puzzle._machine.grown(both[1]) == 1.0,
		"It resumes with the day and whichever maize was grown")
	for harvest in 1:
		for i in 30:
			var next: String = puzzle.next_stone()
			puzzle.use(next)
			if next == "rain":
				break
	_expect(puzzle._solved and not result[0], "Three harvests solve it")
	puzzle._process(puzzle.FINALE)
	_expect(result[0], "and it is won")
	puzzle.queue_free()
	await process_frame


func _expect(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		printerr("FAIL: %s" % what)
