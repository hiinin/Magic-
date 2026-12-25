shader_type spatial;
// Chama de tocha em pixel: um quadrado sempre virado para a câmera, com
// formato de gota que balança. Cores acima de 1 fazem o bloom brilhar.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform float energy = 2.6;
uniform float seed = 0.0;
uniform vec3 outer : source_color = vec3(1.0, 0.3, 0.06);
uniform vec3 mid : source_color = vec3(1.0, 0.6, 0.16);
uniform vec3 core : source_color = vec3(1.0, 0.92, 0.62);

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}

void fragment() {
	float t = TIME * 7.0 + seed;
	float y = 1.0 - UV.y;          // 0 embaixo, 1 em cima
	float x = UV.x * 2.0 - 1.0;
	float sway = (sin(t + y * 4.0) * 0.5 + sin(t * 1.7 + y * 7.0) * 0.25) * y * 0.4;
	float top = 0.8 + 0.12 * sin(t * 1.3) + 0.07 * sin(t * 3.7);
	float width = 0.9 * pow(max(1.0 - y / top, 0.0), 0.8) * sqrt(clamp(y / 0.2 + 0.2, 0.0, 1.0));
	float dx = abs(x - sway);
	if (y > top || dx > width) {
		discard;
	}
	float k = dx / max(width, 0.001);  // 0 no meio, 1 na borda
	float heat = (1.0 - y / top) * (1.0 - k * 0.8);
	vec3 c = heat > 0.5 ? core : (heat > 0.22 ? mid : outer);
	ALBEDO = c * energy;
	ALPHA = 1.0;
}
