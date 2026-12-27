shader_type spatial;
// Marcas de magia no chão, desenhadas em pixels do jogo:
// 0 queimado com brasas, 1 placas de gelo, 2 chão eletrificado, 3 aviso (círculo que
// enche), 4 círculo de runas (aura do mago), 5 chão em chamas.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "res://shaders/pixel_common.gdshaderinc"

uniform int mode = 0;
uniform vec4 color : source_color = vec4(1.0);
uniform vec4 color2 : source_color = vec4(1.0);
uniform float fade = 1.0;
uniform float progress = 1.0;
uniform float seed = 0.0;
uniform float plane_radius = 1.0;  // raio da marca, em unidades do mundo

// Placas de gelo: o chão é partido em células. Devolve a distância até a trinca
// mais perto (x), um número da célula (y) e o centro dela, em unidades do mundo.
vec4 ice_plate(vec2 p, float s) {
	vec2 cell = floor(p);
	float best = 9.0;
	float second = 9.0;
	vec2 center = vec2(0.0);
	float id = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = cell + vec2(float(x), float(y));
			vec2 o = c + 0.15 + 0.7 * vec2(fract(sin(dot(c + s, vec2(127.1, 311.7))) * 43758.5), fract(sin(dot(c + s, vec2(269.5, 183.3))) * 43758.5));
			float d = distance(p, o);
			if (d < best) { second = best; best = d; center = o; id = fract(sin(dot(c, vec2(12.9, 78.2)) + s) * 43758.5); }
			else if (d < second) { second = d; }
		}
	}
	return vec4(second - best, id, center);
}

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
		if (r > 1.0) discard;
		// uma placa inteira aparece ou some: a borda fica quebrada, não redonda
		const float SCALE = 1.15;
		vec4 plate = ice_plate(world.xz * SCALE, floor(seed * 7.0));
		vec3 middle = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
		float size = length(MODEL_MATRIX[0].xyz) * plane_radius;
		float far = distance(plate.zw / SCALE, middle.xz) / size;
		if (far > 0.98 - 0.12 * plate.y) discard;
		// luz de lado: cada placa tem um tom, com um brilho que corre pelo gelo
		float shine = fract((world.x + world.z * 0.6) * 0.22 - TIME * 0.22 + plate.y * 0.2);
		float rim = smoothstep(0.62, 0.95, far);      // geada: mais branca perto da borda
		float crack = plate.x - 0.05 * value_noise(world.xz * 9.0 + seed);  // trinca falhada
		vec3 deep = color2.rgb * vec3(0.16, 0.36, 0.6);
		if (crack < 0.018) { col = mix(color2.rgb, color.rgb, 0.45 + 0.55 * rim); a = 0.55 + 0.35 * rim; }
		else if (hash_texel(t, floor(TIME * 3.0 + grain * 9.0)) > 0.997) { col = vec3(1.4); }
		else {
			col = mix(deep, color2.rgb, 0.3 * plate.y + 0.35 * rim);
			a = 0.36 + 0.12 * plate.y + 0.12 * rim;
			if (shine < 0.035) { col = mix(col, color.rgb, 0.5); a += 0.12; }
			else if (rim > 0.3 && dither < rim * 0.4) { col = color.rgb; a = 0.6; }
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
