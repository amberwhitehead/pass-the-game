extends RefCounted
## What the player should do next at the Sigil Press, and which way to turn: pure logic
## that the minigame shows as a checklist, a hint line and a marker over the control.
## A positive turn means "turn right" (the same way for every dial).

const Math := preload("res://minigames/observatory/observatory_math.gd")
const NAMES := {"sigil": "Sigil dial", "az": "Azimuth", "el": "Elevation", "focus": "Focus",
	"crank": "Press wheel", "reset": "Reset button", "help": "Help button"}
## Within these of the target a setting counts as right (they match observatory_math.gd).
const TOLERANCE := 0.12
const FOCUS_SLACK := 0.1


## How far control `id` still has to go: 0 when it is right, else signed (+ is right).
static func error(id: String, state: Dictionary) -> float:
	var s := Math.sigil(int(state.sigil))
	match id:
		"az", "el":
			var d := float(s[id]) - float(state[id])
			return 0.0 if absf(d) < TOLERANCE else d
		"focus":
			var d := float(s.focus) - float(state.focus)
			return 0.0 if float(state.focus) > float(s.focus) - FOCUS_SLACK else d
	return 0.0


## "✓", or which way and roughly how far. Focus waits for the aim.
static func advice(id: String, state: Dictionary) -> String:
	var d := error(id, state)
	if d == 0.0:
		return "✓"
	if id == "focus" and (error("az", state) != 0.0 or error("el", state) != 0.0):
		return "aim first"
	var far := absf(d) > (0.6 if id in ["az", "el"] else 0.3)
	return "turn %s%s" % ["right ▶" if d > 0.0 else "◀ left", "" if far else ", a little"]


## The control to go to next.
static func next(state: Dictionary) -> String:
	if bool(state.collected[int(state.sigil)]):
		return "sigil"
	for id: String in ["az", "el", "focus"]:
		if error(id, state) != 0.0:
			return id
	return "crank"


## What to do with the next control, in a sentence fragment.
static func task(id: String, state: Dictionary) -> String:
	match id:
		"sigil":
			return "choose a sigil you haven't forged"
		"crank":
			return "spin the Press wheel to the right (%d of %d turns)" % [int(state.layer), Math.LAYERS]
		"focus":
			return "sharpen the image with Focus"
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
		"2  Sharpen it",
		"      Focus: %s" % advice("focus", state),
		"3  Spin the Press wheel: %d of %d turns" % [int(state.layer), Math.LAYERS],
		"Moving the aim loosens the focus, which only comes",
		"fully sharp on a true aim. RESET restarts this sigil.",
		"Press HELP again to hide this."])
