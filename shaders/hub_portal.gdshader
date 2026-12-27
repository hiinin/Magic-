shader_type spatial;
// O outro lado do portão: uma espiral de luz roxa em pixels. `power` acende.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

#include "res://shaders/pixel_common.gdshaderinc"

uniform float power = 0.0;
uniform vec3 deep : source_color = vec3(0.07, 0.03, 0.16);
uniform vec3 mid : source_color = vec3(0.29, 0.13, 0.72);
uniform vec3 bright : source_color = vec3(0.63, 0.42, 1.0);
uniform vec3 core : source_color = vec3(0.95, 0.89, 1.0);

void fragment() {
	vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float dith = bayer4(pixel_texel(world)) - 0.5;
	float r = length(UV * vec2(1.0, 0.8));
	float a = atan(UV.y, UV.x);
	float arms = 0.5 + 0.5 * sin(a * 3.0 + 7.0 * log(r + 0.12) + TIME * 1.6);
	float n = value_noise(vec2(r * 5.0 - TIME * 0.9, a * 1.6 + 9.0));
	float v = (1.25 - r) * 0.75 + (arms - 0.5) * 0.5 + (n - 0.5) * 0.35 + dith * 0.12;
	vec3 col = v > 0.92 ? core * 1.5 : (v > 0.62 ? bright * 1.25 : (v > 0.32 ? mid : deep));
	ALBEDO = mix(deep, col, smoothstep(0.0, 0.5, power));
}
