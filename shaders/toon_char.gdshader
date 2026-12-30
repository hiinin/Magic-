shader_type spatial;
// Material dos personagens: cor chapada com luz em 3 faixas (toon). As
// sombras puxam para o roxo, como em pixel art. Reage às luzes da cena
// (tochas, luz do jogador) e nunca fica 100% preto.
render_mode diffuse_lambert, specular_disabled;

uniform vec4 albedo : source_color = vec4(1.0);
uniform vec4 emission_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float emission_energy = 0.0;  // > 1 brilha (bloom)
uniform float self_light = 0.1;       // luz própria mínima
uniform float flash = 0.0;            // 1 = branco total (levou dano)
// Teto da luz do cenário: abaixo de 1, roupa clara sob luz forte fica branca sem virar clarão.
uniform float light_cap = 100.0;
// Brilho colorido por cima de tudo (ex.: "dash pronto", na cor do rastro).
uniform vec4 glow_color : source_color = vec4(0.36, 0.78, 1.0, 1.0);
uniform float glow = 0.0;             // 0 = nada, 1 = brilho máximo

void fragment() {
	vec3 base = albedo.rgb * COLOR.rgb;  // peças de vários tons trazem a cor nos vértices
	ALBEDO = mix(mix(base, vec3(1.0), flash), glow_color.rgb, glow * 0.5);
	ROUGHNESS = 1.0;
	EMISSION = base * self_light + emission_color.rgb * COLOR.rgb * emission_energy + vec3(flash)
			+ glow_color.rgb * glow * 0.6;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	vec3 band = ndl > 0.42 ? vec3(1.0) : (ndl > -0.05 ? vec3(0.62, 0.56, 0.74) : vec3(0.24, 0.2, 0.36));
	float att = floor(ATTENUATION * 4.0 + 0.5) / 4.0;
	DIFFUSE_LIGHT = min(DIFFUSE_LIGHT + LIGHT_COLOR / PI * band * att, vec3(light_cap) / max(ALBEDO, vec3(0.01)));
}
