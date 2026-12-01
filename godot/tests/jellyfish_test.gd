extends "res://tests/test_suite.gd"
## The hall's jellyfish: they roost on their own spots, lift off and flock within the air
## above head height, come home again, and the tuning desk changes and saves them.
## Run: python3 tools/run_tests.py jellyfish

const ROOM := "res://scenes/room/room.tscn"
const Jellyfish := preload("res://scenes/escape/jellyfish.gd")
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
	await _load()
	var swarm: Node3D = _room.get_node("Jellyfish")
	var panel: Node3D = _room.get_node("JellyPanel")
	_expect(swarm.homes.size() >= 80, "There are plenty of places to sit (%d)" % swarm.homes.size())
	_expect(swarm.flock.size() == 48 and swarm.get_node("Swarm").multimesh.instance_count == 48, "48 jellyfish, one batch")
	var spots := {}
	for jelly: Dictionary in swarm.flock:
		spots[jelly.home] = true
	_expect(spots.size() == 48, "Each has its own spot")
	for home: Vector3 in swarm.homes:
		if home.y < 4.0 or home.x < -18.0 or home.x > 11.0 or absf(home.z) > 8.0:
			_expect(false, "A roost is out of reach of the room (%s)" % home)

	# This suite is about flocking and roosting: take the food away (sugar_test feeds them).
	swarm.set_process(false)
	swarm.set_food([])
	for i in 1200:
		swarm.step(1.0 / 60.0)
	swarm.set_mode(1)
	var starts: Array = swarm.flock.map(func(j: Dictionary) -> Vector3: return j.at)
	var inside := true
	var moved := 0.0
	var began := Time.get_ticks_usec()
	for i in 600:
		swarm.step(1.0 / 60.0)
		for j: Dictionary in swarm.flock:
			var at: Vector3 = j.at
			if j.state == "fly" and (at.y < Jellyfish.FLOOR - 0.01 or at.y > 8.81 or at.x < Jellyfish.AIR.position.x - 0.01 or at.x > Jellyfish.AIR.end.x + 0.01 or absf(at.z) > 7.61 or not at.is_finite()):
				inside = false
	var each := (Time.get_ticks_usec() - began) / 600.0 / 1000.0
	for i in swarm.flock.size():
		moved += (swarm.flock[i].at as Vector3).distance_to(starts[i])
	_expect(swarm.flock.all(func(j: Dictionary) -> bool: return j.state == "fly"), "All up: every one takes off")
	_expect(inside, "They stay in the air above head height")
	_expect(moved / 48.0 > 1.0, "and travel (%.1f m on average)" % (moved / 48.0))
	print("Jellyfish: a step of 48 takes %.2f ms" % each)
	_expect(each < 8.0, "A step is cheap (%.2f ms)" % each)

	swarm.set_mode(2)
	for i in 2400:
		swarm.step(1.0 / 60.0)
	var home := 0
	for j: Dictionary in swarm.flock:
		home += int(j.state == "home" and (j.at as Vector3).is_equal_approx(j.home))
	_expect(home == 48, "All home: each returns to its own spot (%d)" % home)

	var count: Node = panel.rows.count.control
	count.interact(null)
	_expect(swarm.flock.size() == 56 and panel.rows.count.value.text == "56", "A press on the unit adds jellies")
	count.secondary(null)
	count.secondary(null)
	_expect(swarm.flock.size() == 40, "and the second press takes them away")
	for i in 20:
		panel.rows.chase.control.interact(null)
	_expect(swarm.params.chase == 5.0 and "5.00" in panel.rows.chase.control.prompt, "A setting stops at the end of its range")
	_expect(_game.get_flag("jelly_params").chase == 5.0, "Settings are saved")
	_room.queue_free()
	await process_frame
	await _load()
	_expect(_room.get_node("Jellyfish").params.chase == 5.0 and _room.get_node("Jellyfish").flock.size() == 40, "and come back")
	_room.get_node("JellyPanel").rows.reset.control.interact(null)
	_expect(_room.get_node("Jellyfish").flock.size() == 48 and _room.get_node("Jellyfish").params.chase == 0.3, "Reset restores them")

	var unit: Node3D = _room.get_node("JellyPanel")
	_expect(unit.global_position.z > 7.3 and unit.find_children("*", "Label3D", true, false).any(
		func(l: Label3D) -> bool: return l.text.begins_with("BLOOPS")), "It is BLOOPS, on the greeble wall")
	var hole: Rect2 = preload("res://scenes/escape/hub_details.gd").BLOOPS_HOLE
	var spill := 0
	for view: MeshInstance3D in unit.find_children("*", "MeshInstance3D", true, false):
		var box: AABB = view.global_transform * view.mesh.get_aabb()
		spill += int(box.position.y < hole.position.y - 0.02 or box.end.y > hole.end.y + 0.02
			or box.position.x < hole.position.x - 0.02 or box.end.x > hole.end.x + 0.02 or box.position.z < 7.64)
	_expect(spill == 0, "set into its hole in the wall, with no legs or overhang (%d)" % spill)
	for row: Dictionary in _room.get_node("JellyPanel").rows.values():
		var control: Node3D = row.control
		var eye: Vector3 = control.global_position + Vector3(0, 0.45, -1.1)
		var query := PhysicsRayQueryParameters3D.create(eye, eye + (control.global_position - eye) * 1.1)
		query.collide_with_areas = true
		var hit: Dictionary = _room.get_world_3d().direct_space_state.intersect_ray(query)
		_expect(not hit.is_empty() and hit.collider == control, "%s can be aimed at" % control.name)

	_room.queue_free()
	await process_frame
	_game.flags.clear()
	print("Jellyfish: %d checks, %d failures" % [_checks, _failures])
	quit(0 if _failures == 0 else 1)


func _load() -> void:
	_room = load(ROOM).instantiate()
	root.add_child(_room)
	current_scene = _room
	for i in 5:
		await physics_frame


func _expect(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		printerr("FAIL: %s" % what)
