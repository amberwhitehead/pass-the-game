extends RefCounted
## The machine room's short-pile carpet: a mid-century print of boomerangs, atomic
## starbursts and little diamonds, drawn in a shader so it needs no texture.

const SHADER := """
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
varying vec2 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }
float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453); }
vec2 turn(vec2 p, float a) { return vec2(cos(a) * p.x - sin(a) * p.y, sin(a) * p.x + cos(a) * p.y); }
float cover(float d) { float w = max(fwidth(d), 0.002); return 1.0 - smoothstep(-w, w, d); }
float segment(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a, ba = b - a;
	return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0));
}
// Two tapering arms from a common elbow.
float boomerang(vec2 p) {
	float a = segment(p, vec2(0.0, -0.05), vec2(-0.19, 0.08));
	float b = segment(p, vec2(0.0, -0.05), vec2(0.19, 0.08));
	return min(a, b) - mix(0.062, 0.016, clamp(abs(p.x) / 0.2, 0.0, 1.0));
}
// Thin rays with a bead on the end of each.
float starburst(vec2 p) {
	float d = length(p) - 0.028;
	for (int i = 0; i < 4; i++) {
		vec2 q = turn(p, float(i) * 0.785398);
		d = min(d, segment(q, vec2(-0.14, 0.0), vec2(0.14, 0.0)) - 0.006);
		d = min(d, length(vec2(abs(q.x) - 0.14, q.y)) - 0.018);
	}
	return d;
}
void fragment() {
	const float CELL = 0.62;
	vec3 mustard = vec3(0.58, 0.40, 0.06);
	vec3 orange = vec3(0.50, 0.13, 0.04);
	vec3 cream = vec3(0.66, 0.58, 0.40);
	vec3 teal = vec3(0.04, 0.30, 0.30);
	vec3 colour = vec3(0.075, 0.060, 0.052);   // warm charcoal ground
	vec2 grid = at / CELL;
	vec2 id = floor(grid);
	vec2 p = (fract(grid) - 0.5) * CELL;
	float pick = hash(id);
	if (mod(id.x + id.y, 2.0) < 0.5) {
		vec2 q = turn(p, floor(pick * 4.0) * 1.570796 + 0.5);
		vec3 ink = pick < 0.34 ? mustard : (pick < 0.67 ? orange : teal);
		colour = mix(colour, ink, cover(boomerang(q)));
		colour = mix(colour, cream, cover(abs(boomerang(q - vec2(0.02, 0.085))) - 0.005));
	} else {
		colour = mix(colour, pick < 0.5 ? cream : mustard, cover(starburst(turn(p, pick * 0.8))));
		colour = mix(colour, orange, cover(length(p) - 0.022));
	}
	// Small diamonds where four squares meet.
	vec2 c = (fract(grid + 0.5) - 0.5) * CELL;
	colour = mix(colour, teal, cover(abs(c.x) * 1.6 + abs(c.y) - 0.07));
	// Short pile: fine tufts that fade out before they can shimmer.
	vec2 tuft = at * 130.0;
	float detail = 1.0 - smoothstep(0.35, 1.1, max(fwidth(tuft.x), fwidth(tuft.y)));
	colour *= 1.0 + (hash(floor(tuft)) - 0.5) * 0.55 * detail;
	colour *= 1.0 + (hash(floor(at * 38.0)) - 0.5) * 0.10;
	ALBEDO = colour;
	ROUGHNESS = 1.0;
}
"""

## Inside the walls, stopping short of the threshold ribs.
const FRONT := -2.62
const BACK := 3.07
const HALF_WIDTH := 3.07


static func build(parent: Node3D) -> MeshInstance3D:
	var Geometry := load("res://scenes/escape/hub_geometry.gd")
	var plane := PlaneMesh.new()
	plane.size = Vector2(HALF_WIDTH * 2.0, BACK - FRONT)
	var shader := Shader.new()
	shader.code = SHADER
	var mat := ShaderMaterial.new()
	mat.shader = shader
	var view := MeshInstance3D.new()
	view.name = "Carpet"
	view.mesh = plane
	view.material_override = mat
	view.position = Vector3(0, 0.019, (FRONT + BACK) / 2.0)
	parent.add_child(view)
	# A metal binding strip along the door edge.
	Geometry.box(parent, Vector3(0, 0.02, FRONT), Vector3(HALF_WIDTH * 2.0, 0.012, 0.05),
		Geometry.material(Color(0.6, 0.6, 0.58), 0.7))
	return view
