extends Node3D
## Bay Seven's portal: the same brass ring as in the 1950s workshop, hung on the room's
## west wall. It is where the hall's visitors arrive from (conference.gd WAY_IN) and
## leave by. It is only scenery: no collision, nothing to press.
## Chamber space: faces +X into the room.

const Geometry := preload("res://scenes/escape/hub_geometry.gd")
const Swirl := preload("res://scenes/room/workshop_station.gd")

const AT := Vector3(-3.07, 1.45, 0.95)   ## On the west wall, a little south of the middle.


static func build(room: Node3D) -> Node3D:
	var portal := new()
	portal.name = "BayPortal"
	portal.position = AT
	portal.rotation.y = PI / 2.0
	room.add_child(portal)
	return portal


func _ready() -> void:
	var ring := Node3D.new()
	ring.name = "PortalRing"
	ring.scale = Vector3(1.15, 2.0, 1.0)
	add_child(ring)
	var torus := TorusMesh.new()
	torus.inner_radius = 0.62
	torus.outer_radius = 0.7
	torus.rings = 64
	torus.ring_segments = 12
	var band := MeshInstance3D.new()
	band.mesh = torus
	band.material_override = Geometry.material(Color("c99a45"), 0.75)
	band.rotation.x = PI / 2.0
	ring.add_child(band)
	var disc := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(1.26, 1.26)
	disc.mesh = quad
	var shader := Shader.new()
	shader.code = Swirl.SWIRL
	var mat := ShaderMaterial.new()
	mat.shader = shader
	disc.material_override = mat
	ring.add_child(disc)
	# A dark mounting plate behind it, and the glow it throws on the floor.
	Geometry.box(self, Vector3(0, 0, -0.03), Vector3(2.0, 3.2, 0.05), Geometry.material(Color(0.07, 0.09, 0.1), 0.5))
	var glow := OmniLight3D.new()
	glow.light_color = Color("7fe7ff")
	glow.light_energy = 0.8
	glow.omni_range = 3.0
	glow.position = Vector3(0, -0.5, 0.7)
	add_child(glow)
