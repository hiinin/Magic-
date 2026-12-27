class_name UiIcons
extends RefCounted
## Ícones das habilidades e peças da barra (molduras, números, retrato, vida e mana): pixel art de
## art/icones, desenhada por tools/icones/pintar.mjs e mostrada 3 vezes maior. A versão cinza
## (recarga) é tirada da colorida na primeira vez.
##
## Um ícone novo é um desenho em tools/icones/icones.mjs com o id da habilidade.

const FOLDER := "res://art/icones/"
## Tamanhos na tela de 1920x1080.
const SIZE := 96.0
const FRAME := Vector2(144, 144)
## Onde o ícone entra na moldura.
const ICON_AT := Vector2(24, 24)
## Moldura do retrato, e o lugar do mago nela.
const PORTRAIT := Vector2(168, 159)
const FACE := Vector2(138, 129)
const FACE_AT := Vector2(15, 15)
## Moldura da barra de vida e de mana, e o lugar do líquido nela.
const BAR := Vector2(600, 36)
const LIQUID := Vector2(522, 18)
const LIQUID_AT := Vector2(39, 9)
## Um número da recarga na tira de dez, em pixels da arte, e quantas vezes ele é aumentado.
const DIGIT := Vector2(9, 13)
const PIXEL := 3.0

## caminho (com "/cinza" na versão apagada) -> imagem. Guardadas porque a barra desenha
## só com a referência: sem ninguém segurando, a imagem some antes de aparecer.
static var _kept := {}


static func has_icon(id: StringName) -> bool:
	return ResourceLoader.exists(FOLDER + id + ".png")


## Ícone de uma habilidade ou ataque.
static func icon(id: StringName, grey := false) -> Texture2D:
	return _picture(FOLDER + id + ".png", grey, 0.62)


## Moldura do tema do elemento; &"" = vazia.
static func frame(theme: StringName, grey := false) -> Texture2D:
	var empty := theme == &""
	return _picture(FOLDER + "moldura_" + ("vazia" if empty else String(theme)) + ".png", grey and not empty, 0.55)


static func portrait(theme: StringName) -> Texture2D:
	return _picture(FOLDER + "retrato_" + theme + ".png")


static func bar(theme: StringName) -> Texture2D:
	return _picture(FOLDER + "barra_" + theme + ".png")


## O que enche a barra: &"vida" ou &"mana".
static func liquid(what: StringName) -> Texture2D:
	return _picture(FOLDER + "liquido_" + what + ".png")


## A tira com os números de 0 a 9.
static func digits() -> Texture2D:
	return _picture(FOLDER + "numeros.png")


static func _picture(path: String, grey := false, light := 1.0) -> Texture2D:
	if not _kept.has(path):
		_kept[path] = load(path)
	if not grey:
		return _kept[path]
	var key := path + "/cinza"
	if not _kept.has(key):
		var img: Image = _kept[path].get_image()
		img.adjust_bcs(light, 1.0, 0.0)
		_kept[key] = ImageTexture.create_from_image(img)
	return _kept[key]
