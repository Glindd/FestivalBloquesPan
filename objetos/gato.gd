class_name Player
extends CharacterBody3D

@export var speed: float = 1
@export var jump_speed: float = 3
@export var acceleration: float = 6
@export var mouse_sensitivy: float = 0.005
@export var camera_min_pitch: float = -20
@export var camera_max_pitch: float = 30
@export var spring_min_pitch: float = -50
@export var spring_max_pitch: float = 50

# Cuánto se pueden parecer dos ingredientes en puntería antes de que se decida por el
# más cercano. Son unos ocho grados en radianes.
const TOLERANCIA_DE_PUNTERIA: float = 0.14

## Qué tan transparente se ve el propio gato para su jugador, de 0 opaco a 1 invisible.
@export_range(0.0, 1.0) var transparencia_del_propio_gato: float = 0.35


## Los pelajes que puede tener un gato. A cada jugador le toca el que corresponde a su
## puesto en la partida, un dato que todas las máquinas ya conocen, así que todos ven
## del mismo color al mismo gato sin mandar nada más por la red. El primero es el pelaje
## del modelo tal como viene.
const PELAJES: Array[Color] = [
	Color(1.0, 1.0, 1.0),
	Color(1.0, 0.58, 0.26),
	Color(0.3, 0.28, 0.33),
]

## La misma textura del modelo, con más contraste alrededor del tono del pelaje. El
## tinte multiplica lo que hay debajo, así que sobre el naranjo y sobre el oscuro
## los ojos, el hocico y las rayas se confundían con el resto de la cara. Con esta
## copia el pelaje queda en el mismo tono y lo que se separa son los rasgos.
const TEXTURA_CON_CONTRASTE: Texture2D = preload(
	"res://Models/GatoV5_Bone_GatoBento_contraste.png")

## El modelo del abrigo se dibuja casi blanco y se confunde con el gato claro.
const COLOR_DEL_ABRIGO: Color = Color(0.42, 0.25, 0.14)

## El pelaje que le quedó a este gato. Se resuelve una sola vez al entrar a la partida.
var _pelaje: Color = PELAJES[0]

@export var is_emoteando: bool = false
# Los emotes que puede lanzar este gato. Los usan la rueda y los atajos K y L.
@export var emotes: EmoteSet
signal tiempo_trabajando(tiempo: int)

@onready var animation_player: AnimationPlayer = $GatoV5_Bone/AnimationPlayer
@onready var animation_tree: AnimationTree = $GatoV5_Bone/AnimationTree
@onready var action_state_machine: AnimationNodeStateMachinePlayback = animation_tree.get("parameters/StateMachine/playback")
@onready var t_inicio: float = animation_player.get_animation("Esqueleto_acción_004").length

enum Posicion {LIBRE, ARRIBA_DE, ABAJO_D}
var posicion_actual : Posicion = Posicion.LIBRE
var gato_base: Player = null
var gato_jinete: Player = null
# El perchero del que salió el abrigo que lleva puesta esta torre. Lo guarda el gato de
# arriba, que es el que lo pidió, para devolverlo al mismo sitio al deshacerse.
var _perchero_del_abrigo: Perchero = null
## Cuánto sube el de arriba al armarse la torre. Un gato mide 0,81 de alto, así que esto
## es la mayor parte de su cuerpo: queda parado sobre el otro y no hundido en su lomo,
## como pasaba con medio cuerpo. Lo que falta para el cuerpo entero es a propósito, para
## que hunda las patas en la cabeza del otro en vez de flotar sobre la punta de sus orejas.
const  OFFSET_ALTURA: Vector3 = Vector3(0,0.66,0)

## Cuánto se corre la cámara del que va arriba mientras dura la torre: largo del brazo y
## alto del pivote.
##
## Caminando por el piso el gato va en cuatro patas y la cabeza le queda abajo y adelante
## del lente, por eso se le ve la nuca. La animación de ir montado lo para en dos patas: la
## cabeza le sube casi medio cuerpo y se le corre hacia atrás, hasta quedar dentro de la
## cámara, y entonces no se ve nada. Estos dos números devuelven el lente a la misma
## distancia de la cabeza que tiene caminando, medidos del hueso de la cabeza en las dos
## poses.
const CAMARA_ARRIBA_LARGO: float = 1.8
const CAMARA_ARRIBA_ALTO: float = 1.9

## Cuántos segundos aguanta un gato con otro encima antes de que se le doblen las patas,
## y cuántos tarda en recuperarse del todo una vez que queda suelto. Se recupera más
## rápido de lo que se gasta, para que los dos gatos se vayan turnando solos sin tener
## que quedarse parados esperando.
const SEGUNDOS_DE_AGUANTE: float = 14.0

## Lo que se multiplica el gasto de aguante mientras corre el tutorial.
const RITMO_DEL_CANSANCIO_EN_EL_TUTORIAL: float = 0.25
const SEGUNDOS_PARA_RECUPERARSE: float = 8.0

## Desde qué fracción de aguante el de abajo empieza a arrastrar los pies, y qué parte de
## su velocidad le queda justo antes de que se le caiga la torre. El frenado avisa con el
## cuerpo que se está acabando, antes de que el jugador alcance a mirar la barra.
const AGUANTE_DEL_FRENO: float = 0.5
const FRENO_MAXIMO: float = 0.45

## Cuánto aguante necesita tener un gato para que se le puedan subir encima. Es el mismo
## corte en que la barra se pone roja, así que lo que el jugador ve en pantalla es
## exactamente lo que el juego le deja hacer.
const AGUANTE_MINIMO_PARA_CARGAR: float = 0.25

## El pin que el de arriba deja en el suelo para guiar al de abajo.
@export var escena_del_pin: PackedScene

## Cuánto espera entre un pin y el siguiente, y hasta dónde alcanza a marcar. El alcance
## corto lo obliga a ir guiando paso a paso en vez de señalar la otra punta de la cocina.
const SEGUNDOS_ENTRE_PINES: float = 0.45
const ALCANCE_DEL_PIN: float = 9.0

## Cuánto dura el remezón de la cámara al chocar, cuánto se mueve, qué parte del paso se
## pierde en el golpe, y desde qué velocidad un roce cuenta como choque.
const SEGUNDOS_DEL_REMEZON: float = 0.35
const REMEZON: float = 0.08
const FRENO_DEL_CHOQUE: float = 0.35
const VELOCIDAD_QUE_DUELE: float = 0.6

## Se emite en la máquina del gato que va abajo cuando la torre choca de frente con algo.
signal se_choco

var _momento_del_ultimo_pin: float = -999.0
var _pines_puestos: int = 0

## Cuántas marcas lleva puestas este gato desde que empezó la partida. Sube en todas las
## máquinas, porque la marca se pone en todas, y nunca baja, aunque las marcas se apaguen
## solas al rato. El tutorial la usa para saber si marcó durante el paso que se lo enseña:
## contando las marcas encendidas no serviría, porque hay un tope de tres y un jugador que
## ya venía marcando las tiene todas puestas antes de empezar.
var marcas_puestas: int = 0
var _remezon: float = 0.0

# Cuántos segundos de aguante le quedan. Lo cuenta cada máquina por su lado.
var aguante: float = SEGUNDOS_DE_AGUANTE

# Hasta cuánto llegaba el aguante la última vez que se miró. Sirve para darse cuenta de
# que una mejora recién comprada agrandó el tope.
var _tope_de_aguante: float = SEGUNDOS_DE_AGUANTE

@onready var arriba_de: Area3D = $ArribaDe
@onready var globo_cansancio: GloboCansancio = $GloboCansancio
## El tinte recorre todas las mallas del gato, incluida la del abrigo, así que la tela
## hay que identificarla por su nodo para no pintarla del color del pelaje.
const RUTA_DE_LA_TELA: NodePath = ^"ChaquetaTemporal/Cilindro"

@onready var capa: Node3D = $GatoV5_Bone/Esqueleto/Skeleton3D/Cube/Capa

enum {IDLE,WALK,RUN,ARRIBA}
var curAnim: int = IDLE
@onready var walk_val: float = 0
@onready var run: float = 0
@export var idle2: float = 0
@export var blend_speed: int = 15
var _cooldown_paso: float = 0.0
var _tiempo_en_aire: float = 0.0
var _pos_anterior: Vector3 = Vector3.ZERO
var _cooldown_cuero: float = 0.0
# La lee el gato de arriba para saber si el de abajo esta caminando.
var esta_caminando: bool = false

@onready var label_3d: Label3D = $GatoV5_Bone/Esqueleto/Skeleton3D/Cube/Label3D

@onready var spring_arm_3d: SpringArm3D = $SpringArm3D
@onready var camera_3d: Camera3D = $SpringArm3D/Camera3D
@onready var fov_base: float = 80.0

@onready var burbuja_emote: BurbujaEmote = $BurbujaEmote

@onready var input_synchronizer: InputSynchronizer = $InputSynchronizer
@onready var sync_timer: Timer = $SyncTimer

@onready var model: Node3D = $GatoV5_Bone/Esqueleto
@onready var collision_shape_3d: CollisionShape3D = $CollisionShape3D

# variables para tomar objetos
@onready var shape_cast: ShapeCast3D = $SpringArm3D/Camera3D/GrabArea
@onready var nodo_agarre: Marker3D = $SpringArm3D/Camera3D/GrabArea/GrabTarget
# tambien se usa camera_3d
var objeto_en_mano: Ingrediente = null

# Cuánto le falta a este gato para llegar a donde dijo su dueño. Solo lo usan las copias
# remotas: el gato propio siempre sabe dónde está.
var _error_de_red: Vector3 = Vector3.ZERO

# Qué tan rápido se absorbe esa diferencia. Más alto corrige antes y se nota más el
# tirón, más bajo queda suave pero el gato va más atrasado de lo que de verdad está.
const VELOCIDAD_DE_CORRECCION: float = 10.0

# Hacia dónde mira el gato de otra máquina. El aviso llega veinte veces por segundo, así
# que en vez de pegar la cámara de un salto se guarda el rumbo y se llega arrastrando,
# igual que con la posición. El salto se nota sobre todo en lo que el gato lleve en la
# mano, que cuelga a casi un metro del eje de giro y pega un tirón en cada aviso.
var _rumbo_de_red: Vector3 = Vector3.ZERO
var _tiene_rumbo_de_red: bool = false

# Qué tan rápido se alcanza ese rumbo. Está puesto para cubrir casi todo el camino antes
# de que llegue el aviso siguiente, así que el gato queda suave sin ir girando atrasado.
const VELOCIDAD_DE_GIRO: float = 18.0

# El largo del brazo de cámara cuando el jugador camina normal. Cada vez que una
# animación lo aleja para mostrar al gato entero, este número sirve para notarlo.
var _largo_normal_de_camara: float = 0.0
var _alto_normal_de_camara: float = 0.0

# Si el jugador pidió el puntero suelto con Alt. Mientras está en false el mouse queda
# tomado por la ventana y no se sale de la pantalla, como en un juego en primera persona,
# y lo que se apunta es el centro. Con un panel abierto el puntero se suelta igual, sin
# tocar esta marca, así que al cerrar el panel vuelve a quedar como lo dejó el jugador.
var _puntero_suelto: bool = false
#var was_colliding: Ingrediente = null

func _ready() -> void:
	_pos_anterior = global_position
	sync_timer.timeout.connect(_on_sync_timeout)
	
	arriba_de.body_entered.connect(_on_arriba_de_body_entered)
	if Mejoras.instance:
		Mejoras.instance.mejora_comprada.connect(_al_comprarse_una_mejora)
		_tope_de_aguante = aguante_maximo()
	
	var player_data: Statics.PlayerData = Game.instance.get_player(get_multiplayer_authority())
	label_3d.text = player_data.name
	if player_data.index >= 0:
		_pelaje = PELAJES[player_data.index % PELAJES.size()]
	capa.visible = false
	label_3d.visible = not is_multiplayer_authority()
	#sprite_puntero.visible = is_multiplayer_authority()
	camera_3d.current = is_multiplayer_authority()
	_largo_normal_de_camara = spring_arm_3d.spring_length
	_alto_normal_de_camara = spring_arm_3d.position.y
	_actualizar_materiales()
	if is_multiplayer_authority():
		input_synchronizer.interfaz_cambiada.connect(_al_cambiar_la_interfaz)
		_acomodar_el_puntero()
		sync_timer.start()

# Mientras el jugador camina, la cámara va a pocos centímetros de la cabeza y el propio
# gato le tapa lo que tiene delante y en el suelo, así que se vuelve translúcido. En
# cuanto una animación aleja la cámara para mostrarlo entero, como los emotes o el
# trabajo en la mesa, vuelve a verse con su pelaje de siempre. Esto es solo para el
# dueño del gato: los demás lo ven entero en todo momento.
#
# El proyecto renderiza en Compatibility, donde la propiedad transparency de
# GeometryInstance3D no tiene efecto, así que el alfa va en una copia del material de
# cada superficie. La copia es solo de esta instancia y no toca el material importado.
func _actualizar_materiales() -> void:
	var translucido: bool = false
	var opacidad: float = 1.0
	if is_multiplayer_authority():
		var camara_en_la_cabeza: bool = spring_arm_3d.spring_length <= _largo_de_camara_al_caminar() + 0.01
		translucido = camara_en_la_cabeza and not is_zero_approx(transparencia_del_propio_gato)
		opacidad = 1.0 - transparencia_del_propio_gato
	var tela: Node = capa.get_node_or_null(RUTA_DE_LA_TELA)
	for malla: MeshInstance3D in _mallas_de(model):
		var tinte: Color = COLOR_DEL_ABRIGO if malla == tela else _pelaje
		var hay_que_pintar: bool = tinte != PELAJES[0]
		for superficie: int in range(malla.get_surface_override_material_count()):
			# Se saca primero la copia anterior para volver a leer el material original.
			malla.set_surface_override_material(superficie, null)
			if not translucido and not hay_que_pintar:
				continue
			malla.set_surface_override_material(superficie, _material_pintado(
				malla.get_active_material(superficie), tinte, hay_que_pintar,
				opacidad if translucido else 1.0, translucido))


# Las mallas del abrigo no traen material y se dibujan con el blanco por defecto, así que
# para esas hay que crear uno. Devuelve null si el material no admite alfa de albedo.
func _material_pintado(original: Material, tinte: Color, pintar: bool, opacidad: float,
		translucido: bool) -> BaseMaterial3D:
	var copia: BaseMaterial3D = null
	if original == null:
		copia = StandardMaterial3D.new()
	elif original is BaseMaterial3D:
		copia = (original as BaseMaterial3D).duplicate()
	else:
		return null
	if pintar:
		# El tinte multiplica la textura del modelo, así que el dibujo del pelaje y las
		# sombras propias se mantienen y solo cambia el color.
		var alfa: float = copia.albedo_color.a
		copia.albedo_color = tinte
		copia.albedo_color.a = alfa
		# Debajo del tinte va la textura con más contraste. El abrigo no trae ninguna,
		# así que se queda con su color plano.
		if copia.albedo_texture != null:
			copia.albedo_texture = TEXTURA_CON_CONTRASTE
	if translucido:
		copia.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		copia.albedo_color.a = opacidad
		# El material del gato viene a dos caras, así que al bajarle el alfa también se
		# dibujaba la cara del otro lado de la cabeza y el jugador se veía la cara a sí mismo.
		# Dibujando solo las caras que miran a la cámara queda la silueta con su pelaje.
		copia.cull_mode = BaseMaterial3D.CULL_BACK
	return copia


# El largo que le toca al brazo de cámara cuando el gato solo camina, sin ninguna animación
# que lo aleje para mostrarlo entero. Yendo en la torre ese largo es mayor a propósito.
func _largo_de_camara_al_caminar() -> float:
	if posicion_actual == Posicion.ARRIBA_DE:
		return _largo_normal_de_camara + CAMARA_ARRIBA_LARGO
	return _largo_normal_de_camara


# Se llama al armar y al deshacer la torre. Solo mueve la cámara del dueño del gato: los
# demás no miran por ella.
func _acomodar_la_camara_del_jinete() -> void:
	if not is_multiplayer_authority():
		return
	var va_arriba: bool = posicion_actual == Posicion.ARRIBA_DE
	spring_arm_3d.spring_length = _largo_de_camara_al_caminar()
	spring_arm_3d.position.y = _alto_normal_de_camara + (CAMARA_ARRIBA_ALTO if va_arriba else 0.0)
	_actualizar_materiales()


func _mallas_de(nodo: Node) -> Array[MeshInstance3D]:
	var encontradas: Array[MeshInstance3D] = []
	if nodo is MeshInstance3D:
		encontradas.push_back(nodo as MeshInstance3D)
	for hijo: Node in nodo.get_children():
		encontradas.append_array(_mallas_de(hijo))
	return encontradas


func _on_arriba_de_body_entered(body: Node3D) -> void:
	if body is Player and body != self:
		if self.posicion_actual == Posicion.LIBRE:
			if body.is_multiplayer_authority() and body.posicion_actual == Posicion.LIBRE:
				body.intentar_subir(self)

func _unhandled_input(event: InputEvent) -> void:
	if not is_multiplayer_authority():
		return
	#K y L botones
	if event.is_action_pressed("Idle1") and not is_emoteando:
		lanzar_emote(&"hola")
	if event.is_action_pressed("Idle2") and not is_emoteando:
		lanzar_emote(&"no")
	
	# tomar objetos
	if event.is_action_pressed("E_Interactuar"):
		if objeto_en_mano:
			soltar_objeto()
		else:
			tomar_objeto()

	if event.is_action_pressed("alternar_cursor"):
		_puntero_suelto = not _puntero_suelto
		_acomodar_el_puntero()

	var mouse_motion: InputEventMouseMotion = event as InputEventMouseMotion
	if mouse_motion:
		var sensibilidad: float = _sensibilidad_del_mouse()
		spring_arm_3d.rotation.y = spring_arm_3d.rotation.y - input_synchronizer.mouse_vector.x * sensibilidad
		camera_3d.rotation.x = clamp(
			camera_3d.rotation.x - input_synchronizer.mouse_vector.y * sensibilidad,
			deg_to_rad(camera_min_pitch),
			deg_to_rad(camera_max_pitch)
		)

# La sensibilidad sale de los ajustes del jugador. Mientras no haya ajustes cargados se
# usa la del inspector, que es la que trae la escena.
func _sensibilidad_del_mouse() -> float:
	if Configuracion.instance:
		return Configuracion.instance.sensibilidad_del_mouse
	return mouse_sensitivy


# Los gatos de los demás llegan veinte veces por segundo. En vez de pegarlos de un salto a
# donde avisó su dueño, se arrastra la diferencia de a poco mientras el gato sigue
# caminando y girando por su cuenta. Así el cuerpo, y con él lo que lleve en la mano, se ve
# andando y no dando tirones.
func _process(delta: float) -> void:
	if is_multiplayer_authority():
		return
	_acomodar_el_rumbo(delta)
	if _error_de_red.is_zero_approx():
		return
	var paso: Vector3 = _error_de_red * clampf(delta * VELOCIDAD_DE_CORRECCION, 0.0, 1.0)
	global_position += paso
	_error_de_red -= paso


# Arrastra la cámara del gato de otra máquina hacia el último rumbo que avisó su dueño. El
# giro se toma por el lado corto, así que pasar por detrás no manda al gato dando la vuelta
# entera.
func _acomodar_el_rumbo(delta: float) -> void:
	if not _tiene_rumbo_de_red:
		return
	var paso: float = clampf(delta * VELOCIDAD_DE_GIRO, 0.0, 1.0)
	spring_arm_3d.rotation = Vector3(
		lerp_angle(spring_arm_3d.rotation.x, _rumbo_de_red.x, paso),
		lerp_angle(spring_arm_3d.rotation.y, _rumbo_de_red.y, paso),
		lerp_angle(spring_arm_3d.rotation.z, _rumbo_de_red.z, paso)
	)
	
func handle_animation(delta: float) -> void:
	match curAnim:
		IDLE:
			walk_val = lerpf(walk_val,0,blend_speed*delta)
			run = lerpf(run,0,blend_speed*delta)
			idle2 = 0
		WALK:
			walk_val = lerpf(walk_val,1.5,blend_speed*delta)
			run = lerpf(run,0,blend_speed*delta)
			idle2 = 0
		RUN:
			walk_val = lerpf(walk_val,0,blend_speed*delta)
			run = lerpf(run,1.5,blend_speed*delta)
			idle2 = 0
		ARRIBA:
			walk_val = 0
			run = 0
			idle2 = 1
	update_tree()

func update_tree() -> void:
	animation_tree["parameters/Walk/blend_amount"] = walk_val
	animation_tree["parameters/Run/blend_amount"] = run
	animation_tree["parameters/Arriba/blend_amount"] = idle2
		
func _physics_process(delta: float) -> void:
	_contar_el_aguante(delta)
	_mostrar_el_cansancio()
	match posicion_actual:
		Posicion.LIBRE:
			comportamiento_normal(delta)
		Posicion.ARRIBA_DE:
			comportamiento_arriba(delta)
		Posicion.ABAJO_D:
			comportamiento_abajo(delta)
	_sonar_los_pasos(delta)
	_sonar_la_ropa(delta)


func _sonar_los_pasos(delta: float) -> void:
	var vel_horizontal: float = 0.0
	var en_suelo: bool = false
	if is_multiplayer_authority():
		_tiempo_en_aire = 0.0 if is_on_floor() else _tiempo_en_aire + delta
		vel_horizontal = Vector2(velocity.x, velocity.z).length()
		en_suelo = _tiempo_en_aire < 0.12
	else:
		var desplazamiento: Vector3 = global_position - _pos_anterior
		var dt: float = maxf(delta, 0.001)
		vel_horizontal = Vector2(desplazamiento.x, desplazamiento.z).length() / dt
		en_suelo = absf(desplazamiento.y / dt) < 0.35
	_pos_anterior = global_position

	var en_movimiento: bool = posicion_actual == Posicion.LIBRE or posicion_actual == Posicion.ABAJO_D
	esta_caminando = en_movimiento and vel_horizontal > 0.15 and en_suelo and not is_emoteando
	if not esta_caminando:
		_cooldown_paso = 0.0
		return

	_cooldown_paso -= delta
	if _cooldown_paso <= 0.0:
		$SfxPasos.pitch_scale = randf_range(1.15, 1.45)
		$SfxPasos.play()
		_cooldown_paso = 0.36 if vel_horizontal >= 2.4 else 0.70


# Al que va arriba se le oye la ropa cada tanto mientras el de abajo camina.
func _sonar_la_ropa(delta: float) -> void:
	var sfx_cuero: AudioStreamPlayer3D = get_node_or_null("SfxCuero")
	if sfx_cuero == null:
		return
	var va_arriba: bool = posicion_actual == Posicion.ARRIBA_DE and is_instance_valid(gato_base)
	var va_arriba_caminando: bool = va_arriba and gato_base.esta_caminando
	if not va_arriba_caminando:
		_cooldown_cuero = 0.0
		if sfx_cuero.playing:
			sfx_cuero.stop()
		return

	_cooldown_cuero -= delta
	if _cooldown_cuero <= 0.0 and not sfx_cuero.playing:
		sfx_cuero.pitch_scale = randf_range(0.76, 0.98)
		sfx_cuero.play()
		_cooldown_cuero = randf_range(1.6, 2.3)


# El aguante lo cuenta cada máquina por su cuenta, igual que la paciencia del cliente: así
# la barra se mueve pareja en todas y el frenado del de abajo da el mismo número en todas,
# sin mandar un numerito por la red en cada cuadro. Lo único que se reparte es el momento
# en que la torre se cae, y eso lo decide el dueño del gato de abajo para que no se
# desmonte dos veces.
#
# El de arriba no se recupera: va cargado, no descansando.
func _contar_el_aguante(delta: float) -> void:
	var maximo: float = aguante_maximo()
	if posicion_actual == Posicion.ABAJO_D:
		# Durante el tutorial el aguante no empieza a bajar hasta el paso que lo explica.
		# Cayéndose antes, la torre se desarma mientras los tres están leyendo.
		if Tutorial.instance and not Tutorial.instance.deja_cansarse():
			return
		aguante = maxf(aguante - delta * _ritmo_del_cansancio(), 0.0)
		if is_zero_approx(aguante) and is_multiplayer_authority():
			_tirar_la_torre()
		return
	if posicion_actual == Posicion.LIBRE and aguante < maximo:
		var por_segundo: float = maximo / _segundos_para_recuperarse()
		aguante = minf(aguante + delta * por_segundo, maximo)


# Una mejora que agranda el aguante lo deja además lleno. Sin esto el tope subía pero el
# gato seguía con lo que tenía adentro, así que el jugador se subía encima al tiro, veía
# que aguantaba lo mismo de siempre y daba por hecho que su compra no había servido.
#
# Se mira si el tope creció y no de qué mejora se trata, para que el gato no tenga que
# saber cuál de todas toca el aguante.
func _al_comprarse_una_mejora(_id_mejora: StringName) -> void:
	var tope: float = aguante_maximo()
	if tope > _tope_de_aguante:
		aguante = tope
	_tope_de_aguante = tope


## Cuántos segundos de aguante caben, ya contando lo que haya comprado la panadería.
func aguante_maximo() -> float:
	if Mejoras.instance:
		return SEGUNDOS_DE_AGUANTE * Mejoras.instance.factor_de_aguante()
	return SEGUNDOS_DE_AGUANTE


# A qué ritmo se gasta el aguante. En la partida, al suyo. Durante el tutorial, cuatro
# veces más lento: la barra igual se ve bajar, que es lo que hay que mostrar, pero los
# catorce segundos de carga quedan en casi un minuto, que alcanza de sobra para leer el
# paso, caminar hasta el mostrador y entregar sin que la torre se venga abajo encima.
func _ritmo_del_cansancio() -> float:
	if Tutorial.instance and Tutorial.instance.corriendo():
		return RITMO_DEL_CANSANCIO_EN_EL_TUTORIAL
	return 1.0


func _segundos_para_recuperarse() -> float:
	if Mejoras.instance:
		return SEGUNDOS_PARA_RECUPERARSE * Mejoras.instance.factor_de_recuperacion()
	return SEGUNDOS_PARA_RECUPERARSE


# La velocidad que pide el jugador, ya con la mejora de la panadería aplicada. Sale de
# acá y no de cada comportamiento para que caminar, ir arriba y ir abajo usen el mismo
# número y no se desarmen entre sí.
func _velocidad_objetivo() -> float:
	if Mejoras.instance:
		return input_synchronizer.move_speed * Mejoras.instance.factor_de_velocidad()
	return input_synchronizer.move_speed


# El globo que ven los demás. Lo muestra el gato de arriba, porque el de abajo se esconde
# entero al armarse la torre y un hijo suyo tampoco se dibujaría.
#
# Suelto también se muestra mientras se esté recuperando, así el resto sabe cuándo vuelve
# a estar en condiciones de cargar a alguien.
func _mostrar_el_cansancio() -> void:
	# Nunca se le muestra al dueño del gato del que cuelga. Yendo arriba le quedaba
	# justo delante de la cámara tapándole la vista, y recuperándose suelto le repetía
	# en el mundo la misma barra que ya tiene en el HUD. Es información para los otros.
	if is_multiplayer_authority():
		globo_cansancio.esconder()
		return
	if posicion_actual == Posicion.ARRIBA_DE and is_instance_valid(gato_base):
		globo_cansancio.mostrar(gato_base.fraccion_de_aguante())
		return
	if posicion_actual == Posicion.LIBRE and fraccion_de_aguante() < 1.0:
		globo_cansancio.mostrar(fraccion_de_aguante())
		return
	globo_cansancio.esconder()


## Cuánto aguante le queda, de 1 a 0. Es lo que mira la barra del HUD.
func fraccion_de_aguante() -> float:
	return clampf(aguante / maxf(aguante_maximo(), 0.001), 0.0, 1.0)


## Si este gato tiene a otro encima.
func esta_cargando() -> bool:
	return posicion_actual == Posicion.ABAJO_D


# Cuánto se le frena el paso al de abajo según lo cansado que esté. Hasta la mitad de la
# barra camina normal, y de ahí para abajo se va arrastrando cada vez más.
func _freno_por_cansancio() -> float:
	var queda: float = fraccion_de_aguante()
	if queda >= AGUANTE_DEL_FRENO:
		return 1.0
	return lerpf(FRENO_MAXIMO, 1.0, queda / AGUANTE_DEL_FRENO)


# Al de abajo se le acabó el aguante y la torre se deshace sola. El de arriba no se entera
# por su cuenta, así que el aviso sale por el mismo rpc que usa el desmonte de siempre.
func _tirar_la_torre() -> void:
	if not is_instance_valid(gato_jinete):
		return
	gato_jinete.rpc_sincronizar_desmonte.rpc()
	
func comportamiento_normal(delta: float) -> void:
	camera_3d.fov = lerpf(camera_3d.fov,fov_base,0.05)
	speed = lerpf(speed,_velocidad_objetivo(),0.05)
	if is_emoteando:
		velocity.x = move_toward(velocity.x,0,acceleration)
		velocity.z = move_toward(velocity.z,0,acceleration)
		move_and_slide()
		return
		
	if not is_on_floor():
		velocity += get_gravity()*delta
	animation_player.speed_scale = max(int(speed * 1), 1)
	
	#if was_colliding:
		#for i in range(shape_cast.get_collision_count()):
			#if was_colliding == shape_cast.get_collider(i):
				#was_colliding.label.hide()
				#was_colliding = null
	
	# Marcar lo que el gato tiene al frente es lo que hace aparecer su cartel, así que
	# solo lo hace el gato de esta máquina: el cartel es para su jugador.
	if is_multiplayer_authority() and not objeto_en_mano:
		var apuntado: Ingrediente = ingrediente_apuntado()
		if apuntado:
			apuntado.is_hovered = true
				
	if not is_emoteando:
		
		#El giro del gato
		model.rotation.y = lerp_angle(
			model.rotation.y,
			spring_arm_3d.rotation.y,
			10 * delta
		)
		collision_shape_3d.rotation = model.rotation
	

	if not input_synchronizer.move_input.is_zero_approx() and is_on_floor():
		if speed < 2.4:
			curAnim = WALK
		else:
			curAnim = RUN
	else:
		curAnim = IDLE

	if input_synchronizer.jump:
		if is_on_floor():
			curAnim = IDLE
			velocity.y = jump_speed
			$SfxSalto.pitch_scale = randf_range(1.3, 1.4)
			$SfxSalto.play()
		input_synchronizer.jump = false
		
	handle_animation(delta)
	
	var move_input: Vector2 = input_synchronizer.move_input
	var direction: Vector3 = model.transform.basis * Vector3(move_input.x, 0, move_input.y)
	var target: Vector2 = Vector2(direction.x, direction.z) * speed
	var current: Vector2 = Vector2(velocity.x, velocity.z)
	var result: Vector2 = current.move_toward(target, acceleration * delta)
	velocity.x = result.x
	velocity.z = result.y
	
	move_and_slide()

func comportamiento_arriba(delta: float) -> void:
	if is_instance_valid(gato_base):

		global_position = gato_base.global_position + OFFSET_ALTURA
		velocity = Vector3.ZERO
		#model.global_rotation = gato_base.model.rotation
		
		curAnim = ARRIBA
		handle_animation(delta)
	_marcar_el_rumbo()
	if input_synchronizer.jump:
		desmontarse()


# El de arriba va dejando marcas en el suelo para el que no ve. Duran poco a propósito,
# así que no es marcar el destino y desentenderse: es ir guiando todo el rato, esquivándole
# los muebles al de abajo.
#
# El punto lo calcula esta máquina y viaja ya resuelto, igual que hace el estante al
# repartir un ingrediente. Mandar solo el apretón no serviría: la cámara del de arriba
# apunta donde él mira, y eso no está sincronizado.
func _marcar_el_rumbo() -> void:
	if not is_multiplayer_authority() or escena_del_pin == null:
		return
	if input_synchronizer.interfaz_abierta:
		return
	if not Input.is_action_pressed("marcar_rumbo"):
		return
	var ahora: float = float(Time.get_ticks_msec()) / 1000.0
	if ahora - _momento_del_ultimo_pin < SEGUNDOS_ENTRE_PINES:
		return
	var donde: Vector3 = _donde_estoy_apuntando()
	if donde == Vector3.INF:
		return
	_momento_del_ultimo_pin = ahora
	_pines_puestos += 1
	_poner_pin.rpc(donde, multiplayer.get_unique_id(), _pines_puestos)


# Dónde cae la mirada del de arriba. Devuelve INF si apunta al vacío, para no dejar pines
# flotando en el aire.
func _donde_estoy_apuntando() -> Vector3:
	# El rayo sale del cursor y no del eje de la cámara. Tirándolo por el eje, el pin caía
	# siempre en el centro exacto de la pantalla y no donde el jugador tenía el puntero,
	# que es lo que él siente que está apuntando. Es el mismo punto de mira con el que se
	# toman los ingredientes.
	var punta: Vector2 = _punto_de_mira()
	var desde: Vector3 = camera_3d.project_ray_origin(punta)
	var mirada: Vector3 = camera_3d.project_ray_normal(punta)
	var consulta: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
			desde, desde + mirada * ALCANCE_DEL_PIN)
	consulta.exclude = [get_rid()]
	if is_instance_valid(gato_base):
		consulta.exclude.append(gato_base.get_rid())
	var golpe: Dictionary = get_world_3d().direct_space_state.intersect_ray(consulta)
	return golpe.position if golpe.has("position") else Vector3.INF


# El pin se crea en todas las máquinas con el mismo nombre, que sale de quién lo puso y
# del número que lleva, así que es el mismo en todas. Cada una lo borra sola cuando se le
# acaba el tiempo, porque todas cuentan lo mismo.
@rpc("any_peer", "call_local", "reliable")
func _poner_pin(donde: Vector3, de_quien: int, numero: int) -> void:
	if escena_del_pin == null:
		return
	_borrar_los_pines_de_mas(de_quien)
	var pin: PinRumbo = escena_del_pin.instantiate() as PinRumbo
	if pin == null:
		return
	marcas_puestas = maxi(marcas_puestas, numero)
	pin.name = "Pin_%d_%d" % [de_quien, numero]
	pin.de_quien = de_quien
	pin.numero = numero
	get_tree().current_scene.add_child(pin)
	pin.global_position = donde


# Cada guía puede tener pocos pines vivos. Al poner uno de más se va el más viejo, que es
# el de número más bajo. Se decide por ese número y no por el tiempo que lleva encendido,
# porque el reloj de cada máquina anda distinto y el número es el mismo en todas.
func _borrar_los_pines_de_mas(de_quien: int) -> void:
	var suyos: Array[PinRumbo] = []
	for nodo: Node in get_tree().get_nodes_in_group("pines"):
		var pin: PinRumbo = nodo as PinRumbo
		if pin and pin.de_quien == de_quien:
			suyos.push_back(pin)
	if suyos.size() < PinRumbo.PINES_A_LA_VEZ:
		return
	suyos.sort_custom(func(a: PinRumbo, b: PinRumbo) -> bool: return a.numero < b.numero)
	for i: int in suyos.size() - PinRumbo.PINES_A_LA_VEZ + 1:
		suyos[i].queue_free()
	
func comportamiento_abajo(delta: float) -> void:
	# Cargando al otro, el paso depende de lo cansado que esté. Como el freno se calcula
	# del aguante y el aguante corre igual en todas las máquinas, el gato se mueve igual
	# en todas sin tener que sincronizar la velocidad aparte.
	speed = lerpf(speed,_velocidad_objetivo() * _freno_por_cansancio(),0.05)
	# La cámara vuelve a ser normal. Antes la ceguera se hacía aplastándole el campo de
	# visión a un grado, que es una lente rota más que una ceguera: se seguía viendo, pero
	# un trozo enorme y deformado. Ahora lo que no deja ver es el velo del rumbo, que se le
	# abre en redondo donde el de arriba va dejando pines.
	camera_3d.fov = lerpf(camera_3d.fov, fov_base, 0.2)
	_remecer_la_camara(delta)
	
	model.rotation.y = lerp_angle(
			model.rotation.y,
			spring_arm_3d.rotation.y,
			10 * delta
		)
	collision_shape_3d.rotation = model.rotation
	gato_jinete.model.rotation = model.rotation
	
	if not input_synchronizer.move_input.is_zero_approx() and is_on_floor():
		if speed < 2.4:
			curAnim = WALK
		else:
			curAnim = RUN
	else:
		curAnim = IDLE
	handle_animation(delta)
	
	var move_input: Vector2 = input_synchronizer.move_input
	var direction: Vector3 = model.transform.basis * Vector3(move_input.x, 0, move_input.y)
	var target: Vector2 = Vector2(direction.x, direction.z) * speed
	var current: Vector2 = Vector2(velocity.x, velocity.z)
	var result: Vector2 = current.move_toward(target, acceleration * delta)
	velocity.x = result.x
	velocity.z = result.y

	move_and_slide()
	_sentir_el_choque(direction)


# El de abajo no ve lo que tiene al frente, así que el choque se lo cuenta el cuerpo: la
# imagen se remece, aparece el aviso y pierde el paso un momento. Es la otra forma que
# tiene de leer la cocina, además de los pines.
#
# Solo cuenta chocar de frente contra algo, no rozar una pared caminando a su lado, y solo
# si venía con algo de impulso. Si no, apoyarse en un mueble sería un temblor eterno.
func _sentir_el_choque(hacia_donde: Vector3) -> void:
	if not is_multiplayer_authority() or hacia_donde.is_zero_approx():
		return
	if Vector2(velocity.x, velocity.z).length() < VELOCIDAD_QUE_DUELE:
		return
	var rumbo: Vector3 = hacia_donde.normalized()
	for i: int in get_slide_collision_count():
		if get_slide_collision(i).get_normal().dot(rumbo) < -0.5:
			_remezon = 1.0
			speed *= FRENO_DEL_CHOQUE
			se_choco.emit()
			return


# El remezón se aplica a los desplazamientos de la cámara y no a su posición, para no
# pelearse con el brazo que la sostiene.
func _remecer_la_camara(delta: float) -> void:
	_remezon = maxf(_remezon - delta / SEGUNDOS_DEL_REMEZON, 0.0)
	if is_zero_approx(_remezon):
		enderezar_la_camara()
		return
	camera_3d.h_offset = randf_range(-1.0, 1.0) * REMEZON * _remezon
	camera_3d.v_offset = randf_range(-1.0, 1.0) * REMEZON * _remezon


## Deja la cámara derecha. La llama el desmonte, porque el remezón solo se apaga solo
## mientras el gato siga abajo.
func enderezar_la_camara() -> void:
	_remezon = 0.0
	camera_3d.h_offset = 0.0
	camera_3d.v_offset = 0.0


func intentar_subir(otro_gato: Player) -> void:
	if not is_multiplayer_authority():
		return
	# En la parte del tutorial que se hace de a dos solo sube el que quedó de arriba, y
	# solo encima del que quedó de abajo. A los demás no les pasa nada si lo intentan.
	if Tutorial.instance and not Tutorial.instance.deja_subirse(otro_gato):
		return
	if self.posicion_actual != Posicion.LIBRE or otro_gato.posicion_actual != Posicion.LIBRE:
		return
	# La torre solo se arma al lado del perchero, que es donde está el abrigo. Lo que hace
	# pasar por persona es el abrigo y no la altura, así que lejos del perchero subirse
	# encima de otro gato no serviría de nada.
	#
	# Se mide desde el gato de abajo, que es el que se queda plantado en el sitio mientras
	# dura la torre.
	var perchero: Perchero = _perchero_con_abrigo_cerca(otro_gato.global_position)
	if perchero == null:
		return
	# Mientras la barra del otro esté roja no se le puede subir nadie encima: tiene que
	# recuperar hasta salir del rojo. Esto no bota torres armadas, solo impide armar una
	# nueva. Al gato que ya va cargando no le pasa nada al entrar en rojo: aguanta hasta
	# que la barra se vacía del todo.
	if otro_gato.fraccion_de_aguante() <= AGUANTE_MINIMO_PARA_CARGAR:
		return
	# La última palabra la tiene el servidor y no esta máquina, porque el abrigo es uno
	# solo para toda la partida: dos parejas que se suban en el mismo instante en dos
	# computadores distintos verían las dos el abrigo colgado y armarían dos torres.
	rpc_id(1, "rpc_pedir_apilamiento", otro_gato.get_path(), perchero.get_path())


# El perchero que tenga el punto dentro de su radio y que todavía conserve su abrigo, o
# null si no hay ninguno a mano. Una escena que no traiga perchero no deja armar torres:
# no es un olvido, es la misma regla.
func _perchero_con_abrigo_cerca(punto: Vector3) -> Perchero:
	for nodo: Node in get_tree().get_nodes_in_group(Perchero.GRUPO):
		var perchero: Perchero = nodo as Perchero
		if perchero and perchero.abrigo_colgado and perchero.tiene_cerca(punto):
			return perchero
	return null


# Llega solo al servidor. Vuelve a mirar lo mismo que miró quien pidió subirse, porque
# entremedio puede haberse armado otra torre con el mismo abrigo.
@rpc("any_peer", "call_local", "reliable")
func rpc_pedir_apilamiento(ruta_gato_base: NodePath, ruta_perchero: NodePath) -> void:
	if not multiplayer.is_server():
		return
	var base: Player = get_node_or_null(ruta_gato_base)
	var perchero: Perchero = get_node_or_null(ruta_perchero) as Perchero
	if base == null or perchero == null:
		return
	if posicion_actual != Posicion.LIBRE or base.posicion_actual != Posicion.LIBRE:
		return
	if not perchero.abrigo_colgado:
		return
	rpc("rpc_sincronizar_apilamiento", ruta_gato_base, ruta_perchero)


@rpc("any_peer", "call_local", "reliable")
func rpc_sincronizar_apilamiento(ruta_gato_base: NodePath, ruta_perchero: NodePath) -> void:
	var base:Player= get_node_or_null(ruta_gato_base)
	if not base:
		return
		
	self.posicion_actual = Posicion.ARRIBA_DE
	self.gato_base = base
	# El abrigo es para quien mira desde afuera: tapa al de abajo y deja a los dos como un
	# solo gato alto. A los dos que van en la torre solo les estorba, así que en sus dos
	# máquinas no se dibuja.
	#
	# Al de abajo le cuelga justo delante de la cámara y le llena de beige los pocos
	# círculos que el velo le abre, y al de arriba le queda la tela colgando sobre su
	# propio gato, tapándole la vista.
	#
	# Es una decisión local: cada quien decide qué muestra, y por eso no se replica.
	self.capa.visible = not (is_multiplayer_authority() or base.is_multiplayer_authority())
	_acomodar_la_camara_del_jinete()

	base.posicion_actual = Posicion.ABAJO_D
	base.gato_jinete = self
	base.visible = false
	
	# El abrigo sale del perchero mientras lo lleva puesto esta torre. Es uno solo, así que
	# mientras alguien lo use no hay con qué armar otra.
	_perchero_del_abrigo = get_node_or_null(ruta_perchero) as Perchero
	if _perchero_del_abrigo:
		_perchero_del_abrigo.descolgar_el_abrigo()

	#collision_shape_3d.set_deferred("disabled", true)
	arriba_de.set_deferred("monitoring", false)
			
func desmontarse() -> void:
	if not is_multiplayer_authority():
		return
		
	if posicion_actual == Posicion.ARRIBA_DE and is_instance_valid(gato_base):
		rpc("rpc_sincronizar_desmonte")

@rpc("any_peer", "call_local", "reliable")
func rpc_sincronizar_desmonte() -> void:
	if is_instance_valid(gato_base):
		gato_base.posicion_actual = Posicion.LIBRE
		gato_base.gato_jinete = null
		gato_base.visible = true
		# Si la torre se deshace en mitad de un remezón, la cámara del de abajo quedaría
		# corrida para siempre, porque quien la devuelve a su sitio solo corre yendo abajo.
		gato_base.enderezar_la_camara()
		
	self.posicion_actual = Posicion.LIBRE
	self.gato_base = null
	self.capa.visible = false
	if is_instance_valid(_perchero_del_abrigo):
		_perchero_del_abrigo.colgar_el_abrigo()
	_perchero_del_abrigo = null
	_acomodar_la_camara_del_jinete()
	
	
	#collision_shape_3d.set_deferred("disabled", false)
	arriba_de.set_deferred("monitoring", true)
	$SfxSubirGato.pitch_scale = randf_range(0.95, 1.1)
	$SfxSubirGato.play()

	if is_multiplayer_authority():
		velocity.y = jump_speed
		velocity.z = -4.0
	$SfxBajarGato.play()

func _ajustar_camara(largo: float, alto:float) -> void:
	spring_arm_3d.spring_length += largo
	spring_arm_3d.position.y += alto
	_actualizar_materiales()
	
# Punto de entrada único para lanzar un emote. Lo usan la rueda y los atajos K y L.
func lanzar_emote(id: StringName) -> void:
	if not is_multiplayer_authority():
		return
	mostrar_emote.rpc(id)

# Muestra el emote en todas las máquinas: la burbuja sobre la cabeza siempre, y la
# animación del gato solo si el emote trae una.
@rpc("any_peer","call_local","reliable")
func mostrar_emote(id: StringName) -> void:
	# Solo el dueño del gato decide qué emote lanza. En la llamada local el emisor es
	# 0, porque no vino de la red.
	var emisor: int = multiplayer.get_remote_sender_id()
	if emisor != 0 and emisor != get_multiplayer_authority():
		return
	if emotes == null:
		return
	var emote: EmoteDef = emotes.buscar_por_id(id)
	if emote == null:
		return
	burbuja_emote.mostrar(emote.icono, emote.duracion_burbuja)
	if emote.tiene_animacion():
		_reproducir_emote_animado(emote.animacion_oneshot, emote.animacion_duracion)
	$SfxMaullido.pitch_scale = randf_range(0.9, 1.15)
	$SfxMaullido.play()

@rpc("any_peer","call_local","reliable")
func trigger_emotiza1() -> void:
	emotiza1()
	
func emotiza1() -> void:
	_reproducir_emote_animado(&"Idle1", 4.5)

@rpc("any_peer","call_local","reliable")
func trigger_emotiza2() -> void:
	emotiza2()
	
func emotiza2() -> void:
	_reproducir_emote_animado(&"Idle2", 3.5)

# Dispara el OneShot del AnimationTree que corresponde al emote. Mientras dura, el
# gato queda quieto y la cámara se aleja un poco para que se vea entero.
func _reproducir_emote_animado(nodo_oneshot: StringName, duracion: float) -> void:
	if is_emoteando:
		return
	is_emoteando = true
	_ajustar_camara(4,-1)
	animation_tree.set("parameters/%s/request" % nodo_oneshot, AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
	await get_tree().create_timer(duracion).timeout
	_ajustar_camara(-4,1)
	is_emoteando = false

#Accion predeterminada
@rpc("any_peer","call_local","reliable")
func trigger_emotiza(duracion:float) -> void:
	if is_emoteando:
		return
	_ejecutar_animacion_emotiza(duracion)
	
func _ejecutar_animacion_emotiza(duracion: float) -> void:
	is_emoteando = true
	tiempo_trabajando.emit(duracion)
	_ajustar_camara(3,1)
	var t_desarrollo: float = max(0.0, duracion - t_inicio *2)
	action_state_machine.travel("Inicio")
	$SfxTrabajo.play()

	var tween_in: Tween = create_tween()
	tween_in.tween_property(animation_tree, "parameters/Accion/blend_amount", 1.0, 0.15)
	
	await get_tree().create_timer(t_inicio + t_desarrollo).timeout
	action_state_machine.travel("Fin")
	$SfxTrabajo.stop()
	await get_tree().create_timer(t_inicio-0.2).timeout
	_ajustar_camara(-3,-1)
	var tween_out: Tween = create_tween()
	tween_out.tween_property(animation_tree, "parameters/Accion/blend_amount", 0.0, 0.2)
	await tween_out.finished
	is_emoteando = false
	

func _on_sync_timeout() -> void:
	_sync.rpc(global_position, velocity)
	_sync2.rpc(spring_arm_3d.rotation)

@rpc("call_local", "unreliable")
func _sync(pos: Vector3, vel: Vector3) -> void:
	if is_multiplayer_authority():
		return
	# Se guarda cuánto hay que corregir en vez de corregirlo de golpe. El gato remoto
	# sigue caminando con la velocidad que avisó su dueño y la diferencia se reparte
	# entre los cuadros siguientes.
	_error_de_red = pos - global_position
	velocity = vel

@rpc("call_local","unreliable")
func _sync2(rot: Vector3) -> void:
	if is_multiplayer_authority():
		return
	_rumbo_de_red = rot
	_tiene_rumbo_de_red = true
	
# funciones auxiliares tomar objetos
## El ingrediente que el gato tiene al frente y podría tomar, o null si no hay ninguno
## a mano. Lo usan el cartel que aparece sobre el ingrediente y las mesas, que le ceden
## la tecla E cuando el jugador está mirando algo que quiere levantar.
##
## Si hay varios al alcance gana el más cercano al gato, que es el que el jugador tiene
## delante de los bigotes y el que espera levantar.
func ingrediente_apuntado() -> Ingrediente:
	if not shape_cast.is_colliding():
		return null
	# Para levantar cosas manda siempre el centro de la pantalla y no el cursor. Con
	# el puntero suelto, que es como se anda cuando alguien abre la tienda, el cursor
	# se queda donde lo dejaron y el gato apuntaba a cualquier lado: el cartel se
	# apagaba solo y la tecla no hacia nada aunque el gato estuviera justo al frente.
	var punta: Vector2 = get_viewport().get_visible_rect().size * 0.5
	var origen: Vector3 = camera_3d.project_ray_origin(punta)
	var mirada: Vector3 = camera_3d.project_ray_normal(punta)
	var elegido: Ingrediente = null
	var desvio_del_elegido: float = INF
	var distancia_del_elegido: float = INF
	for i: int in range(shape_cast.get_collision_count()):
		var tocado: Node = shape_cast.get_collider(i)
		if not (tocado is Ingrediente and tocado.is_in_group("tomable")):
			continue
		var candidato: Ingrediente = tocado as Ingrediente
		if candidato.held_by != 0:
			continue
		var hacia: Vector3 = candidato.global_position - origen
		if hacia.is_zero_approx():
			continue
		var desvio: float = mirada.angle_to(hacia)
		var distancia: float = hacia.length()
		var apunta_mejor: bool = desvio < desvio_del_elegido - TOLERANCIA_DE_PUNTERIA
		var apunta_igual: bool = absf(desvio - desvio_del_elegido) <= TOLERANCIA_DE_PUNTERIA
		if elegido == null or apunta_mejor or (apunta_igual and distancia < distancia_del_elegido):
			elegido = candidato
			desvio_del_elegido = desvio
			distancia_del_elegido = distancia
	return elegido


# Dónde está apuntando el jugador dentro de la pantalla. Con el mouse a la vista manda
# el cursor, que es lo que el jugador siente que está apuntando. Si el juego se queda
# con el mouse no hay cursor que seguir, así que manda el centro de la pantalla.
func _punto_de_mira() -> Vector2:
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		return get_viewport().get_visible_rect().size * 0.5
	return get_viewport().get_mouse_position()


# Deja el puntero como corresponde al momento. Mientras se cocina el mouse queda tomado
# por la ventana: no se sale de la pantalla y lo que se apunta es el centro, que es como
# se juega en primera persona. Alt lo suelta para poder darle a los botones del HUD, y
# apretarlo de nuevo lo vuelve a tomar.
#
# Con un panel abierto se suelta sí o sí, porque la tienda, el árbol y la pausa se
# manejan con el mouse. Al cerrarlo vuelve a como lo tenía el jugador.
#
# Solo manda el gato de esta máquina: los otros tres no deciden nada sobre este mouse.
func _acomodar_el_puntero() -> void:
	if not is_multiplayer_authority():
		return
	if _puntero_suelto or input_synchronizer.interfaz_abierta:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _al_cambiar_la_interfaz(_abierta: bool) -> void:
	_acomodar_el_puntero()


# Al salir de la partida el puntero se devuelve, porque los menús se manejan con el
# mouse y la ventana se lo quedaría tomado.
func _exit_tree() -> void:
	# Si el gato se va de la partida con el abrigo puesto, el abrigo vuelve al perchero.
	# Si no, quedaría perdido por el resto de la jornada y nadie más podría armar una torre.
	if is_instance_valid(_perchero_del_abrigo):
		_perchero_del_abrigo.colgar_el_abrigo()
		_perchero_del_abrigo = null
	if is_multiplayer_authority():
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func tomar_objeto() -> void:
	# El tutorial deja levantar cosas solo en los pasos que lo piden. Si no, en el paso de
	# mirar la tienda el gato se llenaría las manos y llegaría al siguiente sin poder
	# tomar lo que toca.
	if Tutorial.instance and not Tutorial.instance.deja_levantar():
		return
	var apuntado: Ingrediente = ingrediente_apuntado()
	if apuntado:
		apuntado.rpc_id(1, "request_tomar", multiplayer.get_unique_id())

func soltar_objeto() -> void:
	print("soltando objeto")
	if objeto_en_mano:
		print("objeto en mano se puede soltar")
		# Se suelta hacia donde el jugador está mirando y con un envión corto. Antes salía
		# disparado a cinco por el eje de la raíz del gato, que no es a donde mira.
		var throw_velocity = -camera_3d.global_transform.basis.z * 1.5
		var obj = objeto_en_mano
		objeto_en_mano = null
		if objeto_en_mano:
			print("objeto no se solto en player")
		
		obj.rpc_id(1, "request_soltar", multiplayer.get_unique_id(), throw_velocity)

func ceder_objeto(pos: Vector3) -> void:
	
	if objeto_en_mano:
		var obj = objeto_en_mano
		objeto_en_mano = null
		obj.soltar_en(pos)
