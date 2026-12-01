extends "res://tests/test_suite.gd"
## The hall's bystanders: all present, animated, clear of the doorways and the cards, and
## able to be talked to before going back to what they were doing.
## Run: python3 tools/run_tests.py hall_people

const ROOM := "res://scenes/room/room.tscn"
const People := preload("res://scenes/escape/hall_people.gd")
const Cards := preload("res://scenes/escape/card_cache.gd")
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
	for i in 10:
		await physics_frame
	var crowd: Node3D = _room.get_node("HallPeople")
	_expect(crowd.get_child_count() == People.PEOPLE.size(), "Everyone is in the hall")
	var women := 0
	for person: Node3D in crowd.get_children():
		_expect(person.find_children("*", "Skeleton3D", true, false).size() == 1 and person._body_anim != null
			and person._body_anim.is_playing(), "%s stands and breathes" % person.name)
		var at := person.global_position
		_expect(at.x > -17.7 and at.x < 10.8 and absf(at.z) < 7.7, "%s is in the main hall" % person.name)
		for card: Node3D in _room.get_node("FoundCards").get_children():
			if Vector2(at.x - card.global_position.x, at.z - card.global_position.z).length() < 1.2:
				_expect(false, "%s stands in front of a card" % person.name)
		for centre: Vector3 in _room.architecture.rooms.values():
			var mouth := Vector2(centre.x, centre.z - signf(centre.z) * 3.2) if absf(centre.z) > 5.0 else Vector2(11.0, 0)
			if Vector2(at.x, at.z).distance_to(mouth) < 1.8:
				_expect(person.name == "RomanGuard", "%s blocks a doorway" % person.name)
		women += int(person.name in ["MetricC", "MayanAstronomer", "EgyptianScribe", "RomanGuard"])
	_expect(women == 4, "Four new women are about")
	_expect(crowd.get_node("RomanGuard").global_position.distance_to(Vector3(11, 0, 0)) < 3.0, "A Roman guards the Roman gate")

	var scribe: Node3D = crowd.get_node("EgyptianScribe")
	var player: Node3D = _room.get_node("Player")
	player.global_position = scribe.global_position + Vector3(0, 0, 1.3)
	await physics_frame
	scribe.interact(player)
	await create_timer(0.5).timeout
	var dialogue: Node = root.get_node("Dialogue")
	_expect(dialogue.active and scribe._pose.busy == false, "Talking to someone stops their work")
	for i in 12:
		if dialogue.active:
			var press := InputEventAction.new()
			press.action = "interact"
			press.pressed = true
			Input.parse_input_event(press)
			for f in 3:
				await process_frame
	await create_timer(0.8).timeout
	_expect(not dialogue.active and scribe._pose.busy and absf(angle_difference(scribe.rotation.y, scribe.home_yaw)) < 0.05,
		"and they turn back to it afterwards")
	_room.queue_free()
	await process_frame
	game.flags.clear()
	print("Hall people: %d checks, %d failures" % [_checks, _failures])
	quit(0 if _failures == 0 else 1)


func _expect(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		printerr("FAIL: %s" % what)
