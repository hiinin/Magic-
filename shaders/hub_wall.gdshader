shader_type spatial;
// Parede do lobby: tijolos de pedra com juntas de tinta e um filete claro no
// alto. O topo é quase preto e some no escuro, com hera em algumas partes.
render_mode diffuse_lambert, specular_disabled, cull_disabled;

#include "res://shaders/pixel_common.gdshaderinc"

uniform sampler2D map_near : filter_nearest, repeat_disable;  // R = parede
uniform sampler2D map_lin : filter_linear, repeat_disable;    // B = profundidade na rocha
uniform vec4 map_rect = vec4(-32.0, -26.0, 64.0, 52.0);
uniform float wall_height = 1.0;

uniform vec3 brick_dark : source_color = vec3(0.19, 0.185, 0.235);
uniform vec3 brick_col : source_color = vec3(0.275, 0.268, 0.325);
uniform vec3 brick_light : source_color = vec3(0.38, 0.37, 0.43);
uniform vec3 rim_col : source_color = vec3(0.5, 0.48, 0.55);
uniform vec3 top_col : source_color = vec3(0.115, 0.108, 0.15);
uniform vec3 ink : source_color = vec3(0.05, 0.04, 0.075);
uniform vec3 leaf : source_color = vec3(0.13, 0.27, 0.2);
uniform vec3 leaf_light : source_color = vec3(0.25, 0.45, 0.32);

uniform vec4 round_room = vec4(0.0);  // sala de parede curva: centro x, z e raios

float round_at(vec2 xz) {  // menor que 1 = dentro dela
	return round_room.z > 0.0 ? length((xz - round_room.xy) / round_room.zw) : 9.0;
}

uniform sampler2D yard_map : filter_linear, repeat_disable;  // treino: distância até a rocha, em blocos
uniform vec4 yard_rect = vec4(0.0);                          // origem (x, z) e tamanho; zero = não há

float yard_at(vec2 xz) {  // maior que 0 = dentro dele
	vec2 uv = (xz - yard_rect.xy) / max(yard_rect.zw, vec2(0.001));
	if (yard_rect.z <= 0.0 || uv != clamp(uv, vec2(0.0), vec2(1.0))) {
		return -9.0;
	}
	return texture(yard_map, uv).r;
}

varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

vec2 muv(vec2 xz) {
	return (xz - map_rect.xy) / map_rect.zw;
}

bool wall_at(vec2 xz) {
	return texture(map_near, muv(xz)).r > 0.5 && round_at(xz) >= 1.0 && yard_at(xz) <= 0.0;
}

void fragment() {
	ivec2 t = pixel_texel(wpos);
	float th = radians(pixel_pitch);
	float dith = bayer4(t);
	vec3 col = ink;
	float ivy = value_noise(wpos.xz * 0.55 + 40.0);

	if (wnrm.y > 0.5) {
		float n = value_noise(wpos.xz * 1.7);
		col = n > 0.7 ? top_col * 1.5 : top_col;
		float sx = 1.0 / pixel_ppu;
		float sz = 1.0 / (pixel_ppu * sin(th));
		bool front = !wall_at(wpos.xz + vec2(0.0, sz * 2.0));
		bool side = !wall_at(wpos.xz - vec2(0.0, sz)) || !wall_at(wpos.xz + vec2(sx, 0.0)) || !wall_at(wpos.xz - vec2(sx, 0.0));
		float depth = texture(map_lin, muv(wpos.xz)).b * 6.0;
		if (front) {
			col = rim_col;
		} else if (side) {
			col = brick_col;
		} else if (depth < 1.6 && ivy + hash_texel(t / 3, 4.0) * 0.4 > 0.92 && hash_texel(t, 9.0) > 0.12) {
			col = hash_texel(t, 8.0) > 0.7 ? leaf_light : leaf;
		}
		col *= pixel_steps(exp(-max(depth - 1.0, 0.0) * 1.1), 6.0, dith, 0.35);
	} else if (wnrm.z > 0.2) {
		float line = round(wpos.z);  // na parede curva o z muda de ponto a ponto
		int j0 = int(floor(-wpos.z * sin(th) * pixel_ppu));
		int jt = int(floor((wall_height * cos(th) - wpos.z * sin(th)) * pixel_ppu));
		int k = t.y - j0;
		int rows = max(jt - j0, 1);
		int row = k / 5;
		int x = t.x + (row % 2) * 6 + int(hash12(vec2(float(row), line)) * 4.0);
		int brick = int(floor(float(x) / 12.0));
		int bx = x - brick * 12;
		float id = hash12(vec2(float(brick), float(row) + line * 3.0));
		float tone = id * 0.7 + hash_texel(t, 6.0) * 0.3;
		col = tone < 0.3 ? brick_dark : (tone > 0.72 ? brick_light : brick_col);
		if (bx == 0 || k % 5 == 0) {
			col = ink;
		} else if (k % 5 == 4 && id > 0.4) {
			col = mix(col, brick_light, 0.6);
		}
		if (id < 0.09) {
			col = ink;  // tijolo que caiu
		}
		if (k >= rows - 1) {
			col = rim_col;
		} else if (k <= 1) {
			col = ink;
		}
		float drop = ivy + 0.3 * float(k) / float(rows) + (hash_texel(t / 2, 4.0) - 0.5) * 0.4;
		if (drop > 0.92) {
			col = hash_texel(t, 8.0) > 0.72 ? leaf_light : leaf;
		}
	}

	NORMAL = normalize((VIEW_MATRIX * vec4(wnrm, 0.0)).xyz);
	ALBEDO = col;
	ROUGHNESS = 1.0;
}

void light() {
	DIFFUSE_LIGHT += pixel_band_light(NORMAL, LIGHT, LIGHT_COLOR, ATTENUATION, 0.0, 0.5, 0.0);
}
