extends Node3D
## The break room's coffee station along the east wall: coffee, tea, and something not
## from Earth, under a rack of the travellers' own mugs (gaps for the ones in use).
## Station space: local +Z faces into the room, the wall is at z = 0, the floor at y = 0.

const Geometry := preload("res://scenes/escape/hub_geometry.gd")
const Shapes := preload("res://scenes/escape/hall_atrium_mesh.gd")
const Sign := preload("res://ui/world_sign.gd")
const Mug := preload("res://scenes/escape/mug.gd")

## Whose is whose is anyone's guess: they are hung in no particular order.
const JOKES := ["ROME WASN'T\nBREWED\nIN A DAY", "STILL HERE\nAFTER 2012", "TAKE ME\nTO YOUR\nLATTE", "WORLD'S\nOKAYEST\nENGINEER",
	"I SURVIVED\nTHE FOURTH\nDYNASTY", "#1\nBROTHER", "404:\nMORNING\nNOT FOUND", "XII O'CLOCK\nSOMEWHERE",
	"THERE IS\nNO SPOON.\nTAKE A\nSTIRRER", "ASTRONOMERS\nDO IT\nALL NIGHT", "FUSE'S\nHUMAN", "ACTUAL\n#1\nBROTHER",
	"TOP SECRET:\nDECAF", "ASK ME\nABOUT\nVACUUM\nTUBES", "THIS MUG\nIS UNDER\nGUARD", "I COUNT\nON ALL\nTWENTY",
	"SCRIBE FUEL.\nDO NOT BLOT"]
const ROWS := 3
const COLUMNS := 7            ## The pegs left over are the mugs in use.
const COUNTER := 0.92
const SPACING := 0.47


func _ready() -> void:
	name = "CoffeeStation"
	var wood := Geometry.surface(Color(0.24, 0.15, 0.09), 0.1, 0.65)
	var steel := Geometry.material(Color(0.62, 0.66, 0.7), 0.75)
	var dark := Geometry.material(Color(0.07, 0.08, 0.09), 0.3)
	var board := Geometry.material(Color(0.52, 0.40, 0.25))
	# Cupboards and a steel worktop.
	Geometry.box(self, Vector3(0, (COUNTER - .05) / 2.0, .28), Vector3(3.5, COUNTER - .05, .52), wood, true)
	Geometry.box(self, Vector3(0, COUNTER - .025, .30), Vector3(3.62, .05, .60), steel)
	for k in 6:
		Geometry.box(self, Vector3(-1.45 + k * .58, .43, .546), Vector3(.52, .70, .012), dark if k % 2 else wood)
		Geometry.box(self, Vector3(-1.45 + k * .58, .68, .560), Vector3(.14, .022, .022), steel)
	_coffee(Vector3(-1.25, COUNTER, .27))
	_tea(Vector3(-0.1, COUNTER, .28))
	_sap(Vector3(1.15, COUNTER, .27))
	_bits()
	# The rack: a pegboard with three rails.
	Geometry.box(self, Vector3(0, 1.84, .02), Vector3(3.42, 1.02, .03), board)
	var random := RandomNumberGenerator.new()
	random.seed = 1999
	var pegs: Array = JOKES.duplicate()
	while pegs.size() < ROWS * COLUMNS:
		pegs.append("")
	for i in range(pegs.size() - 1, 0, -1):
		var j := random.randi() % (i + 1)
		var keep: String = pegs[i]
		pegs[i] = pegs[j]
		pegs[j] = keep
	var colour := 0
	for i in pegs.size():
		var row := i / COLUMNS
		var x: float = (i % COLUMNS - (COLUMNS - 1) / 2.0) * SPACING + random.randf_range(-.045, .045)
		var y := 2.15 - row * .31 + random.randf_range(-.012, .012)
		Geometry.box(self, Vector3(x, y + .1, .07), Vector3(.025, .025, .09), steel)
		if pegs[i] == "":
			continue
		colour = (colour + 1 + random.randi() % (Mug.GLAZES.size() - 1)) % Mug.GLAZES.size()
		var mug := Mug.build(pegs[i], colour)
		mug.position = Vector3(x, y - .08, .125)
		mug.rotation.y = random.randf_range(-.08, .08)
		add_child(mug)


func _can(at: Vector3, top: float, bottom: float, height: float, mat: Material) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = 24
	var view := MeshInstance3D.new()
	view.mesh = mesh
	view.material_override = mat
	view.position = at + Vector3.UP * height / 2.0
	add_child(view)
	return view


## A name plate standing on the worktop's front edge.
func _plate(words: String, small: String, x: float, accent: Color) -> void:
	Sign.plaque(self, words, small, Vector3(x, COUNTER - .17, .575), Vector2(.8, .24), accent)


## A tall chrome percolator with its spigot, over a drip tray.
func _coffee(at: Vector3) -> void:
	var chrome := Geometry.material(Color(0.78, 0.8, 0.84), 0.8)
	var black := Geometry.material(Color(0.05, 0.045, 0.04))
	var brew := Geometry.material(Color(0.18, 0.09, 0.04))
	_can(at, .17, .19, .04, black)
	_can(at + Vector3(0, .04, 0), .15, .15, .30, chrome)
	_can(at + Vector3(0, .34, 0), .02, .155, .05, chrome)
	_can(at + Vector3(0, .385, 0), .03, .025, .03, black)
	Geometry.box(self, at + Vector3(0, .12, .17), Vector3(.035, .035, .07), black)
	Geometry.box(self, at + Vector3(0, .015, .22), Vector3(.14, .02, .12), brew)
	for side: float in [-1.0, 1.0]:
		Geometry.box(self, at + Vector3(side * .17, .22, 0), Vector3(.04, .11, .035), black)
	Geometry.box(self, at + Vector3(0, .24, .148), Vector3(.04, .04, .008), Geometry.material(Color(1.0, 0.4, 0.15), 0.0, 1.6))
	_plate("COFFEE", "strong enough to bend time", at.x, Color(0.9, 0.62, 0.3))


## A kettle on its ring, a fat teapot and a caddy.
func _tea(at: Vector3) -> void:
	var enamel := Geometry.material(Color(0.2, 0.5, 0.55), 0.2)
	var china := Geometry.material(Color(0.93, 0.91, 0.85))
	var black := Geometry.material(Color(0.05, 0.045, 0.04))
	var green := Geometry.material(Color(0.25, 0.42, 0.2))
	var kettle := at + Vector3(-.24, 0, 0)
	_can(kettle, .13, .13, .025, black)
	_can(kettle + Vector3(0, .025, 0), .08, .12, .17, enamel)
	_can(kettle + Vector3(0, .195, 0), .015, .08, .035, enamel)
	_tube([kettle + Vector3(.09, .07, 0), kettle + Vector3(.17, .14, 0), kettle + Vector3(.19, .2, 0)], .018, enamel)
	_tube([kettle + Vector3(-.07, .19, 0), kettle + Vector3(-.03, .28, 0), kettle + Vector3(.05, .27, 0)], .012, black)
	var pot := at + Vector3(.14, 0, .03)
	_can(pot, .1, .06, .06, china)
	_can(pot + Vector3(0, .06, 0), .085, .11, .09, china)
	_can(pot + Vector3(0, .15, 0), .02, .08, .03, china)
	_tube([pot + Vector3(-.09, .06, 0), pot + Vector3(-.16, .1, 0), pot + Vector3(-.18, .16, 0)], .016, china)
	_tube([pot + Vector3(.1, .12, 0), pot + Vector3(.16, .1, 0), pot + Vector3(.09, .05, 0)], .012, china)
	Geometry.box(self, at + Vector3(.38, .09, -.02), Vector3(.13, .18, .11), green)
	Geometry.box(self, at + Vector3(.38, .185, -.02), Vector3(.14, .02, .12), china)
	_plate("TEA", "steeped for several centuries", at.x, Color(0.5, 0.85, 0.6))


## The third thing: a glass bulb of slowly glowing sap on three legs, with a curled tap.
func _sap(at: Vector3) -> void:
	var shell := Geometry.material(Color(0.36, 0.2, 0.5), 0.5)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.7, 0.95, 1.0, 0.22)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var sap := Geometry.material(Color(0.2, 1.0, 0.75), 0.0, 1.3)
	var pearl := Geometry.material(Color(1.0, 0.45, 0.9), 0.0, 1.8)
	for k in 3:
		var a := TAU * k / 3.0 + .5
		var out := Vector3(cos(a), 0, sin(a))
		_tube([at + out * .17, at + out * .19 + Vector3(0, .08, 0), at + out * .08 + Vector3(0, .15, 0)], .022, shell)
	var bulb := at + Vector3(0, .25, 0)
	_surface(Shapes.lathe(bulb, [Vector2(0.03, -0.13), Vector2(0.15, -0.07), Vector2(0.17, 0.01), Vector2(0.11, 0.11), Vector2(0.04, 0.14)]), glass)
	_surface(Shapes.lathe(bulb, [Vector2(0.02, -0.11), Vector2(0.125, -0.055), Vector2(0.14, 0.005), Vector2(0.0, 0.015)]), sap)
	for spot: Vector3 in [Vector3(.05, -.04, .08), Vector3(-.07, -.02, .03), Vector3(.01, .05, .05), Vector3(-.02, -.07, -.04)]:
		_can(bulb + spot, .016, .016, .03, pearl)
	_can(at + Vector3(0, .385, 0), .015, .055, .045, shell)
	_tube([at + Vector3(0, .43, 0), at + Vector3(.07, .5, 0), at + Vector3(.13, .46, 0), at + Vector3(.1, .42, 0)], .012, shell)
	_tube([bulb + Vector3(0, -.08, .13), bulb + Vector3(0, -.09, .22), bulb + Vector3(0, -.15, .23)], .016, shell)
	_plate("NEBULA SAP", "not from around here", at.x, Color(0.5, 0.95, 1.0))


## Sugar bowl, spoons, napkins and a rinsed mug upside down.
func _bits() -> void:
	var china := Geometry.material(Color(0.93, 0.91, 0.85))
	var steel := Geometry.material(Color(0.75, 0.77, 0.8), 0.8)
	var bowl := Vector3(0.55, COUNTER, .38)
	_can(bowl, .07, .045, .05, china)
	for k in 5:
		Geometry.box(self, bowl + Vector3(cos(k * 2.4) * .028, .062 + (k % 2) * .018, sin(k * 2.4) * .028), Vector3.ONE * .028, china)
	for k in 3:
		Geometry.box(self, Vector3(-0.72 + k * .035, COUNTER + .006, .42), Vector3(.012, .01, .15), steel)
	Geometry.box(self, Vector3(1.6, COUNTER + .035, .36), Vector3(.14, .07, .14), china)


func _tube(points: Array, radius: float, mat: Material) -> void:
	_surface(Shapes.tube(points, [Vector2(radius, radius)], 8), mat)


func _surface(rows: Array, mat: Material) -> void:
	var view := Shapes.surface(rows, mat)
	add_child(view)
