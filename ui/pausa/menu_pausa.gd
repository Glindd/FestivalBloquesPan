class_name MenuPausa
extends Control

# Menú de pausa de la partida.
#
# No pausa nada. En un juego de varios no se puede parar el mundo, porque los otros tres
# gatos siguen cocinando y el día sigue corriendo. Lo que hace es tapar la pantalla y
# soltarle el control al jugador, igual que la tienda: su gato deja de caminar y deja de
# girar la cámara mientras el panel está abierto.
#
# Los ajustes son los mismos que se pueden tocar desde el menú principal, así que viven
# en su propia escena y acá solo se abren encima.

## Se emite al abrirse, para que el HUD se esconda y suelte el control del gato.
signal abierto
## Se emite al cerrarse, para devolverle el control al gato.
signal cerrado

@onready var boton_continuar: Button = %BotonContinuar
@onready var boton_ajustes: Button = %BotonAjustes
@onready var boton_salir: Button = %BotonSalir
@onready var ajustes: MenuAjustes = %Ajustes


func _ready() -> void:
	hide()
	# Cada gato de la partida trae su propia copia de este menú, también los de los
	# otros jugadores. Solo escucha la tecla el del gato de esta máquina: si no,
	# Escape podía abrir el menú de un gato ajeno, que tapaba la pantalla sin soltar
	# el puntero ni frenar al gato de quien la apretó.
	set_process_unhandled_input(is_multiplayer_authority())
	boton_continuar.pressed.connect(cerrar)
	boton_ajustes.pressed.connect(_abrir_ajustes)
	boton_salir.pressed.connect(_salir_al_menu)
	ajustes.cerrado.connect(_al_cerrar_los_ajustes)


# Se escucha en _unhandled_input a propósito: así los paneles que ya están abiertos, como
# la tienda o la rueda de emotes, se quedan con la tecla antes y Escape cierra lo de más
# arriba en vez de abrir el menú por encima de todo.
#
# Con los ajustes encima la tecla es de ellos, que son los que están más arriba.
func _unhandled_input(evento: InputEvent) -> void:
	if ajustes.visible:
		return
	if not visible:
		if evento.is_action_pressed("Menu"):
			abrir()
			get_viewport().set_input_as_handled()
		return
	if evento.is_action_pressed("Menu"):
		cerrar()
	get_viewport().set_input_as_handled()


func abrir() -> void:
	show()
	boton_continuar.grab_focus()
	abierto.emit()


func cerrar() -> void:
	ajustes.hide()
	hide()
	cerrado.emit()


func _abrir_ajustes() -> void:
	ajustes.abrir()


func _al_cerrar_los_ajustes() -> void:
	if visible:
		boton_continuar.grab_focus()


func _salir_al_menu() -> void:
	cerrar()
	if Lobby.instance:
		Lobby.instance.go_to_menu()
