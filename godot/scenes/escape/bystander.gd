extends NPC
## Someone about the hall: standing in conversation, working at the wall, or on guard.
## You can still talk to them; afterwards they go back to what they were doing.

const Pose := preload("res://scenes/escape/bystander_pose.gd")

var activity := "talk"    ## "talk", "work" or "guard"
var home_yaw := 0.0
var _pose: SkeletonModifier3D
var _chat := 0.0
var _mine := false        ## Our turn to speak, in a conversation.
var _busy_talking := false


func _ready() -> void:
	super()
	rotation.y = home_yaw
	var skeletons := find_children("*", "Skeleton3D", true, false)
	if not skeletons.is_empty():
		_pose = Pose.new()
		_pose.phase = randf() * 20.0
		_pose.busy = activity == "work"
		(skeletons[0] as Skeleton3D).add_child(_pose)
	_chat = randf() * 3.0


func _process(delta: float) -> void:
	if _busy_talking or _pose == null:
		return
	if activity == "talk":
		_chat -= delta
		if _chat <= 0.0:
			_mine = not _mine
			_chat = randf_range(2.0, 4.5)
			_set_talking(_mine)
		_pose.gesture = move_toward(_pose.gesture, 0.85 if _mine and fmod(_chat, 2.2) < 1.3 else 0.0, delta * 1.8)


func interact(player: Node3D) -> void:
	_busy_talking = true
	if _pose:
		_pose.busy = false
		_pose.gesture = 0.0
	await super(player)
	_busy_talking = false
	if not is_inside_tree():
		return
	if _pose:
		_pose.busy = activity == "work"
	var from := rotation.y
	var back := create_tween()
	back.tween_method(func(t: float): rotation.y = lerp_angle(from, home_yaw, t), 0.0, 1.0, 0.5)
