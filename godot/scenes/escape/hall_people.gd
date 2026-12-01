extends RefCounted
## The hall is busy: people in conversation, others seeing to the machinery on the walls,
## and a guard at the Roman gate. All kept off the doorways, the cards, the secret panels,
## the puzzle floor and the way in.

const NpcScene := preload("res://scenes/room/npc.tscn")
const Bystander := preload("res://scenes/escape/bystander.gd")

## [node name, shown name, model, x, z, activity, facing (x, z) looked at, lines]
const PEOPLE := [
	["MetricC", "Metric C", preload("res://assets/characters/metric_c.glb"), -3.7, 4.9, "talk", [-2.7, 5.5],
		["Eight doors. I have counted them twice.", "She says her calendar ends. I say calibrate it."]],
	["MayanAstronomer", "Mayan Astronomer", preload("res://assets/characters/mayan_astronomer.glb"), -2.7, 5.5, "talk", [-3.7, 4.9],
		["Venus rose on time. Whatever year this is.", "Your clocks have only two hands. How do you manage?"]],
	["EgyptianScribe", "Egyptian Scribe", preload("res://assets/characters/egyptian_scribe.glb"), -7.8, -7.0, "work", [-7.8, -8.0],
		["I am writing down every lamp that blinks. There are a great many lamps.", "The advisor wants this inventory by the flood."]],
	["RomanGuard", "Roman Guard", preload("res://assets/characters/roman_guard.glb"), 10.25, 2.45, "guard", [0.0, 2.45],
		["Halt. Rome is through there, and it is shut until the green light says otherwise.", "Bring the light to the receiver. Then you may pass."]],
	["MetricAnalyst", "Metric Analyst", preload("res://assets/characters/metric_b.glb"), 4.9, -7.0, "work", [4.9, -8.0],
		["This bank reports yesterday's temperature. Tomorrow."]],
	["Centurion", "Centurion", preload("res://assets/characters/roman.glb"), -10.1, 5.4, "talk", [-9.2, 6.1],
		["Your plumbing is adequate. Your roads are not."]],
	["TempleGuard", "Temple Guard", preload("res://assets/characters/egyptian.glb"), -9.2, 6.1, "talk", [-10.1, 5.4],
		["We were discussing roads. He will not stop."]],
	["MayanWarrior", "Mayan Warrior", preload("res://assets/characters/mayan.glb"), -17.0, 6.6, "work", [-18.0, 6.6],
		["I was told not to touch this. I am touching it carefully."]],
]


static func build(parent: Node3D) -> Node3D:
	var crowd := Node3D.new()
	crowd.name = "HallPeople"
	parent.add_child(crowd)
	for spec: Array in PEOPLE:
		var npc: Node = NpcScene.instantiate()
		npc.set_script(Bystander)
		npc.name = spec[0]
		npc.npc_name = spec[1]
		npc.model = spec[2]
		npc.activity = spec[5]
		npc.lines.assign(spec[7])
		var at := Vector3(spec[3], 0, spec[4])
		npc.position = at
		var toward: Array = spec[6]
		npc.home_yaw = atan2(float(toward[0]) - at.x, float(toward[1]) - at.z)
		crowd.add_child(npc)
	return crowd
