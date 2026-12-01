extends Node3D
## Hub composition only. Architecture, optics, carrying and cinematics are separate modules.

const Architecture := preload("res://scenes/escape/hub_architecture.gd")
const Inventory := preload("res://scenes/escape/carry_inventory.gd")
const HeldVisual := preload("res://scenes/escape/carry_visual.gd")
const Hands := preload("res://scenes/escape/fp_hands.gd")
const ShaderWarmup := preload("res://scenes/escape/shader_warmup.gd")
const Optics := preload("res://scenes/escape/optics_controller.gd")
const Reward := preload("res://scenes/escape/reward_pedestal.gd")
const Reveal := preload("res://scenes/escape/reward_reveal.gd")
const HUD := preload("res://scenes/escape/hub_hud.gd")
const Soundscape := preload("res://audio/hub_soundscape.gd")
const CardCache := preload("res://scenes/escape/card_cache.gd")
const SecretRoom := preload("res://scenes/escape/secret_room.gd")
const Revisits := preload("res://scenes/escape/revisits.gd")
const HallResume := preload("res://scenes/escape/hall_resume.gd")
const ObjectiveConsole := preload("res://scenes/escape/objective_console.gd")
const ControlsPlacard := preload("res://scenes/escape/controls_placard.gd")
const EntryDesk := preload("res://scenes/escape/entry_desk.gd")
const DutyRoster := preload("res://scenes/escape/duty_roster.gd")
const Jellyfish := preload("res://scenes/escape/jellyfish.gd")
const HallPeople := preload("res://scenes/escape/hall_people.gd")
const Aliens := preload("res://scenes/escape/aliens.gd")
const Sugar := preload("res://scenes/escape/sugar.gd")
const Conference := preload("res://scenes/escape/conference.gd")
const JellyPanel := preload("res://scenes/escape/jelly_panel.gd")
const HubDetails := preload("res://scenes/escape/hub_details.gd")
const Objectives := preload("res://scenes/escape/objectives.gd")
const ExitCourtyard := preload("res://scenes/exit/exit_courtyard.gd")
const Boarding := preload("res://scenes/ending/boarding.gd")

@onready var _player: Player = $Player
var inventory: Node
var optics: Node3D
var reward_pedestal: Node3D
var reward_reveal: Node
var architecture: Dictionary
var hud: CanvasLayer
var revisits: Node3D
var hands: Node3D  ## Hands: the player's first-person hands (walk, reach, wave, hold).
var resume: Node  ## HallResume: the saved spot, and reopening an interrupted room.
var objective_console: Node3D  ## The card on the desk naming the next test.
var entry_desk: Node3D
var roster: Node  ## Which officer is on the desk.
var exit_courtyard: Node3D  ## The west exit's lock, and the time machine outside.
var _reward_pending := false


func _ready() -> void:
	TouchControls.set_enabled(true)
	var old_floor := $HexFloor
	remove_child(old_floor)
	old_floor.queue_free()
	$DoorEast.queue_free()
	architecture = Architecture.build(self)
	_move_stations()
	inventory = Inventory.new()
	inventory.name = "CarryInventory"
	add_child(inventory)
	hud = HUD.new()
	hud.name = "HubHUD"
	hud.configure(_player, inventory)
	add_child(hud)
	var cards := CardCache.new()
	cards.name = "FoundCards"
	cards.message.connect(hud.notify)
	add_child(cards)
	optics = Optics.new()
	optics.name = "Optics"
	optics.configure(inventory, _player)
	optics.aiming_changed.connect(hud.set_aiming)
	optics.solved.connect(_on_prism_solved)
	optics.message.connect(hud.notify)
	add_child(optics)
	_create_rewards()
	_create_entry_desk()
	_create_jellyfish()
	HallPeople.build(self)
	var conference := Conference.new()  # Before the aliens, who find their paths round it.
	conference.configure(_player)
	add_child(conference)
	var aliens := Aliens.new()
	aliens.configure(architecture.rooms[Aliens.ROOM_ID], _player)
	add_child(aliens)
	var sugar := Sugar.new()
	sugar.configure(inventory, _player, architecture.rooms, get_node("Jellyfish"))
	sugar.message.connect(hud.notify)
	add_child(sugar)
	$Challenge2.connect_jellies(get_node("Jellyfish"))
	$Challenge2.message.connect(hud.notify)
	# Changes in the hall after other rooms are won; see docs/INTERCONNECTION.md.
	revisits = Revisits.new()
	add_child(revisits)
	revisits.configure(inventory, $Challenge1, $Egyptian, $Engineer)
	revisits.message.connect(hud.notify)
	optics.sun_restored.connect(revisits.refresh)
	var secret := SecretRoom.new()
	secret.configure(_player)
	add_child(secret)
	var held := HeldVisual.new()
	held.configure(inventory, _player.camera)
	if held.get_parent() == null:
		_player.camera.add_child(held)
	hands = Hands.new()
	_player.camera.add_child(hands)
	hands.configure(_player, inventory)
	held.attach_to(hands.grip)
	ShaderWarmup.add_to(_player.camera)  # Outline and laser shaders compile now, not mid-play.
	MiniGames.ended.connect(_on_minigame_ended)
	if Game.get_flag("escape_prism_solved"):
		architecture.locked_door.unlock(false)
	_start_at_entrance()
	_create_exit()
	resume = HallResume.new()
	resume.name = "HallResume"
	resume.configure(_player)
	add_child(resume)
	resume.restore_spot()
	var soundscape := Soundscape.new()
	soundscape.name = "HubSoundscape"
	add_child(soundscape)
	soundscape.configure(_player)
	if Game.completed_minigames.has("newton") and not Game.get_flag("escape_rewards_revealed"):
		_on_minigame_ended.call_deferred("newton", {"won": true})
	else:
		resume.resume_minigame.call_deferred(get_tree().get_nodes_in_group("interactable"))


func _move_stations() -> void:
	for node_name: String in architecture.stations:
		var station := get_node(node_name) as Node3D
		var placement: Dictionary = architecture.stations[node_name]
		station.position = placement.position
		station.rotation.y = placement.rotation_y
	$MetricB.position = Vector3(10.35, 0, -4.4)  # Against the east wall, clear of the doorways.
	$MetricB.rotation.y = -PI / 2
	$Egyptian.lines.assign(["The amber room is yours. Solve the pyramid, and I will give you two prisms for the hall."])
	$Egyptian.lines_repeat.assign(["The reward appears beside the doorway. The light in the hall needs it."])
	$Colonel.lines_repeat.assign(["Start with Egypt. The green light will get you into Rome. I don't make the rules."])
	$Major.lines.assign(["Each room holds a test. The machines out here connect them. Start in the amber room."])
	$Captain.lines_repeat.assign(["Ask the card on the desk. Whoever is sitting there will point."])
	$DoorWest.position = Vector3(Architecture.WEST, 0, 0)
	$DoorWest.rotation.y = PI / 2


func _create_exit() -> void:
	exit_courtyard = ExitCourtyard.new()
	exit_courtyard.message.connect(hud.notify)
	add_child(exit_courtyard)
	exit_courtyard.configure($DoorWest)
	exit_courtyard.machine.boarded.connect(_board_time_machine)


func _board_time_machine() -> void:
	var boarding := Boarding.new()
	add_child(boarding)
	boarding.start(_player, exit_courtyard.machine)


func _create_rewards() -> void:
	reward_pedestal = Reward.new()
	reward_pedestal.name = "PrismReward"
	reward_pedestal.position = Vector3(-11.4, 0, -10.0)
	reward_pedestal.rotation.y = -PI / 2
	reward_pedestal.configure(inventory)
	add_child(reward_pedestal)
	reward_reveal = Reveal.new()
	reward_reveal.name = "RewardReveal"
	reward_reveal.configure(_player, reward_pedestal, $Egyptian)
	reward_reveal.caption.connect(func(text: String): hud.notify(text, 6.0))
	add_child(reward_reveal)
	if Game.get_flag("escape_rewards_revealed"):
		reward_pedestal.reveal(false)
	for slot: Node in reward_pedestal.slots:
		slot.message.connect(hud.notify)


## The jellyfish overhead, and their BLOOPS unit racked into the south wall.
func _create_jellyfish() -> void:
	var swarm := Jellyfish.new()
	add_child(swarm)
	var panel := JellyPanel.new()
	panel.configure(swarm)
	panel.position = Vector3(HubDetails.BLOOPS_HOLE.get_center().x, 0, 7.7)  # Set into the south wall's rack.
	panel.rotation.y = PI
	add_child(panel)


## Just inside the entrance, facing whoever walks in: the desk, with the controls mat in
## the middle, the "next test" card to one side and an officer on duty behind it.
func _create_entry_desk() -> void:
	entry_desk = EntryDesk.new()
	entry_desk.position = Vector3(-13.9, 0, 0.1)
	add_child(entry_desk)
	var mat := ControlsPlacard.new()
	mat.position = entry_desk.position + Vector3(-0.15, EntryDesk.TOP, -0.12)
	mat.rotation.y = -PI / 2.0
	add_child(mat)
	roster = DutyRoster.new()
	roster.name = "DutyRoster"
	add_child(roster)
	roster.configure([$Major, $Colonel, $Captain], entry_desk.chair)
	roster.pointed.connect(func(speaker: String): hud.notify("%s: That way." % speaker, 3.5))
	objective_console = ObjectiveConsole.new()
	objective_console.position = entry_desk.position + Vector3(-0.22, 0, -0.84)
	objective_console.rotation.y = -PI / 2.0 + 0.3
	objective_console.locate = _objective_place
	objective_console.roster = roster
	add_child(objective_console)
	Game.flag_changed.connect(func(_flag := "", _value: Variant = null): _follow_objective())
	MiniGames.ended.connect(func(_id: String, _result: Dictionary): _follow_objective())
	_follow_objective.call_deferred()


## Moves the hologram's marker to the next unfinished test.
func _follow_objective() -> void:
	if not is_inside_tree() or entry_desk == null:
		return
	var place: Variant = _objective_place(Objectives.current().place)
	if place is Vector3:
		entry_desk.mark(place)


func _objective_place(place: String) -> Variant:
	match place:
		"exit":
			return $DoorWest.global_position
		"egypt":
			return $Challenge4.global_position
		"roman", "turing":
			return $Challenge5.global_position
		"cards", "cards_older":
			return $Challenge3.global_position if place == "cards" else $OlderBrother.global_position
		"workshop":
			return $Challenge1.global_position
		"calendar":
			return $Challenge2.global_position
		"observatory":
			return $Challenge6.global_position
		"peas":
			return $Challenge7.global_position
		"lsystem":
			var loom := find_child("VineLoom", true, false)
			if loom != null:
				return loom.global_position
			return $Challenge7.global_position
		"prisms":
			return reward_pedestal.global_position
		"receiver":
			if optics != null and is_instance_valid(optics._receiver):
				return optics._receiver.global_position - Vector3(0, 1.0, 0)
	return null


func _start_at_entrance() -> void:
	_player.position = Vector3(-16.5, 0, .4)
	_player.rotation.y = -PI / 2
	$DoorWest.set_open(false, false)
	Game.set_flag("room_visited")


func _on_minigame_ended(id: String, result: Dictionary) -> void:
	# Beaten, Little Brother hands over his lucky card.
	if id == "cards" and result.get("won", false) and Game.collect_card("little_brother"):
		hud.notify("Little Brother gives you his lucky card. It joins your deck: take it to Older Brother.", 6.0)
	if id != "newton" or not result.get("won", false):
		return
	if _reward_pending or Game.get_flag("escape_rewards_revealed"):
		return
	_reward_pending = true
	await get_tree().process_frame
	if not is_inside_tree():
		return
	Game.set_flag("escape_rewards_revealed")
	reward_reveal.play()
	$Egyptian.lines_repeat.assign(["Two prisms, one pair of hands. Take them to the hall, one at a time. The lenses can move too."])


## Children (wheel aiming, the reward reveal) see back first; the menu gets what's left.
func _unhandled_input(event: InputEvent) -> void:
	if (event.is_action_pressed("back") or event.is_action_pressed("pause")) and not event.is_echo() and not Sound.settings_open:
		get_viewport().set_input_as_handled()
		# On a controller, B with nothing to go back from just shrugs; Y is the menu.
		# (Escape on the keyboard, and the touch pad's B, still open it.)
		if event is InputEventJoypadButton and event.is_action_pressed("back"):
			_player.shrug()
			return
		PauseMenu.open_hall()


func _on_prism_solved() -> void:
	Game.set_flag("escape_prism_solved")
	architecture.locked_door.unlock()
	hud.notify("The green receiver catches. Room 2 is open.", 6.0)
