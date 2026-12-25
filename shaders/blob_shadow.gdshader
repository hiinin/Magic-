shader_type spatial;
// Sombra oval embaixo do personagem (como no Core Keeper), com borda dura de
// pixel.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec4 color : source_color = vec4(0.02, 0.01, 0.04, 0.55);

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	if (dot(q, q) > 1.0) {
		discard;
	}
	ALBEDO = color.rgb;
	ALPHA = color.a;
}
