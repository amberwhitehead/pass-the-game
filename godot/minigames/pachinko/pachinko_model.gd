extends RefCounted
## The Garden Engine's 3D chamber: a vine grown by a deterministic automaton on a
## cylindrical trellis, and a ball that falls through it.
##
## Trellis geometry
##   * 12 angular slots round a cylinder, 12 levels high, 2 rings (inner and outer).
##   * A node lives at (slot, level, ring). Every node is a joint; every parent-child
##     pair is a vine segment, and those segments are what the ball collides with.
##
## The automaton (one "step" = one generation)
##   * A planted seed is a root at level 0 on the outer ring. Its turn direction is
##     clockwise for even slots and anticlockwise for odd slots.
##   * Every tip climbs one level, alternating straight up with a one-slot turn (a
##     climbing stem with a gentle twist). A blocked tip tries the other turn, then
##     the other ring; if all are full it waits.
##   * A first-generation strand also splits once, at level 4, into a strand turning
##     the other way. That braid is the vine.
##   * The rule is local, deterministic and previewable: the next generation is always
##     the faint ghost ring above the vine.
##
## The ball
##   * Enters at the top of the chamber beside the wall, moving round it, and falls
##     under gravity. It bounces off vine segments and the wall.
##   * It ends in one of three baskets on the floor, or the central drain. Only the
##     lit basket wins.
##
## Everything here is pure and fixed-step, so tests, the browser and the scene all
## get exactly the same run for the same seeds, steps and drop.

const SLOTS := 12
const LEVELS := 12
const RINGS := 2
const RADII := [1.08, 1.38]

const BASE_Y := 0.30
const PITCH := 0.34
const WALL_R := 1.70

const BALL_R := 0.12
const SEG_R := 0.03
const GRAVITY := 11.0
const MAX_SPEED := 14.0
const SEG_BOUNCE := 0.42
const WALL_BOUNCE := 0.28
const TANGENT_KEEP := 0.94

const SOCKET_R := 1.54
const SOCKET_Y := 0.10
## The lit target is the seed heart at the middle of the floor: the ball must be
## knocked inward past this radius. Anything that stays by the wall is a miss.
const HEART_R := 0.82
const MAX_SEEDS := 3
const NODE_CAP := 110
const BRANCH_LEVEL := 4

const SPAWN_ANGLE := 0.0
const SPAWN_R := 1.22
const SPAWN_Y := 4.35
const SPAWN_VELOCITY := Vector3(0.0, 0.0, 0.95)

const MAX_FALL := 18.0
const STILL_SPEED := 0.05
const STILL_TIME := 2.5
const TRAIL_EVERY := 0.03
const TRAIL_LENGTH := 54
const STEP := 1.0 / 120.0

enum Outcome { NONE, TARGET, RIM, STUCK, TIMEOUT }

var seeds: Array[int] = []
var steps := 0
var nodes: Array = []
var node_positions := PackedVector3Array()
var preview := PackedVector3Array()
var _seg_a := PackedVector3Array()
var _seg_b := PackedVector3Array()

var ball_active := false
var ball_pos := Vector3.ZERO
var ball_vel := Vector3.ZERO
var elapsed := 0.0
var outcome := Outcome.NONE
var trail := PackedVector3Array()
var bounces := 0
var _still := 0.0
var _trail_clock := 0.0

var _built_seeds: Array[int] = []
var _built_steps := -1


func _init() -> void:
	reset()


## A fresh, unplanted chamber.
func reset() -> void:
	seeds.clear()
	steps = 0
	rebuild()
	reset_ball()


func rebuild() -> void:
	_built_seeds = seeds.duplicate()
	_built_steps = steps
	nodes = build_vine(seeds, steps)
	node_positions = PackedVector3Array()
	node_positions.resize(nodes.size())
	for i in nodes.size():
		node_positions[i] = position_of(nodes[i])
	_seg_a = PackedVector3Array()
	_seg_b = PackedVector3Array()
	for i in nodes.size():
		var parent := int(nodes[i].parent)
		if parent >= 0 and parent < node_positions.size():
			_seg_a.append(node_positions[parent])
			_seg_b.append(node_positions[i])
	preview = PackedVector3Array()
	if steps < LEVELS - 1:
		var next := build_vine(seeds, steps + 1)
		for node: Dictionary in next:
			if int(node.level) == steps + 1:
				preview.append(position_of(node))


## True if anything changed; the scene uses it for the growth sound and flash.
func plant(slot: int) -> bool:
	if slot < 0 or slot >= SLOTS or slot in seeds:
		return false
	if seeds.size() >= MAX_SEEDS:
		return false
	seeds.append(slot)
	seeds.sort()
	rebuild()
	return true


func lift(slot: int) -> bool:
	if slot not in seeds:
		return false
	seeds.erase(slot)
	rebuild()
	return true


## One generation. Returns false at the top of the trellis.
func grow() -> bool:
	if steps >= LEVELS - 1:
		return false
	steps += 1
	rebuild()
	return true


func live_count() -> int:
	return nodes.size()


func can_grow() -> bool:
	return steps < LEVELS - 1


# --- The vine automaton -------------------------------------------------------------

static func build_vine(seed_slots: Array, generations: int) -> Array:
	var wanted: Array[int] = []
	for raw in seed_slots:
		var slot := int(raw)
		if slot >= 0 and slot < SLOTS and slot not in wanted:
			wanted.append(slot)
	wanted.sort()
	if wanted.size() > MAX_SEEDS:
		wanted = wanted.slice(0, MAX_SEEDS)
	var result: Array = []
	for slot in wanted:
		result.append({"slot": slot, "level": 0, "ring": 1,
			"dir": 1 if slot % 2 == 0 else -1,
			"parent": -1, "branch": false, "branched": false})
	for generation in maxi(generations, 0):
		advance_vine(result)
	return result


static func advance_vine(nodes: Array) -> void:
	var used := {}
	for i in nodes.size():
		used[_key(int(nodes[i].slot), int(nodes[i].level), int(nodes[i].ring))] = i
	var has_child := {}
	for node: Dictionary in nodes:
		if int(node.parent) >= 0:
			has_child[int(node.parent)] = true
	var tips: Array[int] = []
	for i in nodes.size():
		if not has_child.has(i):
			tips.append(i)
	for index in tips:
		var tip: Dictionary = nodes[index]
		var level := int(tip.level)
		if level >= LEVELS - 1 or nodes.size() >= NODE_CAP:
			continue
		var slot := int(tip.slot)
		var ring := int(tip.ring)
		var dir := int(tip.dir)
		var turn := dir if level % 2 == 0 else 0
		var added := _add(nodes, used, index, slot + turn, level + 1, ring, dir, false)
		if added < 0 and turn == 0:
			added = _add(nodes, used, index, slot + dir, level + 1, ring, dir, false)
		if added < 0 and turn == 0:
			added = _add(nodes, used, index, slot - dir, level + 1, ring, dir, false)
		if added < 0:
			added = _add(nodes, used, index, slot, level + 1, 1 - ring, dir, false)
		if added >= 0:
			has_child[index] = true
		# The first-generation strand braids once, six levels up.
		if level == BRANCH_LEVEL and not bool(tip.branch) and not bool(tip.branched) \
				and nodes.size() < NODE_CAP:
			var braid := _add(nodes, used, index, slot - dir, level + 1, ring, -dir, true)
			if braid >= 0:
				tip.branched = true
				has_child[index] = true


static func _add(nodes: Array, used: Dictionary, parent: int, slot: int, level: int,
		ring: int, dir: int, branch: bool) -> int:
	var wrapped := posmod(slot, SLOTS)
	var taken := _key(wrapped, level, ring)
	if used.has(taken) or nodes.size() >= NODE_CAP:
		return -1
	nodes.append({"slot": wrapped, "level": level, "ring": ring, "dir": dir,
		"parent": parent, "branch": branch, "branched": false})
	used[taken] = nodes.size() - 1
	return nodes.size() - 1


static func _key(slot: int, level: int, ring: int) -> String:
	return "%d|%d|%d" % [slot, level, ring]


static func position_of(node: Dictionary) -> Vector3:
	var angle := TAU * float(node.slot) / float(SLOTS)
	var radius: float = RADII[int(node.ring)]
	return Vector3(cos(angle) * radius, BASE_Y + int(node.level) * PITCH, sin(angle) * radius)


static func socket_position(slot: int) -> Vector3:
	var angle := TAU * float(slot) / float(SLOTS)
	return Vector3(cos(angle) * SOCKET_R, SOCKET_Y, sin(angle) * SOCKET_R)


# --- The ball -----------------------------------------------------------------------

func reset_ball() -> void:
	var angle := SPAWN_ANGLE
	ball_pos = Vector3(cos(angle) * SPAWN_R, SPAWN_Y, sin(angle) * SPAWN_R)
	ball_vel = SPAWN_VELOCITY
	elapsed = 0.0
	outcome = Outcome.NONE
	trail = PackedVector3Array([ball_pos])
	bounces = 0
	ball_active = false
	_still = 0.0
	_trail_clock = 0.0


func drop() -> void:
	if steps != _built_steps or not _same_seeds(_built_seeds):
		rebuild()
	reset_ball()
	ball_active = true


func is_done() -> bool:
	return outcome != Outcome.NONE


func advance(delta: float) -> void:
	if not ball_active or is_done():
		return
	var left := maxf(delta, 0.0)
	var guard := 0
	while left > 0.0 and guard < 4096 and not is_done():
		var h := minf(left, STEP)
		_integrate(h)
		left -= h
		guard += 1


func _integrate(dt: float) -> void:
	elapsed += dt
	ball_vel.y -= GRAVITY * dt
	ball_vel = ball_vel.limit_length(MAX_SPEED)
	ball_pos += ball_vel * dt

	_collide_wall()
	_collide_vine()
	_trail(dt)

	if ball_pos.y <= 0.12:
		_finish_floor()
	elif elapsed >= MAX_FALL:
		outcome = Outcome.TIMEOUT
		ball_active = false
	elif ball_vel.length() < STILL_SPEED:
		_still += dt
		if _still >= STILL_TIME:
			outcome = Outcome.STUCK
			ball_active = false
	else:
		_still = 0.0


func _collide_wall() -> void:
	var flat := Vector2(ball_pos.x, ball_pos.z)
	var radius := flat.length()
	var limit := WALL_R - BALL_R
	if radius <= limit or radius < 0.00001:
		return
	var normal := Vector3(flat.x / radius, 0.0, flat.y / radius)
	ball_pos = Vector3(normal.x * limit, ball_pos.y, normal.z * limit)
	var outward := ball_vel.dot(normal)
	if outward > 0.0:
		ball_vel -= normal * outward * (1.0 + WALL_BOUNCE)
		bounces += 1


func _collide_vine() -> void:
	var reach := SEG_R + BALL_R
	for i in _seg_a.size():
		var a := _seg_a[i]
		var b := _seg_b[i]
		var ab := b - a
		var length_sq := ab.length_squared()
		var t := 0.0 if length_sq < 0.000001 else clampf((ball_pos - a).dot(ab) / length_sq, 0.0, 1.0)
		_bounce_off_point(a + ab * t, reach, SEG_BOUNCE)


func _bounce_off_point(center: Vector3, reach: float, bounce: float) -> void:
	var offset := ball_pos - center
	var distance := offset.length()
	if distance >= reach:
		return
	var normal := offset / distance if distance > 0.00001 else Vector3.RIGHT
	ball_pos = center + normal * (reach + 0.0005)
	var inward := ball_vel.dot(normal)
	if inward < 0.0:
		ball_vel -= normal * inward * (1.0 + bounce)
		var normal_part := normal * ball_vel.dot(normal)
		ball_vel = normal_part + (ball_vel - normal_part) * TANGENT_KEEP
		bounces += 1


func _finish_floor() -> void:
	ball_active = false
	ball_pos.y = 0.12
	var radius := Vector2(ball_pos.x, ball_pos.z).length()
	outcome = Outcome.TARGET if radius <= HEART_R else Outcome.RIM


func _trail(dt: float) -> void:
	_trail_clock += dt
	if _trail_clock < TRAIL_EVERY:
		return
	_trail_clock = 0.0
	trail.append(ball_pos)
	if trail.size() > TRAIL_LENGTH:
		trail.remove_at(0)


func pocket() -> String:
	match outcome:
		Outcome.TARGET:
			return "heart"
		Outcome.RIM:
			return "rim"
		Outcome.STUCK:
			return "stuck"
		Outcome.TIMEOUT:
			return "timeout"
	return ""


func won() -> bool:
	return outcome == Outcome.TARGET


func _same_seeds(other: Array[int]) -> bool:
	if other.size() != seeds.size():
		return false
	for slot in seeds:
		if slot not in other:
			return false
	return true


# --- Saved progress -----------------------------------------------------------------

func save_state() -> Dictionary:
	return {"seeds": seeds.duplicate(), "steps": steps}


func load_state(state: Dictionary) -> void:
	var loaded: Array[int] = []
	var raw: Variant = state.get("seeds", [])
	if raw is Array:
		for value in raw:
			var slot := int(value)
			if slot >= 0 and slot < SLOTS and slot not in loaded:
				loaded.append(slot)
	loaded.sort()
	seeds = loaded.slice(0, MAX_SEEDS)
	# An empty bed has no growth, even if a save from another board carried steps.
	steps = 0 if seeds.is_empty() else clampi(int(state.get("steps", 0)), 0, LEVELS - 1)
	rebuild()
	reset_ball()
