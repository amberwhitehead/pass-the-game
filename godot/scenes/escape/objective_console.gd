extends Interactable
## The little card standing on the front desk that says which test is next, with the
## room's pips (objectives.gd gives the words). Press it and the officer on duty points
## the way. Stands on the desk top; the front faces local +Z.
##
## `locate` turns an objective place ("egypt", "prisms", ...) into a world position and
## `officer` is the duty roster that does the pointing; room.gd supplies both.

const Geometry := preload("res://scenes/escape/hub_geometry.gd")
const Sign := preload("res://ui/world_sign.gd")
const Objectives := preload("res://scenes/escape/objectives.gd")

const CARD := Vector2(0.5, 0.26)

var locate: Callable = func(_place: String) -> Variant: return null
var roster: Node
## True while the officer is pointing.
var pointing: bool:
	get:
		return roster != null and roster.pointing

var _chapter: Label3D
var _text: Label3D
var _pips: Node3D
var _desk_height := 0.76


func _init() -> void:
	name = "ObjectiveConsole"
	prompt = "Ask the way"


func _ready() -> void:
	super()
	collision_layer = 1
	collision_mask = 0
	monitoring = false
	var bounds := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(CARD.x + 0.06, CARD.y + 0.04, 0.18)
	bounds.shape = box
	bounds.position = Vector3(0, _desk_height + CARD.y / 2.0, 0)
	add_child(bounds)
	_build()
	refresh()
	Game.flag_changed.connect(func(flag: String, _v: Variant):
		if flag in Objectives.FLAGS:
			refresh())
	MiniGames.ended.connect(func(_id: String, _result: Dictionary): refresh())


## "01  /  Egypt fractal" becomes one pip and "EGYPT FRACTAL": no numerals.
func refresh() -> void:
	var o := Objectives.current()
	var chapter: String = o.chapter
	var count := 0
	if chapter.contains("/"):
		count = chapter.get_slice("/", 0).strip_edges().to_int()
		chapter = chapter.get_slice("/", 1).strip_edges()
	_chapter.text = chapter.to_upper()
	_text.text = o.text.replace("Room 2", "Roman Flow")
	for old in _pips.get_children():
		old.free()
	if count > 0:
		Sign.pips(_pips, count, Vector3.ZERO, Sign.GOLD)


func interact(_player: Node3D) -> void:
	if not pointing:
		var where: Variant = locate.call(Objectives.current().place)
		if where is Vector3 and roster:
			roster.point_at(where)
		else:
			get_tree().call_group("player_feedback", "shrug")
	interacted.emit()


func get_focus_position() -> Vector3:
	return global_position + Vector3.UP * (_desk_height + CARD.y / 2.0)


func _build() -> void:
	var wood := Geometry.material(Color("4a2c17"), 0.1)
	var brass := Geometry.material(Color("b8955a"), .75)
	var face := Geometry.material(Color("f0e6cc"))
	var stand := Node3D.new()
	stand.position = Vector3(0, _desk_height, 0)
	add_child(stand)
	Geometry.box(stand, Vector3(0, 0.02, 0), Vector3(CARD.x + 0.06, 0.04, 0.14), wood)
	var card := Node3D.new()
	card.position = Vector3(0, 0.04 + CARD.y / 2.0, 0)
	card.rotation.x = -0.3
	stand.add_child(card)
	Geometry.box(card, Vector3(0, 0, -0.012), Vector3(CARD.x + 0.02, CARD.y + 0.02, 0.016), brass)
	Geometry.box(card, Vector3.ZERO, Vector3(CARD.x, CARD.y, 0.008), face)
	var ink := Color("2a1c10")
	var eyebrow := Label3D.new()
	Sign.style(eyebrow, .028, Color("8a3a1c"))
	eyebrow.text = "NEXT TEST"
	eyebrow.position = Vector3(0, CARD.y / 2.0 - 0.032, .007)
	card.add_child(eyebrow)
	_chapter = Label3D.new()
	Sign.style(_chapter, .036, ink)
	_chapter.position = Vector3(0.04, CARD.y / 2.0 - 0.077, .007)
	card.add_child(_chapter)
	_pips = Node3D.new()
	_pips.position = Vector3(-CARD.x / 2.0 + 0.045, CARD.y / 2.0 - 0.07, .007)
	_pips.scale = Vector3.ONE * 0.22
	card.add_child(_pips)
	_text = Label3D.new()
	Sign.style(_text, .026, ink)
	_text.position = Vector3(0, CARD.y / 2.0 - 0.11, .007)
	_text.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.width = (CARD.x - .05) / _text.pixel_size
	card.add_child(_text)
	for label: Label3D in [eyebrow, _chapter, _text]:
		label.outline_size = 0
