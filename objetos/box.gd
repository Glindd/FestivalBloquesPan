class_name ObjetoInteractuable
extends Node3D

@onready var interaccion_area: InteraccionArea = $Interaccion_area

@export var tiempo_accion: float = 3

func _ready() -> void:
	interaccion_area.interact.connect(_request_interaction)
	interaccion_area.interact_q.connect(_request_interaction_q)
	
func _request_interaction() -> void:
	_execute_interaction.rpc_id(1)

@rpc("any_peer", "call_local", "reliable")
func _execute_interaction() -> void:
	pass

## Si el mueble va a hacer algo con la tecla E en este momento. Vale lo mismo que
## para la Q: el área de interacción lo pregunta antes de quedarse con la tecla,
## que es la que usa el gato para tomar y soltar cosas.
func usa_e(_jugador: Player) -> bool:
	return true

func _request_interaction_q() -> void:
	_execute_interaction_q.rpc_id(1)
	
@rpc("any_peer", "call_local", "reliable")
func _execute_interaction_q() -> void:
	pass

## Si el mueble va a hacer algo con la tecla Q en este momento. El área de
## interacción lo pregunta antes de quedarse con la tecla: si se la queda igual,
## el gato parado al lado de un mueble que no recibe nada se queda sin poder
## soltar lo que trae en las manos.
func usa_q(_jugador: Player) -> bool:
	return false

## Lo que dice el cartel que ve el jugador parado al lado. Cada objeto lo cambia por lo
## que de verdad puede hacer ahí en ese momento, que no es lo mismo en la mesa que en el
## horno ni con las manos llenas que vacías.
func texto_de_ayuda(_jugador: Player) -> String:
	return "Presionar E"
