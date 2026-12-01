extends Node
## Getting into the time machine: the view settles into the chair, the machine spins up,
## and the ending (ending.tscn) takes over. room.gd adds this when the player boards.

const ENDING_SCENE := "res://scenes/ending/ending.tscn"
const SIT_TIME := 1.4
const SPIN_TIME := 1.8
const SEAT_EYE := Vector3(0, 1.80, -0.22)    ## In the machine's space.
const SEAT_LOOK := Vector3(0, 1.45, 3.0)     ## Over the console, back toward the hall.


func start(player: Player, machine: Node3D) -> void:
	player.cinematic_locked = true
	player.velocity = Vector3.ZERO
	TouchControls.set_enabled(false)
	machine.launch()
	var camera := player.camera
	var from := camera.global_transform
	var eye: Vector3 = machine.to_global(SEAT_EYE)
	var seat := Transform3D(Basis.looking_at(machine.to_global(SEAT_LOOK) - eye), eye)
	var tween := create_tween()  # Bound to this node, so the pause menu halts it.
	tween.tween_method(func(t: float): camera.global_transform = from.interpolate_with(seat, t),
		0.0, 1.0, SIT_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(func(): Sound.play("transition", self))
	tween.tween_interval(SPIN_TIME)
	tween.tween_callback(func(): SceneManager.change_scene(ENDING_SCENE, 0.8))
