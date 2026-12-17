shader_type canvas_item;
// Hero and enemy sprite shader.
// - flash: whitens the sprite when it takes or lands a hit.
// - blade_tint: recolours the bright, saturated pixels whose hue sits near
//   key_hue (Renji's orange blade and slash glow), so weapon variants can
//   reuse the same animations. Off while blade_tint's alpha is 0.
// - rim: sprite edges catch nearby 2D lights, plus a faint cool outline
//   (edge_lift) so dark costumes stay readable on dark backgrounds.

uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 blade_tint : source_color = vec4(0.0);
uniform float key_hue = 0.05;
uniform float key_width = 0.09;
uniform float key_min_sat = 0.55;
uniform float key_min_val = 0.5;
uniform float rim_strength = 1.4;
uniform vec4 edge_lift : source_color = vec4(0.30, 0.32, 0.46, 1.0);
uniform float body_lift = 1.25;

varying float rim;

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

void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	vec2 px = TEXTURE_PIXEL_SIZE;
	float around = min(min(texture(TEXTURE, UV + vec2(px.x, 0.0)).a, texture(TEXTURE, UV - vec2(px.x, 0.0)).a),
		texture(TEXTURE, UV - vec2(0.0, px.y)).a);
	rim = step(0.5, c.a) * (1.0 - step(0.5, around));
	c.rgb *= body_lift;
	c.rgb = mix(c.rgb, max(c.rgb, edge_lift.rgb), rim * edge_lift.a);
	if (blade_tint.a > 0.0) {
		vec3 hsv = rgb2hsv(c.rgb);
		float dh = abs(fract(hsv.x - key_hue + 0.5) - 0.5);
		if (dh < key_width && hsv.y > key_min_sat && hsv.z > key_min_val) {
			vec3 tint = rgb2hsv(blade_tint.rgb);
			c.rgb = mix(c.rgb, hsv2rgb(vec3(tint.x, min(1.0, hsv.y * tint.y * 1.1), hsv.z)), blade_tint.a);
		}
	}
	c.rgb = mix(c.rgb, flash_color.rgb, flash * c.a);
	COLOR = c;
}

void light() {
	vec3 lit = LIGHT_COLOR.rgb * LIGHT_ENERGY;
	LIGHT = vec4(lit * (COLOR.rgb + vec3(rim * rim_strength * 0.35)), LIGHT_COLOR.a);
}
