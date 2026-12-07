class_name MainMenu
extends Control

# El menú principal. Además de los botones de siempre lleva los tres paneles que se abren
# encima sin salir de acá: los ajustes, los puntajes y la hoja de cómo jugar.
#
# Los dos botones de jugar llevan derecho a armar la conexión. El cuento de entrada se
# cuenta después, ya dentro de la partida y con todos conectados, porque contarlo antes
# dejaba leyendo a quien todavía no sabía si la partida se iba a armar.

@onready var host: Button = %Host
@onready var join: Button = %Join
@onready var ajustes: Button = %Ajustes
@onready var como_jugar: Button = %ComoJugar
@onready var puntajes: Button = %Puntajes
@onready var credits: Button = %Credits
@onready var quit: Button = %Quit
@onready var menu_ajustes: MenuAjustes = %MenuAjustes
@onready var pantalla_puntajes: PantallaPuntajes = %PantallaPuntajes
@onready var hoja_de_ayuda: ComoJugar = %ComoJugarPanel


func _ready() -> void:
	# El menú se maneja con el mouse, así que el puntero arranca siempre a la vista.
	# Al volver de una partida la ventana puede venir con el puntero tomado.
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	AudioManager.play_music(AudioManager.music_menu)
	if Game.instance.multiplayer_test:
		# El cambio se pide diferido porque el árbol todavía está montando esta escena
		# y no se le puede sacar de abajo el nodo que está agregando.
		get_tree().change_scene_to_file.call_deferred("res://lobby/lobby_test.tscn")
		return

	quit.pressed.connect(func() -> void: get_tree().quit())
	host.pressed.connect(_al_abrir_panaderia)
	join.pressed.connect(_al_unirse)
	credits.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://ui/credits.tscn"))
	ajustes.pressed.connect(menu_ajustes.abrir)
	menu_ajustes.cerrado.connect(ajustes.grab_focus)
	como_jugar.pressed.connect(hoja_de_ayuda.abrir)
	hoja_de_ayuda.cerrado.connect(como_jugar.grab_focus)
	puntajes.pressed.connect(pantalla_puntajes.abrir)
	pantalla_puntajes.cerrado.connect(puntajes.grab_focus)

	host.grab_focus()


func _al_abrir_panaderia() -> void:
	get_tree().change_scene_to_file("res://lobby/host_screen.tscn")


func _al_unirse() -> void:
	get_tree().change_scene_to_file("res://lobby/join_screen.tscn")
