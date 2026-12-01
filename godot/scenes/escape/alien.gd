extends NPC
## One of the little green hosts: half-size, strolling between spots the crew has found
## clear. aliens.gd tells it where to go; it stops for anyone in its way, and to talk.

const SCALE := 0.52
const SPEED := 0.75

var path: Array = []        ## Points still to walk through.
var rest := 0.0             ## Seconds before setting off again.
var chatting := false
var walking := false
var player: Node3D


func _ready() -> void:
	super()
	if _model:
		_model.scale = Vector3.ONE * SCALE
	# A smaller body than a person's.
	var shape := (get_node("Blocker/Shape") as CollisionShape3D)
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.22
	capsule.height = 0.95
	shape.shape = capsule
	shape.position.y = 0.48


func interact(by: Node3D) -> void:
	chatting = true
	_walk(false)
	await super(by)
	chatting = false
	rest = 1.5


## Advances along the path. Returns true on the step that reaches its end.
func advance(delta: float) -> bool:
	if chatting:
		return false
	if rest > 0.0 or path.is_empty():
		rest = maxf(0.0, rest - delta)
		_walk(false)
		return false
	var to: Vector3 = path[0] - position
	to.y = 0.0
	# Wait politely for whoever is just ahead.
	if player:
		var ahead: Vector3 = player.global_position - global_position
		ahead.y = 0.0
		if ahead.length() < 0.9 and ahead.dot(to) > 0.0:
			_walk(false)
			rotation.y = lerp_angle(rotation.y, atan2(ahead.x, ahead.z), minf(1.0, delta * 5.0))
			return false
	_walk(true)
	rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), minf(1.0, delta * 8.0))
	var step := SPEED * delta
	if to.length() <= step:
		position = path.pop_front()
		return path.is_empty()
	position += to.normalized() * step
	return false


func _walk(on: bool) -> void:
	if walking == on or _body_anim == null:
		return
	walking = on
	var clip := "walk" if on else "idle"
	if _body_anim.has_animation(clip):
		_body_anim.play(clip, 0.2, 1.35 if on else 1.0)
