shader_type spatial;
// Rastro do dash: silhueta parada do mago numa cor só, que vai sumindo em
// "xadrez" de pixels (dither preso aos pixels do jogo, como pixel art).
// Sem luz e sem gravar profundidade: não ganha contorno nem esconde o mago.
render_mode unshaded, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shaders/pixel_common.gdshaderinc"

uniform vec4 color_new : source_color = vec4(0.78, 0.95, 1.0, 1.0);
uniform vec4 color_old : source_color = vec4(0.22, 0.36, 0.92, 1.0);
uniform float fade = 1.0;        // 1 = acabou de aparecer, 0 = sumiu
uniform float max_cover = 0.75;  // quanto da silhueta aparece no começo
uniform float glow = 1.25;       // > 1 brilha um pouco (bloom)
// Onde o mago está agora: a silhueta some num círculo em volta dele, para
// não pintar por cima do próprio mago (o Player atualiza a cada quadro).
uniform vec3 mage_pos = vec3(0.0, -100.0, 0.0);
uniform float hide_radius = 0.32;

void fragment() {
	vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (bayer4(pixel_texel(world)) > fade * max_cover
			|| distance(world.xz, mage_pos.xz) < hide_radius) {
		discard;
	}
	ALBEDO = mix(color_old.rgb, color_new.rgb, fade) * mix(1.0, glow, fade);
}
