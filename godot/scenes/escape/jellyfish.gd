extends Node3D
## The hall's jellyfish: little drifting creatures in many colours that roost like birds
## on the atrium's swings, branches, troughs, beams and the door signs, each with its own
## spot, and every so often lift off to chase one another about like boids.
##
## Food (sugar cubes, the end of the extension cord) draws them one at a time: a fed jelly
## glows until it gets home. All of them are one mesh in one MultiMesh. A shader pulses the head and sways the
## fading lobes, so the script only moves them. Settings come from `params` (the panel in
## the hall changes them, and they are saved).

signal passed_hoop(hoop: Node, jelly: Dictionary)
signal fed(id: String)

const Shapes := preload("res://scenes/escape/hall_atrium_mesh.gd")
const Atrium := preload("res://scenes/escape/hall_atrium.gd")
const Planting := preload("res://scenes/escape/hall_atrium_planting.gd")
## The air they may fly in: x from the exit wall to the Roman gate.
const AIR := Rect2(-17.6, -7.6, 28.2, 15.2)

const FLAG := "jelly_params"
const SIP := 2.2            ## Seconds at the table.
const FEED_EVERY := 1.1     ## A new diner at most this often.
## name -> [label, default, least, most, step]. The defaults were found by simulation to
## settle into two or three main clusters (short sight and little chase do it).
const PARAMS := {
	"count": ["Jellies", 48.0, 8.0, 120.0, 8.0],
	"speed": ["Speed", 1.05, 0.3, 3.0, 0.15],
	"separation": ["Separation", 2.5, 0.0, 5.0, 0.25],
	"alignment": ["Alignment", 2.0, 0.0, 5.0, 0.25],
	"cohesion": ["Cohesion", 2.0, 0.0, 5.0, 0.2],
	"chase": ["Chase", 0.3, 0.0, 5.0, 0.3],
	"sight": ["Sight", 0.8, 0.4, 5.0, 0.2],
	"bloop": ["Bloop", 0.7, 0.0, 1.0, 0.1],
	"restless": ["Restlessness", 0.7, 0.0, 1.0, 0.1],
}
const MODES := ["as they like", "all up", "all home"]
const FLOOR := 2.5          ## Never down among heads.
const COLOURS := [Color(1.0, 0.35, 0.55), Color(0.25, 0.85, 1.0), Color(1.0, 0.7, 0.15), Color(0.55, 1.0, 0.35),
	Color(0.75, 0.45, 1.0), Color(1.0, 0.45, 0.2), Color(0.2, 1.0, 0.75), Color(0.45, 0.6, 1.0)]

const SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
// COLOR.a is how solid the part is; UV.x runs 0 at the leading point to 1 at the lobes' tips.
varying float solid;
void vertex() {
	float squeeze = INSTANCE_CUSTOM.x;
	float phase = INSTANCE_CUSTOM.y * 6.28318;
	float tail = clamp((UV.x - 0.2) / 0.8, 0.0, 1.0);
	float pinch = 1.0 - 0.34 * squeeze;
	VERTEX.xz *= mix(pinch, 1.0 - 0.15 * squeeze, tail);
	VERTEX.y *= 1.0 + 0.28 * squeeze;
	VERTEX.x += sin(TIME * 4.0 + phase - tail * 3.5) * 0.04 * tail * tail;
	VERTEX.z += cos(TIME * 3.4 + phase - tail * 3.0) * 0.04 * tail * tail;
	solid = COLOR.a;
}
void fragment() {
	// The instance's colour arrives multiplied into COLOR.
	float rim = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 2.0);
	float lead = smoothstep(0.24, 0.0, UV.x);
	ALBEDO = mix(COLOR.rgb, vec3(1.0), lead * 0.35 + rim * 0.25);
	ALPHA = clamp(solid * (0.85 + rim * 0.5) + lead * 0.2, 0.0, 1.0);
}
"""

var params: Dictionary = {}
var mode := 0
var homes: Array[Vector3] = []
var flock: Array = []        ## One Dictionary per jelly.
## What there is to eat: {id, at, via (waypoints from the hall), room, want (how many at once)}.
var food: Array = []
## room id -> Callable(food) giving waypoints a fed jelly takes before leaving that room;
## a waypoint is a point, or {at, hoop} to be told when it is passed.
var circuits: Dictionary = {}
var _hunger := 0.0
var _view: MultiMeshInstance3D
var _multi: MultiMesh
var _random := RandomNumberGenerator.new()
var _frame := 0


func _ready() -> void:
	name = "Jellyfish"
	_random.randomize()
	var saved: Dictionary = Game.get_flag(FLAG, {})
	for id: String in PARAMS:
		var spec: Array = PARAMS[id]
		params[id] = clampf(float(saved.get(id, spec[1])), spec[2], spec[3])
	mode = clampi(int(saved.get("mode", 0)), 0, MODES.size() - 1)
	homes = roosts()
	var shader := Shader.new()
	shader.code = SHADER
	var mat := ShaderMaterial.new()
	mat.shader = shader
	_multi = MultiMesh.new()
	_multi.transform_format = MultiMesh.TRANSFORM_3D
	_multi.use_colors = true
	_multi.use_custom_data = true
	_multi.mesh = _body_mesh()
	_view = MultiMeshInstance3D.new()
	_view.name = "Swarm"
	_view.multimesh = _multi
	_view.material_override = mat
	_view.custom_aabb = AABB(Vector3(-18, 0, -15), Vector3(36, 12, 30))
	_view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_view)
	_resize()


## Every perch and ledge there is to sit on, in a fixed shuffled order.
static func roosts() -> Array[Vector3]:
	var spots: Array[Vector3] = []
	for section: Dictionary in Atrium.SECTIONS:
		var middle: Vector3 = section.at
		var half: float = section.half
		var radius: float = section.radius
		var round := Shapes.perimeter(half, radius)
		for swing: Vector3 in section.swings:
			for x: float in [-0.2, 0.2]:
				spots.append(middle + swing + Vector3(x, 0.16, 0))
		for pod: Vector3 in section.pods:
			for k in 3:
				spots.append(middle + pod + Vector3(cos(k * 2.1) * 0.36, 0.28, sin(k * 2.1) * 0.36))
		for s: float in section.branches:
			for t: float in [0.6, 0.98]:
				spots.append(middle + Planting.branch_point(s, t, half, radius) + Vector3.UP * 0.18)
		for beam: Array in section.beams:
			for t: float in [0.12, 0.24, 0.38, 0.62, 0.76, 0.88]:
				spots.append(middle + Atrium.beam_point(beam, t, half, radius) + Vector3.UP * 0.42)
		# Along the lip of the planting trough.
		var s := 0.4
		while s < round:
			var at := Shapes.outline(s, half, radius)
			spots.append(middle + (at[0] as Vector3) + (at[1] as Vector3) * (Atrium.trough_reach(s, round) * 0.97) + Vector3.UP * 6.08)
			s += 1.15
	# The ledges of the door signs.
	for sign: Vector3 in [Vector3(-13, 4.68, -7.7), Vector3(-5.5, 4.68, -7.7), Vector3(2, 4.68, -7.7), Vector3(-14, 4.68, 7.7),
			Vector3(-7, 4.68, 7.7), Vector3(0, 4.68, 7.7), Vector3(7, 4.68, 7.7), Vector3(10.7, 4.68, 0)]:
		var along := Vector3.BACK if sign.x > 10.0 else Vector3.RIGHT
		for offset: float in [-1.2, 0.0, 1.2]:
			spots.append(sign + along * offset)
	var shuffle := RandomNumberGenerator.new()
	shuffle.seed = 51
	for i in range(spots.size() - 1, 0, -1):
		var j := shuffle.randi() % (i + 1)
		var keep := spots[i]
		spots[i] = spots[j]
		spots[j] = keep
	return spots


## One smooth body, leading along +Y: a rounded head whose skirt, taken in six parts round,
## runs on into three long soft lobes (every other part) with shallow scallops between.
static func _body_mesh() -> ArrayMesh:
	const AROUND := 30
	const DOWN := 10
	const TOP := 0.07          ## The leading point...
	const WAIST := -0.015      ## ...the widest ring...
	const TIP := -0.36         ## ...and as far as the lobes reach.
	const BETWEEN := -0.05     ## How far the skirt hangs between them.
	var point := func(i: int, j: int) -> Array:
		var angle := TAU * j / AROUND
		var lobe := pow(0.5 + 0.5 * cos(angle * 3.0), 3.0)   # 1 along a lobe, 0 between
		var t := float(i) / DOWN
		var radius: float
		var y: float
		if t <= 0.4:
			var b := PI * 0.5 * t / 0.4
			radius = sin(b) * 0.095
			y = WAIST + cos(b) * (TOP - WAIST)
		else:
			var u := (t - 0.4) / 0.6
			y = lerpf(WAIST, lerpf(BETWEEN, TIP, lobe), u)
			radius = 0.095 * (1.0 - u * u * lerpf(0.12, 0.72, lobe))
		var deep := clampf((TOP - y) / (TOP - TIP), 0.0, 1.0)
		var solid := lerpf(0.96, 0.55, minf(1.0, deep * 3.5)) if deep < 0.28 else lerpf(0.55, 0.04, (deep - 0.28) / 0.72)
		return [Vector3(cos(angle) * radius, y, sin(angle) * radius), deep, float(j) / AROUND, solid]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in DOWN:
		for j in AROUND:
			for data: Array in [point.call(i, j), point.call(i + 1, j), point.call(i + 1, j + 1),
					point.call(i, j), point.call(i + 1, j + 1), point.call(i, j + 1)]:
				var at: Vector3 = data[0]
				tool.set_normal(Vector3(at.x, 0.02 if at.y > WAIST else 0.0, at.z).normalized() if at.y <= WAIST else (at - Vector3(0, WAIST, 0)).normalized())
				tool.set_uv(Vector2(data[1], data[2]))
				tool.set_color(Color(1, 1, 1, data[3]))
				tool.add_vertex(at)
	return tool.commit()


## Highest a jelly may fly above a point: the dome over the pill, the flat ceiling elsewhere.
static func ceiling_over(at: Vector3) -> float:
	for section: Dictionary in Atrium.SECTIONS:
		var local: Vector3 = at - (section.at as Vector3)
		var spine := Vector2(clampf(local.x, -section.half, section.half), 0)
		if Vector2(local.x, local.z).distance_to(spine) < float(section.radius) - 0.7:
			return Atrium.SPRING + float(section.rise) * 0.25
	return 5.0


# --- settings ----------------------------------------------------------------------------

## Moves a setting one step; false when it is already at the end of its range.
func nudge(id: String, steps: int) -> bool:
	var spec: Array = PARAMS[id]
	var next := clampf(snappedf(float(params[id]) + steps * float(spec[4]), 0.001), spec[2], spec[3])
	if is_equal_approx(next, params[id]):
		return false
	params[id] = next
	if id == "count":
		_resize()
	_save()
	return true


func set_mode(value: int) -> void:
	mode = posmod(value, MODES.size())
	for jelly: Dictionary in flock:
		if jelly.state not in ["feed", "sip", "leave"]:
			jelly.until = _random.randf_range(0.0, 1.5)
	_save()


func reset() -> void:
	for id: String in PARAMS:
		params[id] = PARAMS[id][1]
	mode = 0
	_resize()
	_save()


func _save() -> void:
	var data := params.duplicate()
	data["mode"] = mode
	Game.set_flag(FLAG, data)


func _resize() -> void:
	var wanted := int(params.count)
	while flock.size() > wanted:
		flock.pop_back()
	while flock.size() < wanted:
		var i := flock.size()
		var home: Vector3 = homes[i % homes.size()]
		if i >= homes.size():   # more jellies than spots: squeeze up beside
			home += Vector3(0.22, 0.05, 0.14)
		flock.append({"home": home, "at": home, "v": Vector3.ZERO, "state": "home",
			"until": _random.randf_range(1.0, 25.0), "phase": _random.randf(), "size": _random.randf_range(0.8, 1.45),
			"up": Vector3.UP, "steer": Vector3.ZERO, "quarry": 0, "colour": COLOURS[_random.randi() % COLOURS.size()]})
	_multi.instance_count = flock.size()
	for i in flock.size():
		_multi.set_instance_color(i, flock[i].colour)
		_place(i, 0.0)


# --- feeding -----------------------------------------------------------------------------

## Replaces what there is to eat. Anyone heading for something that is gone goes home.
func set_food(list: Array) -> void:
	food = list
	for jelly: Dictionary in flock:
		if jelly.state in ["feed", "sip"] and not food.any(func(f: Dictionary) -> bool:
				return f.id == jelly.meal.id and (f.at as Vector3).is_equal_approx(jelly.meal.at)):
			_leave(jelly)


## Keeps each source of food busy: one more diner every so often until it has enough.
func _call_to_table(delta: float) -> void:
	_hunger -= delta
	if _hunger > 0.0 or food.is_empty() or flock.is_empty():
		return
	_hunger = FEED_EVERY
	var counts := {}
	for jelly: Dictionary in flock:
		if jelly.state in ["feed", "sip"]:
			counts[jelly.meal.id] = int(counts.get(jelly.meal.id, 0)) + 1
	var hungriest: Dictionary = {}
	var share := 1.0
	for item: Dictionary in food:
		var have := float(counts.get(item.id, 0)) / float(item.want)
		if have < share:
			share = have
			hungriest = item
	if hungriest.is_empty():
		return
	var start := _random.randi() % flock.size()
	for k in flock.size():
		var jelly: Dictionary = flock[(start + k) % flock.size()]
		if jelly.state in ["home", "fly"] and not jelly.get("full", false):
			send_to(jelly, hungriest)
			return


func send_to(jelly: Dictionary, item: Dictionary) -> void:
	var path: Array = []
	var at: Vector3 = jelly.at
	# Down out of a dome through its opening before heading anywhere else.
	if at.y > 5.0:
		path.append(Vector3(at.x, 4.7, clampf(at.z, -2.5, 2.5)))
	path.append_array(item.via)
	var table: Vector3 = item.at
	var around := Vector3(_random.randf_range(-0.14, 0.14), _random.randf_range(0.0, 0.16), _random.randf_range(-0.14, 0.14))
	path.append(table + Vector3(around.x * 3.0, 0.8, around.z * 3.0))
	path.append(table + around)
	jelly.meal = item
	jelly.spent = false
	jelly.path = path
	jelly.trail = path.duplicate()
	jelly.state = "feed"


## After the meal (or if it is taken away): any circuit to fly, then back the way it came.
func _leave(jelly: Dictionary) -> void:
	var meal: Dictionary = jelly.meal
	var path: Array = []
	if jelly.get("full", false) and circuits.has(meal.room):
		path.append_array(circuits[meal.room].call(meal))
	var back: Array = (meal.via as Array).duplicate()
	back.reverse()
	path.append_array(back)
	if path.is_empty():
		path.append((jelly.at as Vector3) + Vector3.UP * 0.9)
	jelly.path = path
	jelly.state = "leave"


func _dine(i: int, jelly: Dictionary, delta: float) -> void:
	jelly.phase = fposmod(float(jelly.phase) + delta * (2.2 if jelly.state == "sip" else 1.3), 1.0)
	var squeeze := pow(maxf(0.0, sin(float(jelly.phase) * TAU)), 2.0)
	if jelly.state == "sip":
		jelly.until = float(jelly.until) - delta
		jelly.up = (jelly.up as Vector3).lerp(Vector3.DOWN, minf(1.0, delta * 4.0)).normalized()
		if jelly.up.length() < 0.5:
			jelly.up = Vector3.DOWN
		_place(i, squeeze)
		if jelly.until <= 0.0:
			jelly.full = true
			_set_glow(i, true)
			fed.emit(jelly.meal.id)
			_leave(jelly)
		return
	var path: Array = jelly.path
	var next: Variant = path[0]
	var goal: Vector3 = next.at if next is Dictionary else next
	var to: Vector3 = goal - (jelly.at as Vector3)
	var pace := maxf(1.1, float(params.speed) * 1.2) * (0.75 + 0.5 * squeeze)
	if to.length() <= pace * delta + 0.02:
		jelly.at = goal
		path.pop_front()
		if next is Dictionary:
			passed_hoop.emit(next.hoop, jelly)
		if path.is_empty():
			if jelly.state == "feed":
				jelly.state = "sip"
				jelly.until = SIP
			else:
				jelly.state = "return"
				jelly.until = 60.0
				jelly.full = false
				jelly.v = Vector3.UP * 0.5
	else:
		jelly.v = to.normalized() * pace
		jelly.at = (jelly.at as Vector3) + jelly.v * delta
		jelly.up = (jelly.up as Vector3).lerp(to.normalized(), minf(1.0, delta * 5.0)).normalized()
	_place(i, squeeze)


func _set_glow(i: int, on: bool) -> void:
	var colour: Color = flock[i].colour
	_multi.set_instance_color(i, Color(colour.r * 1.5 + 0.3, colour.g * 1.5 + 0.3, colour.b * 1.5 + 0.3) if on else colour)


# --- life --------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if MiniGames.is_running():
		return
	step(minf(delta, 0.05))


## Advances everyone by `delta` seconds.
func step(delta: float) -> void:
	_frame += 1
	_call_to_table(delta)
	var flying: Array = []
	for jelly: Dictionary in flock:
		if jelly.state == "fly":
			flying.append(jelly)
	for i in flock.size():
		var jelly: Dictionary = flock[i]
		if jelly.state in ["feed", "sip", "leave"]:
			_dine(i, jelly, delta)
			continue
		_decide(jelly, delta, flying)
		var rate := 0.35 if jelly.state == "home" else 1.1
		jelly.phase = fposmod(float(jelly.phase) + delta * rate, 1.0)
		# One squeeze of the bell, then a long glide.
		var squeeze := pow(maxf(0.0, sin(float(jelly.phase) * TAU)), 2.0)
		if jelly.state == "home":
			jelly.up = (jelly.up as Vector3).lerp(Vector3.UP, minf(1.0, delta * 3.0)).normalized()
			_place(i, squeeze * 0.35)
			continue
		if jelly.state == "fly":
			# A third of the flock thinks again each frame; the rest keeps its course.
			if (i + _frame) % 3 == 0:
				jelly.steer = _steer(jelly, flying)
			var velocity: Vector3 = jelly.v + (jelly.steer as Vector3) * delta
			var limit: float = params.speed
			if velocity.length() > limit:
				velocity = velocity.normalized() * limit
			elif velocity.length() < limit * 0.4:
				velocity = (velocity + (jelly.up as Vector3) * delta).normalized() * limit * 0.4
			jelly.v = velocity
		else:  # going home
			var to: Vector3 = jelly.home - jelly.at
			var want := to.normalized() * minf(float(params.speed), 0.15 + to.length() * 1.2)
			jelly.v = (jelly.v as Vector3).lerp(want, minf(1.0, delta * 2.5))
			if to.length() < 0.08:
				jelly.state = "home"
				_set_glow(i, false)
				jelly.at = jelly.home
				jelly.v = Vector3.ZERO
				jelly.until = _rest_time()
				_place(i, 0.0)
				continue
		var bloop: float = params.bloop
		var thrust := (1.0 - bloop) + bloop * squeeze * 2.6 + bloop * 0.25
		var next: Vector3 = jelly.at + (jelly.v as Vector3) * thrust * delta
		if jelly.state == "fly":
			next.x = clampf(next.x, AIR.position.x, AIR.end.x)
			next.z = clampf(next.z, AIR.position.y, AIR.end.y)
			next.y = clampf(next.y, FLOOR, ceiling_over(next))
		jelly.at = next
		if (jelly.v as Vector3).length() > 0.02:
			jelly.up = (jelly.up as Vector3).lerp((jelly.v as Vector3).normalized(), minf(1.0, delta * 3.0)).normalized()
		_place(i, squeeze)


func _decide(jelly: Dictionary, delta: float, flying: Array) -> void:
	jelly.until = float(jelly.until) - delta
	if jelly.until > 0.0:
		return
	var up: bool = mode == 1 or (mode == 0 and jelly.state == "home")
	if mode == 2:
		up = false
	if up and jelly.state != "fly":
		jelly.state = "fly"
		jelly.v = Vector3(_random.randf_range(-0.5, 0.5), 0.8, _random.randf_range(-0.5, 0.5))
		jelly.until = lerpf(6.0, 45.0, params.restless) * _random.randf_range(0.6, 1.4)
		jelly.quarry = _random.randi()
	elif not up and jelly.state == "fly":
		jelly.state = "return"
		jelly.until = 60.0
	elif jelly.state == "fly":
		jelly.until = 5.0
		jelly.quarry = _random.randi()
	elif jelly.state == "home":
		jelly.until = _rest_time()
	else:
		jelly.until = 5.0


func _rest_time() -> float:
	return lerpf(40.0, 5.0, params.restless) * _random.randf_range(0.5, 1.5)


## The boid rules, plus chasing a chosen other.
func _steer(jelly: Dictionary, flying: Array) -> Vector3:
	var at: Vector3 = jelly.at
	var sight: float = params.sight
	var apart := Vector3.ZERO
	var heading := Vector3.ZERO
	var middle := Vector3.ZERO
	var seen := 0
	for other: Dictionary in flying:
		if is_same(other, jelly):
			continue
		var gap: Vector3 = at - (other.at as Vector3)
		var d2 := gap.length_squared()
		if d2 > sight * sight:
			continue
		seen += 1
		heading += other.v as Vector3
		middle += other.at as Vector3
		if d2 < sight * sight * 0.16:
			apart += gap / maxf(d2, 0.02)
	var force := apart * float(params.separation) * 0.12
	if seen > 0:
		force += (heading / seen - (jelly.v as Vector3)) * float(params.alignment)
		force += (middle / seen - at) * float(params.cohesion)
	if flying.size() > 1:
		var quarry: Dictionary = flying[int(jelly.quarry) % flying.size()]
		if not is_same(quarry, jelly):
			force += ((quarry.at as Vector3) - at).limit_length(1.0) * float(params.chase)
	# Keep off the walls, the floor of the air and the ceiling.
	var top := ceiling_over(at)
	force.y += maxf(0.0, FLOOR + 0.6 - at.y) * 5.0 - maxf(0.0, at.y - (top - 0.6)) * 5.0
	var middle_x := AIR.get_center().x
	force.x -= signf(at.x - middle_x) * maxf(0.0, absf(at.x - middle_x) - (AIR.size.x / 2.0 - 1.4)) * 4.0
	force.z -= signf(at.z) * maxf(0.0, absf(at.z) - (AIR.size.y / 2.0 - 1.2)) * 4.0
	# A little whim, so a settled flock keeps turning.
	force += Vector3(_random.randf_range(-1, 1), _random.randf_range(-0.6, 0.6), _random.randf_range(-1, 1)) * 0.6
	return force.limit_length(6.0)


func _place(index: int, squeeze: float) -> void:
	var jelly: Dictionary = flock[index]
	var up: Vector3 = jelly.up
	var side := up.cross(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.FORWARD).normalized()
	var basis := Basis(up.cross(side), up, side).scaled_local(Vector3.ONE * float(jelly.size))
	_multi.set_instance_transform(index, Transform3D(basis, jelly.at))
	_multi.set_instance_custom_data(index, Color(squeeze, float(index % 17) / 17.0, 0.0, 0.0))
