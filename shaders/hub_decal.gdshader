shader_type spatial;
// Desenhos grandes no chão do lobby, iluminados pela cena:
// 0 = círculo dos magos (anel de pedra, estrela de traços e luar),
// 1 = tapete redondo com arabescos, 2 = roda da sorte da Morte: seis fatias, cada uma com a
// face de um dado, e uma delas acende por vez.
render_mode diffuse_lambert, specular_disabled, depth_draw_never, blend_mix;

#include "res://shaders/pixel_common.gdshaderinc"

uniform int mode = 0;
uniform vec3 center = vec3(0.0);
uniform vec2 size = vec2(3.0);     // raio em x e z
uniform vec4 base : source_color = vec4(0.5, 0.5, 0.62, 1.0);
uniform vec4 shade : source_color = vec4(0.36, 0.36, 0.5, 1.0);
uniform vec4 line_col : source_color = vec4(0.045, 0.035, 0.075, 1.0);
uniform vec4 glow : source_color = vec4(0.16, 0.3, 1.0, 1.0);
uniform float glow_energy = 1.3;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float edge(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0));
}

// Pinta da face `n` do dado; `c` é a casa (0 a 2) na linha e na coluna.
bool pip(int n, ivec2 c) {
	bool mid = c.x == 1 && c.y == 1;
	bool diag = c.x == c.y && !mid;
	bool anti = c.x + c.y == 2 && !mid;
	if (n == 1) return mid;
	if (n == 2) return diag;
	if (n == 3) return diag || mid;
	if (n == 4) return diag || anti;
	if (n == 5) return diag || anti || mid;
	return c.x != 1;
}

void fragment() {
	ivec2 t = pixel_texel(wpos);
	float dith = bayer4(t);
	vec2 p = vec2(float(t.x) + 0.5, -(float(t.y) + 0.5) / sin(radians(pixel_pitch))) / pixel_ppu;
	vec2 q = (p - center.xz) / size;
	float r = length(q);
	float ang = atan(q.y, q.x);
	float n = value_noise(p * 2.4 + 3.0);
	float ragged = r + (value_noise(p * 4.0) - 0.5) * 0.05;
	if (ragged > 1.0) {
		discard;
	}
	vec3 col;
	vec3 emit = vec3(0.0);
	float px = 0.045 / size.x;
	if (mode == 0) {
		if (r > 0.93) {
			col = line_col.rgb;
		} else if (r > 0.74) {
			// lajes do anel
			float slab = fract(ang / 6.28318 * 22.0);
			float id = hash12(vec2(floor(ang / 6.28318 * 22.0), 5.0));
			col = mix(shade.rgb, base.rgb, id * 0.5) * 0.62;
			if (slab < 0.07 || r > 0.915 || r < 0.755) col = line_col.rgb;
			if (r > 0.87 && id > 0.5 && slab > 0.07) col *= 1.25;
		} else {
			// piso claro de luar, manchado
			col = n > 0.62 ? base.rgb * 1.12 : (n < 0.36 ? shade.rgb : base.rgb);
			float d = 1.0;
			for (int i = 0; i < 8; i++) {
				float a = 6.28318 * (float(i) + 0.5) / 8.0;
				float b = 6.28318 * (float(i) + 3.5) / 8.0;
				d = min(d, edge(q, vec2(cos(a), sin(a)) * 0.7, vec2(cos(b), sin(b)) * 0.7));
			}
			float broken = value_noise(p * 1.7 + 21.0);
			if (r > 0.705) col = line_col.rgb;
			// cantos da estrela acesos
			float corner = abs(fract(ang / 6.28318 * 8.0) - 0.5);
			if (r > 0.6 && corner < 0.16) { col = glow.rgb * 0.5; emit = glow.rgb * glow_energy * (0.75 + 0.25 * sin(TIME * 1.7)); }
			if (d < px * (0.8 + broken) && broken > 0.24) { col = line_col.rgb; emit = vec3(0.0); }
		}
	} else if (mode == 2) {
		col = n > 0.55 ? base.rgb : shade.rgb;
		float turn = ang / 6.28318 * 6.0 + 6.0;
		int slice = int(floor(turn)) % 6;
		float mid_a = (floor(turn) + 0.5) / 6.0 * 6.28318;
		vec2 dir = vec2(cos(mid_a), sin(mid_a));
		vec2 uv = vec2(dot(q, vec2(-dir.y, dir.x)), dot(q, dir) - 0.52) / 0.12;
		ivec2 c = ivec2(floor(uv + 1.5));
		bool dot_ = c.x >= 0 && c.x < 3 && c.y >= 0 && c.y < 3 && length(uv - vec2(c) + 1.0) < 0.33 && pip(slice + 1, c);
		float border = min(fract(turn), 1.0 - fract(turn)) * r;
		float tick = fract(ang / 6.28318 * 36.0);
		bool line = (r > 0.24 && r < 0.78 && border < 0.018) || abs(r - 0.8) < px || abs(r - 0.95) < px || abs(r - 0.22) < px
				|| (r > 0.82 && r < 0.9 && tick < 0.2);
		bool on = int(floor(TIME * 0.7)) % 6 == slice;
		if (line) col = line_col.rgb;
		if (dot_ || (line && value_noise(p * 1.6 + 7.0) > 0.45)) {
			col = glow.rgb * 0.45;
			emit = glow.rgb * glow_energy * (on && dot_ ? 1.6 : 0.28);
		}
	} else {
		float scroll = sin(ang * 14.0 + sin(r * 30.0) * 2.2) * 0.5 + sin(r * 44.0 + cos(ang * 14.0) * 2.4) * 0.5;
		if (r > 0.94) {
			col = line_col.rgb;
		} else if (r > 0.68) {
			col = scroll > 0.32 ? line_col.rgb : glow.rgb;
			if (r > 0.9 || r < 0.71) col = base.rgb;
		} else {
			float blot = value_noise(p * 3.0 + 8.0);
			col = blot > 0.52 ? shade.rgb : shade.rgb * 0.62;
			float vein = abs(value_noise(p * vec2(1.6, 2.4) + 2.0) - 0.5);
			if (vein < 0.045) col = (dith > 0.45) ? base.rgb : shade.rgb;
		}
		// desgaste
		if (value_noise(p * 6.0 + 50.0) > 0.86) col = line_col.rgb;
	}
	ALBEDO = col;
	EMISSION = emit;
	ROUGHNESS = 1.0;
}

void light() {
	DIFFUSE_LIGHT += pixel_band_light(NORMAL, LIGHT, LIGHT_COLOR, ATTENUATION, 0.0, 0.5, 0.0);
}
