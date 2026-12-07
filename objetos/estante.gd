class_name Estante
extends ObjetoInteractuable

@export var tipo_de_ingrediente: PackedScene 
@onready var nodo_spawn: Marker3D = $SpawnPoint
@onready var spawner_ingrediente: MultiplayerSpawner = $IngredientSpawner
@onready var positions: Array[Marker3D] = [$Ing1, $Ing2, $Ing3, $Ing4]
# Los ingredientes de adorno que llenan las repisas. No se pueden tomar: van sin colisión
# y congelados, están solo para que el estante no se vea vacío.
#
# El nombre sale de su puesto en la repisa y no del reloj. Esto corre en todas las
# máquinas, y Time.get_ticks_msec() devuelve los milisegundos desde que arrancó cada
# computador, así que el mismo adorno terminaba llamándose distinto en cada una. Como el
# ingrediente trae un MultiplayerSynchronizer adentro, y un sincronizador busca su nodo
# por nombre, del otro lado no lo encontraba. Es el mismo problema que ya costó caro con
# la mesa y el horno.
#
# Además, el bucle corre tan rápido que el reloj alcanzaba a dar el mismo número para los
# cuatro, así que ni siquiera eran distintos entre sí dentro de la misma máquina.
func _ready() -> void:
	super()
	if tipo_de_ingrediente == null:
		return
	for i: int in positions.size():
		var adorno: Ingrediente = tipo_de_ingrediente.instantiate()
		adorno.name = "Adorno_%d" % (i + 1)
		adorno.collision_layer = 0
		adorno.collision_mask = 0
		adorno.freeze = true
		add_child(adorno)
		adorno.global_position = positions[i].global_position



# Con las manos llenas la repisa no entrega nada, así que la tecla queda para el
# gato, que la usa para soltar lo que trae. Antes se la quedaba igual y parado
# frente a una repisa no había forma de dejar nada en el suelo.
func usa_e(jugador: Player) -> bool:
	return not is_instance_valid(jugador.objeto_en_mano)


func texto_de_ayuda(jugador: Player) -> String:
	if is_instance_valid(jugador.objeto_en_mano):
		return "Manos ocupadas"
	return "Presionar E para tomar"


@rpc("any_peer", "call_local", "reliable")
func _execute_interaction() -> void:
	if not is_multiplayer_authority():
		return
	if not tipo_de_ingrediente:
		return

	# Con las manos ocupadas la repisa no entrega nada. Antes soltaba el ingrediente
	# igual y quedaba tirado justo delante, tapando su propio cartel.
	var quien: int = _quien_apreto()
	var jugador: Player = _get_player_by_peer_id(quien)
	if jugador == null or is_instance_valid(jugador.objeto_en_mano):
		return

	var nombre_unico: String = "Ingrediente_" + str(Time.get_ticks_msec())
	_spawn_ingrediente_localmente(nodo_spawn.global_position, nombre_unico)
	_comunicar_spawn_a_clientes.rpc(nodo_spawn.global_position, nombre_unico)

	# Y se va derecho a la mano de quien lo pidio. Antes aparecia apoyado en la
	# repisa y habia que apretar E una segunda vez para levantarlo.
	var nuevo: Ingrediente = get_node_or_null(NodePath(nombre_unico)) as Ingrediente
	if nuevo:
		nuevo.request_tomar(quien)


# Quien apreto la tecla. En la llamada local del servidor el emisor remoto llega en cero.
func _quien_apreto() -> int:
	var quien: int = multiplayer.get_remote_sender_id()
	return 1 if quien == 0 else quien


func _get_player_by_peer_id(peer_id: int) -> Player:
	for p: Node in get_tree().get_nodes_in_group("players"):
		if p.get_multiplayer_authority() == peer_id:
			return p as Player
	return null

@rpc("authority", "call_remote", "reliable")
func _comunicar_spawn_a_clientes(posicion_global: Vector3, nombre_nodo: String) -> void:
	_spawn_ingrediente_localmente(posicion_global, nombre_nodo)

func _spawn_ingrediente_localmente(posicion_global: Vector3, nombre_nodo: String) -> void:
	var nuevo_ingrediente: Ingrediente = tipo_de_ingrediente.instantiate() as Ingrediente
	nuevo_ingrediente.name = nombre_nodo
	add_child(nuevo_ingrediente)
	nuevo_ingrediente.global_position = posicion_global
	
