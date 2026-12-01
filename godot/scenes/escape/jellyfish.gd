extends Node3D
## The hall's jellyfish: little drifting creatures in many colours that roost like birds
## on the atrium's swings, branches, troughs, beams and the door signs, each with its own
## spot, and every so often lift off to chase one another about like boids.
##
## All of them are one mesh in one MultiMesh. A shader pulses the bell and ripples the
## fading tail, so the script only moves them. Settings come from `params` (the panel in
## the hall changes them, and they are saved).

const Shapes := preload("res://scenes/escape/hall_atrium_mesh.gd")
const Atrium := preload("res://scenes/escape/hall_atrium.gd")
const Planting := preload("res://scenes/escape/hall_atrium_planting.gd")

const FLAG := "jelly_params"
## name -> [label, default, least, most, step].
const PARAMS := {
	"count": ["Jellies", 48.0, 8.0, 120.0, 8.0],
	"speed": ["Speed", 1.2, 0.3, 3.0, 0.15],
	"separation": ["Separation", 1.5, 0.0, 5.0, 0.25],
	"alignment": ["Alignment", 1.0, 0.0, 5.0, 0.25],
	"cohesion": ["Cohesion", 0.8, 0.0, 5.0, 0.2],
	"chase": ["Chase", 1.2, 0.0, 5.0, 0.3],
	"sight": ["Sight", 1.8, 0.4, 5.0, 0.2],
	"bloop": ["Bloop", 0.7, 0.0, 1.0, 0.1],
	"restless": ["Restlessness", 0.4, 0.0, 1.0, 0.1],
}
const MODES := ["as they like", "all up", "all home"]
const FLOOR := 2.5          ## Never down among heads.
const COLOURS := [Color(1.0, 0.35, 0.55), Color(0.25, 0.85, 1.0), Color(1.0, 0.7, 0.15), Color(0.55, 1.0, 0.35),
	Color(0.75, 0.45, 1.0), Color(1.0, 0.45, 0.2), Color(0.2, 1.0, 0.75), Color(0.45, 0.6, 1.0)]

const SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
// COLOR.a is how solid the part is; UV.x runs 0 at the leading edge to 1 at the tail's tip.
varying float solid;
void vertex() {
	float squeeze = INSTANCE_CUSTOM.x;
	float phase = INSTANCE_CUSTOM.y * 6.28318;
	float tail = clamp((UV.x - 0.35) / 0.65, 0.0, 1.0);
	float pinch = 1.0 - 0.34 * squeeze;
	VERTEX.xz *= mix(pinch, 1.0 - 0.15 * squeeze, tail);
	VERTEX.y *= 1.0 + 0.28 * squeeze;
	VERTEX.x += sin(TIME * 5.0 + phase - tail * 7.0 + UV.y * 6.28318) * 0.035 * tail;
	VERTEX.z += cos(TIME * 4.2 + phase - tail * 6.0 + UV.y * 9.0) * 0.035 * tail;
	solid = COLOR.a;
}
void fragment() {
	// The instance's colour arrives multiplied into COLOR.
	float rim = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 2.0);
	float lead = smoothstep(0.3, 0.0, UV.x);
	ALBEDO = mix(COLOR.rgb, vec3(1.0), lead * 0.35 + rim * 0.25);
	ALPHA = clamp(solid * (0.85 + rim * 0.5) + lead * 0.2, 0.0, 1.0);
}
"""

var params: Dictionary = {}
var mode := 0
var homes: Array[Vector3] = []
var flock: Array = []        ## One Dictionary per jelly.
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
	_multi.mesh = _jelly_mesh()
	_view = MultiMeshInstance3D.new()
	_view.name = "Swarm"
	_view.multimesh = _multi
	_view.material_override = mat
	_view.custom_aabb = AABB(Vector3(-11, 0, -8), Vector3(22, 12, 16))
	_view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_view)
	_resize()


## Every perch and ledge there is to sit on, in a fixed shuffled order.
static func roosts() -> Array[Vector3]:
	var spots: Array[Vector3] = []
	for swing: Vector3 in Planting.SWINGS:
		for x: float in [-0.2, 0.2]:
			spots.append(swing + Vector3(x, 0.16, 0))
	for pod: Vector3 in Planting.PODS:
		for k in 3:
			spots.append(pod + Vector3(cos(k * 2.1) * 0.36, 0.28, sin(k * 2.1) * 0.36))
	for s: float in Planting.BRANCHES:
		for t: float in [0.6, 0.98]:
			spots.append(Planting.branch_point(s, t) + Vector3.UP * 0.18)
	for beam in Atrium.BEAMS.size():
		for t: float in [0.12, 0.24, 0.38, 0.62, 0.76, 0.88]:
			spots.append(Atrium.beam_point(beam, t) + Vector3.UP * 0.42)
	# Along the lip of the planting trough.
	var s := 0.4
	while s < Shapes.perimeter():
		var at := Shapes.outline(s)
		spots.append((at[0] as Vector3) + (at[1] as Vector3) * (Atrium.trough_reach(s) * 0.97) + Vector3.UP * 6.08)
		s += 1.15
	# The ledges of the door signs.
	for sign: Vector3 in [Vector3(-6, 4.68, -7.7), Vector3(2, 4.68, -7.7), Vector3(-7, 4.68, 7.7), Vector3(0, 4.68, 7.7),
			Vector3(7, 4.68, 7.7), Vector3(10.7, 4.68, 0)]:
		var along := Vector3.BACK if absf(sign.x) > 10.0 else Vector3.RIGHT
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


## A bell (leading along +Y) and six ribbons trailing behind it.
static func _jelly_mesh() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const AROUND := 10
	const DOWN := 4
	var bell := func(i: int, j: int) -> Array:
		var a := TAU * j / AROUND
		var b := PI * 0.52 * i / DOWN
		var point := Vector3(sin(b) * cos(a) * 0.095, cos(b) * 0.085 - 0.015, sin(b) * sin(a) * 0.095)
		return [point, 0.3 * i / DOWN, float(j) / AROUND, lerpf(0.95, 0.55, float(i) / DOWN)]
	var corner := func(data: Array) -> void:
		var point: Vector3 = data[0]
		tool.set_normal((point + Vector3(0, 0.02, 0)).normalized())
		tool.set_uv(Vector2(data[1], data[2]))
		tool.set_color(Color(1, 1, 1, data[3]))
		tool.add_vertex(point)
	for i in DOWN:
		for j in AROUND:
			for data: Array in [bell.call(i, j), bell.call(i + 1, j), bell.call(i + 1, j + 1),
					bell.call(i, j), bell.call(i + 1, j + 1), bell.call(i, j + 1)]:
				corner.call(data)
	const SEGMENTS := 5
	for k in 6:
		var a := TAU * k / 6.0
		var root := Vector3(cos(a) * 0.075, -0.02, sin(a) * 0.075)
		var side := Vector3(-sin(a), 0, cos(a)) * 0.011
		var ribbon := func(step: int, flank: float) -> Array:
			var t := float(step) / SEGMENTS
			return [root * Vector3(1.0 - t * 0.45, 1, 1.0 - t * 0.45) + Vector3.DOWN * t * 0.34 + side * flank * (1.0 - t * 0.7),
				0.35 + t * 0.65, float(k) / 6.0, lerpf(0.5, 0.03, t)]
		for step in SEGMENTS:
			for data: Array in [ribbon.call(step, -1.0), ribbon.call(step + 1, -1.0), ribbon.call(step + 1, 1.0),
					ribbon.call(step, -1.0), ribbon.call(step + 1, 1.0), ribbon.call(step, 1.0)]:
				corner.call(data)
	return tool.commit()


## Highest a jelly may fly above a point: the dome over the pill, the flat ceiling elsewhere.
static func ceiling_over(at: Vector3) -> float:
	var spine := Vector2(clampf(at.x, -Shapes.HALF_STRAIGHT, Shapes.HALF_STRAIGHT), 0)
	return 8.8 if Vector2(at.x, at.z).distance_to(spine) < Shapes.RADIUS - 0.7 else 5.0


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


# --- life --------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if MiniGames.is_running():
		return
	step(minf(delta, 0.05))


## Advances everyone by `delta` seconds.
func step(delta: float) -> void:
	_frame += 1
	var flying: Array = []
	for jelly: Dictionary in flock:
		if jelly.state == "fly":
			flying.append(jelly)
	for i in flock.size():
		var jelly: Dictionary = flock[i]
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
				jelly.at = jelly.home
				jelly.v = Vector3.ZERO
				jelly.until = _rest_time()
				_place(i, 0.0)
				continue
		var bloop: float = params.bloop
		var thrust := (1.0 - bloop) + bloop * squeeze * 2.6 + bloop * 0.25
		var next: Vector3 = jelly.at + (jelly.v as Vector3) * thrust * delta
		if jelly.state == "fly":
			next.x = clampf(next.x, -10.6, 10.6)
			next.z = clampf(next.z, -7.6, 7.6)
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
	force.x -= signf(at.x) * maxf(0.0, absf(at.x) - 9.2) * 4.0
	force.z -= signf(at.z) * maxf(0.0, absf(at.z) - 6.4) * 4.0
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
