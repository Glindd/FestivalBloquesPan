extends TextureRect

## La tapa de una tecla, armada al ancho que le toque.
##
## El juego trae un solo dibujo de tecla ancha, y estirarlo entero deja las esquinas y el
## borde deformados: apretado para una tecla corta, estirado para una larga. Acá se copian
## las dos puntas tal cual y se estira nada más que el centro, que es liso, así que el
## borde y las esquinas salen iguales a los de las teclas que sí traen dibujo propio, por
## corta o larga que quede.
##
## Se usa en la pista del cursor, en el cuento de entrada, en el menú y en el tutorial,
## para que una tecla se vea igual en todas las pantallas.

const DIBUJO: Texture2D = preload("res://assets/ui/hud/tecla_espacio.png")

## Cuánto del dibujo se copia tal cual en cada punta, en proporción al alto. Tiene que
## alcanzar para la esquina entera y el borde, pero no tanto como para comerse el centro
## de una tecla cuadrada.
const PUNTA: float = 0.34

# Las tapas ya armadas, por tamaño. Se arman una sola vez porque el tutorial redibuja sus
# teclas en cada paso y siempre pide los mismos anchos.
static var _guardadas: Dictionary = {}


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(_rehacer)
	_rehacer()


func _rehacer() -> void:
	var ancho: int = int(round(size.x))
	var alto: int = int(round(size.y))
	if ancho < 4 or alto < 4:
		return
	texture = armar(ancho, alto)


## La tapa al tamaño que se pida. La devuelve ya armada si alguien la pidió antes.
static func armar(ancho: int, alto: int) -> ImageTexture:
	var llave: String = "%dx%d" % [ancho, alto]
	if _guardadas.has(llave):
		return _guardadas[llave]
	var base: Image = DIBUJO.get_image()
	var ancho_base: int = int(round(float(alto) * float(base.get_width()) / float(base.get_height())))
	base.resize(ancho_base, alto, Image.INTERPOLATE_NEAREST)
	var punta: int = mini(int(round(float(alto) * PUNTA)), mini(ancho, ancho_base) / 2)
	var centro_base: int = ancho_base - punta * 2
	var centro: int = ancho - punta * 2
	var hecha: Image = Image.create_empty(ancho, alto, false, Image.FORMAT_RGBA8)
	for x: int in ancho:
		var de: int = x
		if x >= ancho - punta:
			de = ancho_base - (ancho - x)
		elif x >= punta and centro > 0 and centro_base > 0:
			de = punta + int(float(x - punta) / float(centro) * float(centro_base))
		de = clampi(de, 0, ancho_base - 1)
		for y: int in alto:
			hecha.set_pixel(x, y, base.get_pixel(de, y))
	var tapa: ImageTexture = ImageTexture.create_from_image(hecha)
	_guardadas[llave] = tapa
	return tapa
