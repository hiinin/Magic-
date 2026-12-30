extends RefCounted
## As letras do jogo: Jacquard 24 nos títulos e Jacquard 12 em todo o resto (que é a
## fonte padrão do projeto, em gui/theme/custom_font). São desenhadas em pixel, então só
## ficam nítidas nestes tamanhos: múltiplos de 21 na 12 e de 43 na 24.
## O nome das teclas é a exceção: gótico ele não se lê, então vem de key_font.gd.

const TITLE_FONT := preload("res://art/fontes/Jacquard24-Regular.ttf")
const TEXT_FONT := preload("res://art/fontes/Jacquard12-Regular.ttf")

const SMALL := 21   # nomes na árvore, detalhes
const TEXT := 42    # textos e botões
const TITLE := 43   # nome de uma parte da tela
const HUGE := 86    # nome da tela


## A fonte de cada tamanho.
static func of(size: int) -> Font:
	return TITLE_FONT if size % TITLE == 0 else TEXT_FONT


static func apply(control: Control, size: int) -> void:
	control.add_theme_font_override("font", of(size))
	control.add_theme_font_size_override("font_size", size)
