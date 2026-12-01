extends Node
## Who is on the front desk. The three officers take turns: one sits at the desk and the
## other two stand either side of the exit. The watch changes each time you leave a
## table, so it is never done in front of you. The one at the desk points the way.

const Pose := preload("res://scenes/escape/officer_pose.gd")
const FLAG := "desk_duty"
const SEAT := Vector3(-13.12, 0, 0.0)
const SEAT_YAW := -PI / 2.0          ## Facing west, toward whoever walks in.
const POSTS := [Vector3(-17.1, 0, -2.6), Vector3(-17.1, 0, 2.6)]
const POST_YAW := PI / 2.0
const RAISE := 0.45
const HOLD := 2.6

signal pointed(speaker: String)

var officers: Array = []   ## NPC nodes, in order of turns.
var chair: Node3D          ## Swivels with whoever sits in it.
var pointing := false
var _poses: Dictionary = {}


func configure(list: Array, desk_chair: Node3D) -> void:
	officers = list
	chair = desk_chair
	for officer: Node3D in officers:
		var skeletons := officer.find_children("*", "Skeleton3D", true, false)
		if skeletons.is_empty():
			continue
		var pose := Pose.new()
		pose.name = "OfficerPose"
		(skeletons[0] as Skeleton3D).add_child(pose)
		_poses[officer] = pose
	assign()
	MiniGames.ended.connect(func(_id: String, _result: Dictionary): next_watch())


func on_desk() -> Node3D:
	return officers[posmod(int(Game.get_flag(FLAG, 0)), officers.size())]


func pose_of(officer: Node3D) -> SkeletonModifier3D:
	return _poses.get(officer)


func next_watch() -> void:
	Game.set_flag(FLAG, posmod(int(Game.get_flag(FLAG, 0)) + 1, officers.size()))
	assign()


## Puts everyone where this watch has them.
func assign() -> void:
	var seated := on_desk()
	var post := 0
	for officer: Node3D in officers:
		var at_desk := officer == seated
		officer.position = SEAT if at_desk else POSTS[post]
		officer.rotation.y = SEAT_YAW if at_desk else POST_YAW
		if not at_desk:
			post += 1
		var pose: SkeletonModifier3D = _poses.get(officer)
		if pose:
			pose.seated = at_desk
			pose.point_weight = 0.0
		for child: Node in officer.get_children():
			if child is Node3D and child.find_child("AnimationPlayer", true, false):
				(child as Node3D).position.y = -Pose.SIT_DROP if at_desk else 0.0


## The officer at the desk swivels to `place` and points their arm at it for a moment.
func point_at(place: Vector3) -> void:
	if pointing:
		return
	pointing = true
	var officer := on_desk()
	var pose: SkeletonModifier3D = _poses.get(officer)
	var to := place - officer.global_position
	var heading := atan2(to.x, to.z)
	var from := officer.rotation.y
	var swivel := create_tween().set_trans(Tween.TRANS_SINE)
	swivel.tween_method(func(t: float): officer.rotation.y = lerp_angle(from, heading, t), 0.0, 1.0, RAISE)
	if pose:
		pose.aim = place + Vector3.UP * 1.0
		swivel.parallel().tween_property(pose, "point_weight", 1.0, RAISE)
	Sound.play_at("ui_tick", officer.global_position + Vector3.UP, self)
	pointed.emit(officer.npc_name)
	await swivel.finished
	await get_tree().create_timer(HOLD).timeout
	var back := create_tween().set_trans(Tween.TRANS_SINE)
	var turned := officer.rotation.y
	back.tween_method(func(t: float): officer.rotation.y = lerp_angle(turned, SEAT_YAW, t), 0.0, 1.0, RAISE)
	if pose:
		back.parallel().tween_property(pose, "point_weight", 0.0, RAISE)
	await back.finished
	pointing = false


func _process(_delta: float) -> void:
	if chair and not officers.is_empty():
		chair.rotation.y = on_desk().rotation.y
