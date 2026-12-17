// Unlit neon (optionally textured) for signs, windows and lamps on the PS1-style sets. Same vertex
// snapping as ps1_lit so both wobble together.
shader_type spatial;
render_mode unshaded, cull_back;

uniform float snap_lines = 180.0;
uniform float brightness = 1.7;
// Glowing signs from the tile set: textured, clear pixels dropped.
uniform bool use_texture = false;
uniform sampler2D tex : source_color, filter_nearest, repeat_enable;

void vertex() {
	POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec2 grid = vec2(snap_lines * 16.0 / 9.0, snap_lines) * 0.5;
	POSITION.xy = round(POSITION.xy / POSITION.w * grid) / grid * POSITION.w;
}

void fragment() {
	if (use_texture) {
		vec4 t = texture(tex, UV / vec2(textureSize(tex, 0)));
		if (t.a < 0.5) {
			discard;
		}
		ALBEDO = t.rgb * COLOR.rgb * brightness;
	} else {
		ALBEDO = COLOR.rgb * brightness;
	}
}
