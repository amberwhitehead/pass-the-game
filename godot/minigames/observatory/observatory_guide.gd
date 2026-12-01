extends RefCounted
## What the player should do next at the Sigil Press, and which way to turn: pure logic
## that the minigame shows as a checklist, a hint line and a marker over the control.
## A positive turn means "turn right" (the same way for every dial).

const Math := preload("res://minigames/observatory/observatory_math.gd")
const NAMES := {"sigil": "Sigil dial", "az": "Azimuth", "el": "Elevation", "focus": "Focus",
	"v1": "Valve A", "v2": "Valve B", "crank": "Crank", "inscribe": "Press lever",
	"reset_a": "Reset button A", "reset_b": "Reset button B"}
## Within these of the target a setting counts as right (they match observatory_math.gd).
const TOLERANCE := 0.12
const FOCUS_SLACK := 0.1


## How far control `id` still has to go: 0 when it is right, else signed (+ is right).
static func error(id: String, state: Dictionary) -> float:
	var s := Math.sigil(int(state.sigil))
	match id:
		"az":
			var d := wrapf(float(s.az) - float(state.az), -PI, PI)
			return 0.0 if absf(float(s.az) - float(state.az)) < TOLERANCE else d
		"el":
			var d := float(s.el) - float(state.el)
			return 0.0 if absf(d) < TOLERANCE else d
		"focus":
			var d := float(s.focus) - float(state.focus)
			return 0.0 if float(state.focus) > float(s.focus) - FOCUS_SLACK else d
		"v1", "v2":
			var d := float(s[id]) - float(state[id])
			return 0.0 if absf(d) < TOLERANCE else d
	return 0.0


## "✓", or which way and roughly how far.
static func advice(id: String, state: Dictionary) -> String:
	var d := error(id, state)
	if d == 0.0:
		return "✓"
	var far := absf(d) > (0.6 if id in ["az", "el"] else 0.3)
	return "turn %s%s" % ["right ▶" if d > 0.0 else "◀ left", "" if far else ", a little"]


## The control to go to next.
static func next(state: Dictionary) -> String:
	if bool(state.collected[int(state.sigil)]):
		return "sigil"
	if int(state.layer) >= Math.LAYERS:
		return "inscribe"
	for id: String in ["az", "el", "focus", "v1", "v2"]:
		if error(id, state) != 0.0:
			return id
	return "crank"


## What to do with the next control, in a sentence fragment.
static func task(id: String, state: Dictionary) -> String:
	match id:
		"sigil":
			return "choose a sigil you haven't forged"
		"inscribe":
			return "the plate is ready: pull the Press lever"
		"crank":
			return "turn the Crank right, all the way round (%d of %d layers)" % [int(state.layer), Math.LAYERS]
		"focus":
			return "sharpen the image with Focus"
		"v1", "v2":
			return "balance %s" % NAMES[id]
	return "aim the telescope with %s" % NAMES[id]


static func checklist(state: Dictionary) -> String:
	var s := Math.sigil(int(state.sigil))
	var count := 0
	for done in state.collected:
		count += int(bool(done))
	var title := "Forged %d of %d.   Now: %s%s" % [count, Math.SIGIL_COUNT, s.name,
		" (already forged)" if bool(state.collected[int(state.sigil)]) else ""]
	return "\n".join([title,
		"1  Match the blue cloud to the gold ghost",
		"      Azimuth: %s" % advice("az", state),
		"      Elevation: %s" % advice("el", state),
		"      Focus: %s" % advice("focus", state),
		"2  Balance the valves",
		"      Valve A: %s      Valve B: %s" % [advice("v1", state), advice("v2", state)],
		"3  Crank the plate: %d of %d turns" % [int(state.layer), Math.LAYERS],
		"4  Pull the Press lever",
		"The covered Reset buttons are never needed."])
