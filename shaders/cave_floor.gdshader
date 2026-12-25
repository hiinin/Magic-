shader_type spatial;
// Chão de terra no estilo Core Keeper: manchas de terra clara e escura,
// pedrinhas com luz em cima e sombra embaixo, e sombra de contato junto às
// paredes. Tudo é desenhado por texel (1 texel = 1 pixel do jogo).
render_mode diffuse_lambert, specular_disabled;

#include "res://shaders/pixel_common.gdshaderinc"

uniform sampler2D map_lin : filter_linear, repeat_disable;  // R = parede
uniform vec4 map_rect = vec4(-42.0, -34.0, 84.0, 68.0);     // origem (x, z) e tamanho

// cores em sRGB (como no seletor de cor do Godot)
uniform vec3 dirt_dark : source_color = vec3(0.29, 0.2, 0.141);
uniform vec3 dirt_col : source_color = vec3(0.361, 0.255, 0.18);
uniform vec3 dirt_light : source_color = vec3(0.431, 0.31, 0.22);
uniform vec3 stone_col : source_color = vec3(0.49, 0.392, 0.31);
uniform vec3 stone_light : source_color = vec3(0.604, 0.502, 0.408);
uniform vec3 stone_shadow : source_color = vec3(0.18, 0.122, 0.086);
uniform float stone_chance = 0.2;
uniform float ao_strength = 0.55;
uniform float light_bands = 0.0;   // 0 = luz suave; 4..8 = luz em faixas
uniform float light_dither = 0.45;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec2 muv(vec2 xz) {
	return (xz - map_rect.xy) / map_rect.zw;
}

void fragment() {
	ivec2 t = pixel_texel(wpos);
	vec2 p = vec2(t) + 0.5;  // centro do texel, em texels
	float dith = bayer4(t);

	// manchas de terra
	float n = value_noise(wpos.xz * 0.42) * 0.65 + value_noise(wpos.xz * 1.35 + 7.0) * 0.35;
	n += (hash_texel(t, 1.0) - 0.5) * 0.1;
	vec3 col = n < 0.4 ? dirt_dark : (n > 0.63 ? dirt_light : dirt_col);

	// pedrinhas: luz em cima/esquerda, sombra de 1 pixel embaixo
	vec2 cs = vec2(7.0, 6.0);
	vec2 cell = floor(p / cs);
	for (int oy = -1; oy <= 1; oy++) {
		for (int ox = -1; ox <= 1; ox++) {
			vec2 c = cell + vec2(float(ox), float(oy));
			if (hash12(c * 1.37 + 5.1) > stone_chance) {
				continue;
			}
			vec2 ctr = (c + 0.2 + hash22(c + 11.7) * 0.6) * cs;
			float rad = 0.9 + hash12(c + 3.3) * 1.4;
			vec2 d = (p - ctr) / vec2(rad, rad * 0.75);
			float dist = length(d);
			if (dist < 1.0) {
				col = (d.y > 0.2 || d.x < -0.45) ? stone_light : stone_col;
			} else if (d.y < 0.0 && dist < 1.0 + 1.1 / rad) {
				col = mix(col, stone_shadow, 0.75);
			}
		}
	}

	// pintinhas soltas
	float h = hash_texel(t, 9.0);
	if (h > 0.985) {
		col = dirt_dark * 0.75;
	} else if (h < 0.012) {
		col = dirt_light * 1.15;
	}

	// sombra de contato junto às paredes (em degraus, com dither)
	vec2 uv = muv(wpos.xz);
	vec2 o = 0.55 / map_rect.zw;
	float wall = texture(map_lin, uv).r * 0.4
			+ (texture(map_lin, uv + vec2(o.x, 0.0)).r + texture(map_lin, uv - vec2(o.x, 0.0)).r
			+ texture(map_lin, uv + vec2(0.0, o.y)).r + texture(map_lin, uv - vec2(0.0, o.y)).r) * 0.15;
	float ao = smoothstep(0.05, 0.6, wall);
	ao = pixel_steps(ao, 4.0, dith, 0.35);
	col *= 1.0 - ao * ao_strength;

	ALBEDO = col;
	ROUGHNESS = 1.0;
}

void light() {
	DIFFUSE_LIGHT += pixel_band_light(NORMAL, LIGHT, LIGHT_COLOR, ATTENUATION, light_bands, bayer4(pixel_texel(wpos)), light_dither);
}
