extends Node

@onready var music_player: AudioStreamPlayer = $MusicPlayer
@onready var ui_player: AudioStreamPlayer = $UIPlayer

@export_group("Música")
@export var music_menu: AudioStream
@export var music_game: AudioStream

@export_group("Efectos UI y Lobby")
@export var sfx_hover: AudioStream
@export var sfx_click: AudioStream
@export var sfx_back: AudioStream
@export var sfx_player_join: AudioStream
@export var sfx_match_start: AudioStream
@export var sfx_win: AudioStream
@export var sfx_lose: AudioStream
@export var sfx_coin: AudioStream
@export var sfx_tienda_abrir: AudioStream   # Kenney RPG: bookOpen.ogg
@export var sfx_tienda_cerrar: AudioStream  # Kenney RPG: bookClose.ogg
@export var sfx_pagina: AudioStream         # Kenney RPG: bookFlip1.ogg
@export var sfx_comprar: AudioStream        # Kenney RPG: handleCoins2.ogg
@export var sfx_tick: AudioStream           # Kenney Interface: tick_001.ogg
@export var sfx_error: AudioStream          # Kenney Interface: error_006.ogg

func play_music(stream: AudioStream) -> void:
	if stream == null or music_player.stream == stream:
		return
	music_player.stream = stream
	music_player.play()

func play_ui(stream: AudioStream, random_pitch: bool = false) -> void:
	if stream == null:
		return
	ui_player.stream = stream
	ui_player.pitch_scale = randf_range(0.94, 1.06) if random_pitch else 1.0
	ui_player.play()

func _ready() -> void:
	get_tree().node_added.connect(_al_anadir_nodo)
	# Conecta también los botones que ya existan en la primera escena
	for nodo: Node in get_tree().root.find_children("*", "BaseButton", true, false):
		_conectar_boton(nodo as BaseButton)

func _al_anadir_nodo(nodo: Node) -> void:
	if nodo is BaseButton:
		_conectar_boton(nodo as BaseButton)

func _conectar_boton(boton: BaseButton) -> void:
	if not boton.mouse_entered.is_connected(_on_boton_hover):
		boton.mouse_entered.connect(_on_boton_hover)
		boton.focus_entered.connect(_on_boton_hover)
	if not boton.pressed.is_connected(_on_boton_click):
		boton.pressed.connect(_on_boton_click)

func _on_boton_hover() -> void:
	play_ui(sfx_hover, true)

func _on_boton_click() -> void:
	play_ui(sfx_click)
