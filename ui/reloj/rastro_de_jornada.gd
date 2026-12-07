class_name RastroDeJornada
extends Control

# El rastro que va dejando la manecilla sobre la cara del reloj. Es una banda que parte
# arriba, en las doce, y se va cerrando en el sentido de los punteros hasta dar la vuelta
# entera justo cuando se acaba el día.
#
# Se dibuja a mano en vez de traer una imagen aparte porque el reloj se muestra a dos
# tamaños distintos, en el HUD y dentro de los paneles, y así la banda sale siempre del
# mismo grosor y en el mismo sitio sin tener que preparar dos dibujos.

## Dónde queda el centro de la cara dentro del dibujo del reloj. La caja y las patitas
## lo corren un poco hacia arriba respecto del centro de la imagen.
const CENTRO_DE_LA_CARA: Vector2 = Vector2(0.4994, 0.4955)

## Cuánto mide el radio de la cara, medido sobre el ancho del dibujo.
const RADIO_DE_LA_CARA: float = 0.3862

## Dónde empieza y dónde termina la banda, en partes del radio de la cara. Queda por
## dentro de las marcas del borde y bien lejos del centro, para que la manecilla y su
## tapa se sigan viendo enteras.
const BORDE_INTERIOR: float = 0.66
const BORDE_EXTERIOR: float = 0.88

## En cuántos tramos se parte la vuelta completa. Alcanza para que el borde se vea
## redondo y no poligonal.
const TRAMOS_DE_LA_VUELTA: int = 128

## El color del rastro durante la mayor parte del día y el que toma cuando ya queda poco.
const COLOR_TEMPRANO: Color = Color(0.890, 0.631, 0.227, 0.75)
const COLOR_TARDE: Color = Color(0.769, 0.357, 0.235, 0.9)

## Desde qué parte del día el rastro empieza a tomar el color de apuro.
const CUANDO_APURA: float = 0.75

# Qué parte del día va corrida, entre cero y uno.
var _avance: float = 0.0


## Mueve el rastro hasta donde va el día. Lo llama el reloj cada vez que le cambia el
## tiempo que queda.
func mostrar_avance(avance: float) -> void:
	var nuevo: float = clampf(avance, 0.0, 1.0)
	if is_equal_approx(nuevo, _avance):
		return
	_avance = nuevo
	queue_redraw()


func _draw() -> void:
	if _avance <= 0.0:
		return
	var radio_de_la_cara: float = size.x * RADIO_DE_LA_CARA
	var centro: Vector2 = Vector2(size.x * CENTRO_DE_LA_CARA.x, size.y * CENTRO_DE_LA_CARA.y)
	var radio: float = radio_de_la_cara * (BORDE_INTERIOR + BORDE_EXTERIOR) * 0.5
	var grosor: float = radio_de_la_cara * (BORDE_EXTERIOR - BORDE_INTERIOR)
	# La manecilla apunta a las doce con rotación cero, así que la banda también arranca
	# ahí. En pantalla el eje vertical crece hacia abajo, por eso sumar ángulo gira en el
	# sentido de los punteros.
	var desde: float = -PI * 0.5
	var hasta: float = desde + TAU * _avance
	var tramos: int = maxi(int(ceilf(TRAMOS_DE_LA_VUELTA * _avance)), 2)
	draw_arc(centro, radio, desde, hasta, tramos, _color_de_ahora(), grosor, true)


# El rastro parte en el ámbar del resto de la interfaz y se va yendo al terracota cuando
# ya queda poco día, para que el apuro se note sin tener que leer los números.
func _color_de_ahora() -> Color:
	if _avance <= CUANDO_APURA:
		return COLOR_TEMPRANO
	var cuanto: float = (_avance - CUANDO_APURA) / (1.0 - CUANDO_APURA)
	return COLOR_TEMPRANO.lerp(COLOR_TARDE, cuanto)
