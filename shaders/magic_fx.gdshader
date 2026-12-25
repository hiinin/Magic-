shader_type spatial;
// Efeitos de magia sem elemento (ataque básico do mago): azul-claro por
// dentro e azul-escuro na borda, sem luz, podendo brilhar (energy > 1 =
// bloom). Some em "xadrez" de pixels, como o rastro do dash. Não grava
// profundidade: não ganha contorno escuro.
//   rim > 0: esfera com borda escura (o projétil).
//   ring_outer > 0: anel desenhado num quadrado (explosões).
//   billboard: o quadrado fica sempre virado para a câmera.
render_mode unshaded, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://shaders/pixel_common.gdshaderinc"

uniform vec4 color : source_color = vec4(0.62, 0.9, 1.0, 1.0);
uniform vec4 edge_color : source_color = vec4(0.13, 0.22, 0.66, 1.0);
uniform float energy = 1.0;
uniform float fade = 1.0;          // 1 = inteiro, 0 = sumiu
uniform float rim = 0.0;           // esfera: quanto da borda fica escura
uniform float ring_outer = 0.0;    // anel: raio de fora (0..1 do quadrado)
uniform float ring_width = 0.3;
uniform bool billboard = false;

void vertex() {
	if (billboard) {
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1],
				INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
		MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(
				vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
				vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
				vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0),
				vec4(0.0, 0.0, 0.0, 1.0));
	}
}

void fragment() {
	vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (bayer4(pixel_texel(world)) > fade) {
		discard;
	}
	vec3 col = color.rgb;
	float e = energy;
	if (ring_outer > 0.0) {
		float r = distance(UV, vec2(0.5)) * 2.0;
		float inner = max(ring_outer - ring_width, 0.0);
		if (r > ring_outer || r < inner) {
			discard;
		}
		// metade de fora do anel é escura
		if (r > ring_outer - ring_width * 0.45) {
			col = edge_color.rgb;
			e = 1.0;
		}
	} else if (rim > 0.0 && dot(NORMAL, VIEW) < rim) {
		col = edge_color.rgb;
		e = 1.0;
	}
	ALBEDO = col * e;
}
