extends "res://tests/test_suite.gd"
## The conference table: a couple of visitors at a time walk in on clear paths, sit with
## their things, and leave. Their mugs carry no words.
## Run: python3 tools/run_tests.py conference

const ROOM := "res://scenes/room/room.tscn"
const Conference := preload("res://scenes/escape/conference.gd")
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
	for i in 8:
		await physics_frame
	var table: Node3D = _room.get_node("Conference")
	_expect(table.guests.size() == 1 and table.guests[0].state == "seated", "Someone is already at the table")
	_expect(table.guests[0].things != null, "with something in front of them")

	# Visitors step out of bay seven's portal, which is scenery only.
	var portal: Node3D = _room.find_child("BayPortal", true, false)
	_expect(portal != null and portal.global_position.distance_to(Conference.WAY_IN[0] + Vector3(0, 1.45, 0)) < 1.0, "The visitors arrive at the bay's portal")
	_expect(portal.find_children("*", "CollisionObject3D", true, false).is_empty() and not portal is Interactable, "which the player cannot touch or use")

	# Every seat's walk is clear of walls and furniture.
	var skip: Array[RID] = [_room.get_node("Player").get_rid()]
	for body: StaticBody3D in _room.find_children("*", "StaticBody3D", true, false):
		if body.get_parent() is NPC:
			skip.append(body.get_rid())
	var probe := SphereShape3D.new()
	probe.radius = 0.25
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = probe
	query.exclude = skip
	query.collide_with_areas = false
	for seat in 4:
		var path: Array = Conference.way_to(seat)
		var bumps := 0
		for i in path.size() - 1:
			var a: Vector3 = path[i]
			var b: Vector3 = path[i + 1]
			var steps := ceili(a.distance_to(b) / 0.15)
			for k in steps + 1:
				query.transform = Transform3D(Basis.IDENTITY, a.lerp(b, float(k) / steps) + Vector3.UP * 0.5)
				bumps += int(not _room.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty())
		_expect(bumps == 0, "The walk to seat %d is clear (%d)" % [seat, bumps])

	table.set_physics_process(false)
	var most := 0
	var seated := {}
	var who := {}
	var left := 0
	var seen := {}
	var words := 0
	for step in 6000:
		table.step(1.0 / 20.0)
		most = maxi(most, table.guests.size())
		for guest: Dictionary in table.guests:
			seen[guest.npc.name] = true
			who[guest.npc.npc_name] = true
			if guest.state == "seated":
				seated[guest.seat] = true
			elif guest.state == "going":
				left += 1
		if step % 500 == 0:
			for mug: Node in table.find_children("Mug*", "Node3D", true, false):
				words += int(mug.has_meta("words"))
	_expect(most == 2, "A couple at a time (%d)" % most)
	_expect(seen.size() >= 5 and seated.size() >= 3 and left > 0, "They come and go, filling different chairs (%d visitors, %d chairs)" % [seen.size(), seated.size()])
	_expect(words == 0, "No jokes on the mugs they carry")
	_expect(who.size() >= mini(seen.size(), Conference.GUESTS.size()), "Everyone has a turn before anyone repeats (%d)" % who.size())
	var meshes := 0
	for entry: Array in Conference.GUESTS:
		var body: Node = entry[0].instantiate()
		meshes += int(not body.find_children("*", "Skeleton3D", true, false).is_empty())
		body.free()
	_expect(meshes == Conference.GUESTS.size() and meshes >= 8, "Eight rigged travellers (%d)" % meshes)
	_room.queue_free()
	await process_frame
	game.flags.clear()
	print("Conference: %d checks, %d failures" % [_checks, _failures])
	quit(0 if _failures == 0 else 1)


func _expect(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		printerr("FAIL: %s" % what)
