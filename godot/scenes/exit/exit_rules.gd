extends RefCounted
## What opens the hall's exit: a recorded win in every minigame that can be won. Anything
## added to MiniGames.REGISTRY is required too unless it is listed in UNWINNABLE.

const UNWINNABLE := ["arcade"]  ## The secret room's cabinet only keeps a high score.


static func required() -> Array:
	return MiniGames.REGISTRY.keys().filter(func(id: String): return id not in UNWINNABLE)


static func remaining() -> Array:
	return required().filter(func(id: String): return not Game.completed_minigames.has(id))


static func remaining_titles() -> Array:
	return remaining().map(func(id: String): return str(MiniGames.REGISTRY[id].title))


static func passed() -> bool:
	return remaining().is_empty()
