extends "res://tests/test_suite.gd"
## The six little aliens: half height, hosting the eighth room, wandering the hall on
## clear paths with at least one always at home.
## Run: python3 tools/run_tests.py aliens

const ROOM := "res://scenes/room/room.tscn"
var _checks := 0
var _failures := 0
var _room: Node3D


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game := root.get_node("Game")
	game.flags.clear()
	_room = load(ROOM).instantiate()
	root.add_child(_room)
	current_scene = _room
	for i in 12:
		await physics_frame
	var crew: Node3D = _room.get_node("Aliens")
	_expect(crew.aliens.size() == 6, "Six aliens")
	var home: int = crew.aliens.filter(func(a: Node3D) -> bool: return crew.at_home(a)).size()
	_expect(home == 6, "All begin in the eighth room (%d)" % home)
	var alien: Node3D = crew.aliens[0]
	var tall := 0.0
	for mesh: MeshInstance3D in alien.find_children("*", "MeshInstance3D", true, false):
		tall = maxf(tall, (mesh.global_transform * mesh.get_aabb()).end.y)
	_expect(tall > 0.75 and tall < 1.15, "Half the height of everyone else (%.2f m)" % tall)
	# They open in a meeting: a ring, facing in, breaking up one at a time.
	var middle: Vector3 = _room.architecture.rooms.eighth + crew.MEETING
	var facing := 0
	for a: Node3D in crew.aliens:
		var to := (middle - a.position).normalized()
		facing += int(a.global_basis.z.dot(to) > 0.97 and a.position.distance_to(middle) < 0.8)
	_expect(facing == 6, "All six stand in a ring facing each other (%d)" % facing)
	var waits: Array = crew.aliens.map(func(a: Node3D) -> float: return a.rest)
	var apart := 100.0
	for i in 5:
		apart = minf(apart, waits[i + 1] - waits[i])
	_expect(waits[0] > 2.0 and apart > 2.0, "and leave one by one")
	var reachable := 0
	for i in range(crew.home_count + 1, crew.spots.size()):
		reachable += int(crew.route(alien.position, i).size() > 1)
	_expect(reachable >= 15, "They can walk to most of the hall from home (%d spots)" % reachable)

	# A long stretch of their day, stepped directly.
	crew.set_physics_process(false)
	var seen_out := {}
	var seen_home := {}
	var least_home := 6
	var longest_stay := {}
	var stay := {}
	var strayed := 0
	for step in 30000:
		crew._physics_process(1.0 / 20.0)
		var inside := 0
		for a: Node3D in crew.aliens:
			if crew.at_home(a):
				inside += 1
				seen_home[a.name] = int(seen_home.get(a.name, 0)) + 1
				stay[a.name] = float(stay.get(a.name, 0.0)) + 0.05
				longest_stay[a.name] = maxf(longest_stay.get(a.name, 0.0), stay[a.name])
			else:
				stay[a.name] = 0.0
				if absf(a.position.z) < 7.5:
					seen_out[a.name] = true
			var p := a.position
			if p.x < -17.8 or p.x > 10.9 or absf(p.z) > 14.5:
				strayed += 1
		least_home = mini(least_home, inside)
	_expect(least_home >= 1, "The room is never empty (%d)" % least_home)
	_expect(seen_out.size() == 6 and seen_home.size() == 6, "Every one of them goes out and comes back (%d out, %d home)" % [seen_out.size(), seen_home.size()])
	var worst: float = longest_stay.values().max()
	_expect(worst < 400.0, "None is stuck at home (longest stay %.0f s of 1500)" % worst)
	_expect(strayed == 0, "None strays out of the building")
	_room.queue_free()
	await process_frame
	game.flags.clear()
	print("Aliens: %d checks, %d failures" % [_checks, _failures])
	quit(0 if _failures == 0 else 1)


func _expect(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		printerr("FAIL: %s" % what)
