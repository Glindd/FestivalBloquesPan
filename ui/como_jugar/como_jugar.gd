class_name ComoJugar
extends Control

# La hoja de instrucciones del menú principal. Todo lo que dice vive en la escena, porque
# es texto fijo: acá solo se abre, se cierra y se devuelve el foco.
#
# Vive como panel del menú principal, igual que los ajustes y los puntajes.

## Se emite al cerrarse, para que quien lo abrió recupere el foco de sus botones.
signal cerrado

@onready var hoja: ScrollContainer = %Hoja
@onready var boton_volver: Button = %BotonVolver


func _ready() -> void:
	hide()
	boton_volver.pressed.connect(cerrar)


func _unhandled_input(evento: InputEvent) -> void:
	if not visible:
		return
	if evento.is_action_pressed("Menu"):
		cerrar()
	get_viewport().set_input_as_handled()


func abrir() -> void:
	# Se abre siempre arriba, aunque la vez anterior se haya dejado a medio leer.
	hoja.scroll_vertical = 0
	show()
	boton_volver.grab_focus()


func cerrar() -> void:
	hide()
	cerrado.emit()
