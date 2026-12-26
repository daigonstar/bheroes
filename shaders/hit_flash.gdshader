shader_type canvas_item;
// Hero and enemy sprite shader.
// - flash: whitens the sprite when it takes or lands a hit.
// - blade_tint: recolours the bright, saturated pixels whose hue sits near
//   key_hue (Renji's orange blade and slash glow), so weapon variants can
//   reuse the same animations. Off while blade_tint's alpha is 0.
// - rim_color: a lit edge on the outline (set by night levels).
// - jolt: pushes the picture sideways, in pixels, while a hit lands (GameFeel.jolt).

uniform float jolt = 0.0;
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 blade_tint : source_color = vec4(0.0);
uniform float key_hue = 0.05;
uniform float key_width = 0.09;
uniform float key_min_sat = 0.55;
uniform float key_min_val = 0.5;
// Lift the low values in costume art so dark outfits stay readable at night.
uniform float night_lift : hint_range(1.0, 1.6) = 1.22;
// Thin cool edge on the outline so dark coats read against night scenes.
// Off while rim_color's alpha is 0.
uniform vec4 rim_color : source_color = vec4(0.6, 0.78, 1.0, 0.0);

vec3 rgb2hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	float e = 1.0e-10;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}

vec3 hsv2rgb(vec3 c) {
	vec3 p = abs(fract(c.xxx + vec3(1.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0);
	return c.z * clamp(p - 1.0, 0.0, 1.0);
}

void vertex() {
	VERTEX.x += jolt;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	// The levels use a strong night tint. Restore some separation in the
	// costume shadows while keeping the scene's cool colour cast.
	c.rgb = min(c.rgb * night_lift + vec3(0.018, 0.022, 0.035), vec3(1.0));
	if (blade_tint.a > 0.0) {
		vec3 hsv = rgb2hsv(c.rgb);
		float dh = abs(fract(hsv.x - key_hue + 0.5) - 0.5);
		if (dh < key_width && hsv.y > key_min_sat && hsv.z > key_min_val) {
			vec3 tint = rgb2hsv(blade_tint.rgb);
			c.rgb = mix(c.rgb, hsv2rgb(vec3(tint.x, min(1.0, hsv.y * tint.y * 1.1), hsv.z)), blade_tint.a);
		}
	}
	if (rim_color.a > 0.0) {
		// Fine sheets say they are smaller than they are (SpriteSheet.density), so
		// ask for the real size: the outline is about two thirds of a game pixel.
		vec2 real_size = vec2(textureSize(TEXTURE, 0));
		float density = round(TEXTURE_PIXEL_SIZE.x * real_size.x);
		vec2 px = max(1.0, round(density * 0.6)) / real_size;
		float up = texture(TEXTURE, UV + vec2(0.0, -px.y)).a;
		float down = texture(TEXTURE, UV + vec2(0.0, px.y)).a;
		float left = texture(TEXTURE, UV + vec2(-px.x, 0.0)).a;
		float right = texture(TEXTURE, UV + vec2(px.x, 0.0)).a;
		float neighbours = max(max(up, down), max(left, right));
		if (c.a > 0.5) {
			float edge = 1.0 - min(min(up, down), min(left, right));
			c.rgb = mix(c.rgb, rim_color.rgb, edge * rim_color.a * 0.72);
		} else if (neighbours > 0.5) {
			c.rgb = rim_color.rgb;
			c.a = rim_color.a * 0.55 * COLOR.a;
		}
	}
	c.rgb = mix(c.rgb, flash_color.rgb, flash * c.a);
	COLOR = c;
}
