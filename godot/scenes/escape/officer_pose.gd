extends SkeletonModifier3D
## Poses an officer over their idle animation: seated at the desk with hands on the top,
## and pointing the right arm at a place. Both are eased in and out.

var seated := false
var aim := Vector3.ZERO     ## World position being pointed at.
var point_weight := 0.0     ## 0 arm down .. 1 fully pointing (tweened by the desk).

## How far the model drops so a seated hip meets the chair.
const SIT_DROP := 0.37

## Which way the right arm ran at the last update, in the world. (The skeleton drops a
## modifier's changes once the frame is drawn, so it has to be noted here.)
var last_arm := Vector3.DOWN


func _process_modification() -> void:
	var skeleton := get_skeleton()
	if skeleton == null:
		return
	if seated:
		for side: String in ["L", "R"]:
			var out := 0.06 if side == "L" else -0.06
			_turn(skeleton, "upper_leg." + side, Vector3(0, -0.05, 1), 1.0)
			_turn(skeleton, "lower_leg." + side, Vector3(0, -1, 0.05), 1.0)
			_turn(skeleton, "foot." + side, Vector3(0, -0.4, 0.92), 1.0)
			_turn(skeleton, "upper_arm." + side, Vector3(out, -0.86, 0.5), 1.0)
			_turn(skeleton, "lower_arm." + side, Vector3(-out, -0.16, 1), 1.0)
	if point_weight > 0.0:
		var shoulder := skeleton.find_bone("upper_arm.R")
		var from := skeleton.global_transform * skeleton.get_bone_global_pose(shoulder).origin
		var want := skeleton.global_basis.inverse() * (aim - from).normalized()
		_turn(skeleton, "upper_arm.R", want, point_weight)
		_turn(skeleton, "lower_arm.R", want, point_weight)
	var arm := skeleton.find_bone("upper_arm.R")
	if arm >= 0:
		last_arm = (skeleton.global_basis * skeleton.get_bone_global_pose(arm).basis.y).normalized()


## Swings a bone so it runs along `direction` (skeleton space). Bones run along their +Y.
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


## Which way the pointing arm runs, in the world.
func arm_direction() -> Vector3:
	return last_arm
