class_name CamaraDeMiron
extends Camera3D

## La cámara con la que mira el jugador que queda fuera de la torre.
##
## Mirando por los ojos del gato de arriba no se entiende nada de lo que el paso enseña:
## no se ve la torre, ni cómo se arma, ni quién carga a quién. Esta da vueltas alrededor
## de los dos, siempre apuntándoles, y el que mira la maneja con el teclado.
##
## Lo difícil no es seguirlos sino no quedar tapada. La panadería es chica y tiene techo,
## y ese techo es nada más dibujo: no tiene con qué frenar a una cámara ni a un rayo, así
## que una cámara que se sale queda mirando el techo por fuera y no ve nada. Por eso esta
## se queda siempre dentro del cuarto, y antes de ponerse en un lugar comprueba que desde
## ahí se vea a los dos gatos.

## El cuarto donde puede estar, sacado de las piezas de la panadería. El piso da el largo
## y el ancho, y el cielo raso el alto.
const PISO_DE_LA_PANADERIA: String = "PisoPanaderia"
const CIELO_RASO: String = "CieloRaso"

## Lo que se mete para adentro de esas paredes y de ese cielo raso, para no quedar pegada.
const MARGEN_DEL_CUARTO: float = 0.4

## A qué altura de los gatos se apunta. Al medio, no a los pies, para que la torre entera
## quede en el cuadro.
const ALTURA_DEL_BLANCO: float = 1.25

## Lo cerca y lo lejos que la puede poner el jugador, y con cuánto empieza. Más lejos no
## se puede: la panadería mide menos de nueve metros de lado a lado.
const DISTANCIA_MINIMA: float = 2.8
const DISTANCIA_MAXIMA: float = 6.5
const DISTANCIA_INICIAL: float = 4.6

## Lo alto y lo bajo que la puede poner, contado desde el punto al que apunta. El techo
## está a tres metros, así que de aire para subir hay poco.
const ALTO_MINIMO: float = 0.3
const ALTO_MAXIMO: float = 1.2
const ALTO_INICIAL: float = 0.6

## Lo que se mueve la cámara con cada tecla, por segundo, y con cada vuelta de la rueda.
const VUELTA_POR_SEGUNDO: float = 1.8
const ACERCA_POR_SEGUNDO: float = 2.6
const SUBE_POR_SEGUNDO: float = 1.1
const PASO_DE_LA_RUEDA: float = 0.4

## Qué tan rápido persigue. Bajo a propósito: la cámara llega un poco después, que es lo
## que la hace tranquila de mirar en vez de pegarse a cada paso del gato.
const SUAVIDAD: float = 6.0

## Si desde donde pidió el jugador los gatos quedan tapados, se prueban estos giros a los
## lados antes de rendirse, en grados, y estas partes de la distancia pedida. Primero se
## prueba el lugar pedido tal cual, que es el 0 de la primera lista.
const DESVIOS: Array[float] = [0.0, 25.0, -25.0, 50.0, -50.0, 80.0, -80.0, 120.0, -120.0,
		160.0, -160.0, 180.0]
const ACERCAMIENTOS: Array[float] = [1.0, 0.8, 0.62, 0.45]

## Lo más cerca que se puede poner cuando no queda otra. Es menos que lo que puede pedir
## el jugador a propósito: la panadería está partida por dentro por la medianera, y en el
## lado angosto no hay dos metros ochenta en ninguna dirección. Una torre mide poco más de
## dos metros, así que desde acá todavía se ve entera.
const DISTANCIA_APRETADA: float = 1.9

## Lo que vale cada cosa al elegir entre un lugar y otro. Ver a los dos gatos manda por
## sobre todo lo demás, y no tener nada en medio manda por sobre la distancia.
const PUNTOS_POR_VER_A_LOS_DOS: float = 200.0
const PUNTOS_POR_NO_TENER_NADA_EN_MEDIO: float = 100.0
const PUNTOS_POR_METRO: float = 2.0
const PUNTOS_QUE_CUESTA_CADA_GRADO: float = 0.1

## A qué altura del gato se mira para saber si se le ve. Al cuerpo, no a los pies, que los
## tapa cualquier mueble.
const ALTURA_DEL_PECHO: float = 0.9

var _carga: Player = null
var _montado: Player = null

# Lo que maneja el jugador: hacia dónde da la vuelta, cuán lejos y cuán alto.
var _vuelta: float = 0.0
var _lejos: float = DISTANCIA_INICIAL
var _alto: float = ALTO_INICIAL

# Si ya se puso alguna vez. La primera vez se planta de una en su lugar: llegando
# suavemente desde el origen del mundo se vería un viaje que no viene al caso.
var _ya_esta_puesta: bool = false

# El cuarto, medido una sola vez. Vacío mientras no se haya podido medir.
var _cuarto: AABB = AABB()
var _ya_medi: bool = false


func _ready() -> void:
	# Sin esto, la pared que queda cerca al acercarse se ve por dentro.
	near = 0.05
	set_process(false)
	set_process_unhandled_input(false)


## Empieza a mirar a esos dos. El primero es el que carga, que es el que camina, y de él
## sale hacia dónde se pone la cámara al principio.
func mirar(carga: Player, montado: Player) -> void:
	_carga = carga
	_montado = montado
	_ya_esta_puesta = false
	_lejos = DISTANCIA_INICIAL
	_alto = ALTO_INICIAL
	var sirven: bool = _sirven_los_dos()
	if sirven:
		_vuelta = carga.global_rotation.y
	set_process(sirven)
	set_process_unhandled_input(sirven)
	current = sirven


## Deja de mirar y devuelve la cámara, sin sacar el nodo: el mismo jugador puede volver a
## quedar fuera de otra torre más adelante.
func soltar() -> void:
	set_process(false)
	set_process_unhandled_input(false)
	current = false
	_carga = null
	_montado = null


func _process(delta: float) -> void:
	if not _sirven_los_dos():
		soltar()
		return
	_manejar(delta)
	var centro: Vector3 = (_carga.global_position + _montado.global_position) * 0.5
	centro.y += ALTURA_DEL_BLANCO
	var donde: Vector3 = _donde_ponerse(centro)
	if _ya_esta_puesta:
		donde = _dentro_del_cuarto(global_position.lerp(donde, minf(delta * SUAVIDAD, 1.0)))
	else:
		_ya_esta_puesta = true
	global_position = _sin_quedar_encima(centro, donde)
	# Puesta justo encima del blanco no hay a dónde mirar, y look_at reclama.
	if global_position.distance_to(centro) > 0.1:
		look_at(centro, Vector3.UP)


func _unhandled_input(event: InputEvent) -> void:
	var boton: InputEventMouseButton = event as InputEventMouseButton
	if boton == null or not boton.pressed:
		return
	if boton.button_index == MOUSE_BUTTON_WHEEL_UP:
		_lejos = clampf(_lejos - PASO_DE_LA_RUEDA, DISTANCIA_MINIMA, DISTANCIA_MAXIMA)
	elif boton.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		_lejos = clampf(_lejos + PASO_DE_LA_RUEDA, DISTANCIA_MINIMA, DISTANCIA_MAXIMA)


# Lo que aprieta el que mira. Son las mismas teclas con las que se camina, que al que está
# mirando no le sirven para otra cosa: su gato no se mueve mientras le toca mirar.
func _manejar(delta: float) -> void:
	_vuelta += Input.get_axis("move_left", "move_right") * VUELTA_POR_SEGUNDO * delta
	var acerca: float = Input.get_axis("move_backward", "move_forward")
	_lejos = clampf(_lejos - acerca * ACERCA_POR_SEGUNDO * delta, DISTANCIA_MINIMA, DISTANCIA_MAXIMA)
	var sube: float = 0.0
	if Input.is_action_pressed("jump"):
		sube += 1.0
	if Input.is_action_pressed("correr"):
		sube -= 1.0
	_alto = clampf(_alto + sube * SUBE_POR_SEGUNDO * delta, ALTO_MINIMO, ALTO_MAXIMO)


# El mejor lugar para ponerse. Casi siempre es el que pidió el jugador, y ese se prueba
# primero y corta ahí. Cuando desde ahí hay algo tapando, se puntean los lugares de al
# lado y más cerca, y se usa el mejor: primero el que deja ver a los dos gatos, después el
# que no tiene nada en medio, después el más lejos, y entre dos parecidos el que menos se
# mueve de donde el jugador dejó la cámara.
#
# Puntear en vez de quedarse con el primero que sirva evita lo peor, que es terminar
# pegado a una pared a un metro de los gatos y con la pantalla llena de pared.
func _donde_ponerse(centro: Vector3) -> Vector3:
	var pedido: Vector3 = _punto(centro, 0.0, _lejos)
	if _cabe_en_el_cuarto(pedido) and _ve_a_los_dos(pedido) and _sin_nada_en_medio(centro, pedido):
		return pedido
	var mejor: Vector3 = _dentro_del_cuarto(pedido)
	var mejor_puntaje: float = -1.0
	for desvio: float in DESVIOS:
		for parte: float in ACERCAMIENTOS:
			var punto: Vector3 = _punto(centro, deg_to_rad(desvio),
					maxf(_lejos * parte, DISTANCIA_APRETADA))
			if not _cabe_en_el_cuarto(punto):
				continue
			var puntaje: float = 0.0
			if _ve_a_los_dos(punto):
				puntaje += PUNTOS_POR_VER_A_LOS_DOS
			if _sin_nada_en_medio(centro, punto):
				puntaje += PUNTOS_POR_NO_TENER_NADA_EN_MEDIO
			puntaje += punto.distance_to(centro) * PUNTOS_POR_METRO
			puntaje -= absf(desvio) * PUNTOS_QUE_CUESTA_CADA_GRADO
			if puntaje > mejor_puntaje:
				mejor_puntaje = puntaje
				mejor = punto
	return mejor


# Un lugar donde ponerse, a esa vuelta y a esa distancia. La altura que pidió el jugador
# se recorta contra el cielo raso acá mismo: pedida más arriba del techo, el lugar no
# serviría nunca y la cámara se quedaría sin dónde ponerse.
# Lo último que se revisa, pase lo que pase antes: que la cámara no termine encima de los
# gatos. Arrinconados contra una pared, el lugar que queda libre puede ser uno pegado a
# ellos, y de tan cerca no se ve la torre sino un gato tapando la pantalla.
func _sin_quedar_encima(centro: Vector3, punto: Vector3) -> Vector3:
	if punto.distance_to(centro) >= DISTANCIA_APRETADA:
		return punto
	# Se busca para qué lado hay sitio en vez de empujarla derecho hacia atrás: arrinconada
	# contra una pared, hacia atrás es justo donde no cabe.
	for desvio: float in DESVIOS:
		var afuera: Vector3 = _punto(centro, deg_to_rad(desvio), DISTANCIA_APRETADA)
		if _cabe_en_el_cuarto(afuera):
			return afuera
	return punto


func _punto(centro: Vector3, desvio: float, distancia: float) -> Vector3:
	var hacia: float = _vuelta + desvio
	var punto: Vector3 = centro + Vector3(sin(hacia), 0.0, cos(hacia)) * distancia + Vector3.UP * _alto
	_medir_el_cuarto()
	if _cuarto.size != Vector3.ZERO:
		punto.y = clampf(punto.y, _cuarto.position.y, _cuarto.end.y)
	return punto


func _sirven_los_dos() -> bool:
	return _carga != null and is_instance_valid(_carga) and _carga.is_inside_tree() \
			and _montado != null and is_instance_valid(_montado) and _montado.is_inside_tree()


# Si desde ahí se les ve a los dos. Es la prueba que importa: de nada sirve una cámara bien
# puesta si entre ella y los gatos hay un mesón.
func _ve_a_los_dos(punto: Vector3) -> bool:
	return _ve_al_gato(punto, _carga) and _ve_al_gato(punto, _montado)


func _ve_al_gato(punto: Vector3, gato: Player) -> bool:
	var espacio: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	if espacio == null:
		return true
	var consulta: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
			punto, gato.global_position + Vector3.UP * ALTURA_DEL_PECHO)
	consulta.collide_with_areas = false
	consulta.exclude = _los_gatos()
	return espacio.intersect_ray(consulta).is_empty()


# Los gatos no tapan: son tres en una panadería chica y el que mira tiene el suyo parado
# en alguna parte, muchas veces justo en medio. Dejándolos contar, la cámara se pasaría la
# vida escapando de un gato.
func _los_gatos() -> Array[RID]:
	var cuales: Array[RID] = []
	var corral: Node = _carga.get_parent()
	if corral == null:
		return [_carga.get_rid(), _montado.get_rid()]
	for nodo: Node in corral.get_children():
		var gato: Player = nodo as Player
		if gato:
			cuales.push_back(gato.get_rid())
	return cuales


# Si ese lugar cae dentro de la panadería. Se mira solo el largo y el ancho, porque la
# altura ya viene recortada contra el cielo raso.
func _cabe_en_el_cuarto(punto: Vector3) -> bool:
	_medir_el_cuarto()
	if _cuarto.size == Vector3.ZERO:
		return true
	return punto.x >= _cuarto.position.x and punto.x <= _cuarto.end.x \
			and punto.z >= _cuarto.position.z and punto.z <= _cuarto.end.z


func _dentro_del_cuarto(punto: Vector3) -> Vector3:
	_medir_el_cuarto()
	if _cuarto.size == Vector3.ZERO:
		return punto
	return Vector3(
			clampf(punto.x, _cuarto.position.x, _cuarto.end.x),
			clampf(punto.y, _cuarto.position.y, _cuarto.end.y),
			clampf(punto.z, _cuarto.position.z, _cuarto.end.z))


# El cuarto sale del piso y del cielo raso de la panadería, que son las dos piezas que la
# cierran por fuera. Sin ellas no se achica nada y queda solo el recorte contra las
# paredes, que esas sí frenan a los rayos.
func _medir_el_cuarto() -> void:
	if _ya_medi:
		return
	_ya_medi = true
	var panaderia: Node = get_parent()
	if panaderia == null:
		return
	var piso: MeshInstance3D = panaderia.get_node_or_null(PISO_DE_LA_PANADERIA) as MeshInstance3D
	if piso == null:
		return
	var caja: AABB = piso.global_transform * piso.get_aabb()
	var arriba: float = caja.position.y + 2.5
	var cielo: MeshInstance3D = panaderia.get_node_or_null(CIELO_RASO) as MeshInstance3D
	if cielo:
		arriba = (cielo.global_transform * cielo.get_aabb()).position.y
	_cuarto = AABB(
			Vector3(caja.position.x + MARGEN_DEL_CUARTO, caja.position.y + MARGEN_DEL_CUARTO,
					caja.position.z + MARGEN_DEL_CUARTO),
			Vector3(maxf(caja.size.x - MARGEN_DEL_CUARTO * 2.0, 0.1),
					maxf(arriba - caja.position.y - MARGEN_DEL_CUARTO * 2.0, 0.1),
					maxf(caja.size.z - MARGEN_DEL_CUARTO * 2.0, 0.1)))


# Si entre el punto al que se apunta y donde se quiere poner la cámara no hay nada. Es lo
# que descarta los lugares que están detrás de una pared o adentro de un mesón.
func _sin_nada_en_medio(blanco: Vector3, punto: Vector3) -> bool:
	var espacio: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	if espacio == null:
		return true
	var consulta: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(blanco, punto)
	consulta.collide_with_areas = false
	consulta.exclude = _los_gatos()
	return espacio.intersect_ray(consulta).is_empty()
