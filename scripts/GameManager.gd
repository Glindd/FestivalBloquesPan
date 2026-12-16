class_name GameManager
extends Node

static var instance: GameManager

@export var game_time: int = 240
@export var dinero_recaudado: int = 0

signal timer_updated(new_time: int)
signal money_updated(new_cantidad: int)
var timer: Timer

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	if instance == null:
		instance = self
	else:
		queue_free()
		return

	timer = Timer.new()
	timer.wait_time = 1.0
	timer.autostart = true
	timer.timeout.connect(_on_timer_timeout)
	add_child(timer)
 # Replace with function body.
	multiplayer.peer_connected.connect(_on_peer_timeout)

func _on_peer_timeout(id: int) -> void:
	if multiplayer.is_server():
		update_money_rpc.rpc_id(id, dinero_recaudado)
		update_time_rpc.rpc_id(id, game_time)

func _on_timer_timeout() -> void:
	if not multiplayer.is_server():return
	# El reloj arranca junto con la ventana, pero el día no empieza hasta que la panadería
	# abre. Mientras se cuenta el cuento de entrada y se hace el tutorial se queda quieto,
	# para que nadie vea gastarse un día que todavía no está jugando.
	if Jornada.instance and Jornada.instance.todavia_no_abre(): return
	if game_time > 0:
		game_time -= 1
		update_time_rpc.rpc(game_time)

func añadir_dinero(cantidad:int) -> void:
	if not multiplayer.is_server(): return
	dinero_recaudado += cantidad
	update_money_rpc.rpc(dinero_recaudado)
func quitar_dinero(cantidad:int) -> void:
	if not multiplayer.is_server(): return
	dinero_recaudado -= cantidad
	update_money_rpc.rpc(dinero_recaudado)

@rpc("authority", "call_local", "reliable")
func update_time_rpc(new_time: int) -> void:
	game_time = new_time
	timer_updated.emit(game_time)

@rpc("authority", "call_local", "reliable")
func update_money_rpc(new_amount: int) -> void:
	dinero_recaudado = new_amount
	money_updated.emit(dinero_recaudado)
