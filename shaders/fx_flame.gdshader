shader_type spatial;
// Chama viva dos magos (cabeça, cajado, rabo, pegadas): sempre de frente para a câmera e
// em pé na tela, em quatro cores chapadas. O desenho nasce de ruído que sobe, em quadros
// contados, como uma animação em pixel. A origem do nó é a base da chama.
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;

#include "res://shaders/pixel_common.gdshaderinc"

uniform vec4 rim : source_color = vec4(0.77, 0.1, 0.07, 1.0);    // a beirada mais fria (igual a edge = sem ela)
uniform vec4 edge : source_color = vec4(0.77, 0.1, 0.07, 1.0);   // contorno e ponta
uniform vec4 body : source_color = vec4(0.98, 0.37, 0.1, 1.0);
uniform vec4 hot : source_color = vec4(1.0, 0.68, 0.22, 1.0);
uniform vec4 core : source_color = vec4(1.0, 0.98, 0.6, 1.0);    // miolo, embaixo
uniform float energy = 1.15;
uniform float seed = 0.0;
uniform float lean = 0.0;     // deita a ponta: -1 esquerda, 1 direita (vento)
uniform float power = 1.0;    // altura agora (cresce ao conjurar)
uniform float bias = 0.12;    // quanto vem para a frente, em unidades
uniform float fade = 1.0;

varying vec2 spot;

void vertex() {
	vec3 center = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).xyz;
	vec2 size = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	// folga em cima e dos lados para a ponta poder se mexer
	spot = vec2((UV.x - 0.5) * 3.2, (1.0 - UV.y) * 1.5 - 0.06);
	center.xy += vec2(spot.x * 0.5 * size.x, spot.y * size.y);
	center.z += bias;
	VERTEX = center;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float t = floor(TIME * 14.0) / 14.0 + seed * 3.7;
	float y = spot.y / (power * (0.94 + 0.1 * sin(t * 9.0) * sin(t * 5.3 + 1.0)));
	if (y < 0.0 || y > 1.15) discard;
	// a ponta balança mais que a base
	float wave = value_noise(vec2(seed * 9.0, y * 2.2 - t * 2.6)) - 0.5;
	float x = spot.x - lean * y * y * 1.3 - wave * 1.5 * y * y;
	// gota: redonda embaixo, pontuda em cima
	float w = y < 0.3 ? sqrt(max(1.0 - pow((0.3 - y) / 0.3, 2.0), 0.0)) : pow(max(1.0 - (y - 0.3) / 0.7, 0.0), 0.85);
	w *= 0.86 + 0.5 * (value_noise(vec2(x * 1.6 + seed * 5.0, y * 3.4 - t * 4.2)) - 0.42);
	float d = abs(x) / max(w, 0.001);
	if (d > 1.0 || w < 0.04) discard;
	if (fade < 1.0 && bayer4(pixel_texel((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz)) > fade) discard;
	float lick = value_noise(vec2(x * 2.6 - seed * 3.0, y * 4.0 - t * 5.0)) - 0.5;
	float heat = (1.0 - d * d * 0.75) * (1.12 - y) + lick * 0.35;
	vec3 col = heat > 0.1 ? edge.rgb : rim.rgb;
	if (heat > 0.83) col = core.rgb * energy;
	else if (heat > 0.58) col = hot.rgb * energy;
	else if (heat > 0.27) col = body.rgb;
	ALBEDO = col;
}
