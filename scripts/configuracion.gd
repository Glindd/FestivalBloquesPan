class_name Configuracion
extends Node

# Las preferencias de quien está jugando, guardadas en su propio computador. No tienen
# nada que ver con la partida ni viajan por la red: cada uno ajusta su volumen, su
# sensibilidad y si juega en pantalla completa, y eso no le cambia nada a los demás.
#
# Vive como autoload para que el menú de pausa y el gato lean lo mismo, y para que las
# preferencias ya estén puestas antes de que empiece la partida.

const RUTA: String = "user://configuracion.cfg"
const SECCION: String = "juego"

## Las capas de sonido que se pueden subir y bajar por separado, cada una con el canal de
## la mesa de mezcla al que manda. El orden es el que muestra el menú.
const CAPAS_DE_SONIDO: Dictionary[String, String] = {
	"general": "Master",
	"musica": "Music",
	"efectos": "SFX",
	"interfaz": "UI",
}

## Con cuánto volumen general arranca el juego la primera vez. A tope la panadería
## suena fuerte de más, y subirlo es más cómodo que descubrirlo a gritos.
const VOLUMEN_POR_DEFECTO: float = 0.5

## Las capas parten arriba del todo porque el equilibrio entre ellas ya viene dado por la
## mesa de mezcla del proyecto. Cada una se baja solo si a quien juega le molesta.
const VOLUMEN_DE_CAPA_POR_DEFECTO: float = 1.0

## Entre qué valores se mueve la sensibilidad del mouse. El número que usa el gato es
## chico, así que el menú muestra un porcentaje dentro de este rango y no el número.
const SENSIBILIDAD_MINIMA: float = 0.001
const SENSIBILIDAD_MAXIMA: float = 0.015

## En qué parte de ese rango arranca la sensibilidad la primera vez, de 0 a 1. Se
## escribe como fracción y no como número suelto para que siga siendo la misma marca
## del menú si algún día se corren los extremos.
const FRACCION_DE_SENSIBILIDAD_POR_DEFECTO: float = 0.75
const SENSIBILIDAD_POR_DEFECTO: float = SENSIBILIDAD_MINIMA \
		+ FRACCION_DE_SENSIBILIDAD_POR_DEFECTO * (SENSIBILIDAD_MAXIMA - SENSIBILIDAD_MINIMA)

static var instance: Configuracion

## Se emite cuando cambia cualquier preferencia, para que quien dependa de ellas se
## entere sin tener que preguntar en cada cuadro.
signal cambiada

## Cuánto está puesta cada capa, de 0 a 1, con las claves de CAPAS_DE_SONIDO.
var volumenes: Dictionary[String, float] = {
	"general": VOLUMEN_POR_DEFECTO,
	"musica": VOLUMEN_DE_CAPA_POR_DEFECTO,
	"efectos": VOLUMEN_DE_CAPA_POR_DEFECTO,
	"interfaz": VOLUMEN_DE_CAPA_POR_DEFECTO,
}
var sensibilidad_del_mouse: float = SENSIBILIDAD_POR_DEFECTO
var pantalla_completa: bool = false

# Lo que la mesa de mezcla del proyecto le dio a cada canal. Ese es el equilibrio entre
# capas que dejó armado el proyecto, y lo que elige quien juega se aplica encima y no en su
# lugar, para no deshacerlo.
var _volumen_base_db: Dictionary[String, float] = {}


func _ready() -> void:
	if instance == null:
		instance = self
	else:
		queue_free()
		return
	_cargar()
	_leer_la_mezcla_del_proyecto()
	_aplicar_volumen()
	# Al arrancar desde el editor la ventana no se toca. Las pruebas se corren con tres
	# ventanas repartidas en la pantalla, y una que se va a pantalla completa tapa a las
	# otras dos. El botón del menú de pausa la sigue cambiando en el momento, así que la
	# preferencia se puede probar igual.
	if not OS.has_feature("editor"):
		_aplicar_pantalla_completa()
	cambiada.emit()


## Qué tan lejos está la sensibilidad de su mínimo, de 0 a 1. Es lo que muestra el menú,
## porque el número de verdad no le dice nada a nadie.
func sensibilidad_en_fraccion() -> float:
	var ancho: float = SENSIBILIDAD_MAXIMA - SENSIBILIDAD_MINIMA
	if is_zero_approx(ancho):
		return 0.0
	return clampf((sensibilidad_del_mouse - SENSIBILIDAD_MINIMA) / ancho, 0.0, 1.0)


## Cuánto está puesta una capa, de 0 a 1.
func volumen_de(capa: String) -> float:
	return float(volumenes.get(capa, VOLUMEN_DE_CAPA_POR_DEFECTO))


func fijar_volumen_de(capa: String, nuevo: float) -> void:
	if not CAPAS_DE_SONIDO.has(capa):
		return
	volumenes[capa] = clampf(nuevo, 0.0, 1.0)
	_aplicar()
	_guardar()


func fijar_sensibilidad_en_fraccion(fraccion: float) -> void:
	var f: float = clampf(fraccion, 0.0, 1.0)
	sensibilidad_del_mouse = SENSIBILIDAD_MINIMA + f * (SENSIBILIDAD_MAXIMA - SENSIBILIDAD_MINIMA)
	_aplicar()
	_guardar()


func fijar_pantalla_completa(activada: bool) -> void:
	pantalla_completa = activada
	_aplicar()
	_guardar()


func _aplicar() -> void:
	_aplicar_volumen()
	_aplicar_pantalla_completa()
	cambiada.emit()


# El equilibrio del proyecto se lee una sola vez y antes de tocar nada, porque después de
# aplicar una preferencia el canal ya no muestra el valor con el que venía.
func _leer_la_mezcla_del_proyecto() -> void:
	for capa: String in CAPAS_DE_SONIDO:
		var canal: int = AudioServer.get_bus_index(CAPAS_DE_SONIDO[capa])
		if canal >= 0:
			_volumen_base_db[capa] = AudioServer.get_bus_volume_db(canal)


func _aplicar_volumen() -> void:
	for capa: String in CAPAS_DE_SONIDO:
		var canal: int = AudioServer.get_bus_index(CAPAS_DE_SONIDO[capa])
		if canal < 0:
			continue
		var puesto: float = volumen_de(capa)
		AudioServer.set_bus_mute(canal, is_zero_approx(puesto))
		var base: float = float(_volumen_base_db.get(capa, 0.0))
		AudioServer.set_bus_volume_db(canal, base + linear_to_db(maxf(puesto, 0.0001)))


# En headless no hay ventana que cambiar, y pedirlo igual llena la consola de avisos.
func _aplicar_pantalla_completa() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var modo: int = DisplayServer.WINDOW_MODE_FULLSCREEN if pantalla_completa else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != modo:
		DisplayServer.window_set_mode(modo)


func _cargar() -> void:
	var archivo: ConfigFile = ConfigFile.new()
	if archivo.load(RUTA) != OK:
		return
	for capa: String in CAPAS_DE_SONIDO:
		volumenes[capa] = clampf(float(archivo.get_value(SECCION, "volumen_" + capa, volumenes[capa])), 0.0, 1.0)
	sensibilidad_del_mouse = clampf(
		float(archivo.get_value(SECCION, "sensibilidad", SENSIBILIDAD_POR_DEFECTO)),
		SENSIBILIDAD_MINIMA, SENSIBILIDAD_MAXIMA)
	pantalla_completa = bool(archivo.get_value(SECCION, "pantalla_completa", false))


func _guardar() -> void:
	var archivo: ConfigFile = ConfigFile.new()
	for capa: String in CAPAS_DE_SONIDO:
		archivo.set_value(SECCION, "volumen_" + capa, volumenes[capa])
	archivo.set_value(SECCION, "sensibilidad", sensibilidad_del_mouse)
	archivo.set_value(SECCION, "pantalla_completa", pantalla_completa)
	archivo.save(RUTA)
