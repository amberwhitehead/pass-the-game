extends "res://tests/test_suite.gd"
## The west exit: sealed until every winnable minigame is won, then opened by a press,
## walkable out to the time machine, and still open after the hall reloads.
## Run: python3 tools/run_tests.py exit_courtyard

const ROOM := "res://scenes/room/room.tscn"
const ExitRules := preload("res://scenes/exit/exit_rules.gd")
var _checks := 0
var _failures := 0
var _room: Node3D
var _player: Node3D
var _game: Node


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	Engine.max_fps = 120
	_game = root.get_node("Game")
	_game.flags.clear()
	_game.completed_minigames.clear()
	await _load_room()
	var exit: Node3D = _room.exit_courtyard
	var door: Node3D = _room.get_node("DoorWest")
	_expect(ExitRules.required().size() == 6 and "arcade" not in ExitRules.required(), "Six winnable minigames are required")
	_expect(not door.unlocked and _blocked() and not exit.outside.visible, "The exit starts sealed with nothing outside shown")
	_expect("Roman Flow" in door.locked_message, "The refusal names what is left to pass")

	# All but one is not enough.
	var ids: Array = ExitRules.required()
	for id: String in ids.slice(1):
		_game.completed_minigames[id] = {"won": true}
	exit.refresh()
	_expect(not door.unlocked and _blocked(), "One test short keeps the exit sealed")
	_game.completed_minigames[ids[0]] = {"won": true}
	exit.refresh()
	_expect(door.unlocked and _blocked(), "Winning the last test unlocks, but does not open, the doors")
	_expect(_room.objective_console != null and preload("res://scenes/escape/objectives.gd").current().place == "exit", "The objective points to the exit")

	await _stand(Vector3(-9.6, 0, 0), PI / 2)
	_expect(_player.target == door and door.prompt == "Open the exit", "The crosshair names the exit")
	door.interact(_player)
	await physics_frame
	await physics_frame
	_expect(exit.is_open() and exit.outside.visible and not _blocked(), "Pressing the unlocked doors opens the way")
	_expect(_player.target != door, "Open doors offer nothing more to press")
	_expect(bool(_game.get_flag("exit_opened")), "The opened exit is saved")

	# Walk out on real physics until the dais stops the player.
	Input.action_press("move_up")
	await create_timer(2.5).timeout
	Input.action_release("move_up")
	for i in 5:
		await physics_frame
	_expect(_player.position.x < -12.5 and absf(_player.position.y) < 0.1, "The player can walk outside (%s)" % _player.position)
	_expect(Vector2(_player.position.x + 15.8, _player.position.z).length() > 1.8, "The machine is solid")
	_expect(_player.target == exit.machine, "The time machine can be targeted")
	exit.machine.interact(_player)
	_expect(exit.machine.surge > 0.0, "Inspecting spins the machine up")
	for wall: Array in [[Vector3(-15, 1, 4), Vector3(-15, 1, 6)], [Vector3(-15, 1, -4), Vector3(-15, 1, -6)], [Vector3(-18, 1, 3), Vector3(-21, 1, 3)]]:
		_expect(_ray(wall[0], wall[1]), "The courtyard is closed at %s" % wall[1])

	_room.queue_free()
	await process_frame
	await _load_room()
	_expect(_room.exit_courtyard.is_open() and _room.exit_courtyard.outside.visible and not _blocked(), "The exit stays open after reloading the hall")
	_room.queue_free()
	await process_frame
	_game.flags.clear()
	_game.completed_minigames.clear()
	print("Exit courtyard: %d checks, %d failures" % [_checks, _failures])
	quit(0 if _failures == 0 else 1)


func _load_room() -> void:
	_room = load(ROOM).instantiate()
	root.add_child(_room)
	current_scene = _room
	_player = _room.get_node("Player")
	await physics_frame
	await physics_frame


func _stand(at: Vector3, yaw: float) -> void:
	_player.position = at
	_player.rotation.y = yaw
	_player.camera.rotation.x = 0.0
	_player.velocity = Vector3.ZERO
	for i in 4:
		await physics_frame


func _blocked() -> bool:
	return _ray(Vector3(-10, 1.2, 0), Vector3(-12, 1.2, 0))


func _ray(a: Vector3, b: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(a, b, 1, [_player.get_rid()])
	query.collide_with_areas = false
	return not _room.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _expect(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		printerr("FAIL: " + what)
