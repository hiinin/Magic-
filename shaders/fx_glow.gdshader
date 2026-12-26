shader_type spatial;
// Brilho em volta dos raios: só soma luz. A cor e a força vêm do vértice
// (forte no meio da fita, zero nas bordas).
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform float fade = 1.0;

void fragment() {
	ALBEDO = COLOR.rgb * COLOR.a * fade;
}
