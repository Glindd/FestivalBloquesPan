class_name MainMenu
extends Control


@onready var host: Button = %Host
@onready var join: Button = %Join
@onready var ajustes: Button = %Ajustes
@onready var credits: Button = %Credits
@onready var quit: Button = %Quit
@onready var menu_ajustes: MenuAjustes = %MenuAjustes

func _ready() -> void:
	AudioManager.play_music(AudioManager.music_menu)
	if Game.instance.multiplayer_test:
		get_tree().change_scene_to_file("res://lobby/lobby_test.tscn")
		return
	
	quit.pressed.connect(func() -> void: get_tree().quit())
	host.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://lobby/host_screen.tscn"))
	join.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://lobby/join_screen.tscn"))
	credits.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://ui/credits.tscn"))
	ajustes.pressed.connect(menu_ajustes.abrir)
	menu_ajustes.cerrado.connect(ajustes.grab_focus)
	
	host.grab_focus()
