extends Node3D
## The hall's conference table. A couple of travellers at a time stroll out of the empty
## seventh room, sit with their paperwork or a drink for a while, and stroll back. Their
## mugs are plain or simply patterned: the jokes stay on the rack.

const NpcScene := preload("res://scenes/room/npc.tscn")
const Visitor := preload("res://scenes/escape/walker.gd")
const Pose := preload("res://scenes/escape/officer_pose.gd")
const Mug := preload("res://scenes/escape/mug.gd")
const Geometry := preload("res://scenes/escape/hub_geometry.gd")
const Shapes := preload("res://scenes/escape/hall_atrium_mesh.gd")

const AT := Vector3(-8.4, 0, 0)
const TOP := 0.76
const AT_ONCE := 2
const SEAT_SHIFT := 0.8     ## Chairs stand this far either side of the middle.
const SEATS := [Vector2(-0.5, -1), Vector2(0.5, -1), Vector2(-0.5, 1), Vector2(0.5, 1)]  ## x, side
## From the seventh room's hidden corner out to the table (world).
const WAY_IN := [Vector3(-8.15, 0, -9.25), Vector3(-5.6, 0, -9.1), Vector3(-5.5, 0, -7.0), Vector3(-6.5, 0, -2.4)]
## Each from their own time and place: model, who they are, what they say if asked.
const GUESTS := [
	[preload("res://assets/characters/viking_trader.glb"), "Trader from Hedeby",
		"Amber for coffee. It is a fair rate. I have checked it in several centuries."],
	[preload("res://assets/characters/mali_scholar.glb"), "Scholar from Timbuktu",
		"I brought one book. I will go home with the reading list of a thousand years."],
	[preload("res://assets/characters/edo_poet.glb"), "Poet from Edo",
		"A meeting runs long. Even the clock on the wall has stopped to listen."],
	[preload("res://assets/characters/rococo_lady.glb"), "Guest from Versailles",
		"They asked me to remove my hair for the portal. It is not that kind of hair."],
	[preload("res://assets/characters/victorian_engineer.glb"), "Engineer from London",
		"Your time machine has no boiler. I have raised this in writing."],
	[preload("res://assets/characters/flapper.glb"), "Dancer from Harlem",
		"Honey, I have been to the year two thousand. The music gets louder."],
	[preload("res://assets/characters/disco_dancer.glb"), "Regular from Chicago, 1977",
		"Somebody in room six has decks. I am only here until the beat drops."],
	[preload("res://assets/characters/grunge_kid.glb"), "Visitor from Seattle, 1993",
		"I was told there would be forms. Whatever. I brought a pen. Not really."],
]
const SMALL_TALK := ["Just a quick one. The meeting is in nineteen hundred and four.", "I have filled in this form before. I will fill it in again.",
	"Sit if you like. Time is not the shortage here.", "This is minutes from a meeting that has not happened.",
	"The coffee is better downstairs. Not that there is a downstairs.", "Reading ahead. Do not tell me how it ends."]

var guests: Array = []       ## {npc, seat, state, wait, things}
var player: Node3D
var _random := RandomNumberGenerator.new()
var _next := 14.0
var _made := 0


func configure(who: Node3D) -> void:
	player = who


func _ready() -> void:
	name = "Conference"
	_random.seed = 1969
	_furniture()
	# Someone is already at the table, and someone else will be along.
	var first := _arrive(0, 0)
	_seat(first, true)


static func seat_at(i: int) -> Vector3:
	return AT + Vector3(SEATS[i].x, 0, SEATS[i].y * SEAT_SHIFT)


## The walk from the seventh room to behind seat `i`.
static func way_to(i: int) -> Array:
	var path: Array = WAY_IN.duplicate()
	var seat := seat_at(i)
	var side: float = SEATS[i].y
	if side > 0:  # Round the east end of the table.
		path.append(Vector3(-6.5, 0, AT.z + 1.65))
	path.append(Vector3(seat.x, 0, AT.z + side * 1.5))
	return path


func _arrive(seat: int, model: int) -> Dictionary:
	var npc: Node = NpcScene.instantiate()
	npc.set_script(Visitor)
	_made += 1
	npc.name = "Guest%d" % _made
	var who: Array = GUESTS[model % GUESTS.size()]
	npc.npc_name = who[1]
	npc.model = who[0]
	npc.lines.assign([who[2], SMALL_TALK[(_made - 1) % SMALL_TALK.size()]])
	npc.player = player
	npc.position = WAY_IN[0]
	npc.path = way_to(seat).slice(1)
	add_child(npc)
	var guest := {"npc": npc, "seat": seat, "model": model % GUESTS.size(), "state": "coming", "wait": 0.0, "things": null, "hand": null,
		"drink": _random.randi() % 3, "paper": _random.randf() < 0.6, "pose": null}
	var skeletons := npc.find_children("*", "Skeleton3D", true, false)
	if not skeletons.is_empty():
		var skeleton: Skeleton3D = skeletons[0]
		var pose := Pose.new()
		skeleton.add_child(pose)
		guest.pose = pose
		# A plain mug in hand on the way over.
		var grip := BoneAttachment3D.new()
		grip.bone_name = "lower_arm.R"
		skeleton.add_child(grip)
		var mug := Mug.build("", _random.randi(), Mug.SIMPLE[_random.randi() % Mug.SIMPLE.size()])
		mug.scale = Vector3.ONE * 0.75
		mug.position = Vector3(0.02, 0.42, 0.04)
		mug.rotation.x = PI
		grip.add_child(mug)
		guest.hand = grip
	guests.append(guest)
	return guest


## Settles a guest into their chair; their things appear on the table.
func _seat(guest: Dictionary, at_once := false) -> void:
	var npc: Node3D = guest.npc
	var seat := seat_at(guest.seat)
	var yaw := 0.0 if SEATS[guest.seat].y < 0 else PI
	npc.path = []
	npc._walk(false)
	guest.state = "seated"
	guest.wait = _random.randf_range(22.0, 50.0)
	if at_once:
		npc.position = seat
		npc.rotation.y = yaw
	else:
		var move := create_tween().set_parallel(true)
		move.tween_property(npc, "position", seat, 0.5)
		move.tween_property(npc, "rotation:y", yaw, 0.5)
	if guest.pose:
		guest.pose.seated = true
	if npc._model:
		npc._model.position.y = -Pose.SIT_DROP
	if guest.hand:
		guest.hand.visible = false
	var things := _settings(guest)
	add_child(things)
	guest.things = things


func _settings(guest: Dictionary) -> Node3D:
	var things := Node3D.new()
	var side: float = SEATS[guest.seat].y
	things.position = AT + Vector3(SEATS[guest.seat].x, TOP, side * 0.26)
	things.rotation.y = 0.0 if side > 0 else PI  # +Z toward the sitter.
	var paper := Geometry.material(Color(0.93, 0.91, 0.83))
	var ink := Geometry.material(Color(0.12, 0.13, 0.18))
	if guest.paper:
		for k in 2:
			var sheet := Geometry.box(things, Vector3(-0.08 + k * 0.09, 0.005 + k * 0.004, 0.0), Vector3(0.19, 0.004, 0.25), paper)
			sheet.rotation.y = -0.18 + k * 0.31
		for line in 5:
			Geometry.box(things, Vector3(0.01, 0.012, -0.07 + line * 0.035), Vector3(0.12, 0.002, 0.006), ink).rotation.y = 0.13
	var at := Vector3(0.23, 0.0, -0.02)
	match guest.drink:
		0:
			var mug := Mug.build("", _made, Mug.SIMPLE[_made % Mug.SIMPLE.size()])
			mug.scale = Vector3.ONE * 0.7
			mug.position = at
			mug.rotation.y = _random.randf() * TAU
			things.add_child(mug)
		1:  # a teacup on its saucer
			var china := Geometry.material(Color(0.92, 0.9, 0.86))
			things.add_child(Shapes.surface(Shapes.lathe(at, [Vector2(0.0, 0.004), Vector2(0.075, 0.012)], 18), china))
			things.add_child(Shapes.surface(Shapes.lathe(at, [Vector2(0.025, 0.012), Vector2(0.047, 0.065), Vector2(0.042, 0.065)], 18), china))
		2:  # a glass of something luminous
			var sap := Geometry.material(Color(0.2, 1.0, 0.75), 0.0, 1.2)
			things.add_child(Shapes.surface(Shapes.lathe(at, [Vector2(0.0, 0.004), Vector2(0.035, 0.008), Vector2(0.045, 0.09), Vector2(0.0, 0.092)], 18), sap))
	return things


func _leave(guest: Dictionary) -> void:
	var npc: Node3D = guest.npc
	if guest.pose:
		guest.pose.seated = false
	if npc._model:
		npc._model.position.y = 0.0
	if guest.things:
		guest.things.queue_free()
		guest.things = null
	if guest.hand:
		guest.hand.visible = true
	var back: Array = way_to(guest.seat)
	back.reverse()
	npc.position = back[0]
	npc.path = back.slice(1)
	guest.state = "going"


func _physics_process(delta: float) -> void:
	if MiniGames.is_running():
		return
	step(delta)


func step(delta: float) -> void:
	for guest: Dictionary in guests.duplicate():
		var npc: Node3D = guest.npc
		if npc.chatting:
			continue
		match guest.state:
			"coming":
				if npc.advance(delta):
					_seat(guest)
			"seated":
				guest.wait -= delta
				if guest.wait <= 0.0:
					_leave(guest)
			"going":
				if npc.advance(delta):
					guests.erase(guest)
					npc.queue_free()
	_next -= delta
	if _next <= 0.0 and guests.size() < AT_ONCE:
		_next = _random.randf_range(8.0, 20.0)
		var taken: Array = guests.map(func(g: Dictionary) -> int: return g.seat)
		var free: Array = range(SEATS.size()).filter(func(i: int) -> bool: return i not in taken)
		var wearing: Array = guests.map(func(g: Dictionary) -> int: return g.model)
		var model := _made % GUESTS.size()
		while model in wearing:
			model = (model + 1) % GUESTS.size()
		_arrive(free[_random.randi() % free.size()], model)


func _furniture() -> void:
	var wood := Geometry.material(Color(0.30, 0.17, 0.08), 0.1)
	var inlay := Geometry.material(Color(0.12, 0.22, 0.2), 0.1)
	var chrome := Geometry.material(Color(0.7, 0.73, 0.76), 0.8)
	var seat := Geometry.material(Color(0.16, 0.2, 0.3), 0.1)
	# A racetrack top: a slab with a rounded end each way.
	Geometry.box(self, AT + Vector3(0, TOP - 0.03, 0), Vector3(1.3, 0.055, 1.0), wood)
	for x: float in [-0.65, 0.65]:
		var end := MeshInstance3D.new()
		var disc := CylinderMesh.new()
		disc.top_radius = 0.5
		disc.bottom_radius = 0.5
		disc.height = 0.054
		disc.radial_segments = 32
		end.mesh = disc
		end.material_override = wood
		end.position = AT + Vector3(x, TOP - 0.0305, 0)
		add_child(end)
		add_child(Shapes.surface(Shapes.tube([AT + Vector3(x * 0.8, TOP - 0.06, 0), AT + Vector3(x * 0.8, 0.04, 0)], [Vector2(0.06, 0.06)], 12), chrome))
		add_child(Shapes.surface(Shapes.lathe(AT + Vector3(x * 0.8, 0, 0), [Vector2(0.0, 0.05), Vector2(0.06, 0.045), Vector2(0.3, 0.012)], 24), chrome))
	Geometry.box(self, AT + Vector3(0, TOP - 0.001, 0), Vector3(1.25, 0.004, 0.42), inlay)
	# Always on the table: a coffee pot and a short stack of files.
	var enamel := Geometry.material(Color(0.75, 0.18, 0.14), 0.2)
	add_child(Shapes.surface(Shapes.lathe(AT + Vector3(0.05, TOP, 0), [Vector2(0.0, 0.003), Vector2(0.07, 0.006), Vector2(0.065, 0.13), Vector2(0.03, 0.17), Vector2(0.0, 0.19)], 20), enamel))
	for k in 3:
		Geometry.box(self, AT + Vector3(-0.35, TOP + 0.012 + k * 0.02, 0.03), Vector3(0.24, 0.017, 0.32),
			Geometry.material([Color(0.7, 0.55, 0.3), Color(0.35, 0.45, 0.35), Color(0.55, 0.3, 0.25)][k])).rotation.y = k * 0.14 - 0.1
	var body := StaticBody3D.new()
	body.position = AT + Vector3(0, TOP / 2.0, 0)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.2, TOP, 0.95)
	shape.shape = box
	body.add_child(shape)
	add_child(body)
	# Four chairs.
	for i in SEATS.size():
		var at := seat_at(i)
		var back: float = SEATS[i].y
		Geometry.box(self, at + Vector3(0, 0.47, back * 0.02), Vector3(0.42, 0.06, 0.4), seat)
		Geometry.box(self, at + Vector3(0, 0.84, back * 0.22), Vector3(0.4, 0.4, 0.05), seat).rotation.x = back * 0.1
		for x: float in [-0.17, 0.17]:
			for z: float in [-0.15, 0.17]:
				Geometry.box(self, at + Vector3(x, 0.22, z * back), Vector3(0.035, 0.44, 0.035), chrome)
			Geometry.box(self, at + Vector3(x, 0.62, back * 0.22), Vector3(0.035, 0.28, 0.035), chrome)
		var chair := StaticBody3D.new()
		chair.position = at + Vector3(0, 0.3, back * 0.14)
		var hit := CollisionShape3D.new()
		var volume := BoxShape3D.new()
		volume.size = Vector3(0.42, 0.6, 0.2)
		hit.shape = volume
		chair.add_child(hit)
		add_child(chair)
