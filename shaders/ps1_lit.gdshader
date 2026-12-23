// PS1-style surface for the low-poly 3D sets: vertex colour albedo (times an
// optional tiling texture), per-
// pixel lighting (so lamps throw real pools of light) and vertex positions snapped to a coarse screen grid,
// which gives the slight wobble of 32-bit era 3D.
shader_type spatial;
render_mode specular_disabled, cull_back;

// Vertical size of the snapping grid. Lower = more wobble.
uniform float snap_lines = 180.0;
// The set palette is dark on purpose; this lifts it before lighting.
uniform float albedo_gain = 2.2;
// Optional tiling texture (materials named tex_<name> in the .glb). UVs come
// in texture pixels, so every texture tiles at the same density.
uniform bool use_texture = false;
uniform sampler2D tex : source_color, filter_nearest, repeat_enable;
// The skyline sits far behind the play plane; give its small facade tiles
// enough repetition to keep windows and panel seams visible at that distance.
uniform float texture_uv_scale = 1.0;
// Textures already carry their own colour, so the tint is brightened.
uniform float texture_gain = 11.0;
// Cut-out cards (railings, shutters, props from the tile set): drop clear pixels.
uniform bool cutout = false;

void vertex() {
	POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec2 grid = vec2(snap_lines * 16.0 / 9.0, snap_lines) * 0.5;
	POSITION.xy = round(POSITION.xy / POSITION.w * grid) / grid * POSITION.w;
}

void fragment() {
	if (use_texture) {
		vec4 t = texture(tex, UV * texture_uv_scale / vec2(textureSize(tex, 0)));
		if (cutout && t.a < 0.5) {
			discard;
		}
		ALBEDO = t.rgb * COLOR.rgb * texture_gain;
	} else {
		ALBEDO = COLOR.rgb * albedo_gain;
	}
	ROUGHNESS = 1.0;
}
