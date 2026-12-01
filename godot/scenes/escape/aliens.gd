extends Node3D
## Six aliens host the eighth room. All of them come and go, wandering the hall along a web
## of spots that are checked to be clear, but the room is never left empty: the last one
## in it cannot go until another has come in, and if it has waited a while one is called
## home to relieve it.

const NpcScene := preload("res://scenes/room/npc.tscn")
const Alien := preload("res://scenes/escape/alien.gd")
const Model := preload("res://assets/characters/alien.glb")
const NAMES := ["Zib", "Quorra", "Plim", "Ossik", "Nim", "Vel"]
const ROOM_ID := "eighth"
## Out in the hall; the web joins those that can see each other. The laser puzzle's floor,
## the way in and the desk are left alone.
const HALL := [Vector3(-9.5, 0, 3.2), Vector3(-6.5, 0, 3.4), Vector3(-3.0, 0, 3.0), Vector3(0.0, 0, 4.2), Vector3(3.0, 0, 4.6),
	Vector3(7.0, 0, 4.8), Vector3(9.4, 0, 4.2), Vector3(-9.5, 0, -3.2), Vector3(-6.0, 0, -3.6), Vector3(-3.0, 0, -3.0),
	Vector3(0.0, 0, -4.4), Vector3(-0.5, 0, -0.8), Vector3(-5.0, 0, 0.2), Vector3(-8.4, 0, 0.0), Vector3(0.0, 0, 1.8),
	Vector3(-12.5, 0, 3.6), Vector3(-12.5, 0, -3.6), Vector3(-15.3, 0, 4.0), Vector3(-15.3, 0, -4.4)]
## Inside the room, about its middle; the last is the doorway, just outside.
const INSIDE := [Vector3(-2.0, 0, -1.0), Vector3(2.0, 0, -1.0), Vector3(-2.0, 0, 1.6), Vector3(2.0, 0, 1.6), Vector3(0.0, 0, -1.6)]
const DOOR := Vector3(0, 0, -4.2)
## The meeting they are just finishing when the hall opens: a ring, all facing in.
const MEETING := Vector3(0, 0, -1.55)
const RING := 0.68
const RELIEF_AFTER := 14.0   ## Alone this long, someone is called home.
const FIRST_AWAY := 5.0       ## Seconds before the first walks off...
const NEXT_AWAY := 3.5        ## ...and between the others.

var aliens: Array = []
var spots: Array[Vector3] = []   ## The room's spots first, then the doorway, then the hall.
var home_count := INSIDE.size()
var links: Array = []            ## Per spot, the spots it can walk to directly.
var _alone := 0.0                ## How long one alien has had the room to itself.
var _centre := Vector3.ZERO
var _random := RandomNumberGenerator.new()
var _ready_to_walk := false
var _player: Node3D


func configure(centre: Vector3, player: Node3D) -> void:
	_centre = centre
	_player = player


func _ready() -> void:
	name = "Aliens"
	_random.seed = 51
	for offset: Vector3 in INSIDE:
		spots.append(_centre + offset)
	spots.append(_centre + DOOR)
	for point: Vector3 in HALL:
		spots.append(point)
	for i in NAMES.size():
		var alien: Node = NpcScene.instantiate()
		alien.set_script(Alien)
		alien.name = NAMES[i]
		alien.npc_name = NAMES[i]
		alien.model = Model
		alien.lines.assign([["Welcome to the eighth room. It is not finished. Neither is time.",
			"We are six so that one of us is always home.", "Your jellies are lovely. Ours bite.",
			"We came for the cards and stayed for the plumbing.", "Is it Tuesday? We only travel to Tuesdays.",
			"Mind the cord. It tickles."][i]])
		var angle := TAU * i / NAMES.size()
		alien.position = _centre + MEETING + Vector3(sin(angle), 0, cos(angle)) * RING
		alien.rotation.y = angle + PI  # facing the middle
		alien.rest = FIRST_AWAY + i * NEXT_AWAY
		alien.player = _player
		add_child(alien)
		aliens.append(alien)
	_link.call_deferred()


## Joins every pair of nearby spots with nothing solid between them.
func _link() -> void:
	for i in 3:
		await get_tree().physics_frame
	var space := get_world_3d().direct_space_state
	var body := SphereShape3D.new()
	body.radius = 0.28
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = body
	var skip: Array[RID] = [_player.get_rid()]
	for alien: Node in aliens:
		skip.append((alien.get_node("Blocker") as StaticBody3D).get_rid())
	query.exclude = skip
	query.collide_with_areas = false
	links.clear()
	for i in spots.size():
		links.append([])
	for i in spots.size():
		for j in range(i + 1, spots.size()):
			var a := spots[i]
			var b := spots[j]
			if a.distance_to(b) > 7.5:
				continue
			# The room is only reached through its doorway.
			if (i < home_count) != (j < home_count) and i != home_count and j != home_count:
				continue
			var clear := true
			var steps := ceili(a.distance_to(b) / 0.2)
			for k in steps + 1:
				query.transform = Transform3D(Basis.IDENTITY, a.lerp(b, float(k) / steps) + Vector3.UP * 0.42)
				if not space.intersect_shape(query, 1).is_empty():
					clear = false
					break
			if clear:
				links[i].append(j)
				links[j].append(i)
	_ready_to_walk = true


## The shortest way from the spot nearest `from` to spot `goal`.
func route(from: Vector3, goal: int) -> Array:
	var start := 0
	for i in spots.size():
		if from.distance_squared_to(spots[i]) < from.distance_squared_to(spots[start]) and not links[i].is_empty():
			start = i
	var came := {start: -1}
	var queue := [start]
	while not queue.is_empty():
		var at: int = queue.pop_front()
		if at == goal:
			break
		for next: int in links[at]:
			if not came.has(next):
				came[next] = at
				queue.append(next)
	if not came.has(goal):
		return []
	var path: Array = []
	var step := goal
	while step != -1:
		path.push_front(spots[step])
		step = came[step]
	return path


func at_home(alien: Node3D) -> bool:
	var offset := alien.position - _centre
	return absf(offset.x) < 3.1 and absf(offset.z) < 3.1


## Inside and not on the way out.
func staying(alien: Node3D) -> bool:
	if not at_home(alien):
		return false
	if alien.path.is_empty():
		return true
	var end: Vector3 = alien.path[alien.path.size() - 1]
	var offset := end - _centre
	return absf(offset.x) < 3.1 and absf(offset.z) < 3.1


func _minding(except: Node3D = null) -> int:
	var count := 0
	for alien: Node3D in aliens:
		if alien != except and staying(alien):
			count += 1
	return count


func _physics_process(delta: float) -> void:
	if not _ready_to_walk or MiniGames.is_running():
		return
	for alien: Node3D in aliens:
		var arrived: bool = alien.advance(delta)
		if arrived:
			alien.rest = _random.randf_range(2.0, 9.0)
		elif alien.path.is_empty() and alien.rest <= 0.0 and not alien.chatting:
			_set_off(alien)
	_alone = _alone + delta if _minding() <= 1 else 0.0
	if _alone > RELIEF_AFTER:
		_alone = 0.0
		_call_home()


## Sends someone who is out back to the room.
func _call_home() -> void:
	var out: Array = aliens.filter(func(a: Node3D) -> bool: return not staying(a) and not a.chatting and not at_home(a))
	if out.is_empty():
		return
	var alien: Node3D = out[_random.randi() % out.size()]
	_go(alien, _random.randi() % home_count)


func _set_off(alien: Node3D) -> void:
	var goal: int
	if at_home(alien) and _minding(alien) == 0:
		goal = _random.randi() % home_count  # The last one in: it can only potter about.
	elif _random.randf() < 0.18:
		goal = _random.randi() % home_count  # calling in
	else:
		goal = home_count + 1 + _random.randi() % (spots.size() - home_count - 1)
	_go(alien, goal)


func _go(alien: Node3D, goal: int) -> void:
	var path := route(alien.position, goal)
	if path.size() < 2:
		alien.rest = 1.0
		return
	if alien.position.distance_to(path[0]) < 0.05:
		path.pop_front()
	alien.path = path
	alien.rest = 0.0
