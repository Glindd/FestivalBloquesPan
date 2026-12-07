class_name InputSynchronizer
extends MultiplayerSynchronizer


@export var move_input: Vector2
@export var jump: bool
@export var mouse_motion: InputEventMouseMotion
@export var mouse_vector: Vector2
@export var idle1: bool
@export var idle2: bool
#export var E: bool
@export var correr: bool = false
@export var move_speed: float = 1

## Avisa cuando se abre y cuando se cierra un panel. El gato lo escucha para soltar el
## puntero del mouse mientras hay algo que apuntar con él y volver a tomarlo después.
signal interfaz_cambiada(abierta: bool)

## Mientras hay un panel de interfaz abierto el gato deja de leer el teclado, para que
## no camine a ciegas mientras el jugador está mirando la pantalla.
var interfaz_abierta: bool = false:
	set(value):
		if interfaz_abierta == value:
			return
		interfaz_abierta = value
		interfaz_cambiada.emit(interfaz_abierta)



func _physics_process(_delta: float) -> void:
	if not is_multiplayer_authority():
		return
	if interfaz_abierta:
		move_input = Vector2.ZERO
		return
	move_input = Input.get_vector("move_left", "move_right", "move_forward","move_backward")
	if Input.is_action_just_pressed("correr"):
		broadcast_correr.rpc()
	if Input.is_action_just_pressed("jump"):
		broadcast_jump.rpc()

func _unhandled_input(event: InputEvent) -> void:
	if not is_multiplayer_authority():
		return
	mouse_motion = event as InputEventMouseMotion
	if mouse_motion:
		mouse_vector = mouse_motion.relative
		
# Correr se manda confiable porque es un interruptor: cada aviso da vuelta el estado,
# asi que un paquete perdido no se arregla con el siguiente y deja a esa maquina
# corriendo cuando el resto la ve caminando.
@rpc("call_local", "reliable")
func broadcast_correr() -> void:
	correr = not correr
	if correr:
		move_speed = 4
	else:
		move_speed = 1

#@rpc("call_local")
#func broadcast_interaccionE() -> void:
#	E = true

@rpc("call_local")
func broadcast_idle1() -> void:
	idle1 = true

@rpc("call_local")
func broadcast_idle2() -> void:
	idle2 = true
	
# El salto se manda confiable porque es un aviso de una sola vez: si el paquete se
# pierde, el resto de las maquinas nunca ven saltar a este gato.
@rpc("call_local", "reliable")
func broadcast_jump() -> void:
	jump = true
