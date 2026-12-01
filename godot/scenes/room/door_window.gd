extends RefCounted
## Cuts see-through windows into the industrial door's leaves (door_industrial.tscn).
## Its slab, window surround and push rail are solid boxes, so each is rebuilt as the
## strips around the pane's opening, and the pane gets a clearer glass.

const PANE := Vector2(0.26, 1.12)
const GLASS_ALPHA := 0.12
const PIECES := ["Slab", "WindowFrame", "Rail"]


## A dark strip over the thin gap where the two leaves meet, which would otherwise show
## the lit night as a bright slit. It rides on one leaf, so it swings away with it.
static func seam(leaf: Node3D) -> void:
	var strip := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.07, 2.5, 0.02)
	strip.mesh = mesh
	strip.material_override = (leaf.get_node("BarPlate") as MeshInstance3D).get_surface_override_material(0)
	strip.position = Vector3(1.5, 1.27, 0.035)
	strip.name = "Seam"
	leaf.add_child(strip)


static func cut(leaf: Node3D) -> void:
	var glass := leaf.get_node("Glass") as MeshInstance3D
	var hole := Rect2(Vector2(glass.position.x, glass.position.y) - PANE / 2.0, PANE)
	var clear := glass.material_override if glass.material_override else glass.get_surface_override_material(0)
	clear = clear.duplicate() as ShaderMaterial
	var tint: Color = clear.get_shader_parameter("tint")
	clear.set_shader_parameter("tint", Color(tint, GLASS_ALPHA))
	glass.set_surface_override_material(0, clear)
	for piece_name: String in PIECES:
		var piece := leaf.get_node(piece_name) as MeshInstance3D
		var size: Vector3 = (piece.mesh as BoxMesh).size
		var whole := Rect2(Vector2(piece.position.x, piece.position.y) - Vector2(size.x, size.y) / 2.0,
			Vector2(size.x, size.y))
		var mat := piece.get_surface_override_material(0)
		for part: Rect2 in around(whole, hole):
			var view := MeshInstance3D.new()
			var mesh := BoxMesh.new()
			mesh.size = Vector3(part.size.x, part.size.y, size.z)
			view.mesh = mesh
			view.material_override = mat
			view.position = Vector3(part.get_center().x, part.get_center().y, piece.position.z)
			view.name = piece_name + "Part"
			leaf.add_child(view, true)
		leaf.remove_child(piece)
		piece.queue_free()


## The up to four rectangles left of `whole` once `hole` is taken out of it.
static func around(whole: Rect2, hole: Rect2) -> Array[Rect2]:
	var gap := whole.intersection(hole)
	var parts: Array[Rect2] = []
	if gap.size.x <= 0.0 or gap.size.y <= 0.0:
		parts.append(whole)
		return parts
	for part: Rect2 in [
		Rect2(whole.position.x, whole.position.y, gap.position.x - whole.position.x, whole.size.y),  # left
		Rect2(gap.end.x, whole.position.y, whole.end.x - gap.end.x, whole.size.y),  # right
		Rect2(gap.position.x, whole.position.y, gap.size.x, gap.position.y - whole.position.y),  # below
		Rect2(gap.position.x, gap.end.y, gap.size.x, whole.end.y - gap.end.y),  # above
	]:
		if part.size.x > 0.001 and part.size.y > 0.001:
			parts.append(part)
	return parts
