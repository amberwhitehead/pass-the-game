class_name Player
extends CharacterBody3D
## First-person player. The body only turns about yaw; the child Camera pitches.
##
## Keyboard + mouse: the captured mouse looks, W/S walk, A/D strafe, ←/→ turn, Space jumps,
##            E/Enter/F interact. MouseCapture owns the cursor (and its click-to-continue card).
## Touch:     on-screen pad (▲▼ walk, ◀▶ turn, A interact) + drag anywhere else to look.
## Gamepad:   left stick walk/strafe, right stick look, D-pad walk/turn, A interact.

signal focus_changed(target: Interactable)
## The player has just used `target` (the first-person hands reach toward it).
signal reached(target: Interactable)

const MouseCapture := preload("res://scenes/room/mouse_capture.gd")
## Ignored while still held from a menu or modal, until released (see suppress_held_inputs).
const GAMEPLAY_ACTIONS := ["move_up", "move_down", "move_left", "move_right", "strafe_left",
	"strafe_right", "look_left", "look_right", "look_up", "look_down", "jump"]

@export var eye_height := 1.6     ## metres; camera height above the floor
@export var speed := 3.5          ## m/s on the ground, in any direction
@export var turn_speed := 2.0     ## rad/s, D-pad / arrow turning
@export var look_speed := 2.6     ## rad/s, right stick
@export var drag_sensitivity := 0.005  ## rad per pixel, touch drag-to-look
@export var mouse_sensitivity := 0.005  ## rad per screen pixel, captured mouse
@export var max_pitch := 1.0      ## rad up/down
@export var gravity := 20.0       ## m/s²; brisker than 9.8 so a hop feels snappy
@export var jump_height := 0.55   ## metres the feet rise from a standing jump
@export var air_acceleration := 8.0  ## m/s² of steering while airborne
@export var reach := 2.6          ## metres
@export var reach_cone := 0.75    ## min dot(forward, to_target); ~41 degrees

@onready var camera: Camera3D = $Camera
@onready var _reach: Area3D = $Reach

var target: Interactable = null
var mouse_capture: MouseCapture
var _look_finger := -1
var cinematic_locked := false
var interaction_locked := false
var _was_frozen := true  # The first tick treats anything already held as held over.
var _suppressed: Dictionary = {}  # action -> true while a press held over is still down


func _ready() -> void:
	camera.position.y = eye_height
	mouse_capture = MouseCapture.new()
	mouse_capture.configure(self)
	add_child(mouse_capture)
	PauseMenu.closed.connect(suppress_held_inputs)


func _frozen() -> bool:
	return cinematic_locked or interaction_locked or Sound.settings_open or Dialogue.active \
		or MiniGames.is_running() or (mouse_capture != null and mouse_capture.blocks_input())


## Keys and sticks still held when control returns (menu, dialogue, a recovery click)
## do nothing until released, so nothing pressed for a menu replays in the hall.
func suppress_held_inputs() -> void:
	for action: String in GAMEPLAY_ACTIONS:
		if Input.is_action_pressed(action):
			_suppressed[action] = true


func _strength(action: String) -> float:
	if _suppressed.has(action):
		if Input.is_action_pressed(action):
			return 0.0
		_suppressed.erase(action)
	return Input.get_action_strength(action)


func _axis(negative: String, positive: String) -> float:
	return _strength(positive) - _strength(negative)


func jump_speed() -> float:
	return sqrt(2.0 * gravity * jump_height)


func _physics_process(delta: float) -> void:
	var frozen := _frozen()
	if _was_frozen and not frozen:
		suppress_held_inputs()
		_look_finger = -1
	_was_frozen = frozen
	var walk := 0.0
	var strafe := 0.0
	var yaw := 0.0
	var pitch := 0.0
	var jump := false
	if not frozen:
		walk = _axis("move_down", "move_up")
		strafe = _axis("strafe_left", "strafe_right")
		yaw = _axis("move_right", "move_left") * turn_speed - _axis("look_left", "look_right") * look_speed
		pitch = -_axis("look_up", "look_down") * look_speed
		_strength("jump")  # Clears a hold-over once Space is released.
		jump = Input.is_action_just_pressed("jump") and not _suppressed.has("jump")
	rotation.y += yaw * delta
	_pitch(pitch * delta)
	# Yaw-only axes: looking up or down never tilts or slows walking.
	var input := Vector2(strafe, walk).limit_length(1.0)
	var wish := Basis(Vector3.UP, rotation.y) * Vector3(input.x, 0.0, -input.y) * speed
	var horizontal := Vector3(velocity.x, 0.0, velocity.z)
	var on_floor := is_on_floor()
	horizontal = wish if on_floor else horizontal.move_toward(wish, air_acceleration * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	if on_floor:
		if jump:
			velocity.y = jump_speed()
	else:
		velocity.y -= gravity * delta
	move_and_slide()
	_update_target()


func _pitch(amount: float) -> void:
	camera.rotation.x = clampf(camera.rotation.x + amount, -max_pitch, max_pitch)


## One mouse or drag displacement, applied directly (never scaled by frame time).
func look(relative: Vector2, sensitivity: float) -> void:
	rotation.y -= relative.x * sensitivity
	_pitch(-relative.y * sensitivity)


## Captured mouse looks without a button. Drag-to-look is for real touches only: mouse
## drags also arrive as emulated touches, which would otherwise turn the view twice.
func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if mouse_capture.look_ready() and not _frozen():
			look(event.screen_relative, mouse_sensitivity)
		return
	if (event is InputEventScreenTouch or event is InputEventScreenDrag) \
			and event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if _look_finger == -1 and not _frozen() and not TouchControls.is_over_button(event.position):
				_look_finger = event.index
		elif event.index == _look_finger:
			_look_finger = -1
	elif event is InputEventScreenDrag and event.index == _look_finger and not _frozen():
		look(event.relative, drag_sensitivity)


func forward_flat() -> Vector3:
	var f := -global_transform.basis.z
	f.y = 0.0
	return f.normalized()


## What the crosshair is on wins, nearest first: any visible part of an object (a stand's
## head or knob, a door leaf), however close you stand. Just past arm's length of nothing,
## the nearest thing roughly ahead is offered instead.
func _update_target() -> void:
	var candidates: Array[Interactable] = []
	if not _frozen():
		for area in _reach.get_overlapping_areas():
			if area is Interactable and area.is_visible_in_tree():
				candidates.append(area)
	var best := _looked_at(candidates)
	if best == null:
		best = _nearest_ahead(candidates)
	if best != target:
		if target:
			target.set_focused(false)
		target = best
		if target:
			target.set_focused(true)
		focus_changed.emit(target)


const CLOSE := 1.3        ## Within this, a near miss of a small thing still counts as it.
const FORGIVE := 0.12     ## A miss this far to the side counts when nothing is hit outright.
const OVERHEAD := 0.35    ## Looking this far over a thing (or level, over a stand) is still at it...
const BEHIND := 0.45      ## ...even with something hit this much farther off behind.
const SMALL := 1.2        ## Widest an object may be to be forgiven like that.
const STANDING := 0.8     ## Things this tall can be looked at over their tops, up to eye level.
var _shapes: Dictionary = {}  # root instance id -> {meshes, until}
static var _triangles: Dictionary = {}  # Mesh -> TriangleMesh, built once


## The object under the crosshair: the first of them the line of sight meets.
func _looked_at(candidates: Array[Interactable]) -> Interactable:
	var from := camera.global_position
	var fwd := -camera.global_basis.z
	var direct: Interactable = null
	var direct_at := INF
	var over: Interactable = null   # passed just above: beats things farther behind
	var over_at := INF
	var over_top := 0.0
	var beside: Interactable = null  # passed just to one side: only if nothing else
	var beside_at := INF
	for area in candidates:
		var root: Node3D = area.outline_root()
		var meshes := _meshes_of(root)
		var hit := INF
		var bounds := AABB()
		var first := true
		for mesh: MeshInstance3D in meshes:
			if not is_instance_valid(mesh) or not mesh.is_visible_in_tree():
				continue
			var local := mesh.get_aabb().grow(0.005)
			var into := mesh.global_transform.affine_inverse()
			hit = minf(hit, _strike(mesh.mesh, local, into * from, into.basis * fwd))
			var world := mesh.global_transform * local
			bounds = world if first else bounds.merge(world)
			first = false
		# Two knobs of one stand share it: the one nearer the line of sight is meant.
		if hit <= reach and (hit < direct_at - 0.001 or (absf(hit - direct_at) <= 0.001 and direct != null
				and _off_line(area) < _off_line(direct))) and not _blocked(area, hit):
			direct = area
			direct_at = hit
		if first or bounds.size.x >= SMALL or bounds.size.z >= SMALL:
			continue
		var column := bounds.grow(0.04)
		var top := bounds.end.y + OVERHEAD
		if bounds.end.y - global_position.y >= STANDING:
			top = maxf(top, from.y + 0.1)
		column.size.y = top - column.position.y
		# Only a gaze that really goes over it: one passing lower is looking past it.
		var middle := bounds.get_center() - from
		var along := Vector2(fwd.x, fwd.z)
		var passing := Vector2(middle.x, middle.z).dot(along) / maxf(along.length_squared(), 0.0001)
		var above := _enter(column, from, fwd)
		if above <= CLOSE and above < over_at and from.y + fwd.y * passing >= bounds.end.y - 0.04 \
				and not _blocked(area, above):
			over = area
			over_at = above
			over_top = bounds.end.y
		var aside := _enter(bounds.grow(FORGIVE), from, fwd)
		if aside <= CLOSE and aside < beside_at and not _blocked(area, aside):
			beside = area
			beside_at = aside
	# A deliberate look down past it, at something's foot behind, is not overridden.
	if over != null and (direct == null or (direct_at > over_at + BEHIND and from.y + fwd.y * direct_at > over_top - 0.15)):
		return over
	return direct if direct != null else beside


## How far along the ray (in the mesh's own space) it first meets the surface, or INF. The
## box is the quick refusal; the triangles keep a ring's hole and a disc's corners empty.
static func _strike(mesh: Mesh, box: AABB, from: Vector3, direction: Vector3) -> float:
	if mesh == null or (not box.has_point(from) and box.intersects_ray(from, direction) == null):
		return INF
	if not _triangles.has(mesh):
		_triangles[mesh] = mesh.generate_triangle_mesh()
	var shape: TriangleMesh = _triangles[mesh]
	if shape == null:
		return _enter(box, from, direction)
	var met: Dictionary = shape.intersect_ray(from, direction.normalized())
	if met.is_empty():
		return INF
	return ((met.position as Vector3) - from).dot(direction) / direction.length_squared()


## How far along the ray it enters the box, or INF. A box around the eye does not count.
static func _enter(box: AABB, from: Vector3, direction: Vector3) -> float:
	if box.has_point(from):
		return INF
	var point: Variant = box.intersects_ray(from, direction)
	if point == null:
		return INF
	return ((point as Vector3) - from).dot(direction) / direction.length_squared()


func _off_line(area: Interactable) -> float:
	var to := area.get_focus_position() - camera.global_position
	return (-camera.global_basis.z).angle_to(to)


## An object's visible meshes, looked up now and then (stands rebuild their heads).
func _meshes_of(root: Node3D) -> Array:
	var key := root.get_instance_id()
	var now := Engine.get_physics_frames()
	var known: Dictionary = _shapes.get(key, {})
	if known.is_empty() or now >= int(known.until) or not known.meshes.all(func(m: Variant) -> bool: return is_instance_valid(m)):
		var meshes: Array = root.find_children("*", "MeshInstance3D", true, false)
		if root is MeshInstance3D:
			meshes.append(root)
		known = {"meshes": meshes, "until": now + 20}
		_shapes[key] = known
	return known.meshes


## True when something solid that isn't part of the object stands well in front of it.
func _blocked(area: Interactable, distance: float) -> bool:
	var hit := _crosshair_hit(-camera.global_basis.z)
	if hit.is_empty() or camera.global_position.distance_to(hit.position) > distance - 0.35:
		return false
	return not _part_of(area, hit.collider)


func _part_of(area: Interactable, collider: Node) -> bool:
	var root: Node = area.outline_root()
	return area == collider or area.is_ancestor_of(collider) or root == collider or root.is_ancestor_of(collider)


## Nothing under the crosshair: offer what is nearest and roughly in front. Distance
## counts for much, so a thing beside you beats one further off.
func _nearest_ahead(candidates: Array[Interactable]) -> Interactable:
	var fwd := -camera.global_basis.z
	var best: Interactable = null
	var best_score := -INF
	for area in candidates:
		var point: Vector3 = area.get_focus_position()
		var to: Vector3 = point - camera.global_position
		var dist := to.length()
		var facing := fwd.dot(to / maxf(dist, 0.001))
		var score := facing - dist * 0.12
		if dist > reach or facing < reach_cone or score <= best_score or not _can_see(area, point):
			continue
		best = area
		best_score = score
	return best


## The first solid thing straight ahead of the crosshair within reach: the ray's hit
## ({collider, position, ...}), or {} for nothing.
func _crosshair_hit(fwd: Vector3) -> Dictionary:
	var ray := PhysicsRayQueryParameters3D.create(camera.global_position, camera.global_position + fwd * reach, 1, [get_rid(), _reach.get_rid()])
	ray.collide_with_areas = false
	return get_world_3d().direct_space_state.intersect_ray(ray)


func _can_see(area: Interactable, point: Vector3) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(camera.global_position, point, 1, [get_rid()])
	ray.collide_with_areas = false
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty():
		return true
	# A knob seen past its own stand's body still counts as seen: it's the same object.
	return _part_of(area, hit.collider) \
		or camera.global_position.distance_to(hit.position) + 0.18 >= camera.global_position.distance_to(point)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventJoypadMotion and event.axis == JOY_AXIS_TRIGGER_RIGHT:
		_r2_motion(event)
		return
	# A left click interacts while the mouse is looking around (E still works too).
	var click: bool = event is InputEventMouseButton and event.pressed \
		and event.button_index == MOUSE_BUTTON_LEFT and event.device != InputEvent.DEVICE_ID_EMULATION \
		and mouse_capture != null and mouse_capture.is_captured()
	var right_click: bool = event is InputEventMouseButton and event.pressed \
		and event.button_index == MOUSE_BUTTON_RIGHT and event.device != InputEvent.DEVICE_ID_EMULATION \
		and mouse_capture != null and mouse_capture.is_captured()
	if right_click or ((event is InputEventKey or event is InputEventAction or event is InputEventJoypadButton) \
			and event.is_action_pressed("secondary") and not event.is_echo()):
		_use_secondary()
		return
	if not (click or event.is_action_pressed("interact")) or event.is_echo():
		return
	if _frozen():
		return
	if Dialogue.last_closed_frame == Engine.get_process_frames():
		return  # same press that just closed a dialogue
	get_viewport().set_input_as_handled()
	if target == null:
		# Nothing to use: something in hand may still go down here (group "placer").
		for placer: Node in get_tree().get_nodes_in_group("placer"):
			if placer.try_place(self):
				return
		shrug()  # Nothing here to use.
		return
	reached.emit(target)
	target.interact(self)


## "You tried, but that does nothing here": the hands shrug (fp_hands.gd).
func shrug() -> void:
	get_tree().call_group("player_feedback", "shrug")


## A target's second action (right-click, R, R2 or □), e.g. taking a prism off its stand.
func _use_secondary() -> void:
	if _frozen() or Dialogue.last_closed_frame == Engine.get_process_frames():
		return
	get_viewport().set_input_as_handled()
	if target == null or target.secondary_prompt.is_empty():
		shrug()  # Nothing here has a second action.
		return
	reached.emit(target)
	target.secondary(self)



## R2 is analog. Read per event, with hysteresis, so a quick tap that goes up and back
## between two game ticks still counts (polling once per tick missed those), and a
## trigger resting around the threshold doesn't fire twice.
const R2_PRESS := 0.35
const R2_RELEASE := 0.15
var _r2_down := {}  ## device -> R2 counted as held


func _r2_motion(event: InputEventJoypadMotion) -> void:
	var down: bool = _r2_down.get(event.device, false)
	if not down and event.axis_value >= R2_PRESS:
		_r2_down[event.device] = true
		_use_secondary()
	elif down and event.axis_value <= R2_RELEASE:
		_r2_down[event.device] = false
