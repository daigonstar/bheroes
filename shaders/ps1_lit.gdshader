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
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
// The skyline sits far behind the play plane; give its small facade tiles
// enough repetition to keep windows and panel seams visible at that distance.
uniform float texture_uv_scale = 1.0;
// Textures already carry their own colour, so the tint is brightened.
uniform float texture_gain = 11.0;
// Cut-out cards (railings, shutters, props from the tile set): drop clear pixels.
uniform bool cutout = false;
// For film shots with a slow camera: no wobble, and textures that don't sparkle.
uniform bool steady = false;
// Where two surfaces lie in exactly the same place, the higher number is drawn
// on top, always. Without it they take turns, pixel by pixel. Only in steady shots.
uniform float layer = 0.0;

// How bright a tint may be before it is held back.
uniform float tint_limit = 2.2;
// How bright this surface's tint is, for the light limit below.
varying float tint;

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
	tint = max(COLOR.r, max(COLOR.g, COLOR.b)) * (use_texture ? texture_gain : albedo_gain);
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
		vec4 t = read_texture(UV * texture_uv_scale);
		if (cutout && t.a < 0.5) {
			discard;
		}
		ALBEDO = t.rgb * COLOR.rgb * texture_gain;
	} else {
		ALBEDO = COLOR.rgb * albedo_gain;
	}
	// The brightest tints (steel ledge tops) would be white under any light.
	float calm = tint > tint_limit ? tint_limit + (tint - tint_limit) * 0.15 : tint;
	ALBEDO *= calm / max(tint, 0.001);
	ROUGHNESS = 1.0;
}

// The most light a surface can take, all lamps together. A lamp right above a
// ledge would otherwise burn its painted top to plain white.
uniform float light_limit = 1.1;

void light() {
	DIFFUSE_LIGHT += clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION * LIGHT_COLOR / PI;
	float most = max(DIFFUSE_LIGHT.r, max(DIFFUSE_LIGHT.g, DIFFUSE_LIGHT.b));
	// Gentle up to the limit, never past it.
	float limit = light_limit / clamp(tint, 1.0, tint_limit);
	float knee = limit * 0.6;
	if (most > knee) {
		DIFFUSE_LIGHT *= (knee + (limit - knee) * (1.0 - exp(-(most - knee) / (limit - knee)))) / most;
	}
}
