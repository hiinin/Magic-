@tool
extends RefCounted
## Quanto cada som toca. Todos os arquivos de audio/ têm o mesmo volume: é
## AQUI que se decide o que fica na frente e o que fica no fundo.
##
## GROUPS vale para a pasta inteira; ONE troca só o que for diferente num som.
##   db      volume (0 = o máximo; -6 é a metade)
##   sway    quanto o volume varia a cada vez, em dB
##   jitter  quanto o tom varia a cada vez (0.05 = 5%)
##   poly    quantos iguais tocam juntos; o próximo cala o mais velho
##   gap     tempo mínimo entre dois iguais, em segundos
##   bus     canal: Efeitos, Ambiente ou Interface
##   near    até quantos blocos toca inteiro; depois vai sumindo
##   far     de quantos blocos em diante não se ouve
##   flat    toca igual nos dois ouvidos, sem lugar (golpes que enchem a sala)

const BASE := {db = -10.0, sway = 1.0, jitter = 0.04, poly = 4, gap = 0.03,
		bus = &"Efeitos", near = 9.0, far = 42.0, flat = false}

const GROUPS := {
	"ataque": {db = -10.0, poly = 3, jitter = 0.05},
	"acerto": {db = -13.0, poly = 4, jitter = 0.07},
	"estouro": {db = -7.0, poly = 3, jitter = 0.06},
	"magia": {db = -3.5, poly = 2, jitter = 0.03},
	"zona": {db = -19.0, poly = 3, near = 5.0, far = 22.0},
	"efeito": {db = -9.0, poly = 3, jitter = 0.06},
	"transforma": {db = -4.0, poly = 1, jitter = 0.02, flat = true},
	"passos": {db = -19.0, sway = 2.0, jitter = 0.07, poly = 3},
	"parado": {db = -26.0, bus = &"Ambiente"},
	"dash": {db = -7.0, poly = 2},
	"corpo": {db = -9.0, poly = 2},
	"ambiente": {db = -17.0, bus = &"Ambiente"},
	"mundo": {db = -8.0, near = 6.0, far = 30.0, poly = 2},
	"detalhe": {db = -21.0, sway = 3.0, jitter = 0.09, bus = &"Ambiente", near = 7.0, far = 26.0},
	"npc": {db = -12.0, near = 5.0, far = 20.0, poly = 2},
	"boneco": {db = -12.0, sway = 2.0, jitter = 0.09, poly = 4},
	"ui": {db = -14.0, sway = 0.5, jitter = 0.02, poly = 2, bus = &"Interface"},
}

const ONE := {
	# tiros: o Fogo Verdadeiro sai cinco vezes por segundo, então é o mais baixo
	&"ataque/vapor": {db = -15.0},
	&"ataque/raio": {db = -11.0},
	&"ataque/forte": {db = -4.5},
	&"ataque/tormenta_voo": {db = -17.0},
	&"ataque/tormenta_volta": {db = -14.0},
	&"ataque/tormenta_serra": {db = -13.0},
	&"acerto/mana_fim": {db = -20.0},
	&"acerto/raio": {db = -15.0},
	&"acerto/vapor": {db = -17.0, gap = 0.06},
	&"acerto/tormenta": {db = -15.0, gap = 0.05},
	# supremas: nada toca mais alto que elas
	&"magia/fogo_r": {db = 0.0, sway = 0.0, flat = true},
	&"magia/fogo_r_queda": {db = -6.0, flat = true},
	&"magia/gelo_r": {db = -0.5, sway = 0.0, jitter = 0.0, flat = true},
	&"magia/gelo_r_quebra": {db = 0.0, sway = 0.0, flat = true},
	&"magia/raio_r": {db = -5.0, flat = true},
	&"magia/raio_queda": {db = -8.0, poly = 5, gap = 0.08, jitter = 0.09},
	&"magia/plasma": {db = -3.0, jitter = 0.0, flat = true},
	&"magia/plasma_fim": {db = -1.5},
	&"magia/vapor": {db = -5.0},
	&"magia/pira": {db = -1.5, jitter = 0.02},
	&"magia/pira_quebra": {db = -1.0, sway = 0.0},
	&"magia/gelo_olho": {db = -4.0},
	&"magia/gelo_segundo": {db = -2.0, jitter = 0.0, flat = true},
	&"magia/fogo_lava": {db = -9.0},
	&"magia/raio_juizo": {db = 0.0, sway = 0.0, flat = true},
	&"magia/plasma_reator": {db = -7.0},
	&"magia/tormenta": {db = -2.0},
	&"magia/tormenta_giro": {db = -8.0},
	&"magia/tormenta_fim": {db = -1.5},
	&"magia/gelo_e": {db = -6.0, flat = true},
	&"magia/raio_e": {db = -11.0},
	&"efeito/pega_fogo": {db = -14.0},
	&"efeito/choque": {db = -17.0, gap = 0.18},
	&"efeito/sobrecarga": {db = -6.0},
	&"efeito/fogo_verdadeiro": {db = -8.0, gap = 0.08},
	&"efeito/supernova": {db = -6.0, gap = 0.08},
	&"efeito/freada": {db = -7.0},
	&"efeito/gelo_explosivo": {db = -7.0, gap = 0.08},
	&"efeito/ceu_partido": {db = -8.0, gap = 0.08},
	# passos: o piromante pisa forte; o do gelo é contínuo, a lâmina deslizando
	&"passos/fogo": {db = -14.0},
	&"passos/velho_bengala": {db = -18.0},
	&"passos/velho_arrasto": {db = -21.0},
	&"passos/gelo": {db = -24.0, poly = 1},
	&"passos/vapor": {db = -21.0},
	&"passos/tormenta": {db = -23.0},
	&"parado/velho": {db = -31.0},
	&"parado/raio": {db = -25.0},
	&"dash/pronto": {db = -17.0},
	&"corpo/succao": {db = -13.0},
	&"corpo/succao_suprema": {db = -6.0, flat = true},
	&"corpo/crava": {db = -7.0},
	&"ambiente/nascente": {db = -17.0},
	&"ambiente/capela": {db = -19.0},
	&"ambiente/salao": {db = -18.0},
	&"ambiente/forja": {db = -16.0},
	&"ambiente/treino": {db = -18.0},
	&"mundo/saloon": {db = -9.0, gap = 0.5},
	&"mundo/braseiro": {db = -21.0, near = 2.5, far = 13.0, bus = &"Ambiente"},
	&"mundo/chama_fria": {db = -22.0, near = 2.5, far = 12.0, bus = &"Ambiente"},
	&"mundo/lava": {db = -16.0, near = 4.0, far = 17.0, bus = &"Ambiente"},
	&"mundo/fonte": {db = -19.0, near = 3.5, far = 14.0, bus = &"Ambiente"},
	&"mundo/portal": {db = -13.0, near = 5.0, far = 22.0, bus = &"Ambiente"},
	&"mundo/portao_abre": {db = -2.0, flat = true},
	&"mundo/portao_fecha": {db = -7.0},
	&"detalhe/moedas": {db = -23.0},
	&"detalhe/lamento": {db = -24.0},
	&"detalhe/sussurro": {db = -20.0},
	&"npc/martelo": {db = -9.0, near = 5.0, far = 21.0, jitter = 0.03},
	&"npc/deusa": {db = -11.0, flat = true},
	&"npc/morte": {db = -10.0},
	&"npc/dados": {db = -13.0},
	&"boneco/leve": {db = -22.0, gap = 0.07},
	&"boneco/range": {db = -18.0, gap = 0.4},
	&"ui/passa": {db = -23.0, gap = 0.05},
	&"ui/negado": {db = -15.0, gap = 0.2},
	&"ui/estrela": {db = -13.0, jitter = 0.0, sway = 0.0, poly = 4},
	&"ui/pronta": {db = -19.0},
	&"ui/suprema_pronta": {db = -11.0},
	&"ui/mana_cheia": {db = -15.0},
	&"ui/sem_mana": {db = -14.0, gap = 0.2},
}

static var _cache := {}


## Tudo sobre um som, já juntando pasta e exceção.
static func of(id: StringName) -> Dictionary:
	if not _cache.has(id):
		var spec: Dictionary = BASE.duplicate()
		spec.merge(GROUPS.get(String(id).get_slice("/", 0), {}), true)
		spec.merge(ONE.get(id, {}), true)
		_cache[id] = spec
	return _cache[id]
