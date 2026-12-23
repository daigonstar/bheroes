shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// A city made of light: dark faces, bright edges, rows of windows and slow
// scan lines. Each face of the model has a 0 to 1 UV square.

uniform vec4 tint : source_color = vec4(1.0, 0.6, 0.2, 1.0);
uniform float edge = 1.0;     // how bright the outlines are
uniform float fill = 0.16;    // how bright the faces are
uniform float windows = 0.5;  // how bright the windows are

varying vec3 at;
varying vec3 side;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	side = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	vec2 px = max(fwidth(UV), vec2(0.0001));
	vec2 near = min(UV, 1.0 - UV) / px;
	float line = 1.0 - smoothstep(0.6, 1.3, min(near.x, near.y));
	float up = smoothstep(0.5, 0.9, side.y);
	float wall = 1.0 - up;
	vec2 cell = vec2(at.x + at.z, at.y) * vec2(9.0, 7.0);
	vec2 inside = step(vec2(0.35), fract(cell));
	float lit = step(0.55, fract(sin(dot(floor(cell), vec2(12.99, 78.23))) * 43758.5));
	float scan = 0.9 + 0.1 * sin(at.y * 22.0 - TIME * 2.5);
	float face = fill * (0.55 + 0.9 * up + 0.5 * wall * abs(normalize(side).x));
	float glow = face + line * edge + inside.x * inside.y * lit * windows * wall;
	ALBEDO = tint.rgb * glow * scan;
}
