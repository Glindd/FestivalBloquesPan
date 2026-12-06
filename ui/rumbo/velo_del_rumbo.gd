class_name VeloDelRumbo
extends Control

# Lo que ve el gato que va abajo en la torre: casi nada.
#
# Antes su ceguera se hacía aplastándole el campo de visión a un grado, que es una lente
# rota más que una ceguera. Ahora ve con una cámara normal y lo que no deja ver es este
# velo, que alrededor de cada pin del de arriba dibuja solo el contorno de lo que hay,
# en amarillo y en un radio chico. El de abajo no llega a ver la cocina: le adivina la
# forma, y con eso le basta para esquivar.
#
# Todo lo de acá es de mirar. Los pines los crea y los borra el mundo, el aguante lo lleva
# el gato, y acá solo se proyectan a la pantalla y se pintan.

## Cuántos círculos sabe alumbrar el shader. Tiene que calzar con el tamaño de sus
## arreglos, y no quedar por debajo de los pines que cada guía puede tener vivos: si fuera
## menor, habría pines puestos que no alumbran nada.
const CIRCULOS: int = 4

## Cómo se dibuja la cocina mientras el velo está puesto. En este modo Godot pinta solo lo
## que aporta la luz y deja fuera el color y las texturas, así que todo queda de un gris
## parejo. El velo lo necesita porque su detector de contornos marca los saltos de brillo,
## y la trama del pasto o la etiqueta de un frasco saltan tanto como el canto de un mueble:
## con las texturas puestas la ventana se llenaba de rayas sueltas en vez de siluetas.
##
## Es un ajuste de la ventana de esta máquina. Cada jugador dibuja su propia copia de la
## cocina, así que al de arriba le sigue llegando con todos sus colores.
const DIBUJO_SIN_TEXTURAS: int = Viewport.DEBUG_DRAW_LIGHTING

## Cuánto dura el aviso de choque en pantalla. El remezón de la imagen no se hace acá
## sino en la cámara del gato: mover el velo dejaría los bordes de la pantalla destapados,
## y sacudiendo la cámara se mueve lo que se ve en los círculos, que es lo que importa.
const SEGUNDOS_DEL_GOLPE: float = 0.35

@onready var velo: ColorRect = %Velo
@onready var aguja: TextureRect = %Aguja
@onready var aviso_de_choque: TextureRect = %AvisoDeChoque

var _jugador: Player
var _material: ShaderMaterial
var _golpe: float = 0.0
var _sin_texturas: bool = false


func _ready() -> void:
	hide()
	set_process(false)
	_material = velo.material as ShaderMaterial
	aviso_de_choque.modulate.a = 0.0


# El modo de dibujo es de la ventana y no del velo, así que sobrevive a la partida. Si el
# jugador se sale de la cocina con la torre armada, hay que devolverlo antes de irse o el
# menú queda dibujado plano.
func _exit_tree() -> void:
	_dibujar_sin_texturas(false)


## Lo llama el HUD con el gato de esta máquina. Sin gato no hay a quién cegar.
func seguir(jugador: Player) -> void:
	_jugador = jugador
	set_process(jugador != null)
	if jugador == null:
		_apagarse()
		return
	if not jugador.se_choco.is_connected(acusar_el_golpe):
		jugador.se_choco.connect(acusar_el_golpe)


func _process(delta: float) -> void:
	if not is_instance_valid(_jugador):
		_apagarse()
		return
	# Con un panel abierto el velo se quita del medio. Si no, taparía la tienda, el árbol
	# o el menú de pausa, que se dibujan por encima de él.
	if not _jugador.esta_cargando() or _jugador.input_synchronizer.interfaz_abierta:
		_apagarse()
		return
	show()
	_dibujar_sin_texturas(true)
	_pintar_los_circulos()
	_apuntar_la_aguja()
	_desvanecer_el_golpe(delta)


## Lo llama el gato cuando la torre choca con algo.
func acusar_el_golpe() -> void:
	_golpe = 1.0


# Deja la pantalla como estaba: sin velo y con la cocina pintada de vuelta. Se llama
# también cuando el gato se queda sin dueño, para no dejar la cocina plana para siempre si
# la torre se deshace en un momento raro.
func _apagarse() -> void:
	hide()
	_dibujar_sin_texturas(false)


func _dibujar_sin_texturas(plano: bool) -> void:
	if _sin_texturas == plano:
		return
	var ventana: Viewport = get_viewport()
	if ventana == null:
		return
	_sin_texturas = plano
	ventana.debug_draw = DIBUJO_SIN_TEXTURAS if plano else Viewport.DEBUG_DRAW_DISABLED


# ---- el velo ----

func _pintar_los_circulos() -> void:
	var camara: Camera3D = get_viewport().get_camera_3d()
	if camara == null or _material == null:
		return
	var tamano: Vector2 = get_viewport_rect().size
	if tamano.y <= 0.0:
		return

	var centros: PackedVector2Array = PackedVector2Array()
	var radios: PackedFloat32Array = PackedFloat32Array()
	var fuerzas: PackedFloat32Array = PackedFloat32Array()
	centros.resize(CIRCULOS)
	radios.resize(CIRCULOS)
	fuerzas.resize(CIRCULOS)

	var puestos: int = 0
	for pin: PinRumbo in _pines():
		if puestos >= CIRCULOS:
			break
		# Un pin que quedó detrás de la cámara se proyecta al revés, así que se salta.
		if camara.is_position_behind(pin.global_position):
			continue
		var centro: Vector2 = camara.unproject_position(pin.global_position)
		# El radio se mide proyectando un punto corrido hacia el costado de la cámara. Así
		# el círculo se achica con la distancia igual que lo haría una esfera de verdad,
		# en vez de quedar siempre del mismo porte en pantalla.
		var al_lado: Vector3 = pin.global_position + camara.global_basis.x * PinRumbo.RADIO_QUE_ALUMBRA
		var radio: float = centro.distance_to(camara.unproject_position(al_lado))
		centros[puestos] = centro / tamano
		radios[puestos] = radio / tamano.y
		fuerzas[puestos] = pin.fuerza()
		puestos += 1

	_material.set_shader_parameter("cuantos", puestos)
	_material.set_shader_parameter("centros", centros)
	_material.set_shader_parameter("radios", radios)
	_material.set_shader_parameter("fuerzas", fuerzas)
	_material.set_shader_parameter("proporcion", tamano.x / tamano.y)


# Solo los pines del propio guía. Con cuatro jugadores hay dos torres a la vez, y el de
# abajo tiene que seguir a quien lleva encima, no al guía de la otra.
func _pines() -> Array[PinRumbo]:
	var suyos: Array[PinRumbo] = []
	if not is_instance_valid(_jugador.gato_jinete):
		return suyos
	var guia: int = _jugador.gato_jinete.get_multiplayer_authority()
	for nodo: Node in get_tree().get_nodes_in_group("pines"):
		var pin: PinRumbo = nodo as PinRumbo
		if pin and pin.de_quien == guia:
			suyos.push_back(pin)
	return suyos


# ---- la aguja ----

# Señala el pin más cercano. Sirve sobre todo cuando el pin quedó fuera de pantalla o a la
# espalda, que es justo cuando el de abajo está más perdido.
func _apuntar_la_aguja() -> void:
	var cerca: PinRumbo = null
	var menor: float = INF
	for pin: PinRumbo in _pines():
		var cuanto: float = _jugador.global_position.distance_squared_to(pin.global_position)
		if cuanto < menor:
			menor = cuanto
			cerca = pin
	aguja.visible = cerca != null
	if cerca == null:
		return
	# El ángulo se mide en los ejes del modelo, que son los mismos con los que camina, así
	# que arriba en la pantalla es hacia adelante de verdad.
	var hacia: Vector3 = cerca.global_position - _jugador.global_position
	var local: Vector3 = _jugador.model.global_basis.inverse() * hacia
	aguja.rotation = atan2(local.x, -local.z)


# ---- el golpe ----

func _desvanecer_el_golpe(delta: float) -> void:
	if _golpe <= 0.0:
		if aviso_de_choque.modulate.a > 0.0:
			aviso_de_choque.modulate.a = 0.0
		return
	_golpe = maxf(_golpe - delta / SEGUNDOS_DEL_GOLPE, 0.0)
	aviso_de_choque.modulate.a = _golpe
