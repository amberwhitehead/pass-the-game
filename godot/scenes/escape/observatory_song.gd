extends RefCounted
## The Observatory's own track: unhurried minimal techno in A minor, 32 bars at 122 bpm
## (about a minute) in the MML of res://audio/music. Kept spare and quiet so it loops
## without wearing: parts come and go every eight bars and nothing carries a tune.

const MACROS := {
	"four": "[c8 e8]4",                       # kick, with a hat off the beat
	"open": "[c8 e8]3 c8 f8",                 # an open hat to turn the corner
	"clap": "r4 d4 r4 d4",
	"hush": "r1",
	"a": "[r8 a8]4", "f": "[r8 f8]4", "g": "[r8 g8]4",
	# The extra tracks the DJ table can add, one bar of each.
	"shake": "[e16]16",
	"toms": "r4 r8 g8 r8 a8 r4",
	"aa": "[a16 > c16 e16 c16 <]4", "af": "[f16 a16 > c16 < a16]4", "ag": "[g16 b16 > d16 < b16]4",
	"sa": "[r8 > e16 r16 <]4", "sf": "[r8 > c16 r16 <]4", "sg": "[r8 > d16 r16 <]4",
}

## The extra tracks: their names and where they sit among the channels. Silent until the
## DJ table adds them.
const EXTRAS := ["shaker", "arpeggio", "toms", "stabs"]
const FIRST_EXTRA := 6


static func all() -> Dictionary:
	return {"den": {
		"name": "Rain on the Wire",
		"tempo": 122,
		"loop": true,
		"macros": MACROS,
		"channels": [
			{"wave": "drums", "volume": 0.34, "mml": "l8 L [{four}]7 {open} [[{four}]7 {open}]3"},
			# Claps sit out the first and last eight bars.
			{"wave": "drums", "volume": 0.12, "mml": "L [{hush}]8 [{clap}]16 [{hush}]8"},
			{"wave": "triangle", "volume": 0.34, "octave": 2,
				"mml": "l8 L [[{a}]4 [{f}]2 [{g}]2]4"},
			# A soft pad, in from the ninth bar.
			{"wave": "pulse", "duty": 0.5, "volume": 0.035, "lowpass": 0.12, "attack": 0.6, "release": 0.9, "pan": -0.35,
				"mml": "L r1^1^1^1^1^1^1^1 [o4 e1^1^1^1 c1^1 d1^1]2 r1^1^1^1^1^1^1^1"},
			{"wave": "pulse", "duty": 0.5, "volume": 0.03, "lowpass": 0.12, "attack": 0.6, "release": 0.9, "pan": 0.35,
				"mml": "L r1^1^1^1^1^1^1^1 [o4 c1^1^1^1 < a1^1 b1^1 >]2 r1^1^1^1^1^1^1^1"},
			# A far-off blip that answers itself in the echo.
			{"wave": "pulse", "duty": 0.25, "volume": 0.035, "lowpass": 0.35, "echo": 0.6, "release": 0.05,
				"mml": "L [{hush}]16 [o5 r4 e16 r16 r8 r4 r8 a16 r16 r1]4 [{hush}]8"},
			# --- extras, in EXTRAS order ---
			{"wave": "drums", "volume": 0.09, "pan": 0.25, "mml": "l16 L [{shake}]32"},
			{"wave": "pulse", "duty": 0.25, "volume": 0.032, "lowpass": 0.3, "echo": 0.2, "pan": -0.2, "release": 0.03,
				"mml": "o4 L [[{aa}]4 [{af}]2 [{ag}]2]4"},
			{"wave": "drums", "volume": 0.16, "pan": -0.25, "mml": "L [{toms}]32"},
			{"wave": "pulse", "duty": 0.5, "volume": 0.04, "lowpass": 0.25, "release": 0.04, "pan": 0.2,
				"mml": "o4 L [[{sa}]4 [{sf}]2 [{sg}]2]4"},
		],
	}}
