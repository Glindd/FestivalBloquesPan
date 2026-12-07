extends Node3D

@export var player_scene: PackedScene
@onready var spawn_points: Node3D = $SpawnPoints
@onready var players: Node3D = $Players
@onready var player_spawner: MultiplayerSpawner = $PlayerSpawner

## El reloj del juego echa a andar junto con la ventana, y el de la jornada lo pone en
## hora recién cuando se termina de contar el cuento de entrada. La música no le hace
## caso hasta verlo con tiempo de sobra, para que el reloj de antes de abrir la
## panadería no le largue el remate en los primeros segundos.
const SEGUNDOS_PARA_FIARSE_DEL_RELOJ: int = 30

var _reloj_armado: bool = false
var _dia_cerrado: bool = false


func _ready() -> void:
	# La música de la partida arranca cuando se acaba el cuento de entrada, que es lo
	# primero que se ve al entrar. Partirla acá le pisaba la suya al cuento.
	_seguir_el_reloj()
	player_spawner.spawn_function = _spawn_player
	if not multiplayer.is_server():
		return
	else:
		await get_tree().create_timer(0.5).timeout
	for player_data: Statics.PlayerData in Game.instance.players:
		player_spawner.spawn(player_data.to_dict())
	GameManager.instance.game_time = 240


# El remate de la canción tiene que terminar junto con el reloj, así que la escena le va
# pasando al AudioManager lo que va marcando el día.
func _seguir_el_reloj() -> void:
	if GameManager.instance == null:
		await get_tree().process_frame
	if GameManager.instance == null:
		return
	GameManager.instance.timer_updated.connect(_al_cambiar_el_reloj)


func _al_cambiar_el_reloj(segundos_restantes: int) -> void:
	# Mientras se cuenta el cuento de entrada el reloj corre pero el día todavía no
	# empieza, así que a quien lee despacio le caería el remate encima del cuento.
	if Jornada.instance and Jornada.instance.contando_el_cuento():
		return
	if not _reloj_armado:
		_reloj_armado = segundos_restantes > SEGUNDOS_PARA_FIARSE_DEL_RELOJ
		return
	# El reloj vuelve a subir cuando empieza un día nuevo, y ahí la música parte de nuevo.
	if _dia_cerrado and segundos_restantes > 0:
		_dia_cerrado = false
		AudioManager.iniciar_musica_de_partida()
	elif segundos_restantes == 0:
		_dia_cerrado = true
	AudioManager.avisar_segundos_restantes(segundos_restantes)


func _spawn_player(data: Dictionary) -> Node:
	var player_data:Statics.PlayerData = Statics.PlayerData.from_dict(data)
	
	var player_inst: Player = player_scene.instantiate()
	player_inst.set_multiplayer_authority(player_data.id)
	
	player_inst.name = str(player_data.id)
	var spawn_point: Node3D = spawn_points.get_child(player_data.index)
	player_inst.position = spawn_point.global_position
	return player_inst

	
	
