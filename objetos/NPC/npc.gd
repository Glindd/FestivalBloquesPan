class_name PuestoCliente
extends ObjetoInteractuable

@export var ocupado: bool = false:
	set(value):
		if ocupado != value:
			ocupado = value
			_actualizar_animacion()
			if interaccion_area:
				interaccion_area.activar_interaccion(ocupado)
var receta_actual: String = ""
## En qué lugar de la lista de fotos está la que lleva puesta el cliente que espera
## ahora, o -1 si el puesto está vacío o el cliente llegó con la figura de siempre.
var cara_actual: int = -1

@onready var globo: GloboPedido = $GloboPedido
var pedido_revelado: bool = false

## Cuántos segundos aguanta el cliente antes de irse sin que lo atiendan.
@export var segundos_de_paciencia: float = 90.0

# Se descuenta en todas las máquinas para que la barra se mueva parejo, pero el que
# decide que el cliente se fue es el servidor.
var paciencia_restante: float = 0.0

## Las fotos con que se puede presentar un cliente. Cada uno llega con una sacada al azar
## de esta lista. Mientras la lista esté vacía el cliente se muestra con su figura de
## siempre, así que agregar o sacar fotos no deja a nadie sin cuerpo.
@export var caras: Array[Texture2D] = []

## Cuánto mide un cliente de pie, para que todas las fotos queden del mismo alto sin
## importar de qué tamaño vengan.
const ALTO_DEL_CLIENTE: float = 1.77

@onready var modelo: Node3D = $modelo
@onready var foto: Sprite3D = $modelo/Foto
@onready var figura: Node3D = $modelo/Figura
var pos_visible: Vector3
var pos_oculta: Vector3

func _ready() -> void:
	super._ready()
	
	pos_visible = modelo.position
	pos_oculta = pos_visible - Vector3(0, 2, 0) 
	modelo.position = pos_oculta
	if interaccion_area:
		interaccion_area.activar_interaccion(ocupado)

func _actualizar_animacion() -> void:
	if not is_inside_tree(): return
	var tween: Tween = create_tween()
	
	if ocupado:
		tween.tween_property(modelo, "position", pos_visible, 0.6).set_trans(Tween.TRANS_SPRING)
	else:
		globo.esconder()
		tween.tween_property(modelo, "position", pos_oculta, 0.4).set_trans(Tween.TRANS_SINE)

## Cuántos segundos aguanta este cliente, ya contando lo que haya comprado la panadería.
## Lo calculan todas las máquinas con el mismo dato, porque el árbol de mejoras es de la
## panadería entera y viaja igual que el recetario.
func paciencia_maxima() -> float:
	if Mejoras.instance:
		return segundos_de_paciencia * Mejoras.instance.factor_de_paciencia()
	return segundos_de_paciencia


# La paciencia baja en todas las máquinas para que la barra se vea igual en todas, pero
# solo el servidor da por perdido al cliente, para que no se vaya dos veces.
func _process(delta: float) -> void:
	if not ocupado or paciencia_restante <= 0.0:
		return
	# Con la panadería parada nadie se impacienta. El cliente del tutorial espera en el
	# mostrador lo que el jugador tarde en aprender a llegar hasta él, y el que quedó
	# esperando cuando cerró el día aguanta hasta que el resumen se cierre.
	if Jornada.instance and Jornada.instance.no_esta_atendiendo():
		return
	paciencia_restante = maxf(paciencia_restante - delta, 0.0)
	globo.mostrar_paciencia(paciencia_restante / paciencia_maxima())
	if paciencia_restante > 0.0 or not multiplayer.is_server():
		return
	print("Servidor: el cliente de ", name, " se cansó de esperar")
	Jornada.instance.anotar_cliente_perdido()
	configurar_pedido_rpc.rpc(false, "")


## Saca una foto al azar de la lista, salteando las que le pasen como ya puestas. La
## llama el servidor justo antes de mandar al cliente, porque el número viaja con el
## aviso y así todas las máquinas pintan la misma.
func cara_al_azar(ya_puestas: Array[int] = []) -> int:
	if caras.is_empty():
		return -1
	var libres: Array[int] = []
	for indice: int in caras.size():
		if not indice in ya_puestas:
			libres.push_back(indice)
	# Con más clientes a la vez que fotos en la lista alguna se repite igual, que es
	# mejor que dejar al que llega sin cara.
	if libres.is_empty():
		return randi() % caras.size()
	return libres.pick_random()


## Las fotos que están ahora mismo esperando en el mostrador, para que el que llega no
## repita ninguna.
static func caras_en_uso(puestos: Array[PuestoCliente]) -> Array[int]:
	var usadas: Array[int] = []
	for puesto: PuestoCliente in puestos:
		if puesto.ocupado and puesto.cara_actual >= 0:
			usadas.push_back(puesto.cara_actual)
	return usadas


# El parámetro atendido distingue al cliente que se va contento con su pan del que se
# va porque se cansó de esperar, para que el globo muestre la carita que corresponde.
@rpc("call_local", "reliable")
func configurar_pedido_rpc(estado: bool, receta: String = "", atendido: bool = false, cara: int = -1) -> void:
	var estaba_ocupado: bool = ocupado
	receta_actual = receta
	pedido_revelado = false
	cara_actual = -1
	if estado:
		_ponerse_la_cara(cara)
	ocupado = estado
	
	paciencia_restante = paciencia_maxima() if estado else 0.0
	if ocupado:
		globo.mostrar_incognita()
		globo.mostrar_paciencia(1.0)
		print("Puesto actualizó su receta a: ", receta_actual)
		$SfxClienteLlega.pitch_scale = randf_range(0.95, 1.05)
		$SfxClienteLlega.play()
	elif atendido:
		globo.celebrar()
		$SfxClienteFeliz.play()
	elif estaba_ocupado:
		$SfxClienteEnojado.play()

# Deja al cliente con la foto que le tocó. Si no le tocó ninguna, o la lista no llega a
# ese número, se queda con la figura de siempre.
func _ponerse_la_cara(indice: int) -> void:
	var textura: Texture2D = caras[indice] if indice >= 0 and indice < caras.size() else null
	cara_actual = indice if textura != null else -1
	foto.texture = textura
	foto.visible = textura != null
	figura.visible = textura == null
	if textura == null:
		return
	# La foto se escala al alto de un cliente, venga del tamaño que venga.
	foto.pixel_size = ALTO_DEL_CLIENTE / float(maxi(textura.get_height(), 1))


# Sin cliente esperando el mostrador no hace nada con la tecla, así que queda para
# el gato y se pueden dejar cosas en el suelo ahí mismo.
func usa_e(_jugador: Player) -> bool:
	return ocupado


func texto_de_ayuda(_jugador: Player) -> String:
	if not ocupado:
		return "Mostrador"
	if not pedido_revelado:
		return "Presionar E para preguntar
(subido sobre otro gato)"
	return "Presionar E para entregar"


@rpc("call_local", "reliable")
func revelar_pedido_rpc() -> void:
	pedido_revelado = true
	# El globo pasa de la interrogación al dibujo del pan que pidió.
	var receta: RecetaDef = Recetario.instance.recetas.buscar_por_id(StringName(receta_actual))
	globo.mostrar_receta(receta.icono if receta else null)
	print("PuestoCliente: ¡Pedido revelado! Quiere: ", receta_actual)
	$SfxPedidoRevelado.pitch_scale = randf_range(0.95, 1.05)
	$SfxPedidoRevelado.play()

@rpc("any_peer", "call_local", "reliable")
func _execute_interaction() -> void:
	if not multiplayer.is_server(): return
	print("miau")
	if not ocupado: return
	
	var peer_id = multiplayer.get_remote_sender_id()
	if peer_id == 0: peer_id = multiplayer.get_unique_id()
	
	# Buscar al jugador que interactuó
	var nodo_jugador = get_tree().root.find_child(str(peer_id), true, false)
	var jugador = nodo_jugador as Player
	
	if not jugador:
		print("Servidor: No se pudo encontrar al jugador ", peer_id)
		return
		
	if not pedido_revelado:
		if jugador.posicion_actual == jugador.Posicion.ARRIBA_DE:
			revelar_pedido_rpc.rpc()
		else:
			print("Servidor: Jugador en el suelo intentó hablar, pero no alcanza. ¡Necesitas subirte arriba de otro!")
		return

	if pedido_revelado:
		if jugador.objeto_en_mano != null:
			var plato_entregado:String = jugador.objeto_en_mano.nombre_ingrediente # O jugador.objeto_en_mano.id_receta
			
			if plato_entregado == receta_actual:
				print("Servidor: ¡Entrega Exitosa! El jugador ", peer_id, " entregó ", plato_entregado)
				
				# Quitar el plato de la mano, en todas las máquinas
				jugador.objeto_en_mano.desaparecer.rpc()
				jugador.objeto_en_mano = null
				#jugador.vaciar_manos_rpc.rpc()
				
				# El pan terminado se llama igual que la receta, así que el precio sale del
				# recetario y no de un número escrito a mano.
				var receta_pedida: RecetaDef = Recetario.instance.recetas.buscar_por_id(plato_entregado)
				if receta_pedida:
					# Entregar varios panes seguidos sube la racha, y la racha multiplica
					# lo que paga cada uno. Encima va lo que la panadería haya comprado en
					# el árbol, que sube el precio de todo por parejo.
					var multiplicador: float = Jornada.instance.encadenar_entrega()
					if Mejoras.instance:
						multiplicador *= Mejoras.instance.multiplicador_de_precio()
					GameManager.instance.añadir_dinero(int(roundf(receta_pedida.precio_venta * multiplicador)))
				Jornada.instance.anotar_cliente_atendido()
				Jornada.instance.anotar_pan_entregado()
				
				# Quitar al cliente (poner ocupado en false)
				configurar_pedido_rpc.rpc(false, "", true)
			else:
				print("Servidor: Comida incorrecta. El cliente quiere: ", receta_actual, " pero le diste: ", plato_entregado)
		else:
			print("Servidor: El pedido ya fue revelado, pero no llevas comida para entregar.")
