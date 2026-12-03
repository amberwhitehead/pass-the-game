extends RefCounted
## The Vine Loom's grammar. The player builds a cutting (the axiom) and chooses
## productions for X and F, an angle and a number of iterations. A turtle reads the
## expanded sentence as a plant: F draws a stem, +/- turn, [ ] branch, X is a growth
## bud that does not draw.
##
## Everything is pure and deterministic; the scene and the room's loom share it.

const X_RULES := [
	{"name": "Bush", "body": "F[+X][-X]FX"},
	{"name": "Weed", "body": "F+[[X]-X]-F[-FX]+X"},
	{"name": "Fern", "body": "F[+X]F[-X]+X"},
]
const F_RULES := [
	{"name": "Double", "body": "FF"},
	{"name": "Fork", "body": "F[+F]F[-F]F"},
	{"name": "Fan", "body": "F[+F][-F]F"},
]
const ANGLES := [18.0, 22.5, 25.7, 30.0, 36.0]
const ITERATIONS_MAX := 4
const AXIOM_MAX := 10
const EXPAND_CAP := 8000
const SEGMENT_CAP := 700

## Each card names the plant it wants and the grammar that draws its ghost.
const TARGETS := [
	{
		"name": "The Fan", "mood": "goofy",
		"axiom": "X+F", "x_rule": 0, "f_rule": 0, "angle": 1, "iterations": 3,
		"line": "A broad fan of a vine. It should shade a small monk, no more.",
	},
	{
		"name": "The Candelabra", "mood": "awesome",
		"axiom": "F[+X]", "x_rule": 2, "f_rule": 0, "angle": 3, "iterations": 3,
		"line": "Two arms, held high. The moths will mistake it for a chandelier.",
	},
	{
		"name": "The Crown", "mood": "badass",
		"axiom": "X+[X]", "x_rule": 1, "f_rule": 1, "angle": 1, "iterations": 2,
		"line": "A thorny crown of a vine. The compost will kneel.",
	},
	{
		"name": "The Spire", "mood": "awesome",
		"axiom": "X+X", "x_rule": 0, "f_rule": 0, "angle": 2, "iterations": 3,
		"line": "A spire of a vine, tall enough to ring the abbey bell.",
	},
	{
		"name": "The Weeping", "mood": "goofy",
		"axiom": "F[+X][-X]", "x_rule": 2, "f_rule": 2, "angle": 4, "iterations": 2,
		"line": "A weeping vine. The peas will politely pretend not to notice.",
	},
	{
		"name": "The Thicket", "mood": "badass",
		"axiom": "X+[X]+X", "x_rule": 1, "f_rule": 0, "angle": 1, "iterations": 2,
		"line": "A thicket of a vine. The rabbits will need a map.",
	},
]
const PRESENTS_NEEDED := 3

const TOLERANCE := {"height": 0.06, "spread": 0.10, "branches": 0.12}
const SYMBOLS := ["F", "+", "-", "[", "]", "X"]

var axiom := "X"
var x_rule := 0
var f_rule := 0
var angle := 0
var iterations := 1
var target := 0
var presented := 0
var finished := false

var _plant_key := ""
var _plant_cache: Dictionary = {}
var _ghost_key := -1
var _ghost_cache: Dictionary = {}


func _init() -> void:
	reset()


func reset() -> void:
	axiom = "X"
	x_rule = 0
	f_rule = 0
	angle = 0
	iterations = 1
	target = 0
	finished = false


func add_symbol(symbol: String) -> bool:
	if axiom.length() >= AXIOM_MAX or symbol not in SYMBOLS:
		return false
	axiom += symbol
	return true


func backspace() -> bool:
	if axiom.is_empty():
		return false
	axiom = axiom.substr(0, axiom.length() - 1)
	return true


func cycle_x(delta: int) -> void:
	x_rule = posmod(x_rule + delta, X_RULES.size())


func cycle_f(delta: int) -> void:
	f_rule = posmod(f_rule + delta, F_RULES.size())


func cycle_angle(delta: int) -> void:
	angle = posmod(angle + delta, ANGLES.size())


func cycle_iterations(delta: int) -> void:
	iterations = clampi(iterations + delta, 1, ITERATIONS_MAX)


func target_data() -> Dictionary:
	return TARGETS[clampi(target, 0, TARGETS.size() - 1)]


## The player's plant. Cached: a refresh reads it several times.
func plant() -> Dictionary:
	var key := "%s|%d|%d|%d|%d" % [axiom, x_rule, f_rule, angle, iterations]
	if key != _plant_key:
		_plant_key = key
		_plant_cache = turtle(expand(axiom, x_rule, f_rule, iterations), ANGLES[angle])
	return _plant_cache


## The plant on the card, drawn faintly behind the player's. Cached per card.
func ghost() -> Dictionary:
	if target != _ghost_key:
		_ghost_key = target
		var data := target_data()
		_ghost_cache = turtle(expand(str(data.axiom), int(data.x_rule), int(data.f_rule),
			int(data.iterations)), ANGLES[int(data.angle)])
	return _ghost_cache


## The card's requested metrics: the ghost's own numbers with a small tolerance.
func need() -> Dictionary:
	var metrics := ghost()
	var height := float(metrics.height)
	var spread := float(metrics.spread)
	var branches := int(metrics.branches)
	# Round the printed bounds and the tested values to the same tenth, so the
	# card's numbers and PRESENT agree at the edges.
	return {
		"height_min": snappedf(height * (1.0 - TOLERANCE.height), 0.1),
		"height_max": snappedf(height * (1.0 + TOLERANCE.height), 0.1),
		"spread_min": snappedf(spread * (1.0 - TOLERANCE.spread), 0.1),
		"spread_max": snappedf(spread * (1.0 + TOLERANCE.spread), 0.1),
		"branches_min": maxi(1, int(round(branches * (1.0 - TOLERANCE.branches)))),
		"branches_max": int(round(branches * (1.0 + TOLERANCE.branches))),
	}


func metrics() -> Dictionary:
	return plant()


func matches() -> bool:
	var have := metrics()
	var want := need()
	return snappedf(float(have.height), 0.1) >= float(want.height_min) \
		and snappedf(float(have.height), 0.1) <= float(want.height_max) \
		and snappedf(float(have.spread), 0.1) >= float(want.spread_min) \
		and snappedf(float(have.spread), 0.1) <= float(want.spread_max) \
		and int(have.branches) >= int(want.branches_min) and int(have.branches) <= int(want.branches_max)


## How near the cutting is to the card's exact silhouette: 0 is cold, 1 is a match.
## This is the live hot-cold reading; the acceptable bands are in need().
func heat() -> float:
	var have := metrics()
	var want := ghost()
	var error := absf(float(have.height) - float(want.height)) / maxf(float(want.height), 1.0)
	error += absf(float(have.spread) - float(want.spread)) / maxf(float(want.spread), 1.0)
	error += absf(float(have.branches) - float(want.branches)) / maxf(float(want.branches), 1.0)
	return clampf(1.0 - error / 3.0, 0.0, 1.0)


## Present the current plant. Three matches fill the ledger; the card deck keeps
## the remaining specimens for browsing.
func present() -> bool:
	if finished or not matches():
		return false
	presented += 1
	if presented >= PRESENTS_NEEDED:
		finished = true
	else:
		target = (target + 1) % TARGETS.size()
	return true


## Browse without presenting; the card, ghost and heat follow.
func cycle_target(delta := 1) -> void:
	if finished:
		return
	target = posmod(target + delta, TARGETS.size())


func won() -> bool:
	return finished


func need_text() -> String:
	var want := need()
	return "height %.1f–%.1f  ·  spread %.1f–%.1f  ·  branches %d–%d" % [
		float(want.height_min), float(want.height_max), float(want.spread_min), float(want.spread_max),
		int(want.branches_min), int(want.branches_max)]


func metrics_text() -> String:
	var have := metrics()
	return "height %.1f  ·  spread %.1f  ·  branches %d  ·  tips %d" % [
		float(have.height), float(have.spread), int(have.branches), int(have.tips_count)]


func missing_text() -> String:
	var have := metrics()
	var want := need()
	var parts: Array[String] = []
	var height := snappedf(float(have.height), 0.1)
	var spread := snappedf(float(have.spread), 0.1)
	if height < float(want.height_min):
		parts.append("taller")
	elif height > float(want.height_max):
		parts.append("shorter")
	if spread < float(want.spread_min):
		parts.append("wider")
	elif spread > float(want.spread_max):
		parts.append("narrower")
	if int(have.branches) < int(want.branches_min):
		parts.append("more branches")
	elif int(have.branches) > int(want.branches_max):
		parts.append("fewer branches")
	return "" if parts.is_empty() else "It wants to be " + ", ".join(parts) + "."


# --- Expansion and turtle ----------------------------------------------------------

static func expand(axiom_text: String, rule_x: int, rule_f: int, generations: int) -> String:
	var x_body: String = X_RULES[clampi(rule_x, 0, X_RULES.size() - 1)].body
	var f_body: String = F_RULES[clampi(rule_f, 0, F_RULES.size() - 1)].body
	var sentence := axiom_text
	for generation in clampi(generations, 0, ITERATIONS_MAX):
		var out := ""
		for i in sentence.length():
			var symbol := sentence[i]
			if symbol == "X":
				out += x_body
			elif symbol == "F":
				out += f_body
			else:
				out += symbol
			if out.length() >= EXPAND_CAP:
				return out.substr(0, EXPAND_CAP)
		sentence = out
	return sentence


## Reads the sentence as a plant. Returns the stem segments, tip points and metrics.
static func turtle(sentence: String, angle_degrees: float) -> Dictionary:
	var turn := deg_to_rad(angle_degrees)
	var at := Vector2.ZERO
	var heading := PI / 2.0
	var stack: Array[Dictionary] = []
	var segments: Array = []
	var paths: Array[Dictionary] = [{"points": [Vector2.ZERO], "parent": -1, "depth": 0}]
	var active := 0
	var tips := PackedVector2Array()
	var min_x := 0.0
	var max_x := 0.0
	var min_y := 0.0
	var max_y := 0.0
	var branches := 0
	for i in sentence.length():
		var symbol := sentence[i]
		match symbol:
			"F":
				var next := at + Vector2(cos(heading), sin(heading))
				segments.append([at, next])
				(paths[active]["points"] as Array).append(next)
				at = next
				min_x = minf(min_x, at.x)
				max_x = maxf(max_x, at.x)
				min_y = minf(min_y, at.y)
				max_y = maxf(max_y, at.y)
				if segments.size() >= SEGMENT_CAP:
					break
			"+":
				heading += turn
			"-":
				heading -= turn
			"[":
				stack.append({"at": at, "heading": heading, "path": active})
				branches += 1
				paths.append({"points": [at], "parent": active, "depth": int(paths[active]["depth"]) + 1})
				active = paths.size() - 1
			"]":
				if not stack.is_empty():
					tips.append(at)
					var saved: Dictionary = stack.pop_back()
					at = saved["at"]
					heading = saved["heading"]
					active = saved["path"]
	tips.append(at)
	return {
		"segments": segments,
		"paths": paths,
		"tips": tips,
		"branches": branches,
		"tips_count": tips.size(),
		"height": max_y - min_y,
		"spread": max_x - min_x,
		"min_x": min_x,
		"max_x": max_x,
		"min_y": min_y,
		"max_y": max_y,
	}


# --- Saved progress ----------------------------------------------------------------

func save_state() -> Dictionary:
	return {"axiom": axiom, "x_rule": x_rule, "f_rule": f_rule, "angle": angle,
		"iterations": iterations, "target": target, "presented": presented}


func load_state(state: Dictionary) -> void:
	axiom = str(state.get("axiom", "X")).left(AXIOM_MAX)
	for character: String in axiom:
		if character not in "F+-[]X":
			axiom = "X"
			break
	x_rule = posmod(int(state.get("x_rule", 0)), X_RULES.size())
	f_rule = posmod(int(state.get("f_rule", 0)), F_RULES.size())
	angle = posmod(int(state.get("angle", 0)), ANGLES.size())
	iterations = clampi(int(state.get("iterations", 1)), 1, ITERATIONS_MAX)
	target = clampi(int(state.get("target", 0)), 0, TARGETS.size() - 1)
	presented = clampi(int(state.get("presented", 0)), 0, PRESENTS_NEEDED - 1)
	finished = false
