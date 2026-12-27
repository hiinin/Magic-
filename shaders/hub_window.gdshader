shader_type spatial;
// Vitral do lobby (0), aceso por fora e com grade preta, e o facho de luz que
// entra por ele (1).
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "res://shaders/pixel_common.gdshaderinc"

uniform int mode = 0;
uniform vec4 color : source_color = vec4(0.15, 0.32, 1.0, 1.0);
uniform vec4 core : source_color = vec4(0.72, 0.84, 1.0, 1.0);
uniform vec2 panes = vec2(5.0, 12.0);
uniform float energy = 1.2;
uniform float seed = 0.0;
uniform float fade = 0.0;        // facho: quanto do começo some aos poucos
uniform float ray_energy = 1.0;

void fragment() {
	vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	ivec2 t = pixel_texel(world);
	float y = 1.0 - UV.y;
	float x = UV.x * 2.0 - 1.0;
	if (mode == 0) {
		// arco ogival: some por fora dele
		float arch = y > 0.7 ? 1.0 - pow((y - 0.7) / 0.3, 1.7) : 1.0;
		if (abs(x) > arch) discard;
		vec2 g = fract(UV * panes);
		vec2 id = floor(UV * panes);
		float lit = 1.0 - distance(vec2(x * 0.35, y), vec2(0.0, 0.3)) * 1.35 + (hash12(id + seed) - 0.5) * 0.35;
		vec3 col = lit > 0.62 ? core.rgb * energy : (lit > 0.25 ? color.rgb * energy : color.rgb * 0.5);
		if (g.x < 0.24 || g.y < 0.26) col = vec3(0.012, 0.01, 0.03);
		ALBEDO = col;
		ALPHA = 1.0;
	} else {
		float streak = value_noise(vec2(UV.x * 7.0 + seed, TIME * 0.12 + seed));
		float a = (1.0 - abs(x)) * smoothstep(0.0, 0.25, y) * (0.35 + 0.65 * streak);
		if (fade > 0.0) a *= smoothstep(0.0, fade, UV.y);
		if (bayer4(t) > a * 0.62) discard;
		ALBEDO = color.rgb * ray_energy;
		ALPHA = 0.34;
	}
}
