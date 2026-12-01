extends "res://tests/test_suite.gd"
## Sugar cubes: found about the hall, carried, set on a floor, and eaten at by jellies,
## who follow the way into a chamber only when sugar is there. The cord feeds them too.
## Run: python3 tools/run_tests.py sugar

const ROOM := "res://scenes/room/room.tscn"
var _checks := 0
var _failures := 0
var _room: Node3D
var _player: Node3D
var _game: Node


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_game = root.get_node("Game")
	_game.flags.clear()
	await _load()
	var sugar: Node3D = _room.get_node("Sugar")
	var jellies: Node3D = _room.get_node("Jellyfish")
	_expect(sugar.cubes.size() == 5 and sugar.cubes.all(func(c: Dictionary) -> bool: return c.state == "waiting"), "Five cubes wait to be found")
	_expect(sugar.cord_end != Vector3.INF and jellies.food.size() == 1 and jellies.food[0].id == "cord", "The cord's end is already food")

	# Each can be seen and picked up from nearby.
	for i in 5:
		var cube: Node3D = sugar.nodes[i]
		var found := false
		for k in 16:
			var from := cube.global_position + Vector3(cos(TAU * k / 16.0), 0, sin(TAU * k / 16.0)) * 1.3
			await _look(Vector3(from.x, 0, from.z), cube.global_position + Vector3.UP * 0.05)
			if _player.target == cube:
				found = true
				break
		_expect(found, "Cube %d can be found and aimed at" % i)

	var first: Node3D = sugar.nodes[0]
	first.interact(_player)
	await physics_frame
	_expect(_room.inventory.held_item == "sugar" and sugar.cubes[0].state == "held", "Taking one puts it in your hand")
	sugar.nodes[1].interact(_player)
	_expect(sugar.cubes[1].state == "waiting", "Only one at a time")

	# Put it down in the middle of the hall with an ordinary press.
	await _look(Vector3(-5.0, 0, 0.0), Vector3(-3.6, 0, 0.0))
	_expect(_player.target == null and sugar.floor_spot() != Vector3.INF, "Looking at bare floor offers a spot")
	var press := InputEventAction.new()
	press.action = "interact"
	press.pressed = true
	_player._unhandled_input(press)
	await physics_frame
	_expect(_room.inventory.held_item == "" and sugar.cubes[0].state == "placed", "A press sets it down")
	_expect(absf(sugar.cubes[0].where.x + 3.6) < 0.2 and jellies.food.size() == 2, "where you looked, and the jellies know")

	jellies.set_process(false)
	var most := 0
	var fed := [0]
	jellies.fed.connect(func(id: String):
		if id == "cube0":
			fed[0] += 1)
	var sips := 0
	var low := 10.0
	for step in 1800:
		jellies.step(1.0 / 30.0)
		if step > 600:
			var diners: int = jellies.flock.filter(func(j: Dictionary) -> bool: return j.state in ["feed", "sip"] and j.meal.id == "cube0").size()
			most = maxi(most, diners)
			sips += int(diners >= 3)
		for j: Dictionary in jellies.flock:
			if j.state == "sip":
				low = minf(low, j.at.y)
	_expect(most >= 4 and sips > 900, "A steady stream heads for the cube (up to %d)" % most)
	_expect(fed[0] >= 8, "and they keep coming (%d fed in a minute)" % fed[0])
	_expect(low < 0.6, "reaching right down to it (%.2f)" % low)

	# Taking it back sends them away; putting it in a chamber draws them through the door.
	sugar.nodes[0].interact(_player)
	_expect(jellies.food.size() == 1 and jellies.flock.all(func(j: Dictionary) -> bool: return not (j.state in ["feed", "sip"] and j.meal.id == "cube0")),
		"Picking it up sends them off")
	var den: Vector3 = _room.architecture.rooms["future_north"]
	var inside: Array = jellies.flock.filter(func(j: Dictionary) -> bool: return absf(j.at.z) > 8.3)
	_expect(inside.is_empty(), "No jelly is in a chamber without sugar")
	await _look(den + Vector3(-1.0, 0, 2.2), den + Vector3(-1.5, 0, 0.8))
	_expect(sugar.try_place(_player), "It can go down in a chamber")
	var entered := 0
	var wall := 0
	for step in 1800:
		jellies.step(1.0 / 30.0)
		for j: Dictionary in jellies.flock:
			var at: Vector3 = j.at
			if at.z < -8.3:
				entered += 1
			# Crossing the hall's north wall only through the doorway.
			if absf(at.z + 8.0) < 0.12 and (absf(at.x - den.x) > 1.6 or at.y > 3.5):
				wall += 1
	_expect(entered > 100, "Jellies go into the chamber after it")
	_expect(wall == 0, "and always by the doorway (%d through the wall)" % wall)

	sugar.cubes[1] = {"where": Vector3(-21.0, 0, 2.0), "state": "placed"}
	sugar.feed_jellies()
	_expect(not jellies.food.any(func(f: Dictionary) -> bool: return f.id == "cube1"), "A cube left outdoors draws no jelly through the wall")
	sugar.cubes[1] = {"where": sugar.HIDDEN[1], "state": "waiting"}
	sugar._save()

	_room.queue_free()
	await process_frame
	await _load()
	var again: Node3D = _room.get_node("Sugar")
	_expect(again.cubes[0].state == "placed" and again.room_of(again.cubes[0].where) == "future_north", "A placed cube is remembered")
	_room.queue_free()
	await process_frame
	_game.flags.clear()
	print("Sugar: %d checks, %d failures" % [_checks, _failures])
	quit(0 if _failures == 0 else 1)


func _load() -> void:
	_room = load(ROOM).instantiate()
	root.add_child(_room)
	current_scene = _room
	_player = _room.get_node("Player")
	for i in 6:
		await physics_frame


func _look(feet: Vector3, at: Vector3) -> void:
	_player.global_position = feet
	_player.velocity = Vector3.ZERO
	await physics_frame
	var to: Vector3 = at - _player.camera.global_position
	_player.rotation.y = atan2(-to.x, -to.z)
	_player.camera.rotation.x = clampf(atan2(to.y, Vector2(to.x, to.z).length()), -1.0, 1.0)
	await physics_frame
	await physics_frame


func _expect(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		printerr("FAIL: %s" % what)
