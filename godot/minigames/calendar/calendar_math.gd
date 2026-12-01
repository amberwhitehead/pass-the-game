extends RefCounted
## The Count of Days: pure rules. A day of the Tzolk'in is a number (1-13) and one of
## twenty named signs, both advancing together; the pair repeats every 260 days. Each
## maize plot needs rain on one particular day.
##
## The three stones move 1, 13 or 20 days. Thirteen days leaves the number alone and
## turns the sign; twenty leaves the sign alone and turns the number. That is the trick.

const NAMES := ["Imix", "Ik'", "Ak'bal", "K'an", "Chikchan", "Kimi", "Manik'", "Lamat", "Muluk", "Ok",
	"Chuwen", "Eb", "Ben", "Ix", "Men", "Kib", "Kaban", "Etz'nab", "Kawak", "Ajaw"]
const CYCLE := 260
const STONES := {"day": 1, "thirteen": 13, "twenty": 20}
## The day each plot waits for, counted from the first day (1 Imix).
const PLOTS := [4, 45, 132]


static func number(day: int) -> int:
	return posmod(day, 13) + 1


static func sign_of(day: int) -> int:
	return posmod(day, 20)


static func label(day: int) -> String:
	return "%d %s" % [number(day), NAMES[sign_of(day)]]


## The fewest presses of each stone that carry `from` to `to` (stones only go forward).
static func plan(from: int, to: int) -> Dictionary:
	var distance := posmod(to - from, CYCLE)
	var best := {"day": distance, "thirteen": 0, "twenty": 0}
	var cost := distance
	for twenty in 13:
		for thirteen in 20:
			var days := posmod(distance - twenty * 20 - thirteen * 13, CYCLE)
			if days + twenty + thirteen < cost:
				cost = days + twenty + thirteen
				best = {"day": days, "thirteen": thirteen, "twenty": twenty}
	return best
