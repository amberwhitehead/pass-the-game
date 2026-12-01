extends "res://scenes/room/prop.gd"
## Room 07's studbook cabinet: a lit niche showing three specimen peas on brass
## stands — the Wink, the Lantern and the Warlord — under a PEA STUDBOOK marquee,
## with Brother Gregor's ledger on a shelf below. Station space: +Z faces the doorway.

const Geometry := preload("res://scenes/escape/hub_geometry.gd")
const Art := preload("res://minigames/peas/pea_art.gd")

const WIDTH := 1.34
const HEIGHT := 1.90
const DEPTH := 0.56
const PANEL_Y := 1.11
const PANEL_H := 1.26
const SHELF_Y := 0.70
const SPECIMENS := [0x90, 0x02, 0x82]   ## The Wink (plain), The Lantern, The Pea Warlord.

var _marquee: Label3D
var _subtitle: Label3D
var _glow: OmniLight3D
var _won := false


func _ready() -> void:
	super()
	# The machine has its own marquee; the paper card in front of it would hide the
	# specimens. Prop builds the card and its two unnamed stand legs as loose children.
	for child in get_children():
		if String(child.name) == "HallSign" \
				or (child is MeshInstance3D and String(child.name) not in ["Mesh", "Pedestal"]):
			child.queue_free()
	_mesh.hide()
	var pedestal := get_node_or_null("Pedestal") as MeshInstance3D
	if pedestal != null:
		pedestal.visible = false
	_light.light_color = Color("7dffb0")
	_light.light_energy = 0.7
	_light.omni_range = 2.6
	_build()
	MiniGames.ended.connect(func(_id: String, _result: Dictionary): _refresh())
	_refresh()


func _refresh() -> void:
	_won = Game.completed_minigames.has("peas")
	_marquee.modulate = Color("ffe6a3") if _won else Color("cfe8d4")
	_subtitle.text = "THE STUDBOOK IS COMPLETE" if _won else "THREE SPECIMENS  ·  ONE LEDGER"
	_subtitle.modulate = Color("ffd98a") if _won else Color("8fc8a6")
	_glow.light_color = Color("ffd36a") if _won else Color("7dffb0")
	_glow.light_energy = 1.1 if _won else 0.65


func _build() -> void:
	var enamel := _paint(Color("123b34"), 0.30, 0.42)
	var enamel_dark := _paint(Color("0a211d"), 0.15, 0.55)
	var chrome := _paint(Color("b9c6bd"), 0.85, 0.22)
	var brass := _paint(Color("b08a4c"), 0.70, 0.30)
	var wood := _paint(Color("5a3c28"), 0.05, 0.72)

	# Plinth, feet and body.
	Geometry.box(self, Vector3(0, 0.07, 0), Vector3(1.52, 0.14, 0.74), enamel_dark)
	for x: float in [-0.58, 0.58]:
		Geometry.box(self, Vector3(x, 0.11, 0.22), Vector3(0.12, 0.22, 0.12), chrome)
	Geometry.box(self, Vector3(0, 1.02, 0), Vector3(WIDTH, HEIGHT, DEPTH), enamel)
	Geometry.box(self, Vector3(0, 1.02, -DEPTH / 2 + 0.02), Vector3(WIDTH - 0.08, HEIGHT - 0.08, 0.04), enamel_dark)
	Geometry.box(self, Vector3(0, HEIGHT + 0.06, 0), Vector3(WIDTH + 0.10, 0.10, DEPTH + 0.10), chrome)

	# The recessed specimen niche.
	Geometry.box(self, Vector3(0, PANEL_Y, 0.283), Vector3(1.16, PANEL_H + 0.10, 0.03), chrome)
	Geometry.box(self, Vector3(0, PANEL_Y, 0.294), Vector3(1.06, PANEL_H, 0.02), _paint(Color("06140f"), 0.0, 0.35))
	Geometry.box(self, Vector3(0, PANEL_Y, 0.300), Vector3(0.98, PANEL_H - 0.08, 0.01), _paint(Color("0b2a1c"), 0.0, 0.55))
	# The specimen shelf and its three stands.
	Geometry.box(self, Vector3(0, SHELF_Y - 0.05, 0.31), Vector3(1.02, 0.05, 0.30), wood)
	for i in SPECIMENS.size():
		var x := -0.32 + i * 0.32
		Geometry.box(self, Vector3(x, SHELF_Y, 0.31), Vector3(0.14, 0.07, 0.14), brass)
		var pea: Node3D = Art.build(int(SPECIMENS[i]))
		pea.scale = pea.scale * 0.36
		pea.position = Vector3(x, SHELF_Y + 0.045, 0.33)
		add_child(pea)

	# The ledger on a shelf below.
	Geometry.box(self, Vector3(0, 0.42, 0.31), Vector3(1.02, 0.06, 0.26), brass)
	Geometry.box(self, Vector3(0, 0.48, 0.34), Vector3(0.62, 0.10, 0.22), _paint(Color("3a2019"), 0.0, 0.0))
	Geometry.box(self, Vector3(0, 0.54, 0.45), Vector3(0.62, 0.02, 0.02), brass)
	var ledger := Label3D.new()
	ledger.text = "STUDBOOK"
	ledger.font_size = 36
	ledger.pixel_size = 0.0018
	ledger.outline_size = 0
	ledger.modulate = Color("e8d9a8")
	ledger.rotation.x = -PI / 2.0
	ledger.position = Vector3(0, 0.536, 0.34)
	add_child(ledger)

	# Marquee and its wording.
	Geometry.box(self, Vector3(0, HEIGHT - 0.02, 0.30), Vector3(WIDTH - 0.14, 0.36, 0.10), enamel_dark)
	Geometry.box(self, Vector3(0, HEIGHT - 0.02, 0.355), Vector3(WIDTH - 0.20, 0.28, 0.01), _paint(Color("0e2b25"), 0.0, 0.7))
	_marquee = Label3D.new()
	_marquee.text = "PEA STUDBOOK"
	_marquee.font = preload("res://assets/fonts/LibreBaskerville.ttf")
	_marquee.font_size = 52
	_marquee.pixel_size = 0.0022
	_marquee.outline_size = 8
	_marquee.modulate = Color("ffe6a3")
	_marquee.position = Vector3(0, HEIGHT + 0.015, 0.363)
	add_child(_marquee)
	_subtitle = Label3D.new()
	_subtitle.font_size = 32
	_subtitle.pixel_size = 0.0016
	_subtitle.outline_size = 6
	_subtitle.position = Vector3(0, HEIGHT - 0.13, 0.363)
	add_child(_subtitle)

	# The cabinet is solid; the station's area only makes it targetable.
	var solid := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var volume := BoxShape3D.new()
	volume.size = Vector3(WIDTH, HEIGHT + 0.2, DEPTH)
	shape.shape = volume
	shape.position = Vector3(0, (HEIGHT + 0.2) / 2.0, 0)
	solid.add_child(shape)
	add_child(solid)

	# A warm light on the player's side, so the niche glints.
	_glow = OmniLight3D.new()
	_glow.light_color = Color("7dffb0")
	_glow.light_energy = 0.65
	_glow.omni_range = 2.8
	_glow.position = Vector3(0, 1.5, 0.9)
	add_child(_glow)


func _paint(colour: Color, metal := 0.0, glow := 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colour
	mat.metallic = metal
	mat.roughness = 0.30 if metal > 0.4 else 0.62
	if glow > 0.0:
		mat.emission_enabled = true
		mat.emission = colour
		mat.emission_energy_multiplier = glow
	return mat
