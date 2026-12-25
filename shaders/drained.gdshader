shader_type canvas_item;
// Takes the colour out of somebody. drained = 1: a Hollow, grey and wet.
// 0: as painted. (Used for people on the Gate Steps, scripts/enemies/hollow.gd.)

uniform float drained : hint_range(0.0, 1.0) = 1.0;
uniform vec4 rim_color : source_color = vec4(0.54, 0.66, 0.9, 0.55);
uniform vec4 grey : source_color = vec4(0.74, 0.80, 0.94, 1.0);

void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	float v = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	v = 0.13 + v * 1.15;  // dark clothes still have to show at night
	vec3 cold = v * grey.rgb;
	c.rgb = mix(c.rgb, mix(cold, c.rgb * grey.rgb, 0.12), drained);
	// A thin cool edge, as on the heroes, so nobody is lost against a dark wall.
	vec2 px = 2.0 / vec2(textureSize(TEXTURE, 0));
	float inside = min(min(texture(TEXTURE, UV + vec2(0.0, -px.y)).a, texture(TEXTURE, UV + vec2(0.0, px.y)).a),
			min(texture(TEXTURE, UV + vec2(-px.x, 0.0)).a, texture(TEXTURE, UV + vec2(px.x, 0.0)).a));
	c.rgb = mix(c.rgb, rim_color.rgb, (1.0 - inside) * rim_color.a * step(0.5, c.a));
	COLOR = c;
}
