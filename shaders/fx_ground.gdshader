shader_type spatial;
// Marcas de magia no chão, desenhadas em pixels do jogo:
// 0 queimado com brasas, 1 gelo, 2 chão eletrificado, 3 aviso (círculo que
// enche), 4 círculo de runas (aura do mago), 5 chão em chamas.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "res://shaders/pixel_common.gdshaderinc"

uniform int mode = 0;
uniform vec4 color : source_color = vec4(1.0);
uniform vec4 color2 : source_color = vec4(1.0);
uniform float fade = 1.0;
uniform float progress = 1.0;
uniform float seed = 0.0;

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float r = length(q);
	vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	ivec2 t = pixel_texel(world);
	float dither = bayer4(t);
	float grain = hash_texel(t, seed);
	float blob = value_noise(world.xz * 3.0 + seed);
	vec3 col = color.rgb;
	float a = 1.0;
	if (mode == 0) {
		if (r > 0.7 + blob * 0.32) discard;
		col = vec3(0.012, 0.005, 0.004);
		a = 0.7;
		float ember = hash_texel(t, seed + floor(TIME * 6.0 + grain * 6.0));
		if (ember > 0.985 - 0.02 * progress) { col = color.rgb * 1.8; a = 1.0; }
		else if (grain > 0.9) { col = color2.rgb * 0.7; }
	} else if (mode == 1) {
		if (r > 0.68 + blob * 0.34) discard;
		// deixa o chão aparecer: só as veias são cheias, o resto é furadinho
		float cell = value_noise(world.xz * 7.0 + seed * 3.0);
		if (abs(cell - 0.55) < 0.03) { col = color.rgb; a = 0.7; }
		else if (hash_texel(t, floor(TIME * 3.0 + grain * 9.0)) > 0.993) { col = vec3(1.3); }
		else {
			col = mix(color2.rgb, color.rgb, step(0.55, cell));
			a = cell > 0.55 ? 0.3 : 0.18;
		}
	} else if (mode == 2) {
		if (r > 0.95) discard;
		float n = value_noise(world.xz * 5.0 + vec2(floor(TIME * 14.0) * 1.7, seed));
		float line = abs(n - 0.5);
		if (line > 0.045) {
			if (dither > 0.18) discard;
			col = color2.rgb;
			a = 0.5;
		} else {
			col = line < 0.02 ? color.rgb * 1.8 : color2.rgb * 1.3;
		}
	} else if (mode == 3) {
		if (r > 1.0) discard;
		if (r > 0.9) { col = color.rgb * 1.5; a = 0.95; }
		else if (r < progress * 0.9) { col = color2.rgb; a = 0.45 + 0.2 * step(0.5, dither); }
		else { if (dither > 0.2) discard; a = 0.6; }
	} else if (mode == 4) {
		float ang = atan(q.y, q.x) + TIME * 0.7;
		// `progress` aqui é a espessura do traço (círculos grandes = fino)
		float th = 0.12 * progress;
		bool outer = r > 0.98 - th && r < 0.98;
		bool inner = r > 0.68 - th * 0.7 && r < 0.68 && fract(ang / 6.28318 * 8.0) < 0.55;
		bool ticks = r > 0.68 && r < 0.98 - th && fract(ang / 6.28318 * 6.0) < 0.07 * progress;
		if (!(outer || inner || ticks)) discard;
		col = (q.x < 0.0 ? color.rgb : color2.rgb) * 1.35;
		a = 0.8;
	} else {
		float edge = 0.66 + blob * 0.34;
		if (r > edge) discard;
		float n = value_noise(vec2(world.x * 6.0, world.z * 6.0 + TIME * 5.0) + seed);
		if (n > 0.66) col = vec3(1.0, 0.62, 0.12) * 1.6;
		else if (n > 0.46) col = color.rgb * 1.35;
		else if (n > 0.3) col = color2.rgb;
		else { col = vec3(0.015, 0.004, 0.002); a = 0.65; }
	}
	if (dither > fade) discard;
	ALBEDO = col;
	ALPHA = a;
}
