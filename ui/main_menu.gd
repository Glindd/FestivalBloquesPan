class_name MainMenu
extends Control

# El menú principal. Además de los botones de siempre lleva los tres paneles que se abren
# encima sin salir de acá: los ajustes, los puntajes y la hoja de cómo jugar.
#
# El cuento de entrada se cuenta antes de ir al lobby, no dentro de la partida. Así cada
# quien lo lee o se lo salta a su ritmo sin que el reloj del día esté corriendo.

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
@onready var cutscene: Cutscene = %Cutscene

# A qué pantalla ir cuando se acabe el cuento de entrada. Se guarda porque el botón que
# lo decidió ya quedó atrás cuando el jugador termina de leer.
var _destino: String = ""


func _ready() -> void:
	AudioManager.play_music(AudioManager.music_menu)
	if Game.instance.multiplayer_test:
		get_tree().change_scene_to_file("res://lobby/lobby_test.tscn")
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
	cutscene.terminada.connect(_al_terminar_el_cuento)

	host.grab_focus()


func _al_abrir_panaderia() -> void:
	_destino = "res://lobby/host_screen.tscn"
	cutscene.reproducir(Cutscene.APERTURA, Cutscene.TITULO_APERTURA,
			AudioManager.music_cutscene_intro)


func _al_unirse() -> void:
	_destino = "res://lobby/join_screen.tscn"
	cutscene.reproducir(Cutscene.APERTURA, Cutscene.TITULO_APERTURA,
			AudioManager.music_cutscene_intro)


func _al_terminar_el_cuento() -> void:
	if _destino.is_empty():
		return
	get_tree().change_scene_to_file(_destino)
