class_name ControladorRecepcion
extends Node3D

@export var puestos_clientes: Array[PuestoCliente]
@export var tiempo_llegada_min: float = 3.0
@export var tiempo_llegada_max: float = 8.0

var timer: Timer

func _ready() -> void:
	if multiplayer.is_server():
		timer = Timer.new()
		timer.one_shot = true
		timer.timeout.connect(_spawnear_cliente)
		add_child(timer)
		_iniciar_proximo_cliente()

func _iniciar_proximo_cliente() -> void:
	var tiempo_aleatorio: float = randf_range(tiempo_llegada_min, tiempo_llegada_max)
	# La panadería puede comprar que corra la voz, y ahí los clientes tardan menos en
	# aparecer. El factor va bajo uno, así que acorta la espera.
	if Mejoras.instance:
		tiempo_aleatorio *= Mejoras.instance.factor_de_llegada()
	timer.start(tiempo_aleatorio)

func _spawnear_cliente() -> void:
	# Con la panadería parada no llega nadie al mostrador: ni antes de abrir, que es
	# mientras dura el cuento de entrada y el tutorial, ni entre un día y el siguiente,
	# con el resumen en pantalla. Se vuelve a poner el reloj igual, para que el primer
	# cliente aparezca al rato de que la panadería abra.
	if Jornada.instance and Jornada.instance.no_esta_atendiendo():
		_iniciar_proximo_cliente()
		return
	var puestos_libres = puestos_clientes.filter(func(p): return not p.ocupado)
	
	if puestos_libres.size() > 0:
		var receta_elegida = Recetario.instance.desbloqueadas().pick_random()
		var puesto_elegido: PuestoCliente = puestos_libres.pick_random()
		
		# La foto sale de las que no estén ya esperando en otro mostrador, porque dos
		# clientes iguales a la vez se ven como la misma persona repetida.
		var cara: int = puesto_elegido.cara_al_azar(PuestoCliente.caras_en_uso(puestos_clientes))
		puesto_elegido.configurar_pedido_rpc.rpc(true, receta_elegida, false, cara)
		print("Servidor: NPC apareció en ", puesto_elegido.name)
	
	_iniciar_proximo_cliente()
