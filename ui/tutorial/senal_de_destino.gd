class_name SenalDeDestino
extends Control

# La aguja que le dice al jugador hacia dónde queda el mueble del paso cuando no lo tiene
# a la vista.
#
# Solo sale cuando el mueble quedó fuera de cuadro o a la espalda, que es justo cuando el
# jugador está perdido. Teniéndolo al frente no aparece: ahí ya lo marca el foco, que lo
# alumbra, le pone la flecha encima y le deja la marca en el piso, y dos señales para la
# misma cosa ensucian la pantalla.
#
# Todo lo de acá es de mirar y es de esta máquina. El paso en el que va cada jugador lo
# lleva su propio tutorial, así que cada uno mira su mueble y no hay nada que viaje por la
# red: dos jugadores en pasos distintos tienen que ver agujas distintas.

## Cuánto se mete la aguja desde el borde de la pantalla, en pixeles. Pegada al canto se
## corta por la mitad.
const MARGEN: float = 64.0

## Desde qué distancia deja de valer la pena decir los metros. Dentro de la panadería todo
## queda cerca, y un número que no se mueve no dice nada.
const METROS_QUE_SE_AVISAN: float = 1.2

@onready var marca: Control = %Marca
@onready var aguja: TextureRect = %Aguja
@onready var distancia: Label = %Distancia

# El gato de esta máquina y el foco que alumbra el mueble del paso. La aguja apunta al
# mismo punto que el foco le marca arriba, para que las dos señales hablen del mismo lugar.
var _jugador: Player = null
var _foco: FocoTutorial = null


func _ready() -> void:
	hide()
	set_process(false)


## Lo llama la tarjeta del tutorial al arrancar, con el gato de esta máquina y el foco que
## acaba de poner en la panadería.
func seguir(jugador: Player, foco: FocoTutorial) -> void:
	_jugador = jugador
	_foco = foco
	set_process(jugador != null and foco != null)


## Deja de apuntar y se esconde. Lo llama la tarjeta cuando se acaba el tutorial.
func soltar() -> void:
	_jugador = null
	_foco = null
	set_process(false)
	hide()


func _process(_delta: float) -> void:
	if not _hay_a_quien_apuntar():
		hide()
		return
	var camara: Camera3D = get_viewport().get_camera_3d()
	if camara == null:
		hide()
		return
	var destino: Vector3 = _foco.punto_que_marca()
	var tamano: Vector2 = get_viewport_rect().size
	var centro: Vector2 = tamano * 0.5
	# Dónde cae el mueble en los ejes de la cámara. La cámara mira hacia su propio menos
	# zeta, así que la equis dice de qué lado quedó y la zeta si quedó por delante.
	var local: Vector3 = camara.global_basis.inverse() * (destino - camara.global_position)
	var al_frente: bool = local.z < -camara.near
	var punto: Vector2 = _en_la_pantalla(camara, destino, local, al_frente, centro, tamano)
	var pegada: Vector2 = _pegar_al_borde(punto, centro, tamano)
	# Teniendo el mueble por delante y dentro de la pantalla no hace falta aguja: lo marca
	# el foco, que está justo ahí.
	if al_frente and pegada.is_equal_approx(punto):
		hide()
		return
	show()
	marca.position = pegada
	_apuntar(pegada - centro)
	_decir_los_metros(destino)


func _hay_a_quien_apuntar() -> bool:
	if _jugador == null or not is_instance_valid(_jugador) or not _jugador.is_inside_tree():
		return false
	if _foco == null or not is_instance_valid(_foco) or not _foco.alumbrando():
		return false
	if Tutorial.instance == null or not Tutorial.instance.corriendo():
		return false
	# Con la tienda, el árbol o la pausa abiertos la aguja sobra: el jugador no está
	# caminando, y además esos paneles tapan la pantalla entera.
	if _jugador.input_synchronizer and _jugador.input_synchronizer.interfaz_abierta:
		return false
	return true


# Dónde cae el mueble en la pantalla. Por delante lo dice la propia cámara, que es exacto
# incluso fuera de cuadro.
#
# Pegado a la cámara o a su espalda no sirve preguntarle: ahí la proyección se divide por
# casi cero y devuelve números enormes, y un punto justo al costado llegó a salir a ciento
# setenta mil pixeles del borde. De esos números no se saca ni el lado correcto, así que el
# rumbo se arma a mano con los ejes de la cámara y se tira lejos para que después lo peguen
# al borde.
func _en_la_pantalla(camara: Camera3D, destino: Vector3, local: Vector3, al_frente: bool,
		centro: Vector2, tamano: Vector2) -> Vector2:
	if al_frente:
		return camara.unproject_position(destino)
	var rumbo: Vector2 = Vector2(local.x, -local.y)
	if rumbo.length() < 0.001:
		# Justo a la espalda no hay izquierda ni derecha, así que se manda abajo, que es
		# como se dice date vuelta.
		rumbo = Vector2.DOWN
	return centro + rumbo.normalized() * tamano.length()


# Corre el punto hasta tocar el borde de la pantalla, dejándole el margen. Si el punto ya
# estaba dentro vuelve igual, y por eso sirve además para saber si hacía falta correrlo.
func _pegar_al_borde(punto: Vector2, centro: Vector2, tamano: Vector2) -> Vector2:
	var mitad: Vector2 = tamano * 0.5 - Vector2.ONE * MARGEN
	if mitad.x <= 0.0 or mitad.y <= 0.0:
		return centro
	var hacia: Vector2 = punto - centro
	if hacia.length() < 0.001:
		return punto
	var cuanto: float = INF
	if not is_zero_approx(hacia.x):
		cuanto = minf(cuanto, mitad.x / absf(hacia.x))
	if not is_zero_approx(hacia.y):
		cuanto = minf(cuanto, mitad.y / absf(hacia.y))
	if cuanto >= 1.0:
		return punto
	return centro + hacia * cuanto


# La aguja del dibujo apunta hacia arriba, así que se la gira hasta que esa punta quede
# mirando hacia donde está el mueble.
func _apuntar(hacia: Vector2) -> void:
	if hacia.length() < 0.001:
		return
	aguja.rotation = hacia.angle() + PI * 0.5


func _decir_los_metros(destino: Vector3) -> void:
	var cuantos: float = _jugador.global_position.distance_to(destino)
	distancia.visible = cuantos >= METROS_QUE_SE_AVISAN
	if distancia.visible:
		distancia.text = "%d m" % roundi(cuantos)
