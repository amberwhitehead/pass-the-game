extends RefCounted
## What opens the hall's exit: a recorded win in every required minigame. Anything
## added to MiniGames.REGISTRY is required too unless it is listed in OPTIONAL.

## The arcade only keeps a high score; the Vine Loom is a sandbox whose wins are a
## bonus, not a gate.
const OPTIONAL := ["arcade", "lsystem"]


static func required() -> Array:
	return MiniGames.REGISTRY.keys().filter(func(id: String): return id not in OPTIONAL)


static func remaining() -> Array:
	return required().filter(func(id: String): return not Game.completed_minigames.has(id))


static func remaining_titles() -> Array:
	return remaining().map(func(id: String): return str(MiniGames.REGISTRY[id].title))


static func passed() -> bool:
	return remaining().is_empty()
