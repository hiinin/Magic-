shader_type spatial;
// A fita de gelo que nasce embaixo da criomante: beirada de geada quebrada, dois riscos
// de lâmina e placas azuis por baixo. Derrete da beirada para o meio.
//   UV.x = -1 a 1, de um lado ao outro    UV.y = distância andada    UV2.x = idade (0 a 1)
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "res://shaders/pixel_common.gdshaderinc"

uniform vec4 frost : source_color = vec4(0.93, 0.99, 1.0, 1.0);
uniform vec4 ice : source_color = vec4(0.44, 0.78, 0.98, 1.0);
uniform vec4 deep : source_color = vec4(0.13, 0.3, 0.62, 1.0);
uniform float half_width = 0.34;

void fragment() {
	vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	ivec2 t = pixel_texel(world);
	float dither = bayer4(t);
	float age = UV2.x;
	float rough = value_noise(world.xz * 7.0);
	float side = abs(UV.x);
	float melt = smoothstep(0.35, 1.0, age);
	float edge = 1.0 - 0.3 * rough - 0.75 * melt * (0.5 + 0.5 * value_noise(world.xz * 3.1 + 7.0));
	if (side > edge || dither > 1.25 - melt * 1.3) discard;
	float inner = (edge - side) * half_width;   // quanto falta até a beirada, em unidades
	// placas: cada pedaço de gelo tem um tom
	float plate = floor(value_noise(world.xz * 2.6 + 3.0) * 4.0) / 3.0;
	vec3 col = mix(deep.rgb, ice.rgb, 0.3 + 0.5 * plate);
	float a = 0.62 - 0.22 * melt;
	// riscos das duas lâminas, um de cada lado
	float blade = abs(side - 0.3 - 0.05 * sin(UV.y * 1.7 + 2.0 * sign(UV.x)));
	float shine = fract((world.x + world.z * 0.6) * 0.35 - TIME * 0.25);
	if (inner < 0.04 + 0.05 * rough) { col = frost.rgb; a = 0.85 - 0.4 * melt; }
	else if (blade < 0.06 && age < 0.7 && hash12(floor(vec2(UV.y * 3.0, sign(UV.x)))) > 0.3) { col = mix(col, frost.rgb, 0.75 - 0.6 * age); a = 0.75; }
	else if (hash_texel(t, floor(TIME * 4.0 + rough * 9.0)) > 0.993) { col = vec3(1.3); a = 1.0; }
	else if (shine < 0.06) { col = mix(col, frost.rgb, 0.55); a += 0.15; }
	else if (inner < 0.15 && dither < 0.4) { col = frost.rgb; a = 0.6; }
	ALBEDO = col;
	ALPHA = a;
}
