// Peças comuns do visual "3D pixelado".
//
// O mundo é desenhado numa resolução baixa e a câmera anda de pixel em pixel.
// Cada pixel do jogo corresponde a um "texel" fixo no mundo: assim as
// texturas feitas por código (terra, pedras, rachaduras) ficam nítidas e não
// tremem quando a câmera se mexe.

global uniform float pixel_ppu;    // pixels de jogo por unidade de mundo
global uniform float pixel_pitch;  // inclinação da câmera, em graus

// Coordenadas no plano da câmera (em unidades de mundo):
// x para a direita, y para cima na tela.
vec2 pixel_plane(vec3 world) {
	float th = radians(pixel_pitch);
	return vec2(world.x, world.y * cos(th) - world.z * sin(th));
}

// Texel (pixel de jogo) que cobre este ponto do mundo.
ivec2 pixel_texel(vec3 world) {
	return ivec2(floor(pixel_plane(world) * pixel_ppu));
}

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

vec2 hash22(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.xx + p3.yz) * p3.zy);
}

float hash_texel(ivec2 t, float salt) {
	return hash12(vec2(t) + salt * 17.13);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash12(i);
	float b = hash12(i + vec2(1.0, 0.0));
	float c = hash12(i + vec2(0.0, 1.0));
	float d = hash12(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

// Matriz de Bayer 4x4 (0..1), presa ao mundo: o "xadrez" de pixels entre
// dois tons não escorrega quando a câmera anda.
float bayer4(ivec2 t) {
	int i = (t.y & 3) * 4 + (t.x & 3);
	float m[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0,
			3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	return (m[i] + 0.5) / 16.0;
}

// Arredonda `v` (0..1) para `steps` degraus. `bayer` é o valor da matriz e
// `amount` (0..1) o quanto os degraus se misturam em xadrez de pixels.
float pixel_steps(float v, float steps, float bayer, float amount) {
	return floor(v * steps + 0.5 + (bayer - 0.5) * amount) / steps;
}

// Luz em faixas: a intensidade (ângulo x distância) vira poucos degraus, com
// a passagem entre eles levemente espalhada em pixels.
vec3 pixel_band_light(vec3 normal, vec3 light, vec3 light_color, float attenuation, float bands, float bayer, float amount) {
	float ndl = clamp(dot(normal, light), 0.0, 1.0);
	float v = ndl * attenuation;
	if (bands > 0.5) {
		v = pixel_steps(v, bands, bayer, amount);
	}
	return light_color * v / PI;
}
