shader_type spatial;
// Fitas e peças planas de magia (raios, feixes, estacas): cor chapada que
// brilha, visível dos dois lados, some em "xadrez" de pixels.
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "res://shaders/pixel_common.gdshaderinc"

uniform vec4 color : source_color = vec4(1.0);
uniform float energy = 1.0;
uniform float fade = 1.0;

void fragment() {
	vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (bayer4(pixel_texel(world)) > fade) {
		discard;
	}
	ALBEDO = color.rgb * energy;
}
