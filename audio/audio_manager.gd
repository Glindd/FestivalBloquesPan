extends Node

# La música usa dos reproductores porque el paso de una pista a otra se hace cruzando las
# dos: mientras una baja la otra ya entró. Con uno solo el empalme queda como un corte.
@onready var music_player: AudioStreamPlayer = $MusicPlayer
@onready var music_player_2: AudioStreamPlayer = $MusicPlayer2
@onready var ui_player: AudioStreamPlayer = $UIPlayer

## Cuánto dura el cruce normal entre dos pistas. Las canciones vienen cortadas a la medida
## y calzan una detrás de otra, así que el cruce es apenas lo justo para que el empalme no
## se oiga como un tijeretazo. De paso se come el poco silencio que el mp3 deja pegado al
## principio y al final de cada archivo.
const CRUCE_ENTRE_PISTAS: float = 0.1

## El remate de la partida entra con un cruce mucho más ancho, porque no es un cambio de
## pista cualquiera sino el cierre del día.
const CRUCE_DEL_REMATE: float = 1.5

## En qué segundo del remate cae su última nota. Lo que sigue es la cola de reverberación,
## que apenas se oye, y si se contara como parte de la pista el cierre terminaría de sonar
## bastante antes de que el día se acabe. Medido sobre el archivo: el cuerpo de la canción
## llega hasta ahí y de ese punto en adelante el nivel se desploma.
const ULTIMA_NOTA_DEL_REMATE: float = 3.25

## Volumen con el que se da por apagado un reproductor.
const VOLUMEN_APAGADO_DB: float = -60.0

@export_group("Música")
@export var music_menu: AudioStream
@export var music_lobby: AudioStream
@export var music_game_intro: AudioStream
@export var music_game_loop: AudioStream
@export var music_game_final: AudioStream
@export var music_cutscene_intro: AudioStream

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

# Cuál de los dos reproductores lleva la pista que se está escuchando.
var _reproductor_activo: AudioStreamPlayer

# La pista que entra cuando la de ahora se acabe.
var _pista_encadenada: AudioStream = null

# La pista que se repite. Casi siempre es la misma que suena, salvo en la entrada de la
# partida, que encadena con el bucle y recién ahí el bucle se encadena consigo mismo.
var _pista_en_bucle: AudioStream = null

var _cruce_total: float = 0.0
var _cruce_corrido: float = 0.0

# La entrada de la canción de la partida se escucha una sola vez por sesión.
var _intro_de_partida_sonada: bool = false

# Para no lanzar el remate dos veces dentro del mismo día.
var _remate_lanzado: bool = false


## Pone una pista de fondo y deja ir la que viniera sonando. Si ya es esa la que suena no
## hace nada, así una pantalla puede pedirla al entrar sin cortar la música.
##
## La pista se encadena consigo misma en vez de usar el bucle del propio archivo. El mp3
## guarda un poco de silencio al principio y al final, y el bucle del archivo lo deja como
## hueco en cada vuelta, mientras que el cruce se lo come.
func play_music(stream: AudioStream) -> void:
	if stream == null or _reproductor_activo.stream == stream:
		return
	_remate_lanzado = false
	_pista_en_bucle = stream
	_pista_encadenada = stream
	_cambiar_a(stream, CRUCE_ENTRE_PISTAS)


## Arranca la música de la partida. La primera vez pasa por la entrada de la canción y de
## ahí empalma con el bucle. En los días siguientes entra derecho al bucle.
func iniciar_musica_de_partida() -> void:
	_remate_lanzado = false
	if _intro_de_partida_sonada or music_game_intro == null:
		play_music(music_game_loop)
		return
	_intro_de_partida_sonada = true
	play_music(music_game_intro)
	_pista_en_bucle = music_game_loop
	_pista_encadenada = music_game_loop


## Le avisa a la música cuántos segundos le quedan al día. Cuando quedan los justos para
## que el remate alcance a llegar a su última nota, lo lanza, de modo que esa nota caiga en
## el mismo momento en que el reloj marca cero y se abre el cierre del día. La cola de
## reverberación queda sonando encima del resumen, que es donde corresponde.
func avisar_segundos_restantes(segundos: int) -> void:
	if _remate_lanzado or music_game_final == null:
		return
	var largo: float = _largo_util_del_remate()
	if segundos > int(ceil(largo)):
		return
	_remate_lanzado = true
	# El reloj avisa en segundos enteros y el remate casi nunca cae en un número redondo,
	# así que primero se espera la fracción que sobra.
	var espera: float = float(segundos) - largo
	if espera > 0.0:
		await get_tree().create_timer(espera).timeout
	_pista_en_bucle = null
	_pista_encadenada = null
	_cambiar_a(music_game_final, CRUCE_DEL_REMATE)


## Cuánto del remate hay que alcanzar a tocar antes de que el reloj llegue a cero.
func _largo_util_del_remate() -> float:
	if music_game_final == null:
		return 0.0
	return minf(ULTIMA_NOTA_DEL_REMATE, music_game_final.get_length())


func play_ui(stream: AudioStream, random_pitch: bool = false) -> void:
	if stream == null:
		return
	ui_player.stream = stream
	ui_player.pitch_scale = randf_range(0.94, 1.06) if random_pitch else 1.0
	ui_player.play()

func _ready() -> void:
	_reproductor_activo = music_player
	get_tree().node_added.connect(_al_anadir_nodo)
	# Conecta también los botones que ya existan en la primera escena
	for nodo: Node in get_tree().root.find_children("*", "BaseButton", true, false):
		_conectar_boton(nodo as BaseButton)

func _process(delta: float) -> void:
	_avanzar_el_cruce(delta)
	_encadenar_la_pista_siguiente()

# Mueve el cruce que esté en marcha. Las dos pistas se mezclan con la raíz del avance y no
# con el avance pelado, porque así suman lo mismo en todo el trayecto y el paso no se
# hunde a la mitad.
func _avanzar_el_cruce(delta: float) -> void:
	if _cruce_total <= 0.0:
		return
	_cruce_corrido = minf(_cruce_corrido + delta, _cruce_total)
	var avance: float = _cruce_corrido / _cruce_total
	var saliente: AudioStreamPlayer = _reproductor_dormido()
	_poner_volumen(_reproductor_activo, sqrt(avance))
	_poner_volumen(saliente, sqrt(1.0 - avance))
	if _cruce_corrido < _cruce_total:
		return
	_cruce_total = 0.0
	saliente.stop()
	saliente.stream = null

# Cuando a la pista que suena le quedan los últimos instantes, entra la que sigue.
func _encadenar_la_pista_siguiente() -> void:
	if _pista_encadenada == null or not _reproductor_activo.playing:
		return
	var pista: AudioStream = _reproductor_activo.stream
	if pista == null or pista.get_length() - _posicion_real(_reproductor_activo) > CRUCE_ENTRE_PISTAS:
		return
	var siguiente: AudioStream = _pista_encadenada
	_pista_encadenada = _pista_en_bucle
	_cambiar_a(siguiente, CRUCE_ENTRE_PISTAS)

# Echa a andar la pista en el reproductor que esté libre y empieza a cruzar hacia ella.
func _cambiar_a(pista: AudioStream, cruce: float) -> void:
	if pista == null:
		return
	var entrante: AudioStreamPlayer = _reproductor_dormido()
	# Si venía un cruce a medio camino, la pista que ya iba saliendo se corta acá para no
	# dejar tres sonando a la vez.
	entrante.stop()
	entrante.stream = pista
	_poner_volumen(entrante, 0.0)
	entrante.play()
	var saliente: AudioStreamPlayer = _reproductor_activo
	_reproductor_activo = entrante
	_cruce_corrido = 0.0
	if not saliente.playing:
		_poner_volumen(entrante, 1.0)
		_cruce_total = 0.0
		return
	_cruce_total = cruce

func _reproductor_dormido() -> AudioStreamPlayer:
	return music_player_2 if _reproductor_activo == music_player else music_player

func _poner_volumen(reproductor: AudioStreamPlayer, ganancia: float) -> void:
	if ganancia <= 0.0:
		reproductor.volume_db = VOLUMEN_APAGADO_DB
		return
	reproductor.volume_db = maxf(linear_to_db(ganancia), VOLUMEN_APAGADO_DB)

# La posición que entrega el reproductor va un poco atrás de lo que se está oyendo, porque
# el audio sale por un búfer. Sumarle lo que lleva la mezcla y restarle la latencia de
# salida deja la cuenta pegada a lo que escucha el jugador.
func _posicion_real(reproductor: AudioStreamPlayer) -> float:
	return reproductor.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()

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
