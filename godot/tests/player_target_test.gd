extends "res://tests/test_suite.gd"
## What the crosshair is on is what gets targeted: the exit doors from point blank, and
## the optical stands from close up with others behind them.
## Run: python3 tools/run_tests.py player_target

const ROOM := "res://scenes/room/room.tscn"
var _checks := 0
var _failures := 0
var _room: Node3D
var _player: Node3D


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game := root.get_node("Game")
	game.flags.clear()
	game.completed_minigames.clear()
	_room = load(ROOM).instantiate()
	root.add_child(_room)
	current_scene = _room
	_player = _room.get_node("Player")
	for i in 10:
		await physics_frame
	var ticks := Engine.physics_ticks_per_second
	Engine.physics_ticks_per_second = 600  # Many viewpoints; step through them quickly.
	Engine.max_physics_steps_per_frame = 64
	await _doors()
	await _stands()
	await _glancing()
	Engine.physics_ticks_per_second = ticks
	Engine.max_physics_steps_per_frame = 8
	_room.queue_free()
	await process_frame
	game.flags.clear()
	print("Player target: %d checks, %d failures" % [_checks, _failures])
	quit(0 if _failures == 0 else 1)


## Walk right up to the exit and look straight ahead, at either leaf or the seam.
func _doors() -> void:
	var door: Node3D = _room.get_node("DoorWest")
	var missed: Array = []
	for x: float in [-17.55, -17.3, -17.0, -16.5, -16.0]:
		for z: float in [-0.9, 0.0, 0.9]:
			await _look_from(Vector3(x, 0, z), Vector3(-18.0, 1.55, z))
			if _player.target != door:
				missed.append("x%.2f z%.1f" % [x, z])
	_expect(missed.is_empty(), "The exit doors can be used from point blank to arm's length (missed %s)" % str(missed))


## Look at each stand's body, top and head from close by: the stand looked at is the one
## targeted, never one behind it.
func _stands() -> void:
	var devices: Dictionary = _room.optics.devices
	var wrong: Array = []
	var tried := 0
	for id: String in devices:
		var device: Node3D = devices[id]
		for height: float in [0.55, 0.93, 1.25]:
			if height > 1.1 and not _has_head(device):
				continue
			for distance: float in [0.6, 1.1]:
				for k in 8:
					var angle := TAU * k / 8.0
					var spot := device.global_position + Vector3(cos(angle), 0, sin(angle)) * distance
					await _look_from(Vector3(spot.x, 0, spot.z), device.global_position + Vector3.UP * height)
					# Only from places the player can actually stand and see it.
					if Vector2(_player.position.x - spot.x, _player.position.z - spot.z).length() > 0.05 or _walled(device, height):
						continue
					tried += 1
					var got: Node = _player.target.outline_root() if _player.target else null
					# A stand standing between the eye and this one is rightly picked.
					var nearer: bool = got != null and devices.values().has(got) \
						and Vector2(_player.position.x - got.global_position.x, _player.position.z - got.global_position.z).length() < distance - 0.25
					if got != device and not nearer:
						wrong.append("%s h%.2f d%.2f k%d -> %s" % [id, height, distance, k, got.name if got else "nothing"])
	_expect(tried > 200, "Plenty of views were tried (%d)" % tried)
	_expect(wrong.is_empty(), "Looking at a stand never targets one behind it (%d of %d wrong: %s)" % [wrong.size(), tried, str(wrong.slice(0, 8))])


## Close up and looking a little over a stand, or just beside it, still means that stand.
func _glancing() -> void:
	var devices: Dictionary = _room.optics.devices
	var wrong: Array = []
	var tried := 0
	for id: String in devices:
		var device: Node3D = devices[id]
		for aim: Vector2 in [Vector2(0, 1.45), Vector2(0, 1.6), Vector2(0.14, 0.9), Vector2(-0.14, 1.2)]:
			for distance: float in [0.55, 0.85]:
				for k in 8:
					var angle := TAU * k / 8.0
					var spot := device.global_position + Vector3(cos(angle), 0, sin(angle)) * distance
					var side := Vector3(-sin(angle), 0, cos(angle))
					await _look_from(Vector3(spot.x, 0, spot.z), device.global_position + Vector3.UP * aim.y + side * aim.x)
					if Vector2(_player.position.x - spot.x, _player.position.z - spot.z).length() > 0.05 or _walled(device, 1.25):
						continue
					tried += 1
					var got: Node = _player.target.outline_root() if _player.target else null
					if got != device and devices.values().has(got):
						# Fine if the other stand is the nearer one from here.
						if Vector2(_player.position.x - got.global_position.x, _player.position.z - got.global_position.z).length() > distance + 0.05:
							wrong.append("%s aim%s d%.2f k%d -> %s" % [id, aim, distance, k, got.name])
					elif got == null:
						wrong.append("%s aim%s d%.2f k%d -> nothing" % [id, aim, distance, k])
	_expect(tried > 300, "Plenty of glancing views (%d)" % tried)
	_expect(wrong.size() <= tried / 100, "A near miss still picks the stand in front (%d of %d wrong: %s)" % [wrong.size(), tried, str(wrong.slice(0, 8))])


func _has_head(device: Node3D) -> bool:
	var contents: Node = device.get_node_or_null("OpticalHead")
	return contents != null and contents.get_child_count() > 0


## True when a wall or other furniture, not a stand, is between the eye and the point.
func _walled(device: Node3D, height: float) -> bool:
	var query := PhysicsRayQueryParameters3D.create(_player.camera.global_position, device.global_position + Vector3.UP * height, 1, [_player.get_rid()])
	var hit: Dictionary = _room.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return false
	for other: Node in _room.optics.devices.values():
		if other.is_ancestor_of(hit.collider):
			return false
	return true


func _look_from(feet: Vector3, at: Vector3) -> void:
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
