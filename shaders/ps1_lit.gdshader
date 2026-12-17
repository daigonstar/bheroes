// PS1-style surface for the low-poly 3D sets: vertex colour albedo, per-vertex
// (Gouraud) lighting and vertex positions snapped to a coarse screen grid,
// which gives the slight wobble of 32-bit era 3D.
shader_type spatial;
render_mode vertex_lighting, specular_disabled, cull_back;

// Vertical size of the snapping grid. Lower = more wobble.
uniform float snap_lines = 180.0;
// The set palette is dark on purpose; this lifts it before lighting.
uniform float albedo_gain = 2.2;

void vertex() {
	POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec2 grid = vec2(snap_lines * 16.0 / 9.0, snap_lines) * 0.5;
	POSITION.xy = round(POSITION.xy / POSITION.w * grid) / grid * POSITION.w;
}

void fragment() {
	ALBEDO = COLOR.rgb * albedo_gain;
	ROUGHNESS = 1.0;
}
