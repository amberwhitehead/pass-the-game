extends RefCounted
## What the player should do next in the hall, worked out from the save's flags: a
## chapter title, a sentence, and which place it is about. The objective console shows
## it and points its laser at the place (room.gd turns the place into a position).
##
## Places: "egypt" (the amber room's station), "prisms" (the reward pedestal),
## "receiver" (the green receiver beside Room 2), then each station by its minigame id
## ("turing", "cards", "cards_older", "workshop", "calendar", "observatory"), and "exit"
## (the west doors, once every test is passed). Once the beam is solved the card always
## names the first test, in room order, that has not been won.

const ExitRules := preload("res://scenes/exit/exit_rules.gd")

## After the beam: the remaining tests, in room order.
const AFTER_BEAM := {
	"turing": ["02  /  Roman flow", "The green receiver has opened the east room."],
	"cards": ["03  /  The Brothers", "Little Brother is waiting at the card table."],
	"cards_older": ["03  /  The Brothers", "Older Brother wants a bigger wager."],
	"workshop": ["04  /  Workshop", "The Engineer's ideas are still under construction."],
	"calendar": ["05  /  Calendar", "Feed the engine sugar, then count the days."],
	"observatory": ["06  /  Observatory", "The sigils wait in the Observatory."],
	"peas": ["07  /  The Pea Studbook", "Brother Gregor wants three specimens from the pea beds."],
	"lsystem": ["07  /  The Vine Loom", "A second machine waits against the west wall of the pea garden."],
}


static func current() -> Dictionary:
	if ExitRules.passed():
		return {"chapter": "The way home", "text": "Every test is passed. The west exit is yours.", "place": "exit"}
	if Game.get_flag("escape_prism_solved"):
		for id: String in AFTER_BEAM:
			if not Game.completed_minigames.has(id):
				return {"chapter": AFTER_BEAM[id][0], "text": AFTER_BEAM[id][1], "place": id}
		return {"chapter": "The way home", "text": "The tests are done. Check the secret machinery for anything left.", "place": "exit"}
	if Game.get_flag("escape_rewards_revealed"):
		var rewards: Array = Game.get_flag("escape_reward_items", [])
		var remaining := rewards.count("prism")
		if remaining > 0:
			return {"chapter": "The light in the hall",
				"text": "%d prism%s await%s in Egypt. Bring green light to Room 2." % [remaining, "s" if remaining > 1 else "", "" if remaining > 1 else "s"],
				"place": "prisms"}
		return {"chapter": "The light in the hall", "text": "Bring green light to the receiver beside Room 2.", "place": "receiver"}
	return {"chapter": "01  /  Egypt fractal", "text": "Start in the amber room. The hall is missing its prisms.", "place": "egypt"}


## Flags that can change the objective.
const FLAGS := ["escape_rewards_revealed", "escape_reward_items", "escape_prism_solved"]
