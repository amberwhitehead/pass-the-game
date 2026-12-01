extends "res://tests/test_suite.gd"
## The Pea Studbook: the four-gene phenotypes, the Punnett pod, the three beds and
## their exact breeding paths, saves, the 3D bench's focus/picking, and the scene's
## breed/present flow to the third specimen. The station stands in room 07 with
## Brother Gregor beside it.
## Run: python3 tools/run_tests.py peas

const ROOM := "res://scenes/room/room.tscn"
const SCENE := "res://minigames/peas/peas.tscn"
const Model := preload("res://minigames/peas/pea_model.gd")

var _checks := 0
var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	_genetics()
	_studbook()
	_saves()
	await _scene()
	await _room()
	print("Peas: %d checks, %d failures" % [_checks, _failures])
	quit(0 if _failures == 0 else 1)


func _genetics() -> void:
	var all := Model.pheno(0x55)   # Tt Ee Ll Ss
	_expect(all.large and all.two_eyes and all.plain and all.spiked, "Tt Ee Ll Ss is large, two-eyed, plain and spiked")
	_expect(Model.geno(0x55) == "Tt Ee Ll Ss", "Genotype letters follow the dominant alleles")
	var plain := Model.pheno(0x00) # tt ee ll ss
	_expect(plain.small and plain.one_eye and plain.glowing and plain.smooth, "tt ee ll ss is small, one-eyed, glowing and smooth")
	_expect(plain.glowing, "The glowing allele is recessive: ll is the glow")
	var wink := Model.pheno(0x80)  # tt ee ll sS
	_expect(wink.small and wink.one_eye and wink.glowing and wink.spiked, "A single S is enough for spikes")
	_expect("Small" in Model.describe(0x80) and "spiked" in Model.describe(0x80), "The description names the physiology")

	# The pod is four children, one Punnett corner each.
	var pod := Model.pod(0x00, 0x51)
	_expect(pod.size() == 4, "A pod has four children")
	var seen := {}
	for g in pod:
		seen[g] = true
	_expect(seen.size() == 4, "The four corners are four different children")
	_expect(Model.pheno(pod[2]).small and Model.pheno(pod[2]).one_eye and Model.pheno(pod[2]).spiked,
		"The first bed's pod holds the Wink at the third corner")
	_expect(pod[2] == 0x80, "and its genotype is tt ee ll sS")
	_expect(Model.pod(0xFF, 0xFF).all(func(g: int) -> bool: return g == 0xFF),
		"True-breeding parents breed true")


func _studbook() -> void:
	var m := Model.new()
	_expect(m.bed == 0 and m.population.size() == 4 and not m.finished, "The studbook opens on the first bed")
	for i in 4:
		var was := i in m.parents
		m.toggle_parent(i)
		_expect((i in m.parents) != was, "Selecting a pea toggles it")
	# Clear any accidental selections.
	m.parents.clear()
	_expect(m.breed() == false, "Breeding needs two parents")
	m.toggle_parent(0)
	m.toggle_parent(1)
	m.toggle_parent(2)
	_expect(m.parents == [1, 2], "A third parent replaces the oldest")
	m.parents.clear()

	# Bed 0: 0x00 x 0x51 -> the Wink at corner 2.
	m.toggle_parent(0)
	m.toggle_parent(2)
	_expect(m.breed(), "Two parents produce a pod")
	_expect(m.parents.is_empty() and m.focus == 0, "Breeding clears the parent rings")
	_expect(m.population.size() == 4 and m.matches(m.population[2]), "The Wink is in the pod")
	m.focus = 2
	_expect(m.matches(m.focused_pea()), "The focused pea matches the card")
	_expect(m.present(), "Presenting it advances the bed")
	_expect(m.bed == 1 and not m.finished and m.population.size() == 4, "The Lantern bed is ready")

	# Bed 1: 0x00 x 0x05 -> the Lantern at corner 1.
	m.toggle_parent(0)
	m.toggle_parent(2)
	m.breed()
	_expect(m.matches(m.population[1]), "The Lantern is in the second pod")
	m.focus = 1
	_expect(m.present() and m.bed == 2, "Presenting it opens the Warlord bed")

	# Bed 2: 0x05 x 0x50 -> the Warlord at corner 2.
	m.toggle_parent(1)
	m.toggle_parent(2)
	m.breed()
	_expect(m.matches(m.population[2]), "The Warlord is in the third pod")
	m.focus = 2
	_expect(m.present(), "The third specimen completes the studbook")
	_expect(m.finished and m.won(), "The studbook is won after three specimens")

	# Fresh stock restores the current bed, not the first one.
	var fresh := Model.new()
	fresh.toggle_parent(0)
	fresh.toggle_parent(2)
	fresh.breed()
	fresh.fresh()
	_expect(fresh.population == fresh.current_bed().stock, "Fresh stock restores the bed's seed peas")
	_expect(fresh.parents.is_empty() and fresh.focus == 0, "Fresh stock clears the bench's focus and parents")


func _saves() -> void:
	var m := Model.new()
	m.toggle_parent(0)
	m.toggle_parent(2)
	m.breed()
	m.focus = 1
	m.toggle_parent(0)
	var state: Dictionary = m.save_state()
	var other := Model.new()
	other.load_state(state)
	_expect(other.bed == m.bed and other.population == m.population and other.focus == 1 and other.parents == [0],
		"A mid-breeding studbook round-trips")
	other.load_state({"bed": 99, "population": [1, 2], "focus": 99})
	_expect(other.bed == Model.BEDS.size() - 1 and other.population.size() == 4 and other.focus == 0,
		"A broken save falls back to a full bed")


func _scene() -> void:
	var game: Control = load(SCENE).instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	await process_frame
	_expect(game.world != null and game.view.size.x > 0, "The 3D bench and its viewport are built")
	_expect(game.world.camera != null and game.world.camera.current, "The bench has a live camera")
	_expect(game.model.bed == 0 and game.band == "peas" and game.pea_focus == 0, "The first pea is focused")

	game._shift(1, 0)
	_expect(game.pea_focus == 1, "Left/right chooses a pea")
	game._shift(0, -1)
	_expect(game.band == "actions" and game.action == 0, "Up reaches the brass actions")
	game._shift(1, 0)
	_expect(game.action == 1, "Left/right chooses breed, present or fresh")
	game._shift(0, 1)
	_expect(game.band == "peas", "Down returns to the peas")

	var picked: Dictionary = game.world.nearest_stop(
		game.world.project(game.world.stop_position("pea", 2)), 52.0)
	_expect(picked.get("kind", "") == "pea" and int(picked.get("index", -1)) == 2,
		"The camera picks the pea under a screen point")
	var picked_action: Dictionary = game.world.nearest_stop(
		game.world.project(game.world.stop_position("action", 2)), 52.0)
	_expect(picked_action.get("kind", "") == "action" and int(picked_action.get("index", -1)) == 2,
		"and the fresh-stock plaque")

	game.process_mode = Node.PROCESS_MODE_DISABLED
	var result := [false]
	game.finished.connect(func(r: Dictionary): result[0] = bool(r.get("won", false)))
	# Bed 0: parents 0 and 2; pod corner 2 is the Wink.
	_select(game, 0)
	_select(game, 2)
	_breed(game)
	_present(game, 2)
	_expect(game.model.bed == 1, "The scene presents the Wink and opens the Lantern bed")
	# Bed 1: parents 0 and 2; corner 1.
	_select(game, 0)
	_select(game, 2)
	_breed(game)
	_present(game, 1)
	_expect(game.model.bed == 2, "The scene presents the Lantern and opens the Warlord bed")
	# Bed 2: parents 1 and 2; corner 2.
	_select(game, 1)
	_select(game, 2)
	_breed(game)
	_present(game, 2)
	_expect(game.phase == "won", "The third specimen wins the studbook")
	for i in 240:
		game._process(1.0 / 60.0)
		if result[0]:
			break
	_expect(result[0], "and the scene finishes with a win")
	game.queue_free()
	await process_frame


func _select(game: Control, index: int) -> void:
	game.band = "peas"
	game.pea_focus = index
	game.model.focus = index
	game._activate()


func _breed(game: Control) -> void:
	game.band = "actions"
	game.action = 0
	game._activate()


func _present(game: Control, index: int) -> void:
	game.band = "actions"
	game.action = 1
	game.pea_focus = index
	game.model.focus = index
	game._activate()


func _room() -> void:
	var room: Node3D = load(ROOM).instantiate()
	root.add_child(room)
	current_scene = room
	for i in 4:
		await physics_frame
	var station: Node3D = room.get_node("Challenge7")
	_expect(station.minigame_id == "peas", "Room 07's station opens the pea studbook")
	_expect(station.prompt == "Open the pea studbook", "and its prompt names the cabinet")
	var chamber: Vector3 = room.architecture.rooms.seventh
	_expect((station.global_position - chamber).length() < 3.0, "The cabinet stands in bay seven")
	_expect(room.find_child("PeaGarden", true, false) != null, "Brother Gregor's pea garden is dressed")
	var monk: Node = room.get_node_or_null("BrotherGregor")
	_expect(monk != null and monk.npc_name == "Brother Gregor" and "pea" in str(monk.lines).to_lower(),
		"Brother Gregor stands by the beds talking about peas")
	room.queue_free()
	await process_frame


func _expect(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		printerr("FAIL: %s" % what)
