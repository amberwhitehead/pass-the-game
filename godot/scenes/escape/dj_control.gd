extends Interactable
## One thing to fiddle with on the DJ table (a platter or a mixer pad). The prompt names
## what a press will do; the second action goes the other way.

var visual: Node3D                      ## What gets outlined.
var on_press: Callable
var on_second: Callable
var describe: Callable                  ## () -> [prompt, secondary prompt]


func configure(size: Vector3, shown: Node3D, press: Callable, second: Callable, words: Callable) -> void:
	visual = shown
	on_press = press
	on_second = second
	describe = words
	collision_layer = 1
	collision_mask = 0
	monitoring = false
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	add_child(shape)


func _ready() -> void:
	super()
	refresh()


func refresh() -> void:
	var words: Array = describe.call()
	prompt = words[0]
	secondary_prompt = words[1]


func interact(_player: Node3D) -> void:
	_act(on_press)
	interacted.emit()


func secondary(_player: Node3D) -> void:
	_act(on_second)
	interacted.emit()


## Anything that can't go further shrugs rather than doing nothing.
func _act(action: Callable) -> void:
	if action.is_valid() and action.call():
		Sound.play("dial_snap", self)
	else:
		get_tree().call_group("player_feedback", "shrug")
	refresh()


func outline_root() -> Node3D:
	return visual


func get_focus_position() -> Vector3:
	return global_position
