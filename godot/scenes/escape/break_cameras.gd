extends Node3D
## Security cameras about the building and their screens on the break room's north wall.
## Each camera is a small prop where it is mounted and a viewport sharing the world. The
## feeds only render while someone is in the room, one screen per frame, in turn.

const Geometry := preload("res://scenes/escape/hub_geometry.gd")
const Sign := preload("res://ui/world_sign.gd")
const SIZE := Vector2i(384, 240)
const SCREEN := Vector2(1.36, 0.85)
## name, where the lens is, what it looks at, field of view, fisheye, on the wall (x, y)
const FEEDS := [
	["ATRIUM", Vector3(0.4, 10.4, 0.3), Vector3(0, 0, 0), 128.0, true, Vector2(-1.5, 2.34)],
	["IMPOUND LOT", Vector3(-18.7, 3.3, 2.1), Vector3(-22.8, 1.0, 0), 66.0, false, Vector2(0.0, 2.34)],
	["FRONT DESK", Vector3(-17.3, 4.1, -5.0), Vector3(-13.9, 0.9, 0.1), 70.0, false, Vector2(1.5, 2.34)],
	["REFRACTION FLOOR", Vector3(10.5, 4.9, 6.4), Vector3(5.0, 0.5, -1.5), 72.0, false, Vector2(-1.5, 1.34)],
	["CALENDAR ENGINE", Vector3(-4.2, 4.0, 8.6), Vector3(-7.6, 1.4, 11.6), 74.0, false, Vector2(0.0, 1.34)],
	["CARD PARLOUR", Vector3(5.0, 4.2, 8.5), Vector3(7.6, 0.9, 12.6), 72.0, false, Vector2(1.5, 1.34)],
]
const SCREEN_SHADER := """
shader_type spatial;
render_mode unshaded;
// A security monitor: a little washed, scan-lined, with a rolling bar. `fisheye` bends
// the picture into a round porthole.
uniform sampler2D feed : source_color, filter_linear;
uniform float fisheye = 0.0;
void fragment() {
	vec2 uv = UV;
	float shade = 1.0;
	if (fisheye > 0.5) {
		vec2 p = (UV - 0.5) * vec2(1.6, 1.0) * 2.0;
		float r = length(p);
		shade = smoothstep(1.02, 0.96, r) * (1.0 - 0.45 * r * r);
		vec2 bent = p * (0.55 + 0.45 * r * r);
		uv = 0.5 + bent / vec2(1.6, 1.0) * 0.5;
	}
	vec3 colour = texture(feed, clamp(uv, 0.0, 1.0)).rgb;
	float grey = dot(colour, vec3(0.3, 0.55, 0.15));
	colour = mix(colour, vec3(grey) * vec3(0.85, 1.0, 0.9), 0.35) * 1.15;
	colour *= 0.9 + 0.1 * sin(UV.y * 480.0);
	colour += 0.04 * smoothstep(0.1, 0.0, abs(fract(UV.y - TIME * 0.12) - 0.5));
	ALBEDO = colour * shade;
}
"""

var secret: Node            ## secret_room.gd; its `inside` says whether anyone is watching.
var views: Array = []       ## Per feed: SubViewport.
var _turn := 0
var _lamp_time := 0.0
var _lamps: Array[MeshInstance3D] = []


## `wall` is the room node the screens hang in; `at` its wall's inner face (room space).
func build(wall: Node3D, at: Vector3) -> void:
	var shader := Shader.new()
	shader.code = SCREEN_SHADER
	var frame := Geometry.material(Color(0.12, 0.14, 0.16), 0.5)
	for i in FEEDS.size():
		var feed: Array = FEEDS[i]
		var view := SubViewport.new()
		view.name = "Feed%d" % i
		view.size = SIZE
		view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(view)
		views.append(view)
		var camera := Camera3D.new()
		camera.fov = feed[3]
		camera.current = true
		view.add_child(camera)
		var eye: Vector3 = feed[1]
		var look: Vector3 = feed[2]
		camera.look_at_from_position(eye, look, Vector3.FORWARD if absf((look - eye).normalized().y) > 0.97 else Vector3.UP)
		_mount(eye, look, feed[0])
		# The monitor.
		var holder := Node3D.new()
		holder.name = "Monitor%d" % i
		holder.position = at + Vector3((feed[5] as Vector2).x, (feed[5] as Vector2).y, 0)
		wall.add_child(holder)
		Geometry.box(holder, Vector3(0, 0, 0.025), Vector3(SCREEN.x + 0.09, SCREEN.y + 0.09, 0.05), frame)
		var screen := MeshInstance3D.new()
		screen.name = "Screen"
		var quad := QuadMesh.new()
		quad.size = SCREEN
		screen.mesh = quad
		var mat := ShaderMaterial.new()
		mat.shader = shader
		mat.set_shader_parameter("feed", view.get_texture())
		mat.set_shader_parameter("fisheye", 1.0 if feed[4] else 0.0)
		screen.material_override = mat
		screen.position.z = 0.056
		holder.add_child(screen)
		var label := Sign.text(holder, feed[0], Vector3(-SCREEN.x / 2.0 + 0.04, -SCREEN.y / 2.0 + 0.055, 0.066), 0.052, Color(0.85, 1.0, 0.9))
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		label.outline_size = 10


## The camera itself: a box on a stalk with a lens and a red tally lamp, just behind the
## viewpoint so it never films itself.
func _mount(eye: Vector3, look: Vector3, label: String) -> void:
	var prop := Node3D.new()
	prop.name = "Camera " + label
	add_child(prop)
	var ahead := (look - eye).normalized()
	prop.look_at_from_position(eye - ahead * 0.17, look, Vector3.FORWARD if absf(ahead.y) > 0.97 else Vector3.UP)
	var body := Geometry.material(Color(0.72, 0.74, 0.76), 0.5)
	var black := Geometry.material(Color(0.03, 0.03, 0.035))
	Geometry.box(prop, Vector3(0, 0, 0.03), Vector3(0.16, 0.13, 0.22), body)
	Geometry.box(prop, Vector3(0, 0, -0.095), Vector3(0.085, 0.085, 0.04), black)
	Geometry.box(prop, Vector3(0, 0.13, 0.08), Vector3(0.03, 0.15, 0.03), black)
	_lamps.append(Geometry.box(prop, Vector3(0.055, 0.045, -0.085), Vector3(0.022, 0.022, 0.012),
		Geometry.material(Color(1.0, 0.1, 0.08), 0.0, 2.0)))


func _process(delta: float) -> void:
	_lamp_time += delta
	for lamp in _lamps:
		lamp.visible = fmod(_lamp_time, 1.6) < 1.1
	if secret == null or not secret.inside or MiniGames.is_running():
		return
	_turn = (_turn + 1) % views.size()
	(views[_turn] as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE
