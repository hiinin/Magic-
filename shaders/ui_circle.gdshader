shader_type spatial;
// Fundo da telinha do mago: noite, um brilho pontilhado na cor escura do elemento, o círculo
// mágico com a estrela de sete pontas (uma para cada mago) e ciscos de luz. Tudo em pixels
// inteiros. Fica num quadrado que cobre a imagem, atrás de tudo (MageView).
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;

// cores como se leem na imagem pronta (sRGB): a conta é toda feita assim
uniform vec3 night = vec3(0.055, 0.039, 0.098);
uniform vec3 haze = vec3(0.016, 0.027, 0.059);   // quanto cada degrau do brilho soma
uniform vec3 line = vec3(0.62, 0.81, 1.0);
uniform vec2 center = vec2(72.5, 49.0);
uniform float radius = 44.0;
uniform float turn = 0.0;                        // giro do anel de fora, em radianos
uniform float drift = 0.0;                       // relógio dos ciscos, em segundos
uniform float drift_way = 1.0;                   // 1 = sobem, -1 = caem (neve)

const int POINTS = 7;

void vertex() {
	POSITION = vec4(VERTEX.xy, 0.00001, 1.0);
}

float hash(float n) {
	return fract(sin(n * 91.3458) * 47453.5453);
}

float bayer(ivec2 p) {
	int x = p.x & 3;
	int y = p.y & 3;
	int m[16] = {0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5};
	return (float(m[y * 4 + x]) + 0.5) / 16.0;
}

float segment(vec2 p, vec2 a, vec2 b) {
	vec2 d = b - a;
	return length(p - a - d * clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0));
}

void fragment() {
	vec2 cell = floor(FRAGCOORD.xy);
	vec2 p = cell + 0.5 - center;
	float d = length(p);
	// três degraus de brilho, misturados em xadrez
	float level = clamp(floor((radius * 1.28 - d) / (radius * 0.216) + bayer(ivec2(cell))), 0.0, 3.0);
	vec3 col = night + haze * level;

	// a estrela: cada ponta ligada às duas mais longe dela
	float star = 99.0;
	for (int i = 0; i < POINTS; i++) {
		float a = TAU * float(i) / float(POINTS) - PI * 0.5;
		float b = a + TAU * 3.0 / float(POINTS);
		star = min(star, segment(p, vec2(cos(a), sin(a)) * radius, vec2(cos(b), sin(b)) * radius));
	}
	if (star < 0.5) {
		col = mix(col, line, 0.13);
	}
	// anel de dentro, inteiro, e o de fora: 16 pedaços, um sim e um não com um dente
	float slot = fract((atan(p.y, p.x) - turn) / (TAU / 8.0)) * 45.0;
	float piece = mod(slot, 22.5);
	bool rim = abs(d - radius * 1.102) < 0.5 && piece > 5.6;
	bool tooth = slot > 45.0 - 57.3 / d && d > radius * 1.03 && d < radius * 1.102;
	if (abs(d - radius) < 0.5 || rim || tooth) {
		col = mix(col, line, 0.36);
	}
	// ciscos soltos
	for (int i = 0; i < 12; i++) {
		float k = float(i) + 1.0;
		vec2 size = VIEWPORT_SIZE;
		float y = fract(hash(k * 3.7) - drift_way * drift * (0.012 + 0.02 * hash(k * 5.1)));
		float x = hash(k * 1.3) + 0.012 * sin(drift * (0.5 + hash(k)) + k);
		if (cell == floor(vec2(x, y) * size)) {
			col = mix(col, line, 0.9 * smoothstep(0.0, 0.12, y) * smoothstep(1.0, 0.88, y));
		}
	}
	ALBEDO = mix(pow((col + 0.055) / 1.055, vec3(2.4)), col / 12.92, vec3(lessThan(col, vec3(0.04045))));
}
