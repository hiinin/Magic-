shader_type spatial;
// Superfície viva do lobby: 0 = água da Fonte (redemoinho de traços azuis),
// 1 = lava da Forja (crosta roxa com rachaduras em brasa), 2 = lava caindo.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

#include "res://shaders/pixel_common.gdshaderinc"

uniform int mode = 0;
uniform vec3 center = vec3(0.0);
uniform float radius = 3.0;
uniform vec4 deep : source_color = vec4(0.02, 0.03, 0.13, 1.0);
uniform vec4 mid : source_color = vec4(0.05, 0.1, 0.42, 1.0);
uniform vec4 bright : source_color = vec4(0.12, 0.35, 1.0, 1.0);
uniform float energy = 1.5;

vec2 cell_edge(vec2 p, float time) {
	// distância até a borda da célula mais perto (crosta) e número da célula
	vec2 b = floor(p);
	float d1 = 9.0;
	float d2 = 9.0;
	float id = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = b + vec2(float(x), float(y));
			vec2 h = hash22(c);
			vec2 at = c + 0.5 + 0.36 * sin(time * 0.25 + h * 6.283);
			float d = distance(p, at);
			if (d < d1) { d2 = d1; d1 = d; id = h.x; }
			else if (d < d2) { d2 = d; }
		}
	}
	return vec2(d2 - d1, id);
}

void fragment() {
	vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	ivec2 t = pixel_texel(world);
	float th = radians(pixel_pitch);
	vec2 p = vec2(float(t.x) + 0.5, (world.y * cos(th) * pixel_ppu - float(t.y) - 0.5) / sin(th)) / pixel_ppu;
	vec3 col;
	if (mode == 0) {
		vec2 q = p - center.xz;
		float r = length(q);
		float ang = atan(q.y, q.x);
		float wob = (value_noise(q * 1.5 + TIME * 0.12) - 0.5) * 0.7;
		float spiral = r * 1.9 + wob - ang / 6.28318 * 2.0 + TIME * 0.35;
		float line = abs(fract(spiral) - 0.5);
		float thick = 0.05 + 0.09 * value_noise(q * 1.1 - TIME * 0.1);
		col = value_noise(q * 1.3 + 9.0) > 0.55 ? mix(deep.rgb, mid.rgb, 0.45) : deep.rgb;
		if (line < thick * 1.7) col = mid.rgb;
		if (line < thick * 0.75) col = bright.rgb * energy;
		// espuma clara junto à borda
		if (r > radius - 0.32 + wob * 0.5) col = bright.rgb * energy * 0.8;
		// lascas de brilho
		float spark = hash_texel(t, floor(TIME * 3.0 + hash_texel(t, 1.0) * 7.0));
		if (spark > 0.997) col = vec3(0.7, 0.85, 1.0) * energy;
	} else if (mode == 2) {
		float x = (float(t.x) + 0.5) / pixel_ppu;
		float fall = world.y * 1.1 + TIME * 0.8;
		float n = value_noise(vec2(x * 7.0, fall)) * 0.65 + value_noise(vec2(x * 15.0, fall * 1.7)) * 0.35;
		col = n > 0.6 ? bright.rgb * energy : (n > 0.36 ? mid.rgb * energy : deep.rgb * energy);
	} else {
		vec2 q = p - center.xz;
		float melt = value_noise(q * 0.55 + vec2(TIME * 0.06, -TIME * 0.04));
		vec2 e = cell_edge(q * 1.7, TIME);
		float gap = mix(0.035, 0.3, smoothstep(0.45, 0.85, melt));
		col = e.y > 0.55 ? mid.rgb : deep.rgb;
		if (e.x < gap) col = bright.rgb * energy;
		if (e.x < gap * 0.45) col = vec3(1.0, 0.72, 0.2) * energy;
	}
	ALBEDO = col;
}
