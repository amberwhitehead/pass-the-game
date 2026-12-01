extends "res://tests/test_suite.gd"
## The dressed rooms: the main hall's light court, 05 Calendar's wheel and open atrium, and 04 Workshop's machine
## room, whose racks are solid and whose doorway, portal ring and platform stay as they were.
## Run: python3 tools/run_tests.py hall_dressing

const ROOM := "res://scenes/room/room.tscn"
const Song := preload("res://audio/music/song.gd")
const Synth := preload("res://audio/music/synth.gd")
const MusicPlayer := preload("res://audio/music/music_player.gd")
const DenSong := preload("res://scenes/escape/observatory_song.gd")
var _checks := 0
var _failures := 0
var _room: Node3D


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game := root.get_node("Game")
	game.flags.clear()
	game.completed_minigames.clear()
	_room = load(ROOM).instantiate()
	root.add_child(_room)
	current_scene = _room
	for i in 5:
		await physics_frame
	_hall()
	_door_signs()
	_door_frames()
	_egypt()
	_calendar()
	_workshop()
	await _observatory()
	_room.queue_free()
	await process_frame
	print("Hall dressing: %d checks, %d failures" % [_checks, _failures])
	quit(0 if _failures == 0 else 1)


## Every chamber's door wears its number as dots.
func _door_signs() -> void:
	var counts: Array[int] = []
	for chamber: Node in _room.find_children("*Chamber", "Node3D", true, false):
		var found := chamber.find_children("*", "MeshInstance3D", true, false).filter(
			func(view: Node) -> bool: return view.is_in_group("door_pip")).size()
		if found:
			counts.append(found)
		for label: Label3D in chamber.find_children("*", "Label3D", true, false):
			_expect(not label.text.strip_edges().is_valid_int(), "No numerals on a door sign (%s)" % label.text)
	counts.sort()
	_expect(counts == [1, 2, 3, 4, 5, 6, 7, 8], "Eight doors show one to eight pips (%s)" % str(counts))


## Every chamber's frame is its own, with posts to bump into and the way left open.
func _door_frames() -> void:
	var styles := {}
	for frame: Node3D in _room.find_children("DoorFrame", "Node3D", true, false):
		styles[frame.get_meta("style")] = true
		var posts: Node = frame.get_parent().get_node("DoorpostCollision")
		_expect(posts.get_child_count() == 2, "%s keeps its two posts" % frame.get_meta("style"))
		var blocking := 0
		for view: MeshInstance3D in frame.find_children("*", "MeshInstance3D", true, false):
			var corners: PackedVector3Array = view.mesh.get_faces()
			for i in range(0, corners.size(), 3):
				var box := AABB(view.transform * corners[i], Vector3.ZERO).expand(view.transform * corners[i + 1]).expand(view.transform * corners[i + 2])
				blocking += int(box.position.x < 0.9 and box.end.x > -0.9 and box.position.y < 2.5 and box.end.y > 0.1)
		_expect(blocking == 0, "%s leaves the way through clear (%d)" % [frame.get_meta("style"), blocking])
	var signs := _room.find_children("HallSign*", "Node3D", true, false)
	var kinds := {}
	for board: Node3D in signs:
		kinds[board.get_meta("style")] = true
		for label: Label3D in board.find_children("*", "Label3D", true, false):
			_expect(label.shaded and not "AWAITS" in label.text, "A sign takes the room's light (%s)" % label.text)
	_expect(kinds.size() == 8, "Signs come in each room's materials (%d)" % kinds.size())
	_expect(_room.find_child("WallStencil", true, false) != null, "The hall's name is painted on its wall")
	_expect(styles.size() == 7, "Seven rooms have frames of their own, besides the Brothers' (%d)" % styles.size())


## The light court is all overhead, and the refraction emitter hasn't moved.
func _hall() -> void:
	var atrium: Node3D = _room.find_child("HallAtrium", true, false)
	_expect(atrium != null, "The main hall has its atrium")
	var bounds: AABB = atrium.get_meta("bounds")
	var lowest := bounds.position.y
	var highest := bounds.end.y
	_expect(highest > 10.0, "The dome rises well above the old ceiling (%.1f)" % highest)
	_expect(lowest > 4.2, "Nothing hangs into the player's view (%.2f)" % lowest)
	var emitter := preload("res://scenes/escape/optics_model.gd").world(Vector2.ZERO, 4.8)
	var found := false
	for view: MeshInstance3D in _room.find_children("*", "MeshInstance3D", true, false):
		if view.global_position.is_equal_approx(emitter) and view.mesh is CylinderMesh:
			found = true
	_expect(found, "The refraction emitter hangs where it did")


## The furnishings stay out of the way of the puzzle and its later visit.
func _observatory() -> void:
	var chamber: Node3D = _room.find_child("FutureNorthChamber", true, false)
	var den: Node3D = chamber.get_node_or_null("ObservatoryDen")
	_expect(den != null and den.get_node_or_null("SpaceWindow") != null and den.get_node_or_null("DjTable") != null,
		"The Observatory has its window into space and a DJ table")
	_expect(_room.find_child("ObservatoryBoard", true, false) != null, "The sigil board is still there")
	_expect(get_tree().get_nodes_in_group("code_rain").size() == 2, "Code falls on two panels only")
	_expect(den.find_child("JackChair", true, false) != null, "It has the ship's chair")
	var under: Node3D = den.find_child("Underfloor", true, false)
	_expect(under != null and under.get_child_count() > 60, "Cables and gear lie under the floor")
	var lids := chamber.get_children().filter(func(n: Node) -> bool: return n is MultiMeshInstance3D)
	_expect(lids.is_empty(), "with no solid floor tiles over them")
	var query := PhysicsRayQueryParameters3D.create(chamber.position + Vector3(-1.4, 1.0, 1.4), chamber.position + Vector3(-1.4, -1.0, 1.4))
	var hit: Dictionary = _room.get_world_3d().direct_space_state.intersect_ray(query)
	_expect(not hit.is_empty() and absf(hit.position.y) < 0.03, "and the grating still holds you up")
	var screen: Node3D = den.find_child("ConstructScreen", true, false)
	var chair: Node3D = den.find_child("JackChair", true, false)
	_expect(screen != null and screen.global_position.z > chair.global_position.z and absf(screen.global_position.x - chair.global_position.x) < 0.2,
		"with a screen on the wall in front of it")
	_expect(get_tree().get_nodes_in_group("vr_headset").size() >= 4, "and headsets about")
	var door_side: Array = get_tree().get_nodes_in_group("code_rain").filter(func(n: Node3D) -> bool:
		return n.global_position.z - chamber.global_position.z > 2.9 and (n as MeshInstance3D).mesh.size.y > 2.0)
	_expect(door_side.size() == 1, "The big code panel is on the door wall, met on the way out")
	_expect(get_tree().get_nodes_in_group("dj_bars").size() == 24, "The table front shows level bars")
	var at := chamber.position
	_expect(not _ray(at + Vector3(0, 1.0, 4.5), at + Vector3(0, 1.0, 0.8)), "Its doorway is clear")
	var song := Song.compile(DenSong.all().den, Synth.RATE)
	var seconds: float = song.length / float(Synth.RATE)
	_expect(song.errors.is_empty() and song.loop and seconds > 55.0, "The track compiles as a long loop %s %.1f s" % [song.errors, seconds])
	var peak := 0.0
	for frame: Vector2 in MusicPlayer.render(DenSong.all().den, seconds):
		peak = maxf(peak, absf(frame.x))
	_expect(peak > 0.1 and peak < 0.9, "It is audible and never clips (peak %.2f)" % peak)

	var music: Node = chamber.get_node("ObservatoryMusic")
	var player: Node3D = _room.get_node("Player")
	_expect(not music.is_playing(), "It is silent out in the hall")
	var bar: Node3D = get_tree().get_nodes_in_group("dj_bars")[3]
	var low := 10.0
	var high := 0.0
	for i in 60:
		await process_frame
		low = minf(low, bar.scale.y)
		high = maxf(high, bar.scale.y)
	_expect(high - low > 0.05, "yet the levels still jump (%.2f)" % (high - low))
	player.global_position = at + Vector3(0, 0, 1.6)
	for i in 10:
		await physics_frame
	await process_frame
	_expect(music.is_playing(), "Walking in starts the track")
	await _dj(den, music)
	player.global_position = Vector3(0, 0, 0)
	for i in 10:
		await physics_frame
	await process_frame
	_expect(not music.is_playing(), "Walking out stops it")
	await create_timer(2.0).timeout
	_expect(music.music == null, "and the player is put away")


## The table changes the music: tempo within limits, a wobble, and extra tracks.
func _dj(den: Node3D, music: Node) -> void:
	var player: Node3D = _room.get_node("Player")
	var tempo: Node = den.get_node("TempoPlatter")
	var wobble: Node = den.get_node("WobblePlatter")
	var pad: Node = den.get_node("Pad1")
	var voice: int = DenSong.FIRST_EXTRA + 1
	await process_frame
	var synth: Object = music.music._synths[0][1]
	_expect(synth._voices.size() == 10 and synth._voices[voice].volume == 0.0, "The extra tracks start silent")
	pad.interact(player)
	await process_frame
	await process_frame
	_expect(synth._voices[voice].volume > 0.0 and pad.prompt == "Drop the arpeggio", "A pad adds its track")
	pad.interact(player)
	await process_frame
	await process_frame
	_expect(synth._voices[voice].volume == 0.0, "and takes it away again")
	for i in 10:
		tempo.interact(player)
	_expect(music.bpm() == 140 and tempo.prompt == "Speed up (140 bpm)", "The tempo stops at its limit (%d)" % music.bpm())
	for i in 10:
		tempo.secondary(player)
	_expect(music.bpm() == 104, "and at the slow end (%d)" % music.bpm())
	await process_frame
	_expect(is_equal_approx(music.music._player.pitch_scale, music.tempo()), "The record plays at that speed")
	wobble.interact(player)
	wobble.interact(player)
	var low := 10.0
	var high := 0.0
	for i in 90:
		await process_frame
		low = minf(low, music.music._player.pitch_scale)
		high = maxf(high, music.music._player.pitch_scale)
	_expect(high - low > 0.05, "The wobble pushes the time back and forth (%.3f)" % (high - low))
	# Every control can be put under the crosshair from in front of the table.
	for control: Node3D in den.controls:
		var eye: Vector3 = control.global_position + Vector3(-1.0, 0.65, 0)
		var query := PhysicsRayQueryParameters3D.create(eye, eye + (control.global_position - eye) * 1.2)
		query.collide_with_areas = true
		var hit: Dictionary = _room.get_world_3d().direct_space_state.intersect_ray(query)
		_expect(not hit.is_empty() and hit.collider == control, "%s can be aimed at" % control.name)
	for i in 10:
		tempo.interact(player)
		wobble.secondary(player)


func _egypt() -> void:
	var chamber: Node3D = _room.find_child("EgyptChamber", true, false)
	_expect(chamber.get_node_or_null("EgyptQuarters") != null, "The Egypt room is furnished")
	var at := chamber.position
	_expect(not _ray(at + Vector3(0, 1.0, 4.5), at + Vector3(0, 1.0, 0.8)), "Its doorway and the way to the dais are clear")
	_expect(not _ray(at + Vector3(1.08, 1.25, 3.4), at + Vector3(2.85, 1.25, 0.4)), "The sun disc's beam path is clear")
	_expect(not _ray(at + Vector3(0.2, 0.6, 1.9), at + Vector3(1.0, 0.6, 1.5)), "The prism pedestal can be walked up to")
	_expect(_ray(at + Vector3(-1.2, 0.4, 1.4), at + Vector3(-3.0, 0.4, 1.4)), "The bed is solid")


func _calendar() -> void:
	var chamber: Node3D = _room.find_child("Challenge2Chamber", true, false)
	var atrium: Node3D = chamber.get_node_or_null("CalendarAtrium")
	_expect(atrium != null, "The Calendar room has its atrium")
	var wheel: Node3D = atrium.get_node_or_null("MayaCalendar")
	_expect(wheel != null and wheel.position.z > 2.9, "The calendar hangs on the back wall")
	var highest := 0.0
	var lids := 0
	for view: MeshInstance3D in chamber.find_children("*", "MeshInstance3D", true, false):
		var box: AABB = chamber.global_transform.affine_inverse() * view.global_transform * view.get_aabb()
		highest = maxf(highest, box.end.y)
		if box.size.x > 6.0 and box.size.z > 6.0 and box.position.y > 3.0 and box.position.y < 11.0:
			lids += 1
	_expect(highest > 11.0 and lids == 0, "Nothing closes the chamber below the atrium's roof")


func _workshop() -> void:
	var chamber: Node3D = _room.find_child("Challenge1Chamber", true, false)
	var machines: Node3D = chamber.get_node_or_null("MachineRoom")
	_expect(machines != null and machines.get_node_or_null("Carpet") != null, "The Workshop is a carpeted machine room")
	_expect(get_tree().get_nodes_in_group("workshop_crt").size() >= 2, "It has CRT screens")
	var cord: MeshInstance3D = machines.get_node("ExtensionCord")
	var run := cord.get_aabb()
	_expect(run.end.x > 2.9 and run.position.z < -4.0, "The cord runs from the east wall out into the hall")
	var station: Node3D = _room.get_node("Challenge1")
	var at := station.global_position
	_expect(at.is_equal_approx(chamber.position + Vector3(0, 0, 0.9)) and station.get_node_or_null("PortalRing") != null
		and station.get_node_or_null("Platform") != null, "The portal ring and platform are where they were")
	var centre := chamber.position + Vector3(0, 1.0, 0)
	_expect(not _ray(centre + Vector3(0, 0, -4.5), centre + Vector3(0, 0, -0.6)), "The doorway is clear")
	_expect(_ray(centre + Vector3(0, 0, -0.75), centre + Vector3(3.0, 0, -0.75)), "The east racks are solid")
	_expect(_ray(centre + Vector3(0, 0, -1.5), centre + Vector3(-3.0, 0, -1.5)), "The west racks are solid")


func _ray(from: Vector3, to: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from, to)
	return not _room.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _expect(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		printerr("FAIL: %s" % what)
