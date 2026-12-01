extends SkeletonModifier3D
## A little life over the idle animation: hands busy at a panel, or an arm that comes up
## now and then to make a point in conversation. Directions are in the skeleton's space,
## where the character faces +Z and their right is -X.

var busy := false      ## Working at something in front of them.
var gesture := 0.0     ## 0..1, how far a conversational hand is raised.
var phase := 0.0
var _clock := 0.0


func _process(delta: float) -> void:
	_clock += delta


func _process_modification() -> void:
	var skeleton := get_skeleton()
	if skeleton == null:
		return
	var t := _clock + phase
	if busy:
		# The right hand taps and adjusts; the left rests a little forward.
		var tap := sin(t * 5.0) * 0.07 * float(fmod(t, 5.0) < 3.4)
		var reach := sin(t * 0.7) * 0.18
		_turn(skeleton, "upper_arm.R", Vector3(-0.1 + reach * 0.4, -0.55, 0.82), 1.0)
		_turn(skeleton, "lower_arm.R", Vector3(0.1 + reach, 0.25 + tap, 1.0), 1.0)
		_turn(skeleton, "upper_arm.L", Vector3(0.12, -0.9, 0.35), 1.0)
		_turn(skeleton, "lower_arm.L", Vector3(-0.05, -0.35, 0.9), 1.0)
		_turn(skeleton, "head", Vector3(reach * 0.25, 1.0, 0.16), 1.0)
	elif gesture > 0.0:
		_turn(skeleton, "upper_arm.R", Vector3(-0.35, -0.8, 0.45), gesture)
		_turn(skeleton, "lower_arm.R", Vector3(-0.15, 0.25 + sin(t * 4.0) * 0.18, 1.0), gesture)


## Swings a bone so it runs along `direction`. Bones run along their +Y.
func _turn(skeleton: Skeleton3D, bone_name: String, direction: Vector3, weight: float) -> void:
	var bone := skeleton.find_bone(bone_name)
	if bone < 0:
		return
	var pose := skeleton.get_bone_global_pose(bone).basis.orthonormalized()
	var swung := Basis(Quaternion(pose.y.normalized(), direction.normalized())) * pose
	var parent := skeleton.get_bone_parent(bone)
	var above := skeleton.get_bone_global_pose(parent).basis.orthonormalized() if parent >= 0 else Basis.IDENTITY
	var wanted := (above.inverse() * swung).get_rotation_quaternion()
	skeleton.set_bone_pose_rotation(bone, skeleton.get_bone_pose_rotation(bone).slerp(wanted, weight))
