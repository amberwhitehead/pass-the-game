extends Node3D
## Sugar cubes: a few are tucked about the hall. Carry one (it takes your hand), put it
## on any floor, and the jellies come for it. This node keeps where each cube is (saved),
## places and picks them up, and tells the jellies what there is to eat: placed cubes and
## the live end of the Workshop's extension cord.

signal message(text: String)

const Cube := preload("res://scenes/escape/sugar_cube.gd")
const FLAG := "sugar_cubes"
## Where they wait to be found: floor corners and ends of walls.
const HIDDEN := [Vector3(-17.35, 0, 7.35), Vector3(-11.4, 0, 7.55), Vector3(-16.3, 0, -7.55), Vector3(10.45, 0, -7.4), Vector3(7.9, 0, -4.7)]
const REACH := 3.2
const CHAMBER_HALF := 3.1

var cubes: Array = []        ## {where: Vector3, state: "waiting"/"held"/"placed"}
var nodes: Array = []        ## The cube in the world for each, or null while held.
var cord_end := Vector3.INF
var _inventory: Node
var _player: Node3D
var _rooms: Dictionary
var _jellies: Node3D
var _ghost: Node3D


func configure(inventory: Node, player: Node3D, rooms: Dictionary, jellies: Node3D) -> void:
	_inventory = inventory
	_player = player
	_rooms = rooms
	_jellies = jellies


func _ready() -> void:
	name = "Sugar"
	add_to_group("placer")
	var saved: Array = Game.get_flag(FLAG, [])
	var held_found := false
	for i in HIDDEN.size():
		var entry := {"where": HIDDEN[i], "state": "waiting"}
		if i < saved.size() and saved[i] is Dictionary:
			entry.where = saved[i].get("where", entry.where)
			entry.state = str(saved[i].get("state", "waiting"))
		# The hand is the truth about what is held.
		if entry.state == "held":
			if _inventory.held_item != "sugar" or held_found:
				entry = {"where": HIDDEN[i], "state": "waiting"}
			else:
				held_found = true
		cubes.append(entry)
		nodes.append(null)
		if entry.state != "held":
			_stand(i)
	if _inventory.held_item == "sugar" and not held_found and not cubes.is_empty():
		cubes[0].state = "held"
		if nodes[0]:
			nodes[0].queue_free()
			nodes[0] = null
	_ghost = Cube.build_visual(true)
	_ghost.visible = false
	add_child(_ghost)
	_find_cord.call_deferred()


func _find_cord() -> void:
	var outlet: Node3D = get_parent().find_child("CordOutlet", true, false)
	if outlet:
		cord_end = outlet.global_position + Vector3.UP * 0.08
	feed_jellies()


func _stand(i: int) -> void:
	var cube: Node = Cube.new()
	cube.name = "Cube%d" % i
	cube.placed = cubes[i].state == "placed"
	cube.position = cubes[i].where
	cube.picked.connect(func(): pick_up(i))
	add_child(cube)
	nodes[i] = cube


func _save() -> void:
	Game.set_flag(FLAG, cubes.duplicate(true))


func pick_up(i: int) -> bool:
	if _inventory.held_item != "":
		message.emit("Your hand is full. Put the %s down first." % _inventory.item_name(_inventory.held_item).to_lower())
		get_tree().call_group("player_feedback", "shrug")
		return false
	_inventory.exchange("sugar")
	cubes[i].state = "held"
	nodes[i].queue_free()
	nodes[i] = null
	_save()
	Sound.play("pickup", self)
	message.emit("A sugar cube. Look at the floor and use it to set it down.")
	feed_jellies()
	return true


func _held() -> int:
	for i in cubes.size():
		if cubes[i].state == "held":
			return i
	return -1


## Where the crosshair would set a cube down, or INF if it is not looking at a floor.
func floor_spot() -> Vector3:
	var camera: Camera3D = _player.camera
	var from := camera.global_position
	var query := PhysicsRayQueryParameters3D.create(from, from - camera.global_basis.z * REACH, 1, [_player.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty() or (hit.normal as Vector3).y < 0.9 or absf((hit.position as Vector3).y) > 0.2:
		return Vector3.INF
	return Vector3(hit.position.x, hit.position.y, hit.position.z)


## Called by the player when a press has nothing else to act on (group "placer").
func try_place(_by: Node3D) -> bool:
	var i := _held()
	if i < 0 or _inventory.held_item != "sugar":
		return false
	var spot := floor_spot()
	if spot == Vector3.INF:
		return false
	_inventory.exchange("")
	cubes[i] = {"where": spot, "state": "placed"}
	_stand(i)
	_save()
	Sound.play("place", self)
	feed_jellies()
	return true


## The chamber a point is in, or "".
func room_of(at: Vector3) -> String:
	for id: String in _rooms:
		var offset: Vector3 = at - (_rooms[id] as Vector3)
		if absf(offset.x) < CHAMBER_HALF and absf(offset.z) < CHAMBER_HALF:
			return id
	return ""


## The way from the hall into a chamber: just outside its doorway, then just inside.
func door_path(id: String) -> Array:
	if id == "":
		return []
	var centre: Vector3 = _rooms[id]
	var out := Vector3(-1, 0, 0) if id == "roman" else Vector3(0, 0, -signf(centre.z))
	var inward := -out
	var mouth := centre + out * 3.2
	return [mouth + inward * -1.0 + Vector3.UP * 2.7, mouth + inward * 0.9 + Vector3.UP * 2.6]


func feed_jellies() -> void:
	if _jellies == null:
		return
	var food: Array = []
	for i in cubes.size():
		if cubes[i].state != "placed":
			continue
		var at: Vector3 = cubes[i].where
		var room := room_of(at)
		# Out in the courtyard there is no way for them to follow without going through a wall.
		if room == "" and (at.x < -17.9 or at.x > 10.9 or absf(at.z) > 7.9):
			continue
		food.append({"id": "cube%d" % i, "at": at + Vector3.UP * (Cube.SIZE + 0.1), "via": door_path(room), "room": room, "want": 5})
	if cord_end != Vector3.INF:
		food.append({"id": "cord", "at": cord_end, "via": [], "room": "", "want": 2})
	_jellies.set_food(food)


func _process(_delta: float) -> void:
	if _ghost == null:
		return
	var spot := Vector3.INF
	if _inventory.held_item == "sugar" and not MiniGames.is_running() and _player.target == null:
		spot = floor_spot()
	_ghost.visible = spot != Vector3.INF
	if _ghost.visible:
		_ghost.global_position = spot
