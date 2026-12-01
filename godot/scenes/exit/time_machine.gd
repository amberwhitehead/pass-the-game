extends Interactable
## The traveller's time machine (blends/props/time_machine.py), idling outside the exit:
## the disc turns, the gimbal rings sway and the crystal bobs. Getting in spins
## everything up (scenes/ending/boarding.gd). The console faces local +Z; the floor is y = 0.

signal boarded

const MODEL := preload("res://assets/props/time_machine.glb")
const Sign := preload("res://ui/world_sign.gd")
const Geometry := preload("res://scenes/escape/hub_geometry.gd")
const FOOTPRINT := 1.88      ## Radius of the dais, which the player walks round.
const SURGE_TIME := 12.0     ## Outlasts the boarding sequence.

var surge := 0.0             ## Seconds of spin-up left.
var launched := false
var _t := 0.0
var _tumble := 0.0
var _disc: Node3D
var _outer: Node3D
var _inner: Node3D
var _crystal: Node3D
var _crystal_rest := 0.0
var _glow: OmniLight3D


func _init() -> void:
	name = "TimeMachine"
	prompt = "Get in the time machine"


func _ready() -> void:
	super()
	collision_layer = 1
	collision_mask = 0
	monitoring = false
	# The focus point comes first: it sits at the console, where you walk up.
	var focus := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.55
	focus.shape = sphere
	focus.position = Vector3(0, 1.05, 1.4)
	add_child(focus)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = FOOTPRINT
	cylinder.height = 2.2
	shape.shape = cylinder
	shape.position.y = 1.1
	body.add_child(shape)
	add_child(body)
	var model := MODEL.instantiate()
	add_child(model)
	_disc = model.find_child("Disc", true, false)
	_outer = model.find_child("RingOuter", true, false)
	_inner = model.find_child("RingInner", true, false)
	_crystal = model.find_child("Crystal", true, false)
	_crystal_rest = _crystal.position.y
	var date := Label3D.new()
	date.text = "1963"
	Sign.style(date, 0.12, Color("ffb347"))
	date.position = Vector3(0, 0.68, 0.822)
	add_child(date)
	_glow = OmniLight3D.new()
	_glow.light_color = Color("7fe8ff")
	_glow.omni_range = 4.0
	_glow.position = Vector3(0, 2.1, 0.5)
	add_child(_glow)
	Geometry.lamp(self, Vector3(1.6, 2.4, 2.0), Color("ffd9a0"), 2.8, 1.1)


func _process(delta: float) -> void:
	_t += delta
	surge = maxf(surge - delta, 0.0)
	var power := smoothstep(0.0, 1.2, surge)
	_disc.rotate_z(delta * (0.5 + power * 11.0))
	_outer.rotation.z += delta * (0.12 + power * 2.2)
	_inner.rotation.z -= delta * (0.2 + power * 3.1)
	# The rings only tumble during a surge, then settle back upright (half turns match).
	if surge > 0.0:
		_tumble += delta * power * 5.0
	else:
		_tumble = lerp_angle(_tumble, roundf(_tumble / PI) * PI, minf(delta * 3.0, 1.0))
	var sway := sin(_t * 0.5) * 0.14
	_outer.rotation.y = sway + _tumble
	_inner.rotation.y = -sway - _tumble * 1.4
	_crystal.position.y = _crystal_rest + sin(_t * 1.7) * 0.035
	_crystal.rotate_y(delta * (0.8 + power * 9.0))
	_glow.light_energy = 1.2 + sin(_t * 2.3) * 0.15 + power * 2.5


func interact(_player: Node3D) -> void:
	if launched:
		return
	boarded.emit()
	interacted.emit()


func launch() -> void:
	launched = true
	surge = SURGE_TIME
	monitorable = false  # Nothing more to press once aboard.
	Sound.play_at("reward_rise", global_position + Vector3.UP, self)
