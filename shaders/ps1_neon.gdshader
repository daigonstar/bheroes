// Unlit neon (optionally textured) for signs, windows and lamps on the PS1-style sets. Same vertex
// snapping as ps1_lit so both wobble together.
shader_type spatial;
render_mode unshaded, cull_back;

uniform float snap_lines = 180.0;
uniform float brightness = 1.7;
// Glowing signs from the tile set: textured, clear pixels dropped.
uniform bool use_texture = false;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
// For film shots with a slow camera: no wobble, and textures that don't sparkle.
uniform bool steady = false;
// Where two surfaces lie in exactly the same place, the higher number is drawn
// on top, always. Without it they take turns, pixel by pixel. Only in steady shots.
uniform float layer = 0.0;

// The texture at uv (in texture pixels). Up close both ways look the same:
// hard, square pixels. Steady also blends pixels that are too small to see one
// by one (that needs "Mipmaps > Generate" on the texture's Import tab), so
// nothing sparkles when the camera moves.
vec4 read_texture(vec2 uv) {
	vec2 size = vec2(textureSize(tex, 0));
	if (!steady) {
		return textureLod(tex, (floor(uv) + 0.5) / size, 0.0);
	}
	vec2 wide = max(fwidth(uv), vec2(0.0001));  // texture pixels per screen pixel
	vec2 edge = floor(uv + 0.5);
	vec2 at = edge + clamp((uv - edge) / wide, -0.5, 0.5);
	return textureGrad(tex, at / size, dFdx(uv) / size, dFdy(uv) / size);
}

void vertex() {
	vec4 seen = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	if (steady) {
		seen.xyz *= 1.0 - layer * 0.00002;  // a hair closer, in the same spot on the screen
	}
	POSITION = PROJECTION_MATRIX * seen;
	if (!steady) {
		vec2 grid = vec2(snap_lines * 16.0 / 9.0, snap_lines) * 0.5;
		POSITION.xy = round(POSITION.xy / POSITION.w * grid) / grid * POSITION.w;
	}
}

void fragment() {
	if (use_texture) {
		vec4 t = read_texture(UV);
		if (t.a < 0.5) {
			discard;
		}
		ALBEDO = t.rgb * COLOR.rgb * brightness;
	} else {
		ALBEDO = COLOR.rgb * brightness;
	}
}
