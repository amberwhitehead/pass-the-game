extends RefCounted
## Painted and woven surfaces for the Egyptian quarters, drawn by shaders: whitewashed
## walls with a stone dado and painted friezes, sandstone flags, reed matting and cloth.

const NOISE := """
varying vec3 at;
float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
"""

const WALL := """
shader_type spatial;
render_mode cull_disabled;
%s
const vec3 OCHRE = vec3(0.52, 0.16, 0.07);
const vec3 BLUE = vec3(0.07, 0.22, 0.45);
const vec3 GREEN = vec3(0.10, 0.34, 0.24);
const vec3 GOLD = vec3(0.72, 0.50, 0.12);
const vec3 INK = vec3(0.06, 0.04, 0.03);
// The block border found round painted tomb walls.
vec3 ladder(float along, float v) {
	float k = mod(floor(along / 0.085), 8.0);
	vec3 c = k < 1.0 ? BLUE : (k < 2.0 ? vec3(0.8) : (k < 3.0 ? OCHRE : (k < 4.0 ? vec3(0.8) :
		(k < 5.0 ? GREEN : (k < 6.0 ? vec3(0.8) : (k < 7.0 ? GOLD : vec3(0.8)))))));
	float edge = step(abs(v - 0.5), 0.32) * step(0.06, fract(along / 0.085));
	return mix(INK, c, edge);
}
void fragment() {
	float along = at.x + at.z;
	float y = at.y;
	float grain = noise(vec2(along, y) * 3.0) * 0.07 + noise(vec2(along, y) * 19.0) * 0.06;
	vec3 colour = vec3(0.78, 0.68, 0.49) * (0.93 + grain);
	if (y < 0.9) {  // dressed sandstone blocks
		float course = floor(y / 0.3);
		float u = along / 0.72 + mod(course, 2.0) * 0.5 + hash(vec2(course, 3.0)) * 0.2;
		vec2 f = vec2(fract(u) * 0.72, mod(y, 0.3));
		float joint = 1.0 - step(0.008, min(min(f.x, 0.72 - f.x), min(f.y, 0.3 - f.y)));
		colour = vec3(0.55, 0.40, 0.23) * (0.85 + hash(vec2(floor(u), course)) * 0.25 + grain);
		colour *= 1.0 - joint * 0.4;
	} else if (y < 1.02) {
		colour = ladder(along, (y - 0.9) / 0.12);
	} else if (y < 1.16) {
		colour = abs(y - 1.09) < 0.045 ? OCHRE * (0.9 + grain) : INK;
	} else if (y > 3.28 && y < 3.4) {
		colour = ladder(along, (y - 3.28) / 0.12);
	} else if (y > 3.4 && y < 3.98) {  // kheker frieze: bundled reeds, knotted and tipped
		float u = fract(along / 0.24) - 0.5;
		float k = mod(floor(along / 0.24), 3.0);
		float v = (y - 3.4) / 0.58;
		float width = v < 0.2 ? 0.34 : (v < 0.3 ? 0.16 : 0.30 * (1.0 - pow((v - 0.3) / 0.62, 2.0)) + 0.025);
		vec3 reed = k < 1.0 ? BLUE : (k < 2.0 ? OCHRE : GREEN);
		if (v > 0.2 && v < 0.3) reed = GOLD;
		if (abs(u) < width && v < 0.93) {
			colour = abs(u) > width - 0.04 ? INK : reed;
			if (v > 0.34 && abs(fract(u * 9.0) - 0.5) < 0.12) colour = mix(colour, vec3(0.8, 0.7, 0.5), 0.5);
		}
		if (length(vec2(u * 0.24, (v - 0.95) * 0.58)) < 0.035) colour = OCHRE;
	} else if (y >= 3.98 && y < 4.1) {
		colour = abs(y - 4.04) < 0.04 ? GOLD : INK;
	} else if (y >= 4.1) {
		colour = BLUE * 0.55 * (0.9 + grain);
	}
	ALBEDO = colour;
	EMISSION = colour * 0.05;
	ROUGHNESS = 0.92;
}
""" % NOISE

const FLOOR := """
shader_type spatial;
%s
void fragment() {
	float row = floor(at.z / 0.62);
	float u = at.x / (0.75 + hash(vec2(row, 1.0)) * 0.35) + hash(vec2(row, 2.0));
	vec2 f = vec2(fract(u) * 0.85, mod(at.z, 0.62));
	float wobble = noise(at.xz * 14.0) * 0.012;
	float joint = 1.0 - step(0.012 + wobble, min(min(f.x, 0.85 - f.x), min(f.y, 0.62 - f.y)));
	float grain = noise(at.xz * 4.0) * 0.12 + noise(at.xz * 30.0) * 0.10;
	vec3 colour = mix(vec3(0.54, 0.39, 0.22), vec3(0.66, 0.51, 0.31), hash(vec2(floor(u), row))) * (0.86 + grain);
	ALBEDO = colour * (1.0 - joint * 0.45);
	ROUGHNESS = 0.8;
}
""" % NOISE

const MAT := """
shader_type spatial;
render_mode cull_disabled;
// Plaited reed: over and under in a checker.
%s
void fragment() {
	vec2 p = at.xz / 0.075;
	float check = mod(floor(p.x) + floor(p.y), 2.0);
	float rib = check < 0.5 ? sin(fract(p.x * 3.0) * 3.14159) : sin(fract(p.y * 3.0) * 3.14159);
	float fade = 1.0 - smoothstep(0.25, 0.7, max(fwidth(p.x), fwidth(p.y)));
	vec3 straw = vec3(0.56, 0.42, 0.18) * (0.9 + noise(at.xz * 2.0) * 0.2);
	ALBEDO = straw * mix(0.88, 0.68 + rib * 0.4 + check * 0.08, fade);
	ROUGHNESS = 0.95;
}
""" % NOISE

const CLOTH := """
shader_type spatial;
render_mode cull_disabled;
// Linen with dyed borders; `zigzag` weaves the water pattern across the middle.
uniform vec3 ground : source_color = vec3(0.85, 0.79, 0.64);
uniform vec3 band : source_color = vec3(0.55, 0.15, 0.08);
uniform vec3 trim : source_color = vec3(0.08, 0.25, 0.45);
uniform float zigzag = 0.0;
%s
void fragment() {
	float v = abs(UV.y - 0.5) * 2.0;
	vec3 colour = ground;
	if (v > 0.74 && v < 0.84) colour = band;
	if (v > 0.87 && v < 0.91) colour = trim;
	if (zigzag > 0.5) {
		float wave = abs(fract(UV.x * 9.0) - 0.5) * 0.16;
		float line = fract((UV.y + wave) * 7.0);
		if (v < 0.66) colour = line < 0.2 ? band : (line > 0.5 && line < 0.62 ? trim : ground);
	}
	float weave = noise(at.xy * 160.0 + at.z * 160.0) * 0.12 + noise(at.xz * 90.0) * 0.08;
	ALBEDO = colour * (0.9 + weave);
	EMISSION = colour * 0.03;
	ROUGHNESS = 1.0;
}
""" % NOISE


static func of(code: String) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = code
	var mat := ShaderMaterial.new()
	mat.shader = shader
	return mat


static func wall() -> ShaderMaterial:
	return of(WALL)


static func cloth(ground: Color, band: Color, trim: Color, zigzag := false) -> ShaderMaterial:
	var mat := of(CLOTH)
	mat.set_shader_parameter("ground", ground)
	mat.set_shader_parameter("band", band)
	mat.set_shader_parameter("trim", trim)
	mat.set_shader_parameter("zigzag", 1.0 if zigzag else 0.0)
	return mat
