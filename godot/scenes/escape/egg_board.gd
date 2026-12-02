extends Node3D
## The travellers' table in the break room (secret_room.gd): the hall in miniature, as it
## is laid out, with every chamber on its side of it. A chamber with a recorded win in
## Game.completed_minigames lights up and its stage's piece stands in it; the exit lights
## once every game is won. The phone on the hall floor is the 21st-century player.
## Nothing here is saved, awarded or announced. North is -Z, as in the hall.
## refresh() only shows or hides things built once, so it can run any number of times.

const Pieces := preload("res://scenes/escape/board_pieces.gd")
const Geometry := preload("res://scenes/escape/hub_geometry.gd")
const Sign := preload("res://ui/world_sign.gd")
const ExitRules := preload("res://scenes/exit/exit_rules.gd")
const SCALE := 1.0 / 22.0
const HALL := Rect2(-18.0, -8.0, 29.0, 16.0)
const MIDDLE := -0.3            ## World x at the middle of the table.
## Stage -> the chamber it stands in.
const CHAMBERS := {"Egypt Fractal": "egypt", "Roman Flow": "roman", "The Brothers": "cards", "Workshop": "challenge1",
	"Calendar": "challenge2", "Observatory": "future_north", "Pea Studbook": "seventh",
	"Vine Loom": "seventh"}

## Stage -> piece. A piece appears when any listed completed_minigames ID is recorded.
## The Brothers' two matches share one piece.
const STAGES := [
	{"stage": "Egypt Fractal", "piece": "pyramid", "wins": ["newton"]},
	{"stage": "Roman Flow", "piece": "arch", "wins": ["turing"]},
	{"stage": "The Brothers", "piece": "augmented", "wins": ["cards", "cards_older"]},
	# AI AGENT IMPLEMENTING A FUTURE STAGE: Connect this stage's genuine success condition
	# to its matching piece on the Easter Egg room's board. The piece asset already exists.
	# Record the win through the game's normal persistent completion path, then update
	# this mapping. Do not require the player to discover the secret room first, and do
	# not award the piece for merely entering or leaving the stage.
	{"stage": "Workshop", "piece": "mainframe", "wins": ["workshop"]},
	{"stage": "Calendar", "piece": "maya_temple", "wins": ["calendar"]},
	{"stage": "Observatory", "piece": "metric", "wins": ["observatory"]},
	{"stage": "Pea Studbook", "piece": "peas", "wins": ["peas"]},
	{"stage": "Vine Loom", "piece": "vine", "wins": ["lsystem"]},
]
const TOP := .8  # Table height; the plan sits on it.

var pieces: Dictionary = {}  # stage name -> its piece (hidden until won)
var tiles: Dictionary = {}   # stage name -> its chamber floor
var player_piece: Node3D
var exit_lamp: MeshInstance3D
var _dim: Material
var _lit: Material


## Where a point of the hall's plan lies on the table.
static func on_table(world: Vector3, height := 0.0) -> Vector3:
	return Vector3((world.x - MIDDLE) * SCALE, TOP + .035 + height, world.z * SCALE)


func _ready() -> void:
	name = "TravellersBoard"
	var Architecture: GDScript = load("res://scenes/escape/hub_architecture.gd")
	var walnut := Geometry.surface(Color("302219"), .2, .55)
	var felt := Geometry.surface(Color("183e36"), 0.0, .9)
	var brass := Geometry.material(Color("8c7448"), .72)
	var floor := Geometry.material(Color("2c3a42"), .2)
	var wall := Geometry.material(Color("a08a5a"), .6)
	_dim = Geometry.material(Color("1d262c"))
	_lit = Geometry.material(Color("ffd36a"), 0.0, 1.1)
	Geometry.box(self, Vector3(0, TOP / 2, 0), Vector3(1.74, TOP, 1.42), walnut, true)  # table, solid
	Geometry.box(self, Vector3(0, TOP + .015, 0), Vector3(1.7, .03, 1.38), brass)
	Geometry.box(self, Vector3(0, TOP + .032, 0), Vector3(1.66, .006, 1.34), felt)
	var centre := Vector3(HALL.get_center().x, 0, HALL.get_center().y)
	Geometry.box(self, on_table(centre, .002), Vector3(HALL.size.x * SCALE, .006, HALL.size.y * SCALE), floor)
	for spec: Dictionary in Architecture.ROOM_SPECS:
		var middle: Vector3 = spec.center
		var side := 6.4 * SCALE
		var stages: Array[String] = []
		for name_: String in CHAMBERS:
			if CHAMBERS[name_] == spec.id:
				stages.append(name_)
		var stage := stages[0] if not stages.is_empty() else ""
		var tile := Geometry.box(self, on_table(middle, .004), Vector3(side, .006, side), _dim)
		# Three walls; the open side meets the hall.
		var inward := Vector3(-1, 0, 0) if spec.side == "east" else Vector3(0, 0, -signf(middle.z))
		var across := Vector3(inward.z, 0, inward.x).abs()
		for edge: Vector3 in [-inward, across, -across]:
			var size := Vector3(.008, .022, side) if absf(edge.x) > .5 else Vector3(side, .022, .008)
			Geometry.box(self, on_table(middle, .014) + edge * side / 2.0, size, wall)
		for stage_name: String in stages:
			tiles[stage_name] = tile
		var title := Sign.text(self, stage if stage != "" else "Unopened", on_table(middle, .006) + inward * (side / 2.0 + .045),
			.045, Sign.GOLD if stage != "" else Sign.MUTED)
		title.rotation = Vector3(-PI / 2, PI, 0)  # Read from the open side of the room.
		if spec.side == "east":
			title.position = on_table(middle, .008) + Vector3(0, 0, side / 2.0 + .045)
	# The hall's walls round the floor, the entry doors at the west end.
	for z: float in [HALL.position.y, HALL.end.y]:
		Geometry.box(self, on_table(Vector3(centre.x, 0, z), .008), Vector3(HALL.size.x * SCALE, .01, .006), brass)
	for x: float in [HALL.position.x, HALL.end.x]:
		Geometry.box(self, on_table(Vector3(x, 0, 0), .008), Vector3(.006, .01, HALL.size.y * SCALE), brass)
	exit_lamp = Geometry.box(self, on_table(Vector3(HALL.position.x - .5, 0, 0), .012), Vector3(.03, .018, .12), _dim)
	var way_out := Sign.text(self, "Exit", on_table(Vector3(HALL.position.x + 1.5, 0, 0), .006), .04, Sign.MUTED)
	way_out.rotation = Vector3(-PI / 2, PI, 0)
	player_piece = Pieces.build("phone")
	player_piece.position = on_table(Vector3(-4.0, 0, 0), .005)
	player_piece.rotation.y = PI
	add_child(player_piece)
	for entry: Dictionary in STAGES:
		var chamber: Dictionary = Architecture.ROOM_SPECS.filter(func(r: Dictionary) -> bool: return r.id == CHAMBERS[entry.stage])[0]
		var piece := Pieces.build(entry.piece)
		# Stages that share a chamber sit side by side on its tile, not on top of
		# each other.
		var slot := 0
		var count := 0
		for other: Dictionary in STAGES:
			if CHAMBERS[other.stage] == CHAMBERS[entry.stage]:
				if other.stage == entry.stage:
					slot = count
				count += 1
		var offset := (float(slot) - (float(count) - 1.0) / 2.0) * 0.075
		piece.position = on_table(chamber.center, .007) + Vector3(offset, 0.0, 0.0)
		piece.rotation.y = PI
		piece.visible = false
		add_child(piece)
		pieces[entry.stage] = piece
	MiniGames.ended.connect(_on_minigame_ended)
	refresh()


## Shows exactly the pieces whose stages are won in the current save.
func refresh() -> void:
	var lit: Dictionary = {}
	for entry: Dictionary in STAGES:
		var done := won(entry)
		(pieces[entry.stage] as Node3D).visible = done
		if done:
			lit[CHAMBERS[entry.stage]] = true
	for entry: Dictionary in STAGES:
		(tiles[entry.stage] as MeshInstance3D).material_override = \
			_lit if lit.get(CHAMBERS[entry.stage], false) else _dim
	exit_lamp.material_override = _lit if ExitRules.passed() else _dim


static func won(entry: Dictionary) -> bool:
	for id: String in entry.wins:
		if Game.completed_minigames.has(id):
			return true
	return false


func _on_minigame_ended(_id: String, _result: Dictionary) -> void:
	refresh()  # MiniGames records a win before emitting ended.
