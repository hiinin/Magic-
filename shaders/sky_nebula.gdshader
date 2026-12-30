shader_type canvas_item;
// Céu da árvore de elementos: nebulosa em camadas que se move devagar, uma
// faixa de poeira na diagonal e estrelas miúdas que piscam. Desenhado numa tela
// pequena (um pixel daqui = 3 na tela), com poucos tons e dithering.
//
// Ao entrar numa constelação a câmera (cam) se aproxima: a nebulosa cresce, mas o pixel
// continua do mesmo tamanho.

const int SPOTS = 8;
const vec2 MIDDLE = vec2(245.0, 180.0);

uniform vec2 view_size = vec2(640.0, 360.0);
uniform vec2 shift = vec2(0.0);       // onde começa o desenho de 640x360
uniform vec3 cam = vec3(245.0, 180.0, 1.0); // xy = para onde olha, z = aproximação
uniform vec4 spot[SPOTS];             // xy = centro da nuvem, z = força (0 a 1), w = tamanho
uniform vec3 tint[SPOTS];             // cor dela

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * noise(p);
		p = mat2(vec2(1.6, 1.2), vec2(-1.2, 1.6)) * p + 7.3;
		a *= 0.5;
	}
	return v;
}

float bayer(ivec2 p) {
	const int m[16] = int[](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	return (float(m[(p.y & 3) * 4 + (p.x & 3)]) + 0.5) / 16.0;
}

void fragment() {
	vec2 cell = floor(UV * view_size);
	vec2 s = cell - shift;
	vec2 p = cam.xy + (s - MIDDLE) / cam.z;
	float t = TIME * 0.012;
	// a nuvem se dobra sobre ela mesma: parece fumaça de estrela, não ruído
	vec2 warp = vec2(fbm(p * 0.011 + t), fbm(p * 0.011 + 5.2 - t));
	float cloud = fbm(p * 0.014 + warp * 1.7 + vec2(t, -t * 0.6));
	float thick = smoothstep(0.38, 0.82, cloud);
	float veil = fbm(p * 0.03 - warp * 2.0 - t * 2.0);

	vec3 col = mix(vec3(0.012, 0.008, 0.035), vec3(0.055, 0.03, 0.12), thick);
	// faixa de poeira: atravessa o céu na diagonal
	float band = exp(-pow((p.y - 190.0 + (p.x - 245.0) * 0.42) / 62.0, 2.0));
	col += vec3(0.085, 0.055, 0.16) * band * (0.35 + thick) * (0.5 + veil);
	for (int i = 0; i < SPOTS; i++) {
		if (spot[i].w <= 0.0) { continue; }
		vec2 d = (s - spot[i].xy) / (vec2(78.0, 66.0) * spot[i].w);
		float near = exp(-dot(d, d) * 0.75);
		col += tint[i] * near * (0.10 + 0.42 * spot[i].z) * smoothstep(0.3, 0.8, cloud * 0.6 + veil * 0.55);
	}

	// poucos tons, com dithering: o degradê fica em degraus de pixel
	float d = bayer(ivec2(cell)) - 0.5;
	col = floor(col * 26.0 + d * 1.1 + 0.5) / 26.0;

	// estrelas miúdas; na faixa há mais. Elas andam com a câmera, mas não crescem
	vec2 q = s + floor((cam.xy - MIDDLE) * 1.4);
	vec2 g = floor(q / 7.0);
	vec2 inside = q - g * 7.0;
	float h = hash(g + 3.1);
	if (h > 0.87 - 0.14 * band) {
		vec2 at = floor(vec2(hash(g + 9.7), hash(g + 21.3)) * 5.0) + 1.0;
		float blink = 0.55 + 0.45 * sin(TIME * (0.6 + 2.2 * hash(g + 1.7)) + h * 90.0);
		vec3 star = mix(vec3(0.62, 0.72, 1.0), vec3(1.0, 0.88, 0.72), hash(g + 33.0));
		vec2 off = abs(inside - at);
		if (off.x + off.y < 0.5) { col = max(col, star * (0.2 + 0.6 * blink) * (0.22 + 2.6 * max(0.0, h - 0.8))); }
		else if (h > 0.975 && off.x + off.y < 1.5) { col = max(col, star * 0.45 * blink); }
	}
	COLOR = vec4(col, 1.0);
}
