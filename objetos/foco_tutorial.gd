class_name FocoTutorial
extends Node3D

# La marca que el tutorial le pone al mueble del paso: una luz que late, una flecha
# flotando encima y una marca en el piso debajo.
#
# El proyecto dibuja en Compatibility, donde no hay resplandor de pantalla, así que el
# brillo va en la emisión del propio material y la luz de al lado lo acompaña derramándose
# sobre el mueble y el piso. Es lo mismo que hace el abrigo colgado del perchero.
#
# El mueble alumbrado queda igual que estaba: el tinte se pone como capa encima del
# material que ya trae, se guarda lo que había y se devuelve al apagarse. Un mueble que
# pasó por el foco tiene que verse igual que uno que no.

## Cuánto tarda una vuelta del latido. Más rápido que el del perchero, porque este no es
## decorado: está pidiendo que vayan para allá.
const SEGUNDOS_DEL_LATIDO: float = 1.4

## Entre qué valores se mueve el brillo del tinte y el de la luz.
const EMISION_MINIMA: float = 0.25
const EMISION_MAXIMA: float = 0.85
const LUZ_MINIMA: float = 0.6
const LUZ_MAXIMA: float = 1.8

## Hasta dónde llega la luz. Alcanza para despegar el mueble del resto de la pieza sin
## alumbrar la panadería entera.
const ALCANCE_DE_LA_LUZ: float = 3.2

## El tono del foco. Es el mismo ámbar del abrigo, para que alumbrado y abrigo se lean
## como la misma señal de "acá".
const COLOR_DEL_FOCO: Color = Color(0.988, 0.741, 0.263)

## Cuánta tela del mueble tiñe la capa de encima. Bajo a propósito: tiene que notarse que
## brilla sin tapar lo que el mueble es.
const OPACIDAD_DEL_TINTE: float = 0.28

## Cuánto flota la flecha sobre lo más alto del mueble, y cuánto cabecea. Va alta para no
## caerle encima a los carteles con el nombre que varios muebles llevan colgados.
const ALTO_DE_LA_FLECHA: float = 0.8
const VUELO_DE_LA_FLECHA: float = 0.07

## De cuántos pixeles por lado es el círculo que va en el piso. Chico a propósito: tirado
## en el suelo cada pixel queda de unos cinco centímetros, que es el grano con el que está
## hecho el resto de la panadería.
const LADO_DEL_CIRCULO: int = 32

## Qué parte del radio ocupa el borde, y cuánto se alcanza a ver el relleno de adentro.
const GROSOR_DEL_BORDE: float = 0.22
const OPACIDAD_DEL_RELLENO: float = 0.2

## Entre qué valores late el círculo del piso.
const CIRCULO_MINIMO: float = 0.45
const CIRCULO_MAXIMO: float = 1.0

# El mueble alumbrado y las mallas que se le tiñeron, con el material que traían puesto
# antes para poder devolvérselo tal cual.
var _objetivo: Node3D = null
var _tenidas: Array[MeshInstance3D] = []
var _lo_que_tenian: Array[Material] = []

# El material del tinte. Es uno solo para todas las mallas del mueble, así el latido las
# mueve a todas juntas.
var _pintura: StandardMaterial3D = null

# Cuánto lleva corriendo el latido. No se reinicia: solo sirve para sacar el seno.
var _fase: float = 0.0

@onready var resplandor: OmniLight3D = $Resplandor
@onready var flecha: Sprite3D = $Flecha
@onready var marca: Sprite3D = $Marca


func _ready() -> void:
	_pintura = StandardMaterial3D.new()
	_pintura.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_pintura.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_pintura.albedo_color = Color(COLOR_DEL_FOCO, OPACIDAD_DEL_TINTE)
	_pintura.emission_enabled = true
	_pintura.emission = COLOR_DEL_FOCO
	_pintura.emission_energy_multiplier = EMISION_MINIMA
	resplandor.light_color = COLOR_DEL_FOCO
	resplandor.omni_range = ALCANCE_DE_LA_LUZ
	flecha.modulate = COLOR_DEL_FOCO
	marca.texture = _dibujar_el_circulo()
	marca.modulate = COLOR_DEL_FOCO
	apagar()


## Alumbra ese mueble. Pasando null se apaga, que es lo que hace el tutorial en los pasos
## de puro leer.
func alumbrar(objetivo: Node3D) -> void:
	if objetivo == _objetivo:
		return
	apagar()
	if objetivo == null or not is_instance_valid(objetivo):
		return
	_objetivo = objetivo
	_tenir_el_mueble()
	_acomodarse()
	visible = true


## Deja el mueble como estaba y se esconde.
func apagar() -> void:
	_destenir_el_mueble()
	_objetivo = null
	visible = false


## Si está alumbrando algo. Lo pregunta la aguja de la pantalla, que sin mueble marcado
## no tiene a dónde apuntar.
func alumbrando() -> bool:
	return _objetivo != null and is_instance_valid(_objetivo)


## El punto que está marcando, que es donde flota la flecha. La aguja apunta ahí mismo,
## para que las dos señales hablen del mismo lugar y no de dos alturas distintas.
func punto_que_marca() -> Vector3:
	return flecha.global_position


func _process(delta: float) -> void:
	if _objetivo == null:
		return
	if not is_instance_valid(_objetivo):
		apagar()
		return
	_fase += delta
	var paso: float = sin(_fase * TAU / SEGUNDOS_DEL_LATIDO) * 0.5 + 0.5
	if _pintura:
		_pintura.emission_energy_multiplier = lerpf(EMISION_MINIMA, EMISION_MAXIMA, paso)
	resplandor.light_energy = lerpf(LUZ_MINIMA, LUZ_MAXIMA, paso)
	flecha.position.y = _alto_de_la_flecha() + sin(_fase * TAU / SEGUNDOS_DEL_LATIDO) * VUELO_DE_LA_FLECHA
	marca.modulate.a = lerpf(CIRCULO_MINIMO, CIRCULO_MAXIMO, paso)
	# El mostrador del tutorial es el que tiene al cliente, y el cliente aparece y se va,
	# así que el foco se vuelve a colocar en vez de quedarse donde estaba al prenderse.
	_acomodarse()


# El círculo del piso, pixel a pixel: un borde grueso y un relleno tenue adentro. Se dibuja
# en blanco y el color se lo pone el modulate, que es el mismo que late.
#
# Va acá y no en un archivo porque es un anillo de un color plano, y así sale del mismo
# tono que el resto del foco sin tener que mantener una imagen aparte en el kit.
func _dibujar_el_circulo() -> ImageTexture:
	var imagen: Image = Image.create_empty(LADO_DEL_CIRCULO, LADO_DEL_CIRCULO, true, Image.FORMAT_RGBA8)
	imagen.fill(Color(1.0, 1.0, 1.0, 0.0))
	var centro: float = LADO_DEL_CIRCULO * 0.5 - 0.5
	var radio: float = LADO_DEL_CIRCULO * 0.5
	for y: int in LADO_DEL_CIRCULO:
		for x: int in LADO_DEL_CIRCULO:
			var cuanto: float = Vector2(x - centro, y - centro).length() / radio
			if cuanto > 1.0:
				continue
			var opacidad: float = OPACIDAD_DEL_RELLENO
			if cuanto > 1.0 - GROSOR_DEL_BORDE:
				opacidad = 1.0
			imagen.set_pixel(x, y, Color(1.0, 1.0, 1.0, opacidad))
	imagen.generate_mipmaps()
	return ImageTexture.create_from_image(imagen)


# Se para en el mueble, con la luz al medio, la flecha arriba y la marca en el piso.
func _acomodarse() -> void:
	var caja: AABB = _caja_de(_objetivo)
	if caja.size.is_zero_approx():
		global_position = _objetivo.global_position
		return
	var centro: Vector3 = caja.get_center()
	global_position = Vector3(centro.x, caja.position.y, centro.z)
	resplandor.position.y = caja.size.y * 0.5
	flecha.position.y = _alto_de_la_flecha()


func _alto_de_la_flecha() -> float:
	var caja: AABB = _caja_de(_objetivo)
	return caja.size.y + ALTO_DE_LA_FLECHA


# La caja que ocupa el mueble, en coordenadas del mundo. Se juntan solo las mallas que se
# dibujan: los carteles flotantes y los marcadores quedan fuera, porque estiran la caja
# hacia arriba y dejarían la flecha colgada en el aire.
func _caja_de(nodo: Node) -> AABB:
	var caja: AABB = AABB()
	var primera: bool = true
	for malla: MeshInstance3D in _mallas_de(nodo):
		var suya: AABB = malla.global_transform * malla.get_aabb()
		if primera:
			caja = suya
			primera = false
		else:
			caja = caja.merge(suya)
	return caja


func _mallas_de(nodo: Node) -> Array[MeshInstance3D]:
	var encontradas: Array[MeshInstance3D] = []
	var malla: MeshInstance3D = nodo as MeshInstance3D
	if malla and malla.visible and malla.mesh != null:
		encontradas.push_back(malla)
	for hijo: Node in nodo.get_children():
		encontradas.append_array(_mallas_de(hijo))
	return encontradas


# El tinte va como capa encima del material que el mueble ya trae, así que la textura y el
# color siguen siendo los suyos y encima se le suma el brillo.
func _tenir_el_mueble() -> void:
	for malla: MeshInstance3D in _mallas_de(_objetivo):
		_tenidas.push_back(malla)
		_lo_que_tenian.push_back(malla.material_overlay)
		malla.material_overlay = _pintura


func _destenir_el_mueble() -> void:
	for i: int in range(_tenidas.size()):
		var malla: MeshInstance3D = _tenidas[i]
		if is_instance_valid(malla):
			malla.material_overlay = _lo_que_tenian[i]
	_tenidas.clear()
	_lo_que_tenian.clear()
