shader_type spatial;
// Chão do lobby: lajes de pedra escura com juntas pretas, como tinta de
// quadrinho. Perto das paredes a tinta toma conta. Desenhado por texel.
render_mode diffuse_lambert, specular_disabled;

#include "res://shaders/pixel_common.gdshaderinc"

uniform sampler2D map_lin : filter_linear, repeat_disable;  // R = parede
uniform vec4 map_rect = vec4(-32.0, -26.0, 64.0, 52.0);     // origem (x, z) e tamanho

uniform vec3 stone_dark : source_color = vec3(0.17, 0.168, 0.215);
uniform vec3 stone_col : source_color = vec3(0.235, 0.232, 0.285);
uniform vec3 stone_light : source_color = vec3(0.31, 0.305, 0.365);
uniform vec3 ink : source_color = vec3(0.055, 0.045, 0.08);

uniform vec4 round_room = vec4(0.0);  // sala de parede curva: centro x, z e raios

float round_at(vec2 xz) {  // menor que 1 = dentro dela
	return round_room.z > 0.0 ? length((xz - round_room.xy) / round_room.zw) : 9.0;
}

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	ivec2 t = pixel_texel(wpos);
	float dith = bayer4(t);
	// centro do texel, de volta no chão: as lajes ficam com borda de pixel
	vec2 p = vec2(float(t.x) + 0.5, -(float(t.y) + 0.5) / sin(radians(pixel_pitch))) / pixel_ppu;

	float row = floor(p.y / 0.6);
	float shift = hash12(vec2(row, 4.0)) * 3.0;
	float wide = 0.7 + 0.45 * hash12(vec2(row, 9.0));
	float col_id = floor((p.x + shift) / wide);
	vec2 in_slab = vec2(fract((p.x + shift) / wide) * wide, fract(p.y / 0.6) * 0.6);
	float id = hash12(vec2(col_id, row) + 2.7);

	float grain = value_noise(p * 3.1) * 0.7 + hash_texel(t, 2.0) * 0.3;
	float tone = id * 0.62 + grain * 0.38;
	vec3 col = tone < 0.34 ? stone_dark : (tone > 0.68 ? stone_light : stone_col);
	// luz na quina de cima de cada laje
	if (in_slab.y < 0.1 && id > 0.35) {
		col = mix(col, stone_light, 0.6);
	}
	// juntas: largas onde a pedra está gasta, somem onde ela está inteira
	float wear = value_noise(p * 1.3 + 31.0);
	float joint = 0.042 + 0.042 * step(0.72, wear);
	if (in_slab.x < joint || in_slab.y > 0.6 - joint * 1.2) {
		col = wear > 0.4 ? ink : stone_dark * 0.75;
	}
	// rachaduras e pinceladas soltas
	float crack = abs(value_noise(p * 2.2 + id * 9.0) - 0.5);
	if (crack < 0.014 && id > 0.62) {
		col = ink;
	}
	float brush = value_noise(vec2(p.x * 0.8, p.y * 5.5) + 13.0);
	if (brush > 0.86) {
		col = ink * 1.3;
	}

	// a tinta sobe das paredes, em borda recortada
	vec2 uv = (p - map_rect.xy) / map_rect.zw;
	vec2 o = 0.9 / map_rect.zw;
	float wall = max(texture(map_lin, uv).r, max(
			max(texture(map_lin, uv + vec2(o.x, 0.0)).r, texture(map_lin, uv - vec2(o.x, 0.0)).r),
			max(texture(map_lin, uv + vec2(0.0, o.y)).r, texture(map_lin, uv - vec2(0.0, o.y)).r)));
	float edge = round_at(p);
	if (edge < 1.0) {  // dentro da sala redonda a tinta segue a curva
		wall = min(wall, 1.0 - smoothstep(0.0, 1.3, (1.0 - edge) * round_room.z));
	}
	float reach = wall + (value_noise(p * 3.6 + 5.0) - 0.5) * 0.7;
	if (reach > 0.72) {
		col = ink;
	} else if (reach > 0.5) {
		col *= dith > 0.5 ? 0.45 : 0.75;
	}

	ALBEDO = col;
	ROUGHNESS = 1.0;
}

void light() {
	DIFFUSE_LIGHT += pixel_band_light(NORMAL, LIGHT, LIGHT_COLOR, ATTENUATION, 0.0, 0.5, 0.0);
}
