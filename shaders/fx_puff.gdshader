shader_type spatial;
// Partícula de magia sempre virada para a câmera, em pixel: bolinha (0),
// losango (1), chama (2) ou raiozinho (3). A cor vem da partícula; a transparência
// vira "xadrez" de pixels.
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "res://shaders/pixel_common.gdshaderinc"

uniform int shape = 0;
uniform float energy = 1.0;

// Raiozinho de 5 x 7 pixels, uma linha por número (o bit 4 é a coluna da esquerda).
const int BOLT[7] = int[7](6, 12, 24, 30, 6, 12, 8);

void vertex() {
	mat4 facing = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX * facing * mat4(
			vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
			vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
			vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0),
			vec4(0.0, 0.0, 0.0, 1.0));
}

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float d = length(q);
	if (shape == 1) {
		d = abs(q.x) * 1.6 + abs(q.y);
	} else if (shape == 2) {
		// gota: redonda embaixo, pontuda em cima
		float up = max(-q.y, 0.0);
		d = length(vec2(q.x * (1.0 + up * 1.4), q.y * (q.y < 0.0 ? 1.0 : 1.35)));
	}
	if (shape == 3) {
		ivec2 cell = clamp(ivec2(floor(UV * vec2(5.0, 7.0))), ivec2(0), ivec2(4, 6));
		d = (BOLT[cell.y] >> (4 - cell.x) & 1) == 1 ? 0.0 : 2.0;
	}
	if (d > 1.0) {
		discard;
	}
	vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (bayer4(pixel_texel(world)) > COLOR.a) {
		discard;
	}
	// a cor da partícula vem em sRGB; o renderizador espera linear
	ALBEDO = pow(COLOR.rgb, vec3(2.2)) * energy;
}
