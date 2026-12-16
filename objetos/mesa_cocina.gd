class_name MesaCocina
extends ObjetoInteractuable

# Mesa de preparación. El estado de la mesa, o sea qué hay encima y si quedó algo listo,
# lo decide siempre el servidor, y cada cambio viaja como un rpc que corre igual en todas
# las máquinas. Los clientes no deciden nada por su cuenta: solo aplican lo que llega.
#
# Los cambios se hacen por nodo y no por índice. Antes el servidor mandaba la posición
# dentro del arreglo, pero el servidor reordenaba su copia al calcular la llave de la
# receta, así que ese índice dejaba de apuntar al mismo casillero en el cliente y las dos
# máquinas terminaban con mesas distintas sin forma de volver a cuadrarse.

@onready var area_interaccion: CollisionShape3D = $Interaccion_area/CollisionShape3D2
@onready var nodo_ing_1: Marker3D = $Ingrediente1
@onready var nodo_ing_2: Marker3D = $Ingrediente2
@onready var nodo_ing_3: Marker3D = $Ingrediente3
@onready var nodo_listo: Marker3D = $IngredienteListo

var ingredientes: Array[Ingrediente]
var max_ingredientes: int = 3
var nodos_pos: Array[Marker3D]
var nom_ingredientes: Array[String]
var recibe_ingredientes: bool = true
var dummy_ing: PackedScene = preload("res://objetos/ingredientes/dummy_ing.tscn") as PackedScene

var ingrediente_listo: Ingrediente = null

# quizas seria bueno hacer un tipo receta y manejar los pasos (recetas desbloqueadas)
# desde el game manager
# key: String, val: PackedScene (ingrediente para que se pueda tomar)
# el string es la concatenacion con + de los nombres de los ingredientes en orden alfabetico
var pasos: Dictionary = {
	"agua+harina": preload("res://objetos/ingredientes/amasado_crudo.tscn") as PackedScene,
	"amasado_crudo": dummy_ing,
	"agua+harina+levadura": preload("res://objetos/ingredientes/masa_madre_cruda.tscn") as PackedScene,
	"masa_madre_cruda": dummy_ing,
	"harina+levadura+mantequilla": preload("res://objetos/ingredientes/croissant-crudo.tscn") as PackedScene,
	"croissant_crudo": dummy_ing,
	"agua+harina+mantequilla": preload("res://objetos/ingredientes/tarta-arandano-cruda.tscn") as PackedScene,
	"tarta_cruda": dummy_ing
}


func _ready() -> void:
	super()
	nodos_pos.push_back(nodo_ing_1)
	nodos_pos.push_back(nodo_ing_2)
	nodos_pos.push_back(nodo_ing_3)


# con q se dejan los ingredientes en la mesa
@rpc("any_peer", "call_local", "reliable")
func _execute_interaction_q() -> void:
	if not multiplayer.is_server():
		return

	var jugador: Player = _get_player_by_peer_id(_quien_apreto())
	if jugador == null or not puede_recibir(jugador):
		return

	var traido: Ingrediente = jugador.objeto_en_mano
	_poner_en_la_mesa.rpc(traido.get_path(), nodos_pos[ingredientes.size()].global_position)


## Si la mesa puede recibir ahora lo que el gato trae en las manos. Hace falta que
## traiga algo, que quede sitio y que no sea un ingrediente que ya está encima,
## porque la receta se arma con tres distintos.
func puede_recibir(jugador: Player) -> bool:
	if not recibe_ingredientes or ingredientes.size() >= max_ingredientes:
		return false
	var traido: Ingrediente = jugador.objeto_en_mano
	if not is_instance_valid(traido):
		return false
	return not traido.nombre_ingrediente in nom_ingredientes


func usa_q(jugador: Player) -> bool:
	return puede_recibir(jugador)


# Las mismas tres cosas que ofrece el cartel: preparar lo que está armado, llevarse
# lo que quedó listo o recuperar lo último que alguien dejó.
func usa_e(jugador: Player) -> bool:
	if not is_instance_valid(ingrediente_listo) and not _lo_que_se_puede_preparar().is_empty():
		return true
	if is_instance_valid(jugador.objeto_en_mano):
		return false
	return is_instance_valid(ingrediente_listo) or not ingredientes.is_empty()


# con e se cocina, se saca lo que quedó listo, o se recupera lo que uno mismo dejó
@rpc("any_peer", "call_local", "reliable")
func _execute_interaction() -> void:
	if not multiplayer.is_server():
		return

	var quien: int = _quien_apreto()
	var jugador: Player = _get_player_by_peer_id(quien)

	# Se prepara lo mejor que se pueda armar con lo que hay encima, que no siempre es
	# todo. Dejando los tres de una receta que todavía no se compra, con dos de ellos se
	# puede hacer igual la que sí se sabe hacer, y el que sobra se queda en la mesa.
	var usados: Array[Ingrediente] = _lo_que_se_puede_preparar()
	if not is_instance_valid(ingrediente_listo) and not usados.is_empty():
		var rutas_a_borrar: Array = []
		var nombres: Array[String] = []
		for ing: Ingrediente in usados:
			rutas_a_borrar.append(ing.get_path())
			nombres.push_back(ing.nombre_ingrediente)
		var siguiente: PackedScene = pasos[_llave_de(nombres)]
		_cocinar_en_todos.rpc(rutas_a_borrar, siguiente.resource_path, "Ingrediente_" + str(Time.get_ticks_msec()))
		return
		
	if jugador != null and is_instance_valid(jugador.objeto_en_mano):
		return
	# Si hay algo listo sobre la mesa se lo lleva quien apretó. Antes esto se mandaba ante
	# cualquier E, incluso con la mesa vacía, y por eso el pan recién hecho se le
	# teletransportaba a la mano al que apretaba desde el otro lado de la cocina.
	if is_instance_valid(ingrediente_listo):
		var listo: Ingrediente = ingrediente_listo
		_sacar_el_listo.rpc()
		listo.request_tomar(quien)
		return

	# Y si no, se devuelve lo último que alguien dejó, para que la mesa no se quede con
	# ingredientes atrapados cuando la combinación no corresponde a ninguna receta.
	if ingredientes.is_empty():
		return
	var ultimo: Ingrediente = ingredientes[ingredientes.size() - 1]
	if not is_instance_valid(ultimo):
		return
	_quitar_de_la_mesa.rpc(ultimo.get_path())
	ultimo.request_tomar(quien)


# ---- los cambios de estado, que corren igual en todas las máquinas ----

@rpc("authority", "call_local", "reliable")
func _poner_en_la_mesa(ruta: NodePath, pos: Vector3) -> void:
	var ing: Ingrediente = get_node_or_null(ruta) as Ingrediente
	if ing == null or ingredientes.has(ing):
		return
	ingredientes.push_back(ing)
	nom_ingredientes.push_back(ing.nombre_ingrediente)
	ing.dejar_en_mueble(pos)


@rpc("authority", "call_local", "reliable")
func _quitar_de_la_mesa(ruta: NodePath) -> void:
	var ing: Ingrediente = get_node_or_null(ruta) as Ingrediente
	var donde: int = ingredientes.find(ing)
	if donde < 0:
		return
	ingredientes.remove_at(donde)
	nom_ingredientes.remove_at(donde)


@rpc("authority", "call_local", "reliable")
func _sacar_el_listo() -> void:
	ingrediente_listo = null
	recibe_ingredientes = true


@rpc("authority", "call_local", "reliable")
func _cocinar_en_todos(rutas_a_borrar: Array, ruta_escena: String, nombre_unico: String) -> void:
	# Se sacan solo los que entraron en la receta. Lo que no se usó se queda en la mesa y
	# se corre a los primeros puestos, para que el siguiente que dejen no caiga encima.
	for ruta: NodePath in rutas_a_borrar:
		var viejo: Node = get_node_or_null(ruta)
		var donde: int = ingredientes.find(viejo)
		if donde >= 0:
			ingredientes.remove_at(donde)
			nom_ingredientes.remove_at(donde)
		if viejo:
			viejo.queue_free()
	_acomodar_lo_que_quedo()
	$SfxPreparar.pitch_scale = randf_range(0.95, 1.05)
	$SfxPreparar.play()

	var escena: PackedScene = load(ruta_escena) as PackedScene
	if escena == null:
		recibe_ingredientes = true
		return
	var nuevo: Ingrediente = escena.instantiate() as Ingrediente
	nuevo.name = nombre_unico
	get_tree().current_scene.add_child(nuevo)
	nuevo.dejar_en_mueble(nodo_listo.global_position)
	ingrediente_listo = nuevo
	recibe_ingredientes = false


# ---- consultas ----

# Qué receta falta comprar para poder preparar lo que hay sobre la mesa. Devuelve null
# cuando la receta ya está desbloqueada y también cuando la combinación no corresponde a
# ninguna receta, porque esos casos los sigue resolviendo la lista de pasos de la mesa.
func _receta_sin_comprar() -> RecetaDef:
	if Recetario.instance == null or Recetario.instance.recetas == null:
		return null
	if Recetario.instance.buscar_desbloqueada(nom_ingredientes) != null:
		return null
	return Recetario.instance.recetas.buscar_por_ingredientes(nom_ingredientes)


# Qué ingredientes de los que hay encima entran en la receta que conviene preparar. Es la
# más larga de las que ya se compraron y que se pueden armar con lo que hay, aunque sobre
# algo: así, dejando harina, agua y mantequilla sin tener comprada la tarta, con la harina
# y el agua se hace igual el pan amasado y la mantequilla se queda en la mesa.
#
# Devuelve la lista vacía cuando no hay nada que preparar.
func _lo_que_se_puede_preparar() -> Array[Ingrediente]:
	var mejor: Array[Ingrediente] = []
	for llave: String in pasos:
		if pasos[llave] == dummy_ing:
			continue
		var pedidos: Array[String] = []
		for nombre: String in llave.split("+"):
			pedidos.push_back(nombre)
		if pedidos.size() <= mejor.size():
			continue
		var usados: Array[Ingrediente] = _sacar_de_la_mesa(pedidos)
		if usados.is_empty():
			continue
		if not _ya_se_compro(pedidos):
			continue
		mejor = usados
	return mejor


# Los ingredientes de la mesa que calzan con esos nombres, uno por nombre. Lista vacía si
# falta alguno.
func _sacar_de_la_mesa(nombres: Array[String]) -> Array[Ingrediente]:
	var encontrados: Array[Ingrediente] = []
	for nombre: String in nombres:
		for ing: Ingrediente in ingredientes:
			if not is_instance_valid(ing) or ing in encontrados:
				continue
			if ing.nombre_ingrediente == nombre:
				encontrados.push_back(ing)
				break
	if encontrados.size() != nombres.size():
		return []
	return encontrados


# Si la panadería ya sabe hacer la receta de esos ingredientes. Sin recetario a mano se
# deja preparar, que es como se comportaba la mesa antes de que las recetas se compraran.
func _ya_se_compro(nombres: Array[String]) -> bool:
	if Recetario.instance == null:
		return true
	return Recetario.instance.buscar_desbloqueada(nombres) != null


# Corre a los primeros puestos lo que quedó sobre la mesa, que es lo que no entró en la
# receta recién preparada.
func _acomodar_lo_que_quedo() -> void:
	for i: int in ingredientes.size():
		var ing: Ingrediente = ingredientes[i]
		if is_instance_valid(ing) and i < nodos_pos.size():
			ing.dejar_en_mueble(nodos_pos[i].global_position)


# Unos nombres de ingredientes ordenados y unidos con +, que es la forma en que están
# escritas las llaves de la lista de pasos. Se ordena una copia y no el arreglo que se
# recibe, porque el de la mesa tiene que quedar en el mismo orden en todas las máquinas.
func _llave_de(nombres: Array[String]) -> String:
	var copia: Array[String] = nombres.duplicate()
	copia.sort()
	return "+".join(PackedStringArray(copia))


func texto_de_ayuda(jugador: Player) -> String:
	var lineas: Array[String] = []
	if puede_recibir(jugador):
		lineas.push_back("Presionar Q para dejar")
	var bloqueada: RecetaDef = _receta_sin_comprar()
	var manos_libres: bool = not is_instance_valid(jugador.objeto_en_mano)
	var se_puede: bool = not _lo_que_se_puede_preparar().is_empty()
	if is_instance_valid(ingrediente_listo):
		if manos_libres:
			lineas.push_back("Presionar E para tomar")
	elif se_puede:
		lineas.push_back("Presionar E para preparar")
	elif manos_libres and not ingredientes.is_empty():
		lineas.push_back("Presionar E para recuperar")
	# Lo que falta comprar se avisa igual, aunque con lo que hay encima ya se pueda
	# preparar otra cosa: así se entiende por qué la mesa no va a hacer la receta larga.
	if bloqueada != null:
		lineas.push_back("Falta comprar " + bloqueada.nombre)
	if lineas.is_empty():
		return "Mesa de preparación"
	return "\n".join(PackedStringArray(lineas))


# Quién apretó la tecla. En la llamada local del servidor el emisor remoto llega en cero.
func _quien_apreto() -> int:
	var quien: int = multiplayer.get_remote_sender_id()
	return 1 if quien == 0 else quien


func _get_player_by_peer_id(peer_id: int) -> Player:
	for p: Node in get_tree().get_nodes_in_group("players"):
		if p.get_multiplayer_authority() == peer_id:
			return p as Player
	return null
