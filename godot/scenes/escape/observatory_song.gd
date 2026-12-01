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
}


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
		],
	}}
