shader_type spatial;
// Folha de animação em pixel (art/fx, feita com o PixelFX) no mundo 3D.
// A folha tem as cores na metade de cima e a luz na de baixo; a luz é somada
// por cima, então o mesmo desenho pode ter fumaça escura e fogo que brilha.
//
// Cada ponto da folha cai em um pixel do jogo: o quadro fica virado para a
// câmera e é encaixado na grade de pixels.
//   stand 1: em pé no chão (chama, raio, cristal); 0: solto no ar;
//   -1: deitado (névoa: quem está nela fica com o corpo para fora).
//   along: gira o desenho para `direction` (projétil, jato, feixe).
//   fold: a malha tem uma fileira a mais, posta na linha do chão: a metade de baixo
//   deita e a de cima fica em pé (sem isso o quadro é uma tábua só, na frente de tudo).
// Dados de cada cópia (INSTANCE_CUSTOM): atraso, versão, espelhado, tempo a
// mais no trecho que repete.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;

#include "res://shaders/pixel_common.gdshaderinc"

uniform sampler2D sheet : source_color, filter_nearest, repeat_disable;
uniform vec2 cell = vec2(16.0);     // tamanho do quadro
uniform vec2 origin = vec2(8.0);    // ponto do quadro na posição do efeito
uniform ivec2 grid = ivec2(1);      // colunas e linhas de quadros
uniform int frames = 1;             // quadros de cada versão
uniform float fps = 20.0;
uniform bool looped = false;
uniform vec2 hold = vec2(0.0);      // quadros [de, até) que repetem...
uniform float hold_time = 0.0;      // ...por este tempo
uniform float time = 0.0;
uniform float fade = 1.0;           // 1 = inteiro, 0 = sumiu
uniform float energy = 1.5;         // brilho das partes claras (> 1 = bloom)
uniform float light = 0.8;          // força da metade de luz
uniform float opacity = 1.0;
uniform float stretch = 1.0;       // só para nuvens e jatos: no resto o pixel fica torto
uniform float stand = 1.0;
uniform float bias = 0.0;           // quanto vem para a frente, em unidades
uniform bool fold = false;
uniform bool along = false;
uniform vec3 direction = vec3(1.0, 0.0, 0.0);
uniform bool aimed = false;         // cada cópia tem a sua direção: o eixo x dela
uniform bool ground_length = false; // o comprimento segue o chão (alcance exato)
uniform float repeats = 1.0;        // quantas vezes o quadro se repete (feixe)

varying flat ivec2 corner;
varying vec2 spot;

void vertex() {
	float t = time - INSTANCE_CUSTOM.x;
	float f = t * fps;
	bool alive = t >= 0.0;
	if (looped) {
		f = mod(f, float(frames));
	} else {
		float held = (hold_time + INSTANCE_CUSTOM.w) * fps;
		if (hold.y > hold.x && f >= hold.x) {
			f = f < hold.x + held ? hold.x + mod(f - hold.x, hold.y - hold.x) : hold.y + f - hold.x - held;
		}
		alive = alive && f < float(frames);
	}
	int index = clamp(int(f), 0, frames - 1) + int(INSTANCE_CUSTOM.y + 0.5) * frames;
	corner = ivec2(index % grid.x, index / grid.x) * ivec2(cell);
	float row = fold && abs(UV.y - 0.5) < 0.1 ? origin.y / cell.y : UV.y;
	spot = vec2(UV.x * repeats, row) * cell;

	vec3 world = MODEL_MATRIX[3].xyz;
	vec2 plane = pixel_plane(world) * pixel_ppu;
	vec3 p = (VIEW_MATRIX * vec4(world, 1.0)).xyz;
	p.xy += (floor(plane + 0.5) - plane) / pixel_ppu;
	vec2 off = (spot - origin) * vec2(1.0, -1.0) / pixel_ppu * stretch;
	if (INSTANCE_CUSTOM.z > 0.5) {
		off.x = -off.x;
	}
	float th = radians(pixel_pitch);
	if (along) {
		vec3 d = (VIEW_MATRIX * vec4(aimed ? normalize(MODEL_MATRIX[0].xyz) : direction, 0.0)).xyz;
		float len = max(length(d.xy), 0.001);
		vec2 x = d.xy / len;
		// "em cima" no desenho continua em cima na tela
		vec2 y = vec2(-x.y, x.x) * (x.x < 0.0 ? -1.0 : 1.0);
		float reach = off.x * (ground_length ? len : 1.0);
		p.xy += x * reach + y * off.y;
		p.z += reach * d.z / len + max(-y.y * off.y, 0.0) / tan(th);
	} else {
		p.xy += off;
		// para cima acompanha um plano em pé (ou o chão, se deitado); para baixo
		// acompanha o chão
		float up = stand < 0.0 ? -1.0 / tan(th) : tan(th) * stand;
		p.z += off.y > 0.0 ? off.y * up : -off.y / tan(th);
	}
	p.z += bias;
	VERTEX = alive ? p : vec3(0.0, 0.0, 1000.0);
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (bayer4(pixel_texel(world)) > fade) {
		discard;
	}
	ivec2 at = corner + clamp(ivec2(mod(spot, cell)), ivec2(0), ivec2(cell) - 1);
	vec4 c = texelFetch(sheet, at, 0);
	vec3 l = texelFetch(sheet, at + ivec2(0, grid.y * int(cell.y)), 0).rgb;
	float hot = smoothstep(0.3, 0.9, dot(c.rgb, vec3(0.3, 0.5, 0.2)));
	ALBEDO = (c.rgb * c.a * mix(1.0, energy, hot) + l * light) * opacity;
	ALPHA = c.a * opacity;
}
