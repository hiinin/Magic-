class_name UiIcons
extends RefCounted
## Ícones das habilidades e molduras da barra. São imagens de art/icones, pintadas por
## tools/icones/pintar.mjs no dobro do tamanho em que aparecem, para ficarem nítidas em
## telas maiores. A versão cinza (recarga) é tirada da colorida na primeira vez.
##
## Um ícone novo é um desenho em tools/icones/icones.mjs com o id da habilidade.

const FOLDER := "res://art/icones/"
## Tamanhos na tela de 1920x1080.
const SIZE := 96.0
const FRAME := Vector2(144, 168)
## Onde o ícone entra na moldura.
const ICON_AT := Vector2(24, 48)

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


static func _picture(path: String, grey: bool, light: float) -> Texture2D:
	if not _kept.has(path):
		_kept[path] = load(path)
	if not grey:
		return _kept[path]
	var key := path + "/cinza"
	if not _kept.has(key):
		var img: Image = _kept[path].get_image()
		img.clear_mipmaps()
		img.adjust_bcs(light, 1.0, 0.0)
		img.generate_mipmaps()
		_kept[key] = ImageTexture.create_from_image(img)
	return _kept[key]
