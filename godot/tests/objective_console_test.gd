extends "res://tests/test_suite.gd"
## The "next test" card on the front desk: it shows the current objective, follows the
## flags as they change, and when used has the officer on duty point their arm at that
## objective's place. The officers take turns at the desk.

const Objectives := preload("res://scenes/escape/objectives.gd")

var _checks := 0
var _failures := 0
var _game: Node
var _room: Node3D


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Engine.time_scale = 4.0
	root.size = Vector2i(1280, 720)
	_game = root.get_node("Game")
	_game.autosave = false
	_game.save_path = ""
	_game.flags.clear()
	_game.set_flag("room_visited")
	_room = load("res://scenes/room/room.tscn").instantiate()
	root.add_child(_room)
	current_scene = _room
	await physics_frame
	var console: Node3D = _room.objective_console
	_expect(console != null and console.is_in_group("interactable"), "The card is in the hall and can be used")
	_expect(console.global_position.y == 0.0 and console.global_position.distance_to(_room.get_node("Player").global_position) < 4.0,
		"It is near where the player comes in")
	_expect(console._text.text == Objectives.current().text and "EGYPT" in console._chapter.text, "It shows the first objective")
	_expect(not _hud_mentions("FIELD NOTES"), "The top-left objective panel is gone")
	var pads := not Input.get_connected_joypads().is_empty()  # This machine may have a pad plugged in.
	_expect(_room.hud._interact_label().begins_with("pad:r1:") if pads else _room.hud._interact_label() == "Click", "The prompt says Click, or shows R1 with a controller plugged in")
	_expect(_room.hud._secondary_label().begins_with("pad:r2:") if pads else _room.hud._secondary_label() == "Right-click", "...and Right-click, or R2, for a second action")
	var drift := InputEventJoypadMotion.new()
	drift.device = 2
	drift.axis = JOY_AXIS_LEFT_X
	drift.axis_value = 0.08
	Input.parse_input_event(drift)
	await process_frame
	_expect(_room.hud._interact_key != "pad", "A drifting stick doesn't count as using the controller")
	var press := InputEventJoypadButton.new()
	press.device = 2
	press.button_index = JOY_BUTTON_DPAD_UP
	press.pressed = true
	Input.parse_input_event(press)
	await process_frame
	press.pressed = false
	Input.parse_input_event(press)
	await process_frame
	_expect(_room.hud._interact_label().begins_with("pad:r1:") != Input.get_connected_joypads().is_empty(),
		"The prompt says R1 only while a controller is plugged in")
	var key := InputEventKey.new()
	key.keycode = KEY_SHIFT
	key.pressed = true
	Input.parse_input_event(key)
	await process_frame
	key.pressed = false
	Input.parse_input_event(key)
	await process_frame

	await _r2_taps()
	await _shrugs()
	await _aim_at_stands()
	await _point_at(console, _room.get_node("Challenge4").global_position, "Egypt's station")
	await _watches()
	_desk_reach()

	_game.set_flag("escape_prism_solved")
	await process_frame
	_expect("ROMAN" in console._chapter.text, "Solving the beam updates the console")
	await _point_at(console, _room.get_node("Challenge5").global_position, "Roman Flow's station")

	# Always the next test not yet won, in room order.
	for id in ["turing", "newton"]:
		_game.record_win(id, {"won": true})
	MiniGames.ended.emit("turing", {"won": true})
	await process_frame
	_expect("BROTHERS" in console._chapter.text and Objectives.current().place == "cards", "With Roman Flow won, the card moves on to the Brothers")
	await _point_at(console, _room.get_node("Challenge3").global_position, "the card table")
	MiniGames.ended.emit("cards", {"won": true})
	_expect("little_brother" in _game.collected_cards and "little_brother" in preload("res://minigames/cards/deck_progression.gd").build(_game.collected_cards), "Beating Little Brother earns his card, which joins the deck")
	MiniGames.ended.emit("cards", {"won": true})
	_expect(_game.collected_cards.count("little_brother") == 1, "once")
	for id in ["cards", "cards_older", "workshop"]:
		_game.record_win(id, {"won": true})
	MiniGames.ended.emit("workshop", {"won": true})
	await process_frame
	_expect("CALENDAR" in console._chapter.text, "and then to the first one still open, whichever order they were won in")
	await _point_at(console, _room.get_node("Challenge2").global_position, "the calendar")
	for id in ["calendar", "observatory", "peas"]:
		_game.record_win(id, {"won": true})
	MiniGames.ended.emit("peas", {"won": true})
	await process_frame
	_expect(not _game.completed_minigames.has("lsystem")
		and "lsystem" not in preload("res://scenes/exit/exit_rules.gd").required(),
		"The Vine Loom is an optional playground")
	_expect(Objectives.current().place == "exit" and "HOME" in console._chapter.text.to_upper(),
		"Every required test won, it points at the exit")

	_room.queue_free()
	await process_frame
	_game.flags.clear()
	Engine.time_scale = 1.0
	print("Objective console: %d checks, %d failures" % [_checks, _failures])
	quit(1 if _failures else 0)


func _point_at(console: Node3D, place: Vector3, what: String) -> void:
	var roster: Node = _room.roster
	var officer: Node3D = roster.on_desk()
	console.interact(_room.get_node("Player"))
	await process_frame
	_expect(console.pointing, "Using it starts the officer pointing at %s" % what)
	await create_timer(roster.RAISE + 1.0).timeout
	var pose: Node = roster.pose_of(officer)
	var shoulder := officer.global_position + Vector3.UP
	var want := (place + Vector3.UP - shoulder).normalized()
	var aim: Vector3 = pose.arm_direction()
	_expect(aim.dot(want) > 0.95, "Their arm points toward %s (%.3f)" % [what, aim.dot(want)])
	for frame in 900:
		if not console.pointing:
			break
		await process_frame
	_expect(not console.pointing and pose.point_weight == 0.0, "Then the arm comes down")


## The keyboard and telephone are where whoever sits there can use them.
func _desk_reach() -> void:
	var desk: Node3D = _room.entry_desk
	var officer: Node3D = _room.roster.on_desk()
	var hips: Vector3 = officer.global_position
	var keys: Node3D = desk.get_node("Keyboard")
	var phone: Node3D = desk.get_node("Telephone")
	for thing: Node3D in [keys, phone]:
		var flat := thing.global_position - hips
		_expect(Vector2(flat.x, flat.z).length() < 0.66 and flat.x < -0.3, "%s is within the seated officer's reach, in front of them" % thing.name)
	_expect(keys.global_position.z > hips.z and phone.global_position.z < hips.z, "Keyboard by the left hand, telephone by the right")


func _watches() -> void:
	var roster: Node = _room.roster
	var seen: Array = []
	for turn in 3:
		var officer: Node3D = roster.on_desk()
		seen.append(officer.name)
		var others: Array = roster.officers.filter(func(o: Node3D) -> bool: return o != officer)
		_expect(officer.position.is_equal_approx(roster.SEAT) and others.all(func(o: Node3D) -> bool: return o.position in roster.POSTS)
			and others[0].position != others[1].position, "%s sits; the other two flank the exit" % officer.name)
		roster.next_watch()
	_expect(seen == [&"Major", &"Colonel", &"Captain"], "All three take a turn (%s)" % str(seen))


## Looking straight at a stand targets that stand, even when a neighbour's knob is nearer
## in angle; the target gets a white outline, and the stand wears its letter.
func _aim_at_stands() -> void:
	var player = _room.get_node("Player")
	var devices: Dictionary = _room.optics.devices
	# Stand M beside D was the worst case: from its D side the old angle-only rule picked
	# D's knob more than half the time. Walk round each and look straight at its body.
	for id in ["M", "D", "K", "A"]:
		var dev: Node3D = devices[id]
		var body: Vector3 = dev.global_position + Vector3(0, 0.55, 0)
		var views := 0
		var wrong: Array = []
		for r in [1.2, 1.7]:
			for k in 16:
				var ang: float = TAU * k / 16.0
				var spot: Vector3 = dev.global_position + Vector3(cos(ang), 0, sin(ang)) * r
				player.global_position = Vector3(spot.x, 0, spot.z)
				player.velocity = Vector3.ZERO
				await physics_frame
				var to: Vector3 = body - player.camera.global_position
				player.rotation.y = atan2(-to.x, -to.z)
				player.camera.rotation.x = atan2(to.y, Vector2(to.x, to.z).length())
				await physics_frame
				await physics_frame
				var hit: Dictionary = player._crosshair_hit(-player.camera.global_basis.z)
				if hit.is_empty() or not dev.is_ancestor_of(hit.collider):
					continue  # Something else is in the way from here.
				views += 1
				var got = player.target.outline_root().get("device_id") if player.target != null else null
				# A stand nearer the eye, truly in the way of the crosshair, is rightly picked.
				var nearer: bool = got != null and devices.has(got) \
					and (devices[got] as Node3D).global_position.distance_to(player.global_position) < r - 0.25
				if got != id and not nearer:
					wrong.append("%s from r%.1f/%d" % [got, r, k])
		_expect(views > 10 and wrong.is_empty(), "Looking straight at stand %s targets it (%d views; wrong: %s)" % [id, views, wrong])
		if player.target != null:
			var outlined := 0
			for m in player.target.outline_root().find_children("*", "MeshInstance3D", true, false):
				if (m as MeshInstance3D).material_overlay != null:
					outlined += 1
			_expect(outlined > 3, "The targeted stand is outlined (%d meshes)" % outlined)
		var letters := dev.find_children("*", "Label3D", true, false).filter(func(l): return l.text == id)
		_expect(letters.size() == 1, "Stand %s wears its letter" % id)
	player.global_position = Vector3(-16.5, 0, .4)
	for f in 3: await physics_frame


## Trying something that does nothing here gets a shrug: B on a controller with nothing to
## go back from (instead of the menu), using nothing, an empty mount with empty hands.
## Square is the second action, like R2.
func _shrugs() -> void:
	var player = _room.get_node("Player")
	var hands: Array = player.get_tree().get_nodes_in_group("player_feedback")
	_expect(hands.size() == 1, "The hands listen for shrugs")
	var b := InputEventJoypadButton.new()
	b.device = 2
	b.button_index = JOY_BUTTON_B
	b.pressed = true
	hands[0].shrug_t = -1.0
	_room._unhandled_input(b)
	_expect(hands[0].shrug_t >= 0.0 and not root.get_node("PauseMenu").is_open(), "Circle with nothing to go back from shrugs, no menu")
	hands[0].shrug_t = -1.0
	_room.optics.exchange_item("C")  # An empty prism socket, empty hands.
	_expect(hands[0].shrug_t >= 0.0, "Using an empty socket with empty hands shrugs")
	var square := InputEventJoypadButton.new()
	square.device = 2
	square.button_index = JOY_BUTTON_X
	square.pressed = true
	_expect(square.is_action("secondary"), "Square is the second action, like R2")


## R2 is analog: a tap that rises and falls between two game ticks still takes, once;
## a trigger hovering around the threshold doesn't take twice.
func _r2_taps() -> void:
	var player = _room.get_node("Player")
	var dummy := _Taker.new()
	dummy.secondary_prompt = "Take it"
	_room.add_child(dummy)
	for values in [[0.0, 0.8, 0.0], [0.0, 0.4, 0.3, 0.38, 0.32, 0.0]]:
		dummy.taken = 0
		for v in values:
			player.target = dummy  # Normally set by looking at it each tick.
			var m := InputEventJoypadMotion.new()
			m.device = 2
			m.axis = JOY_AXIS_TRIGGER_RIGHT
			m.axis_value = v
			player._unhandled_input(m)
		_expect(dummy.taken == 1, "R2 %s takes exactly once (%d)" % [values, dummy.taken])
	dummy.queue_free()


class _Taker extends Interactable:
	var taken := 0
	func secondary(_p: Node3D) -> void:
		taken += 1


func _hud_mentions(text: String) -> bool:
	for label in _room.hud.find_children("*", "Label", true, false):
		if text in (label as Label).text:
			return true
	return false


func _expect(ok: bool, description: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		push_error(description)
