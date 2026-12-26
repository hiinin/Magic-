shader_type spatial;
// Anel deitado no chão (ondas de choque): claro por dentro e escuro na borda,
// sem luz, podendo brilhar (energy > 1 = bloom). Some em "xadrez" de pixels,
// como o rastro do dash. Não grava profundidade: não ganha contorno escuro.
render_mode unshaded, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shaders/pixel_common.gdshaderinc"

uniform vec4 color : source_color = vec4(0.62, 0.9, 1.0, 1.0);
uniform vec4 edge_color : source_color = vec4(0.13, 0.22, 0.66, 1.0);
uniform float energy = 1.0;
uniform float fade = 1.0;          // 1 = inteiro, 0 = sumiu
uniform float ring_outer = 1.0;    // raio de fora (0..1 do quadrado)
uniform float ring_width = 0.3;

void fragment() {
	vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (bayer4(pixel_texel(world)) > fade) {
		discard;
	}
	float r = distance(UV, vec2(0.5)) * 2.0;
	if (r > ring_outer || r < max(ring_outer - ring_width, 0.0)) {
		discard;
	}
	// metade de fora do anel é escura
	bool border = r > ring_outer - ring_width * 0.45;
	ALBEDO = border ? edge_color.rgb : color.rgb * energy;
}
