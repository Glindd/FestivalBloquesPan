class_name Ingrediente
extends RigidBody3D

var is_hovered: bool = false
var held_by: int = 0

# La mano que lo lleva, guardada desde que lo toman. Acomodarlo es de las pocas cosas que
# pasan dos veces por cuadro, y buscar al gato en el grupo cada vez es trabajo de más.
var _mano: Node3D = null

## El objeto se acomoda después de que los gatos se hayan movido dentro del cuadro. Si va
## antes, copia la mano donde estaba al empezar el cuadro y no donde quedó, y se ve
## atrasado justo cuando el gato se mueve, que es cuando se nota.
const PRIORIDAD_DETRAS_DE_LOS_GATOS: int = 10

# Con qué choca el ingrediente mientras anda suelto por la cocina. Se guardan para poder
# devolvérselas, porque en la mano se le sacan: un cuerpo congelado en la mano seguía
# empujando al gato y a los muebles, y eso era lo que descolocaba toda la cocina.
var _capa_suelta: int = 0
var _mascara_suelta: int = 0

@export var nombre_ingrediente: String = "placeholder"
@onready var label: Label3D = $Label3D

func _ready() -> void:
	set_multiplayer_authority(1)
	process_priority = PRIORIDAD_DETRAS_DE_LOS_GATOS
	process_physics_priority = PRIORIDAD_DETRAS_DE_LOS_GATOS
	# Suelto no hay mano que seguir, así que el cuadro de dibujo no tiene nada que hacer.
	set_process(false)
	
	_capa_suelta = collision_layer
	_mascara_suelta = collision_mask
	
	if not is_multiplayer_authority():
		freeze = true
	
	if label:
		label.hide()
		label.text = "Presionar E para tomar"

# El cartel aparece mientras el gato de esta máquina tiene el ingrediente al frente. Se
# apaga la marca en cada paso para que el cartel desaparezca solo en cuanto el gato deja
# de apuntarlo.
func _physics_process(_delta: float) -> void:
	if label:
		label.visible = is_hovered and held_by == 0
	is_hovered = false
	_seguir_la_mano()


# La mano no se queda quieta entre un paso de física y el siguiente: la cámara gira apenas
# llega el movimiento del mouse, y el gato de otra máquina va corrigiendo su posición
# cuadro a cuadro. La mano cuelga a casi un metro del eje de giro, así que siguiéndola solo
# en la física el objeto se queda hasta cuatro centímetros atrás y se ve temblando.
func _process(_delta: float) -> void:
	_seguir_la_mano()


func _seguir_la_mano() -> void:
	var mano: Node3D = _mano_que_lo_lleva()
	if mano == null:
		return
	global_position = mano.global_position
	global_rotation = mano.global_rotation


func _mano_que_lo_lleva() -> Node3D:
	if held_by <= 0:
		return null
	if _mano != null and is_instance_valid(_mano):
		return _mano
	var gato: Player = _get_player_by_peer_id(held_by)
	if gato == null or gato.nodo_agarre == null:
		return null
	_mano = gato.nodo_agarre
	return _mano


# Quién lo lleva y la mano guardada van siempre juntos: en cuanto cambia uno, el otro se
# vuelve a buscar.
func _fijar_portador(peer_id: int) -> void:
	held_by = peer_id
	_mano = null
	set_process(peer_id > 0)


# En la mano el objeto se mueve a mano, cuadro a cuadro, así que se congela en modo
# cinemático, que es el que Godot espera cuando un cuerpo se coloca desde el código.
# Congelado como estático la física lo trataba como un mueble que aparece de golpe en
# cada posición nueva.
func _congelar_en_la_mano() -> void:
	freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	freeze = true


func _soltar_del_congelado() -> void:
	freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	if is_multiplayer_authority():
		freeze = false


# El sincronizador se apaga mientras alguien lleva el objeto, porque en la mano la
# posicion la calcula cada maquina por su cuenta, y se vuelve a encender en cuanto el
# objeto queda suelto o apoyado. Si se queda apagado, su posicion deja de viajar y las
# maquinas lo ven en lugares distintos para siempre.
func _encender_sincronizador(encendido: bool) -> void:
	var sincronizador: Node = get_node_or_null("MultiplayerSynchronizer")
	if sincronizador:
		sincronizador.process_mode = Node.PROCESS_MODE_INHERIT if encendido else Node.PROCESS_MODE_DISABLED


## El objeto queda guardado dentro de un mueble, como el horno, y deja de verse
## hasta que alguien lo saca. También se le apagan las colisiones y el cartel,
## porque adentro no se puede apuntar ni levantar.
func guardar_adentro() -> void:
	visible = false
	_apagar_colisiones()
	if label:
		label.hide()


func _apagar_colisiones() -> void:
	collision_layer = 0
	collision_mask = 0


func _encender_colisiones() -> void:
	collision_layer = _capa_suelta
	collision_mask = _mascara_suelta

@rpc("any_peer", "call_local", "reliable")
func request_tomar(player_id: int) -> void:
	
	if not is_multiplayer_authority(): return
	# held_by en -1 significa apoyado en un mueble, y de ahi si se puede levantar.
	if held_by > 0: return

	sync_tomar.rpc(player_id)
	
@rpc("any_peer", "call_local", "reliable")
func sync_tomar(player_id: int) -> void:
	_soltar_de_la_mano_anterior()
	_fijar_portador(player_id)
	_congelar_en_la_mano()
	_apagar_colisiones()
	visible = true
	_encender_sincronizador(false)
	var player = _get_player_by_peer_id(player_id)
	if player:
		player.objeto_en_mano = self
	$SfxTomar.pitch_scale = randf_range(1.3, 1.4)
	$SfxTomar.play()
	

@rpc("any_peer", "call_local", "reliable")
func request_soltar(player_id: int, throw_velocity: Vector3 = Vector3.ZERO) -> void:
	
	print("se solicita soltar un objeto")
	if not is_multiplayer_authority():
		return
	
	sync_soltar.rpc(player_id, throw_velocity)
	
@rpc("any_peer", "call_local", "reliable")
func sync_soltar(player_id: int, throw_velocity: Vector3 = Vector3.ZERO) -> void:
	var player = _get_player_by_peer_id(player_id)
	if player:
		player.objeto_en_mano = null
	_fijar_portador(0)
	_soltar_del_congelado()
	_encender_colisiones()
	_encender_sincronizador(true)
	$SfxSoltar.pitch_scale = randf_range(0.92, 1.05)
	$SfxSoltar.play()

## El ingrediente deja de existir en el juego, por ejemplo cuando el cliente se lleva su
## pan. Tiene que correr en todas las maquinas: los ingredientes se crean a mano en cada
## una, asi que nadie los borra por nosotros y el pan entregado quedaba visible para
## siempre en las maquinas que no eran la del servidor.
@rpc("authority", "call_local", "reliable")
func desaparecer() -> void:
	_soltar_de_la_mano_anterior()
	_fijar_portador(0)
	queue_free()


## El ingrediente queda apoyado sobre un mueble: no lo lleva nadie, pero tampoco anda
## suelto por el suelo. Lo llaman la mesa y el horno desde un rpc que corre en todas las
## maquinas, asi que todas lo dejan en el mismo sitio y en el mismo estado.
func dejar_en_mueble(pos: Vector3) -> void:
	_soltar_de_la_mano_anterior()
	_fijar_portador(-1)
	freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	freeze = true
	_encender_colisiones()
	_encender_sincronizador(true)
	visible = true
	global_position = pos
	if is_inside_tree():
		$SfxSoltar.pitch_scale = randf_range(0.95, 1.05)
		$SfxSoltar.play()


func soltar_en(pos: Vector3) -> void:
	dejar_en_mueble(pos)


# Si alguien lo tenia en la mano, se queda sin el. Asi no quedan jugadores agarrando un
# objeto que ya esta en otra parte.
func _soltar_de_la_mano_anterior() -> void:
	if held_by <= 0:
		return
	var anterior: Player = _get_player_by_peer_id(held_by)
	if anterior and anterior.objeto_en_mano == self:
		anterior.objeto_en_mano = null

func _get_player_by_peer_id(peer_id: int) -> Player:
	for p in get_tree().get_nodes_in_group("players"):
		if p.get_multiplayer_authority() == peer_id:
			return p
	return null
