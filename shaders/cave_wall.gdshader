shader_type spatial;
// Paredes de terra no estilo Core Keeper: topo escuro com borda clara onde
// encosta no chão; frente com camadas, rachaduras e minério que brilha.
// A rocha mais funda (longe do chão) some no escuro, como o breu do jogo.
render_mode diffuse_lambert, specular_disabled, cull_disabled;

#include "res://shaders/pixel_common.gdshaderinc"

uniform sampler2D map_near : filter_nearest, repeat_disable;  // R = parede
uniform sampler2D map_lin : filter_linear, repeat_disable;    // B = profundidade na rocha
uniform vec4 map_rect = vec4(-42.0, -34.0, 84.0, 68.0);
uniform float wall_height = 1.0;

// cores em sRGB (como no seletor de cor do Godot)
uniform vec3 face_dark : source_color = vec3(0.353, 0.24, 0.169);
uniform vec3 face_col : source_color = vec3(0.478, 0.333, 0.224);
uniform vec3 face_light : source_color = vec3(0.58, 0.416, 0.29);
uniform vec3 face_crack : source_color = vec3(0.243, 0.165, 0.118);
uniform vec3 lip_col : source_color = vec3(0.702, 0.541, 0.4);
uniform vec3 top_col : source_color = vec3(0.31, 0.22, 0.165);
uniform vec3 top_dark : source_color = vec3(0.24, 0.17, 0.125);
uniform vec3 rim_col : source_color = vec3(0.639, 0.482, 0.353);
uniform vec3 ore_warm : source_color = vec3(1.0, 0.55, 0.2);
uniform vec3 ore_cold : source_color = vec3(0.3, 0.85, 1.0);
uniform float ore_energy = 2.2;
uniform float ore_chance = 0.03;
uniform float light_bands = 0.0;   // 0 = luz suave; 4..8 = luz em faixas
uniform float light_dither = 0.45;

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
	return texture(map_near, muv(xz)).r > 0.5;
}

void fragment() {
	ivec2 t = pixel_texel(wpos);
	float th = radians(pixel_pitch);
	float dith = bayer4(t);
	vec3 col = face_dark;
	vec3 emit = vec3(0.0);

	if (wnrm.y > 0.5) {
		// ---- TOPO da rocha
		float n = value_noise(wpos.xz * vec2(1.6, 1.9)) + (hash_texel(t, 3.0) - 0.5) * 0.4;
		col = n < 0.32 ? top_dark : (n > 0.72 ? mix(top_col, rim_col, 0.25) : top_col);
		// borda de 1 texel onde o topo encosta no chão
		float sx = 1.0 / pixel_ppu;
		float sz = 1.0 / (pixel_ppu * sin(th));
		bool s = !wall_at(wpos.xz + vec2(0.0, sz));
		bool nn = !wall_at(wpos.xz - vec2(0.0, sz));
		bool e = !wall_at(wpos.xz + vec2(sx, 0.0));
		bool w = !wall_at(wpos.xz - vec2(sx, 0.0));
		if (s) {
			col = rim_col;
		} else if (nn || e || w) {
			col = mix(col, rim_col, 0.6);
		}
		// rocha funda some no escuro (em degraus com dither)
		float depth = texture(map_lin, muv(wpos.xz)).b * 6.0;
		float fade = exp(-max(depth - 1.2, 0.0) * 0.9);
		fade = pixel_steps(fade, 6.0, dith, 0.35);
		col *= fade;
	} else if (wnrm.z > 0.5) {
		// ---- FRENTE (voltada para a câmera)
		float zf = wpos.z;
		int j0 = int(floor(-zf * sin(th) * pixel_ppu));
		int jt = int(floor((wall_height * cos(th) - zf * sin(th)) * pixel_ppu));
		int rows = max(jt - j0, 1);
		int k = t.y - j0;  // linha contada de baixo (0 = encosta no chão)
		float n = value_noise(vec2(float(t.x) * 0.22, float(k) * 0.55 + zf * 3.1))
				+ (hash_texel(t, 5.0) - 0.5) * 0.3;
		col = n < 0.35 ? face_dark : (n > 0.68 ? face_light : face_col);
		// rachaduras horizontais
		float crack = value_noise(vec2(float(t.x) * 0.16 + zf * 7.0, float(k)));
		if (k % 4 == 2 && crack > 0.62) {
			col = face_crack;
		}
		// beirada de cima clara e base escura
		if (k >= rows - 1) {
			col = lip_col;
		} else if (k <= 0) {
			col = face_dark * 0.75;
		}
		// minério que brilha no escuro
		vec2 q = vec2(float(t.x), float(k));
		vec2 cell = floor(q / vec2(5.0, 4.0));
		if (k > 0 && k < rows - 1 && hash12(cell + vec2(zf * 13.0, 91.0)) < ore_chance) {
			vec2 oc = cell * vec2(5.0, 4.0) + vec2(1.5, 1.0) + hash22(cell + 7.0) * 2.0;
			vec2 dd = q + 0.5 - oc;
			if (abs(dd.x) + abs(dd.y) < 1.3) {
				vec3 ore = hash12(cell + 3.0) > 0.5 ? ore_warm : ore_cold;
				col = ore * 0.6;
				emit = ore * ore_energy;
			}
		}
	}

	// normal do mundo (não depende do sentido em que os triângulos foram feitos)
	NORMAL = normalize((VIEW_MATRIX * vec4(wnrm, 0.0)).xyz);
	ALBEDO = col;
	ROUGHNESS = 1.0;
	EMISSION = emit;
}

void light() {
	DIFFUSE_LIGHT += pixel_band_light(NORMAL, LIGHT, LIGHT_COLOR, ATTENUATION, light_bands, bayer4(pixel_texel(wpos)), light_dither);
}
