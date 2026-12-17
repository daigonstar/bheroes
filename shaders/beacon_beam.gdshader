// The Beacon's searchlight: an additive cone that fades with distance from
// the lamp and softens at its edges. Used on the title screen.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec4 beam_color : source_color = vec4(1.0, 0.62, 0.3, 1.0);
uniform float intensity = 0.5;

void fragment() {
	// CylinderMesh UV.y runs 0 at the wide (far) end to 1 at the lamp.
	float along = pow(clamp(UV.y, 0.0, 1.0), 1.6);
	float edge = pow(abs(dot(NORMAL, VIEW)), 1.5);
	ALBEDO = beam_color.rgb * intensity * along * edge;
}
