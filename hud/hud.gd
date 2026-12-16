extends Control

@onready var hud: Control = $"."


@onready var mostradorDinero: Label = %Dinero
@export var jugador: Player
## El panel de la tienda que abre el botón del toldo. Vive fuera del HUD porque tapa
## la pantalla entera, así que se enlaza desde la escena del gato.
@export var tienda: Tienda
## El panel que resume la jornada cuando se acaba el día. También vive fuera del HUD
## porque tapa la pantalla entera.
@export var cierre: CierreDeDia
## El cuento que cierra la historia al pasar el último día. Vive fuera del HUD por lo
## mismo que los demás paneles: tapa la pantalla entera.
@export var cutscene: Cutscene
## El menú de pausa, que también tapa la pantalla entera y vive fuera del HUD.
@export var pausa: MenuPausa
## El árbol de mejoras, que tapa la pantalla igual que la tienda.
@export var arbol: PanelArbol
## Lo que ve el gato mientras va abajo en la torre, que es casi nada. Vive fuera del HUD
## porque tapa la pantalla entera y tiene que quedar por debajo de los paneles.
@export var velo: VeloDelRumbo
## La tarjeta del tutorial de entrada. Vive fuera del HUD y por encima de los demás
## paneles, porque hay pasos que se hacen con la tienda o el árbol abiertos y ahí tiene
## que seguir leyéndose.
@export var tutorial: PanelTutorial
@onready var barra_trabajo: TextureProgressBar = %BarraTrabajo
@onready var boton_tienda: Button = %BotonTienda
@onready var barra_meta: TextureProgressBar = %BarraMeta
@onready var barra_cansancio: BarraCansancio = $BarraCansancio
@onready var boton_mejoras: Button = %BotonMejoras

# Para que la moneda suene solo cuando el dinero sube, no cada vez que se refresca.
var _dinero_anterior: int = -1

# En qué día quedó la panadería al abrirse la pantalla de cierre, y cómo terminó ese
# día. Se guardan porque los botones del panel llegan después, cuando el jugador decide
# qué hacer, y para entonces la jornada ya puede estar en otra cosa.
var _dia_del_cierre: int = 0
var _desenlace_del_cierre: Jornada.Desenlace = Jornada.Desenlace.SIGUE

func _ready() -> void:
	if GameManager.instance:
		_conectar_game_manager()
	else:
		await  get_tree().process_frame
		if GameManager.instance:
			_conectar_game_manager()
	if not is_multiplayer_authority():
		hud.hide()
		barra_trabajo.visible = false
	_preparar_tienda()
	_preparar_arbol()
	_preparar_pausa()
	_preparar_cansancio()
	_preparar_jornada()

# La barra de aguante solo la sigue el HUD del gato de esta máquina. Los otros gatos traen
# su propio HUD escondido, y no tiene sentido que anden calculando una barra que nadie ve.
func _preparar_cansancio() -> void:
	if not is_multiplayer_authority():
		return
	barra_cansancio.seguir(jugador)
	# El velo es la vista del jugador de esta máquina, así que tampoco lo siguen los HUD
	# escondidos de los otros gatos.
	if velo:
		velo.seguir(jugador)
	
# El botón solo aparece si la escena trae una tienda enlazada. Mientras está abierta el
# gato deja de caminar, porque el jugador está mirando el panel y no la cocina.
func _preparar_tienda() -> void:
	boton_tienda.visible = tienda != null
	if tienda == null:
		return
	boton_tienda.pressed.connect(_abrir_tienda)
	tienda.cerrada.connect(_al_cerrar_tienda)

# El HUD se esconde entero mientras dura la tienda. El panel lo tapaba a medias y el
# reloj quedaba cortado por el borde, y además la tienda ya muestra el dinero.
func _abrir_tienda() -> void:
	tienda.abrir()
	_cambiar_marca_de_interfaz(true)
	hud.hide()

func _al_cerrar_tienda() -> void:
	_cambiar_marca_de_interfaz(false)
	hud.visible = is_multiplayer_authority()

# El árbol de mejoras se abre y se cierra igual que la tienda: tapa la pantalla entera,
# así que mientras está abierto el HUD se esconde y el gato deja de caminar. El botón
# solo aparece si la escena trae un árbol enlazado.
func _preparar_arbol() -> void:
	boton_mejoras.visible = arbol != null
	if arbol == null:
		return
	boton_mejoras.pressed.connect(_abrir_arbol)
	arbol.cerrada.connect(_al_cerrar_el_arbol)

func _abrir_arbol() -> void:
	arbol.abrir()
	_cambiar_marca_de_interfaz(true)
	hud.hide()

func _al_cerrar_el_arbol() -> void:
	_cambiar_marca_de_interfaz(false)
	hud.visible = is_multiplayer_authority()

# El menú de pausa se comporta igual que la tienda: tapa la pantalla, así que mientras
# está abierto el HUD se esconde y el gato deja de caminar.
func _preparar_pausa() -> void:
	if pausa == null:
		return
	pausa.abierto.connect(_al_abrir_la_pausa)
	pausa.cerrado.connect(_al_cerrar_la_pausa)

func _al_abrir_la_pausa() -> void:
	_cambiar_marca_de_interfaz(true)
	hud.hide()
	if tutorial:
		tutorial.taparse(true)

func _al_cerrar_la_pausa() -> void:
	_cambiar_marca_de_interfaz(false)
	hud.visible = is_multiplayer_authority()
	if tutorial:
		tutorial.taparse(false)

# La jornada avisa cuándo se acaba el día y cuánto se lleva juntado. El HUD solo
# muestra: no decide cuándo termina ni cuánto falta.
#
# Cada gato de la partida trae su propio HUD, también los de los demás jugadores. Solo
# el del jugador de esta máquina escucha a la jornada, porque si no se abriría un panel
# de cierre por gato y habría que cerrarlos todos de a uno.
func _preparar_jornada() -> void:
	if not is_multiplayer_authority():
		return
	if Jornada.instance == null:
		return
	Jornada.instance.avance_cambiado.connect(_al_cambiar_el_avance)
	_al_cambiar_el_avance(Jornada.instance.monedas_del_dia(), Jornada.instance.meta_de_monedas)
	_contar_el_cuento_de_entrada()
	if cierre == null:
		return
	Jornada.instance.dia_terminado.connect(_al_terminar_el_dia)
	Jornada.instance.dia_empezado.connect(_al_empezar_el_dia)
	Jornada.instance.listos_cambiados.connect(_al_cambiar_los_listos)
	cierre.continuado.connect(_al_empezar_otro_dia)
	cierre.reiniciado.connect(_al_empezar_de_nuevo)
	cierre.salido.connect(_al_volver_al_menu)

# El cuento de entrada se cuenta acá, ya dentro de la partida y con todos conectados.
# La lámina la pasa cualquiera y corre en todas las pantallas, igual que el cuento del
# final, así que nadie entra a la panadería mientras otro sigue leyendo.
func _contar_el_cuento_de_entrada() -> void:
	Jornada.instance.retener_la_apertura()
	if cutscene == null:
		AudioManager.iniciar_musica_de_partida()
		await _hacer_el_tutorial()
		_abrir_la_panaderia()
		return
	# El HUD queda listo antes que sus hermanos y antes que el gato, así que a esta
	# altura la cutscene todavía no tiene armados sus nodos ni el gato su
	# sincronizador. Se espera el cuadro que falta para que estén todos en pie.
	await get_tree().process_frame
	if not is_inside_tree():
		return
	_cambiar_marca_de_interfaz(true)
	hud.hide()
	cutscene.reproducir(Cutscene.APERTURA, Cutscene.TITULO_APERTURA,
			AudioManager.music_cutscene_intro, true)
	await cutscene.terminada
	if not is_inside_tree():
		return
	_cambiar_marca_de_interfaz(false)
	hud.visible = is_multiplayer_authority()
	AudioManager.iniciar_musica_de_partida()
	await _hacer_el_tutorial()
	if not is_inside_tree():
		return
	_abrir_la_panaderia()


# El tutorial va después del cuento y antes de que abra la panadería: con todos ya
# conectados y con la cocina armada, que es donde se puede enseñar levantando las cosas
# de verdad. Cada uno lo recorre a su ritmo, así que acá se espera a que se acabe para
# todos, sea porque terminaron o porque votaron saltárselo.
func _hacer_el_tutorial() -> void:
	if tutorial == null or Tutorial.instance == null:
		return
	tutorial.correr(jugador)
	# Si no llegó a arrancar no hay nada que esperar. Quedarse esperando un aviso que ya
	# pasó dejaría la panadería cerrada para siempre.
	if not Tutorial.instance.corriendo():
		return
	await Tutorial.instance.terminado


# La panadería abre con el reloj entero. Lo pide solo el anfitrión, que es el que lleva
# la jornada, para que el día no arranque una vez por jugador.
func _abrir_la_panaderia() -> void:
	if Jornada.instance and multiplayer.is_server():
		Jornada.instance.empezar_la_partida()


func _al_cambiar_el_avance(monedas: int, meta: int) -> void:
	if meta <= 0:
		barra_meta.value = 0.0
		return
	barra_meta.value = clampf(float(monedas) / float(meta) * 100.0, 0.0, 100.0)

# El HUD se esconde igual que con la tienda, porque el panel de cierre tapa todo.
func _al_terminar_el_dia(numero_de_dia: int, monedas: int, clientes: int, panes: int, perdidos: int, meta: int) -> void:
	_dia_del_cierre = numero_de_dia
	_desenlace_del_cierre = Jornada.instance.desenlace(numero_de_dia, monedas)
	var perdio: bool = _desenlace_del_cierre == Jornada.Desenlace.DERROTA
	AudioManager.play_ui(AudioManager.sfx_lose if perdio else AudioManager.sfx_win)
	_cambiar_marca_de_interfaz(true)
	hud.hide()
	# Pasado el último día de la historia primero se cuenta el final y después se muestran
	# los números, que es el orden en que el jugador los quiere.
	if _desenlace_del_cierre == Jornada.Desenlace.VICTORIA and cutscene:
		cutscene.reproducir(Cutscene.CIERRE, Cutscene.TITULO_CIERRE, null, true)
		await cutscene.terminada
	cierre.mostrar(numero_de_dia, monedas, clientes, panes, perdidos, meta, _desenlace_del_cierre)

# Apretar seguir solo avisa que este jugador ya está. El resumen se cierra cuando la
# jornada arranca el día, que es cuando apretaron todos.
func _al_empezar_otro_dia() -> void:
	if Jornada.instance:
		Jornada.instance.pedir_siguiente_dia()


# El día arranca en todas las máquinas a la vez, así que el resumen se cierra en todas
# aunque el botón lo haya apretado otro jugador.
func _al_empezar_el_dia(_numero_de_dia: int) -> void:
	if not cierre.visible:
		return
	cierre.cerrar()
	_cambiar_marca_de_interfaz(false)
	hud.visible = is_multiplayer_authority()


func _al_cambiar_los_listos(listos: int, total: int) -> void:
	cierre.mostrar_listos(listos, total)


# La corrida termina acá, así que se anota antes de volver a empezar.
func _al_empezar_de_nuevo() -> void:
	_anotar_la_corrida()
	_cambiar_marca_de_interfaz(false)
	hud.visible = is_multiplayer_authority()
	if Jornada.instance:
		Jornada.instance.pedir_reinicio()


func _al_volver_al_menu() -> void:
	_anotar_la_corrida()
	if Lobby.instance:
		Lobby.instance.go_to_menu()


# El día en que se pierde no cuenta, porque no se alcanzó a cerrar con la meta cumplida.
# La plata que queda en la caja es la que desempata entre dos corridas que llegaron al
# mismo día.
func _anotar_la_corrida() -> void:
	var dias: int = _dia_del_cierre
	if _desenlace_del_cierre == Jornada.Desenlace.DERROTA:
		dias -= 1
	var monedas: int = GameManager.instance.dinero_recaudado if GameManager.instance else 0
	Puntajes.anotar(dias, monedas)

func _cambiar_marca_de_interfaz(abierta: bool) -> void:
	if jugador and jugador.input_synchronizer:
		jugador.input_synchronizer.interfaz_abierta = abierta

func _conectar_game_manager() -> void:
	var gm:GameManager = GameManager.instance
	gm.money_updated.connect(_on_dinero_actualizado)
	# La barra de trabajo depende del gato. Sin gato asignado el resto del HUD igual sirve.
	if jugador:
		jugador.tiempo_trabajando.connect(_trabajando)
	_on_dinero_actualizado(gm.dinero_recaudado)

func _trabajando(tiempo:int) -> void:
	barra_trabajo.visible = true
	barra_trabajo.modulate.a = 0.0
	var tween: Tween = create_tween()
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(barra_trabajo, "modulate:a", 1.0, 0.3)
	tween.tween_property(barra_trabajo, "value", 100, tiempo-0.4)
	await tween.finished
	
	var fade_tween: Tween = create_tween()
	fade_tween.set_trans(Tween.TRANS_SINE)
	fade_tween.set_ease(Tween.EASE_IN)
	
	fade_tween.tween_property(barra_trabajo, "modulate:a", 0.0, 0.4)
	await fade_tween.finished
	barra_trabajo.visible = false
	barra_trabajo.value = 0

func _on_dinero_actualizado(nuevo_dinero:int) -> void:
	mostradorDinero.text = "%d" % nuevo_dinero
	if _dinero_anterior >= 0 and nuevo_dinero > _dinero_anterior:
		AudioManager.play_ui(AudioManager.sfx_coin, true)
	_dinero_anterior = nuevo_dinero
