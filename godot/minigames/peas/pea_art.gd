extends RefCounted
## Builds the visible pea from a genotype: size, one or two eyes, glow, spikes, a
## sprout, a mouth and, for the badass ones, angry brows. The origin is the bottom of
## the pea, so it sits straight on a pedestal. Shared by the breeding bench and the
## cabinet in the hall.

const Model := preload("res://minigames/peas/pea_model.gd")

const BODY_GREEN := Color("6fae45")
const BODY_DARK := Color("3e6f2c")
const GLOW := Color("c8f06a")
const SPIKE := Color("38552a")


static func build(genotype: int) -> Node3D:
	var p := Model.pheno(genotype)
	var root := Node3D.new()
	root.name = "Pea"
	var size := 1.0 if p.large else 0.74
	root.scale = Vector3.ONE * size

	var body_mat := _mat(BODY_GREEN, 0.55)
	if p.glowing:
		body_mat.emission_enabled = true
		body_mat.emission = GLOW
		body_mat.emission_energy_multiplier = 0.45
	var body := SphereMesh.new()
	body.radius = 0.24
	body.height = 0.48
	body.radial_segments = 20
	body.rings = 12
	_sphere(root, Vector3(0, 0.24, 0), body, body_mat)

	if p.glowing:
		var light := OmniLight3D.new()
		light.light_color = GLOW
		light.light_energy = 0.35
		light.omni_range = 0.95
		light.position = Vector3(0.0, 0.30, 0.10)
		root.add_child(light)

	# Eyes: one large or two small, with dark pupils and a shine.
	var white := _mat(Color("f4f1e4"), 0.0)
	var black := _mat(Color("121a12"), 0.0)
	var shine := _mat(Color.WHITE, 0.0, 0.0)
	shine.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if p.one_eye:
		_ball(root, 0.085, Vector3(0.0, 0.29, 0.205), white, 16)
		_ball(root, 0.045, Vector3(0.0, 0.285, 0.268), black, 12)
		_ball(root, 0.016, Vector3(-0.025, 0.305, 0.295), shine, 8)
		if p.spiked:
			_brow(root, Vector3(0.0, 0.39, 0.212), 0.20, black)
	else:
		for side: float in [-1.0, 1.0]:
			_ball(root, 0.052, Vector3(side * 0.083, 0.315, 0.198), white, 12)
			_ball(root, 0.028, Vector3(side * 0.083, 0.312, 0.238), black, 10)
			_ball(root, 0.010, Vector3(side * 0.083 - 0.012, 0.326, 0.252), shine, 6)
			if p.spiked:
				_brow(root, Vector3(side * 0.085, 0.375, 0.195), 0.16, black)

	# A small mouth, smirking harder for the spiked ones.
	var mouth := BoxMesh.new()
	mouth.size = Vector3(0.10, 0.018, 0.02)
	var mouth_view := MeshInstance3D.new()
	mouth_view.mesh = mouth
	mouth_view.material_override = _mat(Color("2a1a14"), 0.0)
	mouth_view.position = Vector3(0.0, 0.185, 0.222)
	mouth_view.rotation.z = 0.16 if p.spiked else 0.0
	root.add_child(mouth_view)

	# Spikes round the back and crown.
	if p.spiked:
		var spike_mat := _mat(SPIKE, 0.25)
		for i in 5:
			var angle := -PI / 2.0 + PI * (float(i) + 0.5) / 5.0
			var direction := Vector3(cos(angle) * 0.85, 0.75, sin(angle) * 0.55 - 0.2).normalized()
			var at := Vector3(direction.x * 0.21, 0.24 + direction.y * 0.21, direction.z * 0.21)
			_cone(root, at, direction, 0.035, 0.16, spike_mat)

	# The sprout: a short stem and two leaves.
	var stem := CylinderMesh.new()
	stem.top_radius = 0.012
	stem.bottom_radius = 0.018
	stem.height = 0.14
	stem.radial_segments = 6
	var stem_view := MeshInstance3D.new()
	stem_view.mesh = stem
	stem_view.material_override = _mat(BODY_DARK, 0.0)
	stem_view.position = Vector3(0.0, 0.52, -0.03)
	root.add_child(stem_view)
	var leaf_mat := _mat(Color("8fd35a"), 0.0, 0.12)
	leaf_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	for side: float in [-1.0, 1.0]:
		var leaf := QuadMesh.new()
		leaf.size = Vector2(0.18, 0.10)
		var leaf_view := MeshInstance3D.new()
		leaf_view.mesh = leaf
		leaf_view.material_override = leaf_mat
		leaf_view.position = Vector3(side * 0.07, 0.575, -0.02)
		leaf_view.rotation = Vector3(-0.5, side * 0.7, side * 0.45)
		root.add_child(leaf_view)
	return root


static func _brow(root: Node3D, at: Vector3, length: float, mat: Material) -> void:
	var brow := BoxMesh.new()
	brow.size = Vector3(length, 0.024, 0.03)
	var view := MeshInstance3D.new()
	view.mesh = brow
	view.material_override = mat
	view.position = at
	view.rotation.z = -0.35
	root.add_child(view)


static func _ball(root: Node3D, radius: float, at: Vector3, mat: Material, segments: int) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = segments
	mesh.rings = maxi(segments / 2, 4)
	_sphere(root, at, mesh, mat)


static func _sphere(root: Node3D, at: Vector3, mesh: Mesh, mat: Material) -> MeshInstance3D:
	var view := MeshInstance3D.new()
	view.mesh = mesh
	view.material_override = mat
	view.position = at
	root.add_child(view)
	return view


static func _cone(root: Node3D, at: Vector3, direction: Vector3, radius: float, height: float, mat: Material) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.0
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 6
	var view := MeshInstance3D.new()
	view.mesh = mesh
	view.material_override = mat
	view.position = at + direction * (height * 0.5)
	view.transform = Transform3D(Basis(Quaternion(Vector3.UP, direction)), at + direction * (height * 0.5))
	root.add_child(view)


static func _mat(color: Color, metal := 0.0, glow := 0.0, alpha := 1.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color, alpha)
	mat.metallic = metal
	mat.roughness = 0.35 if metal > 0.4 else 0.62
	if glow > 0.0:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = glow
	if alpha < 1.0:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat
