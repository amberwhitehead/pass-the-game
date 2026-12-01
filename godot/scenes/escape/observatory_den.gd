extends Node3D
## 06 Observatory dressed as the inside of a salvaged ship: a great window into space, a
## DJ's table with speakers that keeps the beat, and falling green code on two panels only
## (the table's front and the wall by the door). The rest is observatory_ship.gd.
## Chamber space: the entrance is at +Z, the window at -Z. The dais is left alone.

const Shapes := preload("res://scenes/escape/hall_atrium_mesh.gd")
const Music := preload("res://scenes/escape/observatory_music.gd")
const Song := preload("res://scenes/escape/observatory_song.gd")
const Ship := preload("res://scenes/escape/observatory_ship.gd")
const DjControl := preload("res://scenes/escape/dj_control.gd")
const WINDOW := Vector2(4.7, 2.9)
const WINDOW_AT := Vector3(0, 2.4, -3.03)

const SPACE_SHADER := """
shader_type spatial;
render_mode unshaded;
// A true window: the sky is looked up along the line of sight, so it shifts as you move.
uniform float aspect = 1.6;
varying vec3 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float hash(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float cloud(vec3 p) { return noise(p) * 0.55 + noise(p * 2.1) * 0.28 + noise(p * 4.3) * 0.17; }
vec3 stars(vec3 d, float scale, float rarity) {
	vec3 p = d * scale;
	vec3 cell = floor(p);
	float h = hash(cell);
	if (h < rarity) return vec3(0.0);
	vec3 centre = cell + 0.5 + (vec3(hash(cell + 1.3), hash(cell + 2.7), hash(cell + 4.1)) - 0.5) * 0.6;
	float spark = smoothstep(0.34, 0.0, length(p - centre));
	float twinkle = 0.75 + 0.25 * sin(TIME * (1.0 + hash(cell + 9.0) * 3.0) + h * 80.0);
	return mix(vec3(0.7, 0.8, 1.0), vec3(1.0, 0.85, 0.65), hash(cell + 5.0)) * spark * twinkle;
}
void fragment() {
	// Rounded corners.
	vec2 q = (UV - 0.5) * vec2(aspect, 1.0);
	vec2 edge = abs(q) - (vec2(aspect, 1.0) * 0.5 - 0.12);
	if (length(max(edge, vec2(0.0))) > 0.12) discard;
	vec3 d = normalize(at - CAMERA_POSITION_WORLD);
	float a = TIME * 0.004;
	vec3 r = vec3(cos(a) * d.x - sin(a) * d.z, d.y, sin(a) * d.x + cos(a) * d.z);
	vec3 colour = vec3(0.006, 0.008, 0.022);
	float neb = cloud(r * 2.4 + 3.0);
	colour += vec3(0.20, 0.05, 0.32) * smoothstep(0.45, 0.85, neb);
	colour += vec3(0.02, 0.22, 0.26) * smoothstep(0.52, 0.9, cloud(r * 3.3 + 11.0));
	float band = exp(-pow((r.y - 0.18 - r.x * 0.35) * 4.0, 2.0));
	colour += vec3(0.22, 0.20, 0.30) * band * cloud(r * 9.0);
	colour += stars(r, 55.0, 0.90) + stars(r, 120.0, 0.88) * 0.6 + stars(r, 25.0, 0.975) * 1.4;
	// A ringed giant, low on one side.
	vec3 planet = normalize(vec3(-0.34, 0.10, -1.0));
	vec3 right = normalize(cross(planet, vec3(0, 1, 0)));
	vec3 up = cross(right, planet);
	vec2 p = vec2(dot(d, right), dot(d, up)) / max(dot(d, planet), 0.2) / 0.17;
	vec2 tilted = vec2(p.x * 0.94 + p.y * 0.34, p.y * 0.94 - p.x * 0.34);
	float ring = length(vec2(tilted.x, tilted.y * 3.6));
	float ringed = step(1.35, ring) * step(ring, 2.1) * (0.6 + 0.4 * sin(ring * 31.0));
	float body = smoothstep(1.0, 0.98, length(p));
	if (body > 0.0) {
		vec3 n = vec3(p, sqrt(max(0.0, 1.0 - dot(p, p))));
		float light = max(0.04, dot(n, normalize(vec3(0.7, 0.35, 0.55))));
		float stripe = noise(vec3(tilted.y * 7.0 + noise(vec3(p * 3.0, 0.0)) * 1.2, 0.0, 0.0));
		colour = mix(colour, mix(vec3(0.55, 0.30, 0.20), vec3(0.92, 0.72, 0.46), stripe) * light, body);
	}
	if (ringed > 0.0 && (tilted.y < 0.0 || body == 0.0)) colour = mix(colour, vec3(0.72, 0.62, 0.50), ringed * 0.75);
	ALBEDO = colour;
}
"""

const RAIN_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled;
// Falling code: made-up glyphs, a bright head and a fading tail in each column.
uniform vec2 cells = vec2(16.0, 24.0);
uniform float seed = 0.0;
uniform float brightness = 1.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453); }
void fragment() {
	vec2 g = UV * cells;
	vec2 id = floor(g);
	vec2 f = fract(g);
	float column = id.x + seed * 37.0;
	float speed = 3.0 + hash(vec2(column, 1.0)) * 7.0;
	float span = cells.y + 14.0;
	float head = mod(TIME * speed + hash(vec2(column, 2.0)) * span, span);
	float behind = head - id.y;
	float tail = behind >= 0.0 ? max(0.0, 1.0 - behind / (7.0 + hash(vec2(column, 3.0)) * 9.0)) : 0.0;
	vec2 pixel = floor((f - 0.12) / 0.76 * vec2(3.0, 5.0));
	float inside = step(0.12, f.x) * step(f.x, 0.88) * step(0.12, f.y) * step(f.y, 0.88);
	float flicker = floor(TIME * 2.0 + hash(id) * 7.0);
	float glyph = step(0.52, hash(pixel + id * 7.0 + flicker * 0.37 + seed)) * inside;
	vec3 green = vec3(0.12, 0.95, 0.36);
	vec3 colour = vec3(0.002, 0.020, 0.008) + green * glyph * tail * tail * brightness;
	if (behind >= 0.0 && behind < 1.0) colour += vec3(0.65, 1.0, 0.75) * glyph * brightness;
	ALBEDO = colour;
}
"""

var _black: StandardMaterial3D
var _metal: StandardMaterial3D
var _chrome: StandardMaterial3D
var _green: StandardMaterial3D
var _violet: StandardMaterial3D
var _white: StandardMaterial3D
var _rain := Shader.new()
var _records: Array[Node3D] = []
var _cones: Array[Node3D] = []
var _meters: Array[MeshInstance3D] = []
var _time := 0.0
var music: Node
var controls: Array = []      ## The platters and mixer pads (dj_control.gd).
var _table: Node3D
var _pads: Array[StandardMaterial3D] = []


static func build(room: Node3D) -> Node3D:
	var den: Node3D = load("res://scenes/escape/observatory_den.gd").new()
	den.name = "ObservatoryDen"
	room.add_child(den)
	den._assemble(room)
	return den


func _assemble(room: Node3D) -> void:
	_black = _flat(Color(0.025, 0.028, 0.032))
	_metal = _flat(Color(0.17, 0.18, 0.21), 0.05, 0.6)
	_chrome = _flat(Color(0.75, 0.78, 0.82), 0.08, 0.75)
	_green = _flat(Color(0.15, 1.0, 0.45), 1.5)
	_violet = _flat(Color(0.66, 0.36, 1.0), 1.4)
	_white = _flat(Color(0.85, 0.88, 0.9), 0.3)
	_rain.code = RAIN_SHADER
	_window()
	_walls()
	_dj_table(Vector3(2.45, 0, -0.55))
	for x: float in [-2.62, 2.62]:
		_speaker(Vector3(x, 0, -2.65), -signf(x) * 0.38)
	Ship.build(self)
	_cables()
	music = Music.new()
	music.name = "ObservatoryMusic"
	room.add_child(music)
	_wire_table()


func _flat(colour: Color, glow := 0.0, metal := 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colour
	mat.metallic = metal
	mat.roughness = 0.35 if metal > 0.0 else 0.7
	if glow > 0.0:
		mat.emission_enabled = true
		mat.emission = colour
		mat.emission_energy_multiplier = glow
	return mat


func _box(at: Vector3, size: Vector3, mat: Material, turn := Vector3.ZERO, parent: Node3D = self) -> MeshInstance3D:
	var view := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	view.mesh = mesh
	view.material_override = mat
	view.position = at
	view.rotation = turn
	parent.add_child(view)
	return view


func _cylinder(at: Vector3, top: float, bottom: float, height: float, mat: Material, parent: Node3D = self) -> MeshInstance3D:
	var view := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = 28
	view.mesh = mesh
	view.material_override = mat
	view.position = at
	parent.add_child(view)
	return view


func _rod(path: Array, radius: float, mat: Material, parent: Node3D = self) -> void:
	parent.add_child(Shapes.surface(Shapes.tube(path, [Vector2(radius, radius)], 8), mat))


func _solid(at: Vector3, size: Vector3, turn := 0.0) -> void:
	var body := StaticBody3D.new()
	body.position = at
	body.rotation.y = turn
	var shape := CollisionShape3D.new()
	var volume := BoxShape3D.new()
	volume.size = size
	shape.shape = volume
	body.add_child(shape)
	add_child(body)


func _screen(at: Vector3, size: Vector2, turn: Vector3, cells: Vector2, seed: float, brightness := 1.0, parent: Node3D = self) -> void:
	var view := MeshInstance3D.new()
	view.add_to_group("code_rain")
	var quad := QuadMesh.new()
	quad.size = size
	view.mesh = quad
	var mat := ShaderMaterial.new()
	mat.shader = _rain
	mat.set_shader_parameter("cells", cells)
	mat.set_shader_parameter("seed", seed)
	mat.set_shader_parameter("brightness", brightness)
	view.material_override = mat
	view.position = at
	view.rotation = turn
	parent.add_child(view)


# --- walls -------------------------------------------------------------------------------

func _window() -> void:
	var shader := Shader.new()
	shader.code = SPACE_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("aspect", WINDOW.x / WINDOW.y)
	var view := MeshInstance3D.new()
	view.name = "SpaceWindow"
	var quad := QuadMesh.new()
	quad.size = WINDOW
	view.mesh = quad
	view.material_override = mat
	view.position = WINDOW_AT
	add_child(view)
	# A heavy bolted frame, a thin cold line inside it.
	var corner := 0.36
	for ring: Array in [[0.05, 0.11, _metal, 0.03], [-0.04, 0.012, _white, 0.1]]:
		var half := WINDOW / 2.0 + Vector2.ONE * float(ring[0])
		var path: Array = []
		for k in 4:
			var sign := Vector2(1 if k in [0, 3] else -1, 1 if k < 2 else -1)
			var centre := sign * (half - Vector2.ONE * corner)
			for i in 9:
				var a := PI / 2.0 * k + PI / 2.0 * i / 8.0
				path.append(WINDOW_AT + Vector3(centre.x + cos(a) * corner, centre.y + sin(a) * corner, ring[3]))
		path.append(path[0])
		_rod(path, ring[1], ring[2])
	for k in 9:
		for y: float in [-1.0, 1.0]:
			_cylinder(WINDOW_AT + Vector3(-1.92 + k * 0.48, y * (WINDOW.y / 2.0 + 0.05), 0.14), 0.03, 0.035, 0.04, _chrome).rotation.x = PI / 2.0
	_box(WINDOW_AT + Vector3(0, -WINDOW.y / 2.0 - 0.18, 0.12), Vector3(WINDOW.x * 0.9, 0.07, 0.24), _metal)


## The one big panel of code, on the wall to your right as you come in, and the plate
## skin over the hall's wall by the doorway.
func _walls() -> void:
	var at := Vector3(3.05, 2.05, 2.25)
	_screen(at, Vector2(1.15, 2.7), Vector3(0, -PI / 2.0, 0), Vector2(15, 24), 6.0, 0.85)
	for edge: float in [-1.0, 1.0]:
		_box(at + Vector3(-0.02, 0, edge * 0.62), Vector3(0.07, 2.86, 0.09), _metal)
		_box(at + Vector3(-0.02, edge * 1.39, 0), Vector3(0.07, 0.09, 1.33), _metal)
	var skin := Ship.plate()
	for side: float in [-1.0, 1.0]:
		_box(Vector3(side * 2.34, 2.25, 3.045), Vector3(1.46, 4.5, 0.03), skin)
	_box(Vector3(0, 4.08, 3.045), Vector3(3.22, 0.84, 0.03), skin)


# --- the DJ ------------------------------------------------------------------------------

## Built facing -Z, then turned to face west from the east wall.
func _dj_table(at: Vector3) -> void:
	var table := Node3D.new()
	table.name = "DjTable"
	table.position = at
	table.rotation.y = PI / 2.0
	add_child(table)
	_table = table
	_box(Vector3(0, 0.46, 0), Vector3(2.1, 0.92, 0.66), _black, Vector3.ZERO, table)
	_box(Vector3(0, 0.945, 0), Vector3(2.2, 0.05, 0.76), _metal, Vector3.ZERO, table)
	# A strip of code and a line of light across the front.
	_box(Vector3(0, 0.55, -0.34), Vector3(1.98, 0.58, 0.02), _metal, Vector3.ZERO, table)
	_screen(Vector3(0, 0.55, -0.362), Vector2(1.9, 0.5), Vector3(0, PI, 0), Vector2(26, 6), 4.0, 1.0, table)
	_box(Vector3(0, 0.885, -0.34), Vector3(2.1, 0.025, 0.01), _violet, Vector3.ZERO, table)
	for side: float in [-1.0, 1.0]:
		var deck := Vector3(side * 0.66, 0.99, 0.0)
		_box(deck, Vector3(0.66, 0.05, 0.56), _chrome, Vector3.ZERO, table)
		var record := Node3D.new()
		record.position = deck + Vector3(-0.05, 0.04, 0)
		table.add_child(record)
		_cylinder(Vector3.ZERO, 0.245, 0.25, 0.02, _black, record)
		_cylinder(Vector3(0, 0.012, 0), 0.085, 0.085, 0.004, _violet if side < 0 else _green, record)
		_box(Vector3(0.0, 0.016, 0.052), Vector3(0.012, 0.002, 0.055), _white, Vector3.ZERO, record)
		for groove: float in [0.13, 0.18, 0.22]:
			var ring := TorusMesh.new()
			ring.inner_radius = groove - 0.002
			ring.outer_radius = groove + 0.002
			var view := MeshInstance3D.new()
			view.mesh = ring
			view.material_override = _metal
			view.position.y = 0.01
			view.scale.y = 0.3
			record.add_child(view)
		_cylinder(record.position + Vector3(0, 0.03, 0), 0.008, 0.008, 0.03, _chrome, table)
		_records.append(record)
		var pivot := deck + Vector3(0.25, 0.09, -0.18)
		_cylinder(pivot + Vector3.DOWN * 0.03, 0.03, 0.035, 0.07, _black, table)
		_rod([pivot, pivot + Vector3(-0.02, 0, 0.18), pivot + Vector3(-0.12, -0.03, 0.27)], 0.009, _chrome, table)
		_box(pivot + Vector3(-0.13, -0.035, 0.28), Vector3(0.035, 0.022, 0.05), _black, Vector3(0, -0.7, 0), table)
		for k in 3:
			_box(deck + Vector3(-0.24 + k * 0.07, 0.032, 0.23), Vector3(0.045, 0.012, 0.035), _green if k == 0 else _black, Vector3.ZERO, table)
	# The mixer: knobs, faders and two ladders of level lamps.
	_box(Vector3(0, 1.01, 0.0), Vector3(0.52, 0.09, 0.6), _black, Vector3.ZERO, table)
	for column in 4:
		var x := -0.18 + column * 0.12
		for row in 3:
			_cylinder(Vector3(x, 1.075, 0.02 + row * 0.085), 0.018, 0.022, 0.035, _chrome, table)
	for side: float in [-1.0, 1.0]:
		for step in 8:
			var lamp := _box(Vector3(side * 0.235, 1.06, -0.12 + step * 0.045), Vector3(0.025, 0.012, 0.03),
				_green if step < 6 else _violet, Vector3.ZERO, table)
			lamp.set_meta("step", step)
			_meters.append(lamp)
	# A laptop and the headphones.
	_box(Vector3(-0.04, 1.075, 0.34), Vector3(0.5, 0.018, 0.2), _metal, Vector3.ZERO, table)
	_box(Vector3(-0.04, 1.23, 0.46), Vector3(0.5, 0.3, 0.015), _metal, Vector3(0.18, 0, 0), table)
	for k in 12:
		_box(Vector3(-0.255 + k * 0.039, 1.17 + (k * 5 % 7) * 0.014, 0.449), Vector3(0.022, 0.04 + (k * 5 % 7) * 0.027, 0.004),
			_violet if k % 3 == 0 else _green, Vector3(0.18, 0, 0), table)
	var band: Array = []
	for i in 13:
		var a := PI * i / 12.0
		band.append(Vector3(0.9 + cos(a) * 0.13, 1.03 + sin(a) * 0.11, 0.27))
	_rod(band, 0.016, _black, table)
	for end: float in [-0.13, 0.13]:
		_cylinder(Vector3(0.9 + end, 1.02, 0.27), 0.06, 0.06, 0.055, _violet, table).rotation.z = PI / 2.0
	_solid(at + Vector3(0, 0.48, 0), Vector3(0.8, 0.96, 2.2))


## A stack with two cones that thump on the beat, turned in toward the room.
func _speaker(at: Vector3, turn: float) -> void:
	var stack := Node3D.new()
	stack.position = at
	stack.rotation.y = turn
	add_child(stack)
	_box(Vector3(0, 0.95, 0), Vector3(0.72, 1.9, 0.5), _black, Vector3.ZERO, stack)
	for cone: Array in [[0.48, 0.27], [1.18, 0.22], [1.65, 0.09]]:
		var radius: float = cone[1]
		var driver := Node3D.new()
		driver.position = Vector3(0, cone[0], 0.255)
		driver.rotation.x = PI / 2.0
		stack.add_child(driver)
		_cylinder(Vector3.ZERO, radius, radius, 0.02, _metal, driver)
		var moving := Node3D.new()
		driver.add_child(moving)
		_cylinder(Vector3(0, 0.018, 0), radius * 0.55, radius * 0.82, 0.025, _black, moving)
		_cylinder(Vector3(0, 0.038, 0), radius * 0.12, radius * 0.28, 0.025, _chrome, moving)
		_cones.append(moving)
		var halo := TorusMesh.new()
		halo.inner_radius = radius * 0.93
		halo.outer_radius = radius * 1.0
		var view := MeshInstance3D.new()
		view.mesh = halo
		view.material_override = _violet if radius > 0.2 else _green
		view.position = Vector3(0, 0.02, 0)
		view.scale.y = 0.4
		driver.add_child(view)
	_solid(at + Vector3(0, 0.95, 0), Vector3(0.74, 1.9, 0.52), turn)


func _cables() -> void:
	var rubber := _flat(Color(0.015, 0.015, 0.018))
	for run: Array in [
			[Vector3(2.7, 0.5, -1.5), Vector3(2.8, 0.04, -1.9), Vector3(2.4, 0.04, -2.3), Vector3(2.62, 0.3, -2.85)],
			[Vector3(2.8, 0.4, 0.5), Vector3(2.75, 0.04, 1.1), Vector3(2.4, 0.04, 1.7), Vector3(2.65, 0.2, 2.3)],
			[Vector3(-2.7, 0.2, 1.2), Vector3(-2.9, 0.04, 0.4), Vector3(-2.6, 0.04, -1.2), Vector3(-2.9, 0.04, -2.2),
				Vector3(-2.62, 0.3, -2.85)]]:
		_rod(run, 0.018, rubber)


## The left platter wobbles the time, the right one sets the tempo, and four pads on the
## mixer add or drop an extra track. (The table faces -Z, so its +X is the player's left.)
func _wire_table() -> void:
	_control("WobblePlatter", _records[1], Vector3(0.56, 0.09, 0.56),
		func() -> bool: return music.change_wobble(1), func() -> bool: return music.change_wobble(-1),
		func() -> Array: return ["Wobble more (%s)" % ["off", "a little", "more", "lots"][music.wobble], "Wobble less"])
	_control("TempoPlatter", _records[0], Vector3(0.56, 0.09, 0.56),
		func() -> bool: return music.change_tempo(1), func() -> bool: return music.change_tempo(-1),
		func() -> Array: return ["Speed up (%d bpm)" % music.bpm(), "Slow down"])
	var colours := [Color(1.0, 0.6, 0.15), Color(0.2, 0.85, 1.0), Color(1.0, 0.3, 0.5), Color(0.5, 1.0, 0.35)]
	for i in Song.EXTRAS.size():
		var mat := _flat(colours[i], 0.12)
		_pads.append(mat)
		var pad := _box(Vector3(0.18 - i * 0.12, 1.07, -0.19), Vector3(0.085, 0.03, 0.12), mat, Vector3.ZERO, _table)
		var word: String = Song.EXTRAS[i]
		_control("Pad%d" % i, pad, Vector3(0.11, 0.08, 0.15),
			func() -> bool: return music.toggle_track(i), Callable(),
			func() -> Array: return [("Drop the %s" if music.tracks[i] else "Add the %s") % word, ""])


func _control(label: String, shown: Node3D, size: Vector3, press: Callable, second: Callable, words: Callable) -> void:
	var control := DjControl.new()
	control.name = label
	control.position = _table.transform * (shown.position + Vector3(0, 0.03, 0))
	control.rotation = _table.rotation
	control.configure(size, shown, press, second, words)
	add_child(control)
	controls.append(control)


func _process(delta: float) -> void:
	_time += delta * music.tempo()
	var playing: bool = music != null and music.is_playing()
	var tempo: float = Song.all().den.tempo
	var beat := fposmod(_time * tempo / 60.0, 1.0)
	var thump := exp(-beat * 7.0) if playing else 0.0
	for i in _records.size():
		# The left platter rocks with the wobble; both turn at the tempo.
		var rate: float = music.speed_now() if i == 1 else music.tempo()
		var rock: float = (music.speed_now() / music.tempo() - 1.0) * 40.0 if i == 1 else 0.0
		_records[i].rotate_y(-delta * 3.5 * (rate + rock))
	for i in _pads.size():
		_pads[i].emission_energy_multiplier = 1.8 if music.tracks[i] else 0.12
	for cone in _cones:
		cone.position.y = thump * 0.022
	for lamp in _meters:
		var level := 1.5 + thump * 6.5 if playing else 1.0
		lamp.visible = int(lamp.get_meta("step")) < level
