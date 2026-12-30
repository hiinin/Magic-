shader_type spatial;
// Pegada deitada no chão, em pixels do jogo: sola na frente, salto atrás. Fria, é barro
// que ficou da bota, com a sombra falhada em volta. Com `heat` acima de zero ela
// está em brasa: esfria do centro para fora até virar queimado.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "res://shaders/pixel_common.gdshaderinc"

uniform vec4 inside : source_color = vec4(0.1, 0.06, 0.04, 1.0);   // fundo da marca
uniform vec4 rim : source_color = vec4(0.7, 0.55, 0.4, 1.0);       // beirada
uniform vec4 hot : source_color = vec4(1.0, 0.9, 0.5, 1.0);        // brasa nova
uniform float strength = 0.6;
uniform float heat = 0.0;     // 1 = acabou de pisar, 0 = frio
uniform float drag = 0.0;     // pé arrastado: comprimento do risco atrás do salto
uniform float dot_only = 0.0; // 1 = só um furo (a ponta da bengala)
uniform float fade = 1.0;
uniform float seed = 0.0;
uniform vec2 size = vec2(0.32, 0.72);

// Distância até a borda de uma elipse, em unidades do mundo (negativa = dentro).
float oval(vec2 p, vec2 center, vec2 r) {
	return (length((p - center) / r) - 1.0) * min(r.x, r.y);
}

void fragment() {
	vec2 p = (UV - 0.5) * size;   // y cresce para a frente do pé
	ivec2 t = pixel_texel((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	float dither = bayer4(t);
	float d = min(oval(p, vec2(0.0, 0.085), vec2(0.082, 0.115)), oval(p, vec2(0.0, -0.13), vec2(0.066, 0.058)));
	if (dot_only > 0.5) d = oval(p, vec2(0.0), vec2(0.045));
	if (drag > 0.0 && p.y < -0.12) {
		float line = abs(p.x) - 0.035;
		if (p.y > -0.14 - drag && dither > (-p.y - 0.14) / drag * 0.9) d = min(d, line);
	}
	if (d > 0.036 || dither > fade) discard;
	vec3 col = inside.rgb;
	float a = strength;
	if (d > 0.0) {
		if (heat <= 0.04 && dither > 0.5) discard;
		col = rim.rgb * (1.0 + 0.7 * heat);
		a = strength * 0.7 + heat * 0.5;
	} else if (heat <= 0.0) {
		if (hash_texel(t, seed) > 0.78) col *= 0.72;   // barro falhado
	} else {
		float glow = heat * 1.25 - 0.25 * hash_texel(t, seed + floor(TIME * 9.0));
		if (glow > 0.72) { col = hot.rgb * 1.25; a = 1.0; }
		else if (glow > 0.34) { col = rim.rgb * 1.3; a = 1.0; }
		else if (glow > 0.1) { col = rim.rgb * 0.55; a = 0.95; }
	}
	ALBEDO = col;
	ALPHA = min(a, 1.0);
}
