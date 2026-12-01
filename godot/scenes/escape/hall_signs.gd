extends RefCounted
## Signs that belong to the people who live here: made of their own rooms' materials, lit
## by the same lamps as everything else (no glow, no outline) and worded by whoever put
## them up. Door signs keep their number as pips.

const Sign := preload("res://ui/world_sign.gd")
const Style := preload("res://ui/game_style.gd")
const Meshes := preload("res://scenes/escape/hub_meshes.gd")

## edge, face, title ink, note ink, pips, metal, fixings ("" none), capitals
const STYLES := {
	"egypt": ["8a6a3c", "c9ad74", "5c1c0c", "17325c", "7a2812", 0.0, "", false],
	"future_north": ["23272a", "121617", "d99a2b", "9aa39c", "d99a2b", 0.55, "8d9490", true],
	"challenge1": ["a9b2b8", "d8d0b4", "14171b", "8c2115", "8c2115", 0.35, "6e757a", true],
	"challenge2": ["57584a", "a7a58a", "0f3b2a", "5a1a10", "14624a", 0.0, "1d7a58", false],
	"cards": ["8d7444", "2c1c12", "d6b469", "cdbf9c", "d6b469", 0.4, "a58954", false],
	"seventh": ["6a4a27", "b58f57", "1b1712", "1f3d73", "1b1712", 0.0, "3772c8", true],
	"eighth": ["2f6b45", "10281f", "b9e8c2", "e88fb0", "7fe0a0", 0.45, "4fbf7a", false],
	"roman": ["8f897d", "cdc7b8", "6a120b", "3c352b", "6a120b", 0.05, "8c6228", true],
	"hall": ["2b3438", "1b2326", "8d9795", "6c797a", "b9c4c2", 0.4, "5d686b", true],
}

static var _materials: Dictionary = {}


static func paint(colour: Color, metal := 0.0) -> StandardMaterial3D:
	var key := "%s/%.2f" % [colour.to_html(), metal]
	if not _materials.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = colour
		mat.metallic = metal
		mat.roughness = 0.72
		# Just enough of its own light to stay readable in a dim corner.
		mat.emission_enabled = true
		mat.emission = colour
		mat.emission_energy_multiplier = 0.07
		_materials[key] = mat
	return _materials[key]


static func slab(parent: Node3D, size: Vector3, at: Vector3, colour: Color, metal := 0.0, turn := 0.0) -> MeshInstance3D:
	var view := MeshInstance3D.new()
	view.mesh = Meshes.chamfer_box(size, minf(.018, minf(size.y, size.z) * .25))
	view.material_override = paint(colour, metal)
	view.position = at
	view.rotation.z = turn
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(view)
	return view


## Painted lettering: takes the room's light like the surface it is on.
static func letters(parent: Node3D, words: String, at: Vector3, height: float, ink: Color,
		max_width: float, heading := false) -> Label3D:
	var label := Sign.text(parent, words, at, height, ink, max_width, heading)
	label.shaded = true
	label.outline_size = 0
	return label


static func _board(parent: Node3D, style: String, at: Vector3, size: Vector2) -> Node3D:
	var look: Array = STYLES[style]
	var root := Node3D.new()
	root.name = "HallSign"
	root.set_meta("style", style)
	root.position = at
	parent.add_child(root)
	slab(root, Vector3(size.x, size.y, .07), Vector3.ZERO, Color(look[0]), look[5])
	slab(root, Vector3(size.x - .06, size.y - .06, .018), Vector3(0, 0, .042), Color(look[1]), look[5] * 0.5)
	if look[6] != "":
		var inset := minf(0.055, size.y * 0.13)
		for x: float in [-1.0, 1.0]:
			for y: float in [-1.0, 1.0]:
				var corner := Vector3(x * (size.x / 2.0 - inset), y * (size.y / 2.0 - inset), .054)
				if style == "seventh":  # taped up
					slab(root, Vector3(inset * 2.6, inset * 0.9, .004), corner, Color(look[6]), 0.0, -x * y * PI / 4.0)
				else:
					slab(root, Vector3.ONE * inset * 0.45, corner, Color(look[6]), 0.6, PI / 4.0 if style in ["challenge2", "roman"] else 0.0)
	return root


## Over a chamber door: its number in pips, its name and a line from whoever runs it.
static func door(parent: Node3D, style: String, number: int, title: String, note: String, at: Vector3) -> Node3D:
	var look: Array = STYLES[style]
	var root := _board(parent, style, at, Vector2(3.5, .78))
	slab(root, Vector3(.57, .59, .012), Vector3(-1.36, 0, .055), Color(look[1]).darkened(.16))
	Sign.pips(root, number, Vector3(-1.36, 0, .07), Color(look[4]))
	for pip in root.get_children():
		if pip.is_in_group("door_pip"):
			pip.material_override = paint(Color(look[4]), look[5])
	slab(root, Vector3(.012, .49, .008), Vector3(-.99, 0, .056), Color(look[0]), look[5])
	letters(root, title.to_upper() if look[7] else title, Vector3(.33, .08, .056), .24, Color(look[2]), 2.35, true)
	letters(root, note, Vector3(.33, -.23, .056), .09, Color(look[3]), 2.3)
	return root


## A smaller card, as stood in front of a piece of apparatus.
static func placard(parent: Node3D, style: String, title: String, note: String, at: Vector3, size: Vector2) -> Node3D:
	var look: Array = STYLES[style]
	var root := _board(parent, style, at, size)
	letters(root, title.to_upper() if look[7] else title, Vector3(0, size.y * .13, .056), size.y * .3, Color(look[2]), size.x - .2, true)
	letters(root, note, Vector3(0, -size.y * .24, .056), size.y * .15, Color(look[3]), size.x - .18)
	return root


## Lettering stencilled straight onto a wall facing +Z, between two painted rules.
static func stencil(parent: Node3D, title: String, note: String, at: Vector3, width: float) -> Node3D:
	var look: Array = STYLES.hall
	var root := Node3D.new()
	root.name = "WallStencil"
	root.position = at
	parent.add_child(root)
	letters(root, title, Vector3(0, .07, .006), .36, Color(look[2]), width, true)
	letters(root, note, Vector3(0, -.2, .006), .11, Color(look[3]), width)
	for y: float in [.34, -.34]:
		slab(root, Vector3(width, .022, .006), Vector3(0, y, 0), Color("a8842f"))
	return root
