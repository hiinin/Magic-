shader_type spatial;
// Contorno de 1 pixel feito na própria imagem do jogo (que já está em
// resolução baixa). Onde a profundidade "dá um salto" para perto, o pixel de
// trás vira contorno escuro: pega a silhueta do mago, a borda de cima das
// paredes e o canto entre parede e chão.
// Fica num quadrado que cobre a tela inteira, preso à câmera (PixelCamera).
render_mode unshaded, depth_draw_never, depth_test_disabled, cull_disabled, fog_disabled, shadows_disabled;

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest, repeat_disable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 outline_color : source_color = vec3(0.05, 0.03, 0.07);
uniform float outline_mix = 0.85;
uniform float threshold = 0.07;  // salto mínimo, em unidades de mundo

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

float lin_depth(vec2 uv, mat4 inv_proj) {
	float d = texture(depth_tex, uv).r;
	vec4 v = inv_proj * vec4(uv * 2.0 - 1.0, d, 1.0);
	return -v.z / v.w;
}

void fragment() {
	vec2 px = 1.0 / VIEWPORT_SIZE;
	vec3 col = texture(screen_tex, SCREEN_UV).rgb;
	float d = lin_depth(SCREEN_UV, INV_PROJECTION_MATRIX);
	float l = lin_depth(SCREEN_UV - vec2(px.x, 0.0), INV_PROJECTION_MATRIX);
	float r = lin_depth(SCREEN_UV + vec2(px.x, 0.0), INV_PROJECTION_MATRIX);
	float u = lin_depth(SCREEN_UV - vec2(0.0, px.y), INV_PROJECTION_MATRIX);
	float b = lin_depth(SCREEN_UV + vec2(0.0, px.y), INV_PROJECTION_MATRIX);
	// Em superfície plana a profundidade varia em linha reta (câmera
	// ortográfica), então a "segunda diferença" é zero. Negativa e grande =
	// um vizinho está bem mais perto: este pixel fica atrás de uma borda.
	float lap = min(l + r - 2.0 * d, u + b - 2.0 * d);
	float edge = step(lap, -threshold);
	ALBEDO = mix(col, outline_color, edge * outline_mix);
}
