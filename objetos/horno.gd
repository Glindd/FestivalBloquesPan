class_name Horno
extends ObjetoInteractuable

# Horno. Igual que la mesa: el estado lo decide el servidor y cada cambio viaja como un
# rpc que corre igual en todas las máquinas.
#
# Antes el horno se vaciaba solo en el servidor al sacar el pan, así que los clientes se
# quedaban con el horno ocupado para siempre y su cartel seguía ofreciendo sacar algo que
# ya no estaba.

## Lo que tarda la bandeja en meterse, contando la puerta. Son las cuatro animaciones
## del modelo seguidas, un cuarto de bandeja afuera, medio de abrir, uno y cuarto de
## meter y medio de cerrar, más un pelo de margen para que la puerta alcance a
## cerrarse antes de que el horno acepte otra cosa.
const SEGUNDOS_DE_METER: float = 2.6

## Lo mismo para sacarla: medio de abrir, uno y cuarto de bandeja y medio de cerrar.
const SEGUNDOS_DE_SACAR: float = 2.35

## Cuándo queda la bandeja afuera del todo, ya con la puerta abierta: medio segundo
## de abrir y uno y cuarto de bandeja. Recién ahí se le entrega el pan a quien lo
## fue a buscar.
const SEGUNDOS_HASTA_LA_BANDEJA: float = 1.9

## Las dos poses de la puerta, tal como las guardan las animaciones del modelo.
const PUERTA_CERRADA: Quaternion = Quaternion(0.0, 0.0, 0.0, 1.0)
const PUERTA_ABIERTA: Quaternion = Quaternion(0.0, 0.0, -0.588135, 0.808763)

## En qué segundo del viaje de la bandeja, que dura uno y cuarto, empieza y termina
## de aparecer. Hasta ahí va en tamaño cero, que es como el modelo la esconde.
const BANDEJA_APARECE: float = 0.85
const BANDEJA_ENTERA: float = 1.05

## Lo que tarda el horneado. Es la animación del reloj del horno, de un segundo,
## reproducida a tres décimos de velocidad.
const SEGUNDOS_DE_HORNEADO: float = 3.35

@onready var nodo_ing: Marker3D = $Ingrediente
@onready var animation_tree: AnimationTree = $AnimatableBody3D/horno/AnimationTree
@onready var animation_player: AnimationPlayer = $AnimatableBody3D/horno/AnimationPlayer

var ingrediente: Ingrediente
var dummy_ing: PackedScene = preload("res://objetos/ingredientes/dummy_ing.tscn") as PackedScene
var pasos: Dictionary = {
	"amasado_crudo": preload("res://objetos/ingredientes/amasado.tscn") as PackedScene,
	"masa_madre_cruda": preload("res://objetos/ingredientes/masa_madre.tscn") as PackedScene,
	"croissant_crudo": preload("res://objetos/ingredientes/croissant.tscn") as PackedScene,
	"tarta_cruda": preload("res://objetos/ingredientes/tarta-arandano.tscn") as PackedScene,
	"pan_masa_madre": dummy_ing,
	"pan_amasado": dummy_ing,
	"croissant": dummy_ing,
	"tarta_arandano": dummy_ing
}
var animando: bool = false

# Si lo que hay adentro se está cocinando ahora mismo. Va aparte de animando porque
# el cartel tiene que decir cosas distintas mientras se mueve la bandeja y mientras
# se hornea.
var horneando: bool = false

func _ready() -> void:
	super._ready()
	_enderezar_la_puerta()


# Cada animación del modelo trae, además de lo que anima, una pista de una sola llave
# por cada pieza que no toca, y así deja fija su pose. En la puerta esa pose está a
# medio abrir, así que el horno se veía entreabierto en reposo y mientras horneaba, y
# la bandeja entraba cruzando una puerta que no alcanzaba a abrirse del todo. Las
# poses se corrigen al cargar la escena, que es lo mismo que arreglarlas en el
# modelo pero sin tocar los archivos de animación.
func _enderezar_la_puerta() -> void:
	_fijar_pose("bandeja-afuera", "Puerta", PUERTA_CERRADA)
	_fijar_pose("timer-contrareloj", "Puerta", PUERTA_CERRADA)
	_fijar_pose("meter-bandeja", "Puerta", PUERTA_ABIERTA)
	_esconder_la_bandeja_afuera()


# La bandeja crecía de cero a su tamaño quedándose quieta afuera del horno, y recién
# después empezaba a viajar, así que se la veía aparecer flotando en el aire. Ahora
# crece cuando ya va entrando por la boca, y de salida desaparece en el mismo sitio,
# porque esa animación se reproduce al revés para sacar.
func _esconder_la_bandeja_afuera() -> void:
	if not animation_player.has_animation("meter-bandeja"):
		return
	var anim: Animation = animation_player.get_animation("meter-bandeja")
	var pista: int = anim.find_track(NodePath("Bandeja"), Animation.TYPE_SCALE_3D)
	if pista < 0:
		return
	while anim.track_get_key_count(pista) > 0:
		anim.track_remove_key(pista, 0)
	anim.track_insert_key(pista, 0.0, Vector3.ZERO)
	anim.track_insert_key(pista, BANDEJA_APARECE, Vector3.ZERO)
	anim.track_insert_key(pista, BANDEJA_ENTERA, Vector3.ONE)


# Cambia la pose que guarda una pista de una sola llave. Las pistas de varias llaves
# son las que de verdad animan y no se tocan.
func _fijar_pose(animacion: String, pieza: String, pose: Quaternion) -> void:
	if not animation_player.has_animation(animacion):
		return
	var anim: Animation = animation_player.get_animation(animacion)
	var pista: int = anim.find_track(NodePath(pieza), Animation.TYPE_ROTATION_3D)
	if pista < 0 or anim.track_get_key_count(pista) != 1:
		return
	anim.track_set_key_value(pista, 0, pose)

# con q se mete lo que se trae en la mano
@rpc("any_peer", "call_local", "reliable")
func _execute_interaction_q() -> void:
	if not multiplayer.is_server():
		return
	if animando:
		return
	if is_instance_valid(ingrediente):
		return

	var quien: int = _quien_apreto()
	var jugador: Player = _get_player_by_peer_id(quien)
	
	# Si no hay jugador o no tiene nada en la mano, no se puede meter nada
	if jugador == null or not is_instance_valid(jugador.objeto_en_mano):
		return

	# Llamamos a meter en el horno
	_meter_en_el_horno.rpc(jugador.objeto_en_mano.get_path(), nodo_ing.global_position)
	
@rpc("any_peer", "call_local", "reliable")
func _execute_interaction() -> void:
	if not multiplayer.is_server():
		return
	if animando:
		return
	if not is_instance_valid(ingrediente):
		return

	var quien: int = _quien_apreto()
	var jugador: Player = _get_player_by_peer_id(quien)
	var siguiente: PackedScene = _buscar_en_pasos()

	# Si hay un paso de cocción, se hornea
	if siguiente != null and siguiente != dummy_ing:
		_hornear_en_todos.rpc(ingrediente.get_path(), siguiente.resource_path, "Ingrediente_" + str(Time.get_ticks_msec()))
		return

	# Bloquear si el jugador ya tiene las manos ocupadas y solo intenta retirar
	if jugador != null and is_instance_valid(jugador.objeto_en_mano):
		return

	# Sacar del horno. El pan se entrega cuando la bandeja ya salió: antes aparecía
	# en la mano antes de que el horno llegara siquiera a abrir la puerta.
	var listo: Ingrediente = ingrediente
	_sacar_del_horno.rpc()
	await get_tree().create_timer(SEGUNDOS_HASTA_LA_BANDEJA).timeout
	if not is_inside_tree() or not is_instance_valid(listo):
		return
	listo.request_tomar(quien)


# ---- los cambios de estado, que corren igual en todas las máquinas ----

@rpc("authority", "call_local", "reliable")
func _meter_en_el_horno(ruta: NodePath, pos: Vector3) -> void:
	var ing: Ingrediente = get_node_or_null(ruta) as Ingrediente
	if ing == null:
		return
	animando = true
	ingrediente = ing
	ing.dejar_en_mueble(pos)
	# Queda guardado adentro. Antes se quedaba a la vista en la boca del horno, y la
	# bandeja con la masa se veía flotando en el aire hasta que alguien la sacaba.
	ing.guardar_adentro()
	animation_tree.set("parameters/Transition/transition_request", "meter")
	await get_tree().create_timer(SEGUNDOS_DE_METER).timeout
	animando = false


@rpc("authority", "call_local", "reliable")
func _sacar_del_horno() -> void:
	animando = true
	ingrediente = null
	animation_tree.set("parameters/Transition/transition_request", "sacar")
	await get_tree().create_timer(SEGUNDOS_DE_SACAR).timeout
	animando = false


@rpc("authority", "call_local", "reliable")
func _hornear_en_todos(ruta_a_borrar: NodePath, ruta_escena: String, nombre_unico: String) -> void:
	var viejo: Node = get_node_or_null(ruta_a_borrar)
	if viejo:
		viejo.queue_free()
	ingrediente = null

	var escena: PackedScene = load(ruta_escena) as PackedScene
	if escena == null:
		animando = false
		return
	
	animando = true
	horneando = true
	animation_tree.set("parameters/Transition/transition_request", "horneando")
	# El tiempo se cuenta con un reloj y no esperando el aviso del árbol. Ese aviso
	# llega por cada animación suelta, así que lo disparaba cualquier otra que
	# estuviera terminando y el pan salía antes de tiempo, o no salía nunca.
	await get_tree().create_timer(SEGUNDOS_DE_HORNEADO).timeout
	if not is_inside_tree():
		return
	var nuevo: Ingrediente = escena.instantiate() as Ingrediente
	nuevo.name = nombre_unico
	get_tree().current_scene.add_child(nuevo)
	nuevo.dejar_en_mueble(nodo_ing.global_position)
	nuevo.guardar_adentro()
	ingrediente = nuevo
	horneando = false
	animando = false
	$SfxHornoListo.play()


# ---- consultas ----

# Hornear lo que está adentro o sacar lo que ya salió. Mientras el horno se mueve o
# cocina no hace nada con la tecla.
func usa_e(jugador: Player) -> bool:
	if animando or horneando:
		return false
	if not is_instance_valid(ingrediente):
		return false
	if pasos.get(ingrediente.nombre_ingrediente, dummy_ing) != dummy_ing:
		return true
	return not is_instance_valid(jugador.objeto_en_mano)


func usa_q(jugador: Player) -> bool:
	if animando or horneando:
		return false
	if is_instance_valid(ingrediente):
		return false
	return is_instance_valid(jugador.objeto_en_mano)


func texto_de_ayuda(jugador: Player) -> String:
	if horneando:
		return "Horneando"
	if animando:
		return "Horno ocupado"
	if not is_instance_valid(ingrediente):
		if is_instance_valid(jugador.objeto_en_mano):
			return "Presionar Q para meter al horno"
		return "Horno"
	if pasos.get(ingrediente.nombre_ingrediente, dummy_ing) != dummy_ing:
		return "Presionar E para hornear"
	if not is_instance_valid(jugador.objeto_en_mano): # Solo si tiene manos libres
		return "Presionar E para sacar"
	return "Horno ocupado"

func _buscar_en_pasos() -> PackedScene:
	if not is_instance_valid(ingrediente):
		return dummy_ing
	var llave: String = ingrediente.nombre_ingrediente
	if llave in pasos.keys():
		return pasos[llave]
	return dummy_ing


# Quién apretó la tecla. En la llamada local del servidor el emisor remoto llega en cero.
func _quien_apreto() -> int:
	var quien: int = multiplayer.get_remote_sender_id()
	return 1 if quien == 0 else quien


func _get_player_by_peer_id(peer_id: int) -> Player:
	for p: Node in get_tree().get_nodes_in_group("players"):
		if p.get_multiplayer_authority() == peer_id:
			return p as Player
	return null
