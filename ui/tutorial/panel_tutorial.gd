class_name PanelTutorial
extends Control

# La tarjeta del tutorial: de qué capítulo es el paso, qué hay que hacer, con qué teclas y
# cuántos van votando por saltárselo.
#
# Va abajo y angosta a propósito. El tutorial se hace jugando, no leyendo, así que la
# tarjeta no puede tapar ni la panadería ni el reloj ni la caja: deja el centro libre para
# que se vea a dónde apunta el gato.
#
# El paso se pasa con la E en los de puro leer. En los demás la E es la que hace la cosa
# que se está enseñando, así que ahí no adelanta nada y el paso se cierra solo cuando el
# jugador la hace. El botón de la pantalla sirve igual para los dos, soltando el puntero
# con Alt.

## Los dibujos de las teclas. Las que no tienen el suyo se dibujan sobre la tecla ancha
## con el nombre encima, que es como sale Espacio en los cuentos.
## La que va dentro del botón de adelantar.
const TECLA_DE_ADELANTAR: Texture2D = preload("res://assets/ui/hud/tecla_e.png")

## Las dos formas de la tarjeta. La de siempre va abajo al centro, ancha y con el texto en
## varias líneas. La apretada va arriba, en la franja que la tienda y el árbol dejan libre.
##
## El alto de la apretada no se fija: sale de lo que ocupan el texto en una fila y los
## botones. La tienda empieza a dibujar a 72 de arriba y la fila entra en eso de sobra.
## Lo que mide cada forma en pantalla, sobre los 1280 por 720 de base. La escala achica la
## tarjeta entera, piezas dibujadas incluidas, y el ancho se pide en píxeles de pantalla:
## el de adentro sale de dividirlo por la escala.
const ANCHO_NORMAL: float = 700.0

## Lo que se le deja libre abajo. Es lo más abajo que puede ir sin taparle nada al juego:
## justo debajo empieza la barra de cansancio, que durante el tutorial importa, porque es
## la que avisa que la torre está por caerse.
const ALTURA_NORMAL: float = 158.0
const ESCALA_NORMAL: float = 0.72
const ANCHO_APRETADO: float = 1260.0
const ESCALA_APRETADA: float = 0.54
const MARGEN_DE_ARRIBA: float = 6.0

## Lo que separa el aviso del borde de arriba de la tarjeta.
const SEPARACION_DEL_AVISO: float = 12.0

## El alto mínimo que se le deja al texto, para que la tarjeta no salte de tamaño en cada
## paso. Da para dos líneas, y los textos largos la estiran igual.
const ALTO_DEL_TEXTO: float = 52.0

## Lo que separa el borde de la tarjeta de lo que lleva adentro.
const BORDE_NORMAL: int = 18
const BORDE_APRETADO: int = 12
const ALTO_NORMAL: int = 11
const ALTO_APRETADO: int = 8

const DIBUJOS_DE_TECLAS: Dictionary = {
	"W": preload("res://assets/ui/hud/tecla_w.png"),
	"A": preload("res://assets/ui/hud/tecla_a.png"),
	"S": preload("res://assets/ui/hud/tecla_s.png"),
	"D": preload("res://assets/ui/hud/tecla_d.png"),
	"E": preload("res://assets/ui/hud/tecla_e.png"),
	"Q": preload("res://assets/ui/hud/tecla_q.png"),
	"ClicDerecho": preload("res://assets/ui/hud/mouse_click_derecho.png"),
}

## La tecla ancha vacía, sobre la que se escribe el nombre de las que no tienen dibujo.
## Cuánto más ancha que alta va cada tecla que hay que dibujar, parecido a un teclado de
## verdad. Las mismas proporciones las usan la pista del HUD, el cuento de entrada y el
## menú, para que una tecla mida lo mismo en todas las pantallas.
##
## Las que no están acá van cuadradas. Las que traen dibujo propio tampoco están, porque
## sacan su ancho de la proporción del dibujo, y esa ya es la de una tecla cuadrada.
const ANCHO_DE_LAS_TECLAS: Dictionary = {
	"Alt": 1.45,
	"Shift": 2.0,
	"Espacio": 3.5,
}
const ANCHO_CUADRADO: float = 1.0

## La tapa que se arma al ancho que haga falta, la misma que usan la pista del cursor, el
## cuento de entrada y el menú.
const TAPA_DE_TECLA: GDScript = preload("res://ui/tecla/tapa_de_tecla.gd")

## Cuánto mide cada tecla dibujada.
## Alto al que se dibujan todas las teclas. El ancho sale de la proporción de cada dibujo,
## que no es la misma en todas: el de Shift es el doble de ancho que el de W. Metiéndolos
## a todos en la misma caja cuadrada, los anchos entraban por el ancho y quedaban de la
## mitad de alto que los demás.
##
## El alto manda sobre el largo de las anchas, porque el dibujo no se estira: con 44 de
## alto, Shift queda de 88 de largo y la barra espaciadora de 123, que es como se ven en
## un teclado.
const ALTO_DE_LAS_TECLAS: float = 44.0

## El tamaño de la letra que lleva encima una tecla sin dibujo propio, al alto de arriba.
## Las teclas más chicas la achican en la misma proporción.
const LETRA_DE_LA_TECLA: float = 15.0

## Lo que mide una tecla en el aviso de la cámara del que mira. Más chicas que las de la
## tarjeta: ese aviso es una pista de la esquina, no el paso que hay que leer.
const ALTO_DE_LAS_TECLAS_DE_LA_AYUDA: float = 30.0

## Lo que el que mira puede hacer con su cámara, en orden: las teclas y qué hacen.
const AYUDA_DE_LA_CAMARA: Array[Dictionary] = [
	{"teclas": ["A", "D"], "que_hace": "Girar alrededor"},
	{"teclas": ["W", "S"], "que_hace": "Acercar o alejar"},
	{"teclas": ["Espacio", "Shift"], "que_hace": "Subir o bajar"},
]



## El foco que alumbra el mueble del paso dentro de la panadería.
const ESCENA_DEL_FOCO: PackedScene = preload("res://objetos/foco_tutorial.tscn")

@onready var capitulo: Label = %Capitulo
@onready var cuenta: Label = %Cuenta
@onready var texto: Label = %Texto
@onready var teclas: HBoxContainer = %Teclas
@onready var ayuda_de_camara: PanelContainer = %AyudaDeCamara
@onready var filas_de_la_ayuda: VBoxContainer = %FilasDeLaAyuda
@onready var boton_siguiente: Button = %BotonSiguiente
@onready var boton_saltar: Button = %BotonSaltar

# Cuántos llegaron al perchero y cuántos faltan. Llega por la señal, porque la lista
# entera la lleva el servidor.
var _llegaron_al_encuentro: int = 0
var _cuantos_en_el_encuentro: int = 0
var _listos_para_seguir: int = 0
var _cuantos_para_seguir: int = 0
var _votos_para_saltar: int = 0
var _cuantos_para_saltar: int = 1
@onready var senal: SenalDeDestino = %Senal
@onready var tarjeta: PanelContainer = $Tarjeta
@onready var columna: GridContainer = $Tarjeta/Margen/Columna
@onready var margen: MarginContainer = $Tarjeta/Margen
@onready var encabezado: HBoxContainer = $Tarjeta/Margen/Columna/Encabezado
@onready var relleno_del_pie: Control = $Tarjeta/Margen/Columna/Pie/Relleno
@onready var pie: HBoxContainer = $Tarjeta/Margen/Columna/Pie
@onready var aviso: PanelContainer = %Aviso
@onready var texto_del_aviso: Label = %TextoAviso

# El foco vive en la panadería y no acá, porque es un objeto del mundo y esta tarjeta
# cuelga de una capa de pantalla, donde nada en tres dimensiones se dibuja.
var _foco: FocoTutorial = null

# Si la tarjeta está en su forma apretada, y si ya se acomodó alguna vez. La primera
# pasada tiene que armarla aunque le toque la forma de siempre, porque la escena viene sin
# escala ni anchos puestos.
var _apretada: bool = false
var _ya_acomode: bool = false


func _ready() -> void:
	hide()
	set_process(false)
	set_process_input(false)
	boton_siguiente.pressed.connect(_al_apretar_siguiente)
	# El alto cambia con lo largo que sea el texto de cada paso, y el punto desde el que se
	# achica tiene que seguirlo o la tarjeta se despega del borde.
	tarjeta.resized.connect(_acomodar_el_pivote)
	boton_saltar.pressed.connect(_al_votar_saltar)
	_armar_la_ayuda_de_la_camara()


## Arranca el tutorial para el gato de esta máquina y se queda en pantalla hasta que se
## acabe. Lo llama la interfaz apenas se termina el cuento de entrada.
func correr(jugador: Player) -> void:
	if Tutorial.instance == null:
		return
	Tutorial.instance.paso_cambiado.connect(_al_cambiar_el_paso)
	Tutorial.instance.votos_cambiados.connect(_al_cambiar_los_votos)
	Tutorial.instance.listos_cambiados.connect(_al_cambiar_los_listos)
	Tutorial.instance.encuentro_cambiado.connect(_al_cambiar_el_encuentro)
	Tutorial.instance.espera_cambiada.connect(_al_cambiar_la_espera)
	Tutorial.instance.terminado.connect(_al_terminar)
	_poner_el_foco()
	senal.seguir(jugador, _foco)
	show()
	set_process(true)
	set_process_input(true)
	Tutorial.instance.empezar(jugador)


## Esconde la tarjeta mientras algo la tapa, que es el caso de la pausa. Al destaparla
## vuelve solo si el tutorial sigue corriendo: terminado, no tiene por qué reaparecer.
func taparse(tapada: bool) -> void:
	if Tutorial.instance == null or not Tutorial.instance.corriendo():
		return
	visible = not tapada


func _input(evento: InputEvent) -> void:
	if not evento.is_action_pressed("E_Interactuar"):
		return
	if Tutorial.instance == null or not Tutorial.instance.avanza_con_la_tecla():
		return
	# Solo en los pasos de leer no hay nada que tocar, así que ahí la E queda libre para
	# adelantar. Se marca como atendida para que el gato no la use además para tomar del
	# suelo.
	get_viewport().set_input_as_handled()
	_al_apretar_siguiente()


func _process(_delta: float) -> void:
	if Tutorial.instance == null:
		return
	if _foco:
		_foco.alumbrar(Tutorial.instance.objetivo_actual())
	aviso.visible = Tutorial.instance.hay_que_volver_al_perchero()
	# El aviso de la cámara es solo para el que quedó fuera de la torre: es el único que
	# tiene una cámara que manejar.
	ayuda_de_camara.visible = Tutorial.instance.mirando()
	_acomodar_el_tamano()
	_acomodar_el_aviso()


# La tarjeta cambia de forma mientras hay un panel del juego abierto.
#
# La tienda y el árbol ocupan casi toda la pantalla, y la tarjeta de siempre les cae encima
# justo donde están los precios y los ingredientes, que es lo que el paso manda a mirar.
# Apretada, el texto y los botones van en una sola fila pegada al borde de arriba, que es
# la franja que la tienda deja libre.
#
# Lo que se achica es la escala, no las piezas: los botones y las teclas están dibujados y
# apretarlos a la fuerza les deforma el borde. A escala se ven iguales, nada más que más
# chicos, que es como corresponde en pantalla completa.
func _acomodar_el_tamano() -> void:
	var apretada: bool = Tutorial.instance.hay_un_panel_abierto()
	if apretada == _apretada and _ya_acomode:
		return
	_ya_acomode = true
	_apretada = apretada
	columna.columns = 2 if apretada else 1
	encabezado.visible = not apretada
	relleno_del_pie.visible = not apretada
	texto.custom_minimum_size = Vector2.ZERO if apretada else Vector2(0, ALTO_DEL_TEXTO)
	texto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pie.size_flags_horizontal = Control.SIZE_SHRINK_END if apretada else Control.SIZE_EXPAND_FILL
	encabezado.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var borde: int = BORDE_APRETADO if apretada else BORDE_NORMAL
	var alto: int = ALTO_APRETADO if apretada else ALTO_NORMAL
	margen.add_theme_constant_override("margin_left", borde)
	margen.add_theme_constant_override("margin_right", borde)
	margen.add_theme_constant_override("margin_top", alto)
	margen.add_theme_constant_override("margin_bottom", alto)
	var escala: float = ESCALA_APRETADA if apretada else ESCALA_NORMAL
	var ancho: float = (ANCHO_APRETADO if apretada else ANCHO_NORMAL) / escala
	tarjeta.scale = Vector2(escala, escala)
	tarjeta.offset_left = -ancho * 0.5
	tarjeta.offset_right = ancho * 0.5
	_escribir_el_boton_de_saltar()
	_acomodar_el_boton()
	if apretada:
		tarjeta.anchor_top = 0.0
		tarjeta.anchor_bottom = 0.0
		tarjeta.grow_vertical = Control.GROW_DIRECTION_END
		# Se achica desde su borde de arriba, así que ese borde queda donde lo dejan los
		# márgenes, sin dividir por la escala.
		tarjeta.offset_top = MARGEN_DE_ARRIBA
		tarjeta.offset_bottom = MARGEN_DE_ARRIBA
		_acomodar_el_pivote()
		return
	tarjeta.anchor_top = 1.0
	tarjeta.anchor_bottom = 1.0
	tarjeta.grow_vertical = Control.GROW_DIRECTION_BEGIN
	# Lo mismo por abajo: se achica desde ese borde, que es el que tiene que quedar sobre
	# la barra de cansancio.
	tarjeta.offset_top = -ALTURA_NORMAL
	tarjeta.offset_bottom = -ALTURA_NORMAL
	_acomodar_el_pivote()


# El aviso va justo encima de la tarjeta, nunca encima de ella. La tarjeta cambia de alto
# con lo largo que sea el texto de cada paso, así que el aviso la sigue en vez de quedarse
# en un alto fijo.
func _acomodar_el_aviso() -> void:
	if not aviso.visible:
		return
	aviso.scale = tarjeta.scale
	var ancho: float = ANCHO_NORMAL / ESCALA_NORMAL
	aviso.offset_left = -ancho * 0.5
	aviso.offset_right = ancho * 0.5
	var alto_de_la_tarjeta: float = tarjeta.size.y * tarjeta.scale.y
	var arriba: float = ALTURA_NORMAL + alto_de_la_tarjeta + SEPARACION_DEL_AVISO
	aviso.offset_top = -arriba
	aviso.offset_bottom = -arriba
	aviso.pivot_offset = Vector2(aviso.size.x * 0.5, aviso.size.y)


# La tarjeta se achica desde el borde que queda quieto: el de arriba cuando va pegada al
# techo y el de abajo cuando crece hacia arriba. Sin esto se despega del borde.
func _acomodar_el_pivote() -> void:
	tarjeta.pivot_offset = Vector2(tarjeta.size.x * 0.5, 0.0 if _apretada else tarjeta.size.y)


func _al_apretar_siguiente() -> void:
	if Tutorial.instance == null:
		return
	AudioManager.play_ui(AudioManager.sfx_pagina)
	Tutorial.instance.siguiente()


func _al_votar_saltar() -> void:
	if Tutorial.instance == null:
		return
	AudioManager.play_ui(AudioManager.sfx_back)
	Tutorial.instance.votar_saltar()
	_refrescar_el_boton_de_saltar()


func _al_cambiar_el_paso(indice: int, total: int) -> void:
	if Tutorial.instance == null:
		return
	# Pasado el último paso este jugador terminó y se queda esperando a los demás, que es
	# lo único que queda por mostrar hasta que la panadería abra.
	if indice >= total:
		_mostrar_la_espera()
		return
	var paso: Dictionary = Tutorial.instance.paso()
	if paso.is_empty():
		return
	capitulo.text = paso["capitulo"]
	# A propósito no se muestra en qué paso va de cuántos. Ver que quedan treinta y tantos
	# tarjetas por delante cansa antes de empezar, y el tutorial igual se puede saltar.
	cuenta.text = ""
	texto.text = Tutorial.instance.texto_del_paso()
	_dibujar_las_teclas(paso["teclas"])
	_acomodar_el_boton()


func _mostrar_la_espera() -> void:
	capitulo.text = "Listos"
	cuenta.text = ""
	texto.text = "Terminaste el tutorial. La panadería abre apenas estén todos."
	_dibujar_las_teclas([])
	boton_siguiente.visible = false
	_al_cambiar_los_listos(Tutorial.instance.cuantos_listos(), Tutorial.instance.cuantos_son())


# El botón de adelantar. Esperando en el perchero muestra a cuántos les falta llegar y no
# se puede apretar, porque eso no lo decide este jugador.
#
# El resto del tiempo se muestra en los pasos que se pueden adelantar, y lleva la tecla
# dibujada adentro solo cuando de verdad lo aprieta: en los pasos que piden hacer algo la
# E es la del juego, y dibujarla ahí mandaría a apretar una tecla que hace otra cosa.
func _acomodar_el_boton() -> void:
	if Tutorial.instance == null:
		return
	if Tutorial.instance.esperando_en_el_encuentro():
		boton_siguiente.visible = true
		boton_siguiente.disabled = true
		boton_siguiente.icon = null
		boton_siguiente.text = "Esperando  %d/%d" % [_llegaron_al_encuentro, _cuantos_en_el_encuentro]
		return
	# Apretado el botón en la parte de a dos, queda esperando al compañero: el paso cambia
	# para los dos juntos y no antes.
	if Tutorial.instance.esperando_al_companero():
		boton_siguiente.visible = true
		boton_siguiente.disabled = true
		boton_siguiente.icon = null
		boton_siguiente.text = "Esperando  %d/%d" % [_listos_para_seguir, _cuantos_para_seguir]
		return
	boton_siguiente.disabled = false
	boton_siguiente.text = "Siguiente"
	boton_siguiente.visible = Tutorial.instance.paso_de_lectura()
	boton_siguiente.icon = TECLA_DE_ADELANTAR if Tutorial.instance.avanza_con_la_tecla() else null


func _al_cambiar_la_espera(listos: int, total: int) -> void:
	_listos_para_seguir = listos
	_cuantos_para_seguir = total
	_acomodar_el_boton()


func _al_cambiar_el_encuentro(llegaron: int, total: int) -> void:
	_llegaron_al_encuentro = llegaron
	_cuantos_en_el_encuentro = total
	_acomodar_el_boton()


func _al_cambiar_los_votos(votos: int, total: int) -> void:
	_votos_para_saltar = votos
	_cuantos_para_saltar = total
	_escribir_el_boton_de_saltar()
	_refrescar_el_boton_de_saltar()


# Apretada la tarjeta el botón va con el texto corto, porque es lo único que se puede
# recortar sin perder nada: lo que dice entero no cabe en una sola fila.
func _escribir_el_boton_de_saltar() -> void:
	var molde: String = "Saltar  %d/%d" if _apretada else "Saltar el tutorial  %d/%d"
	boton_saltar.text = molde % [_votos_para_saltar, _cuantos_para_saltar]


func _al_cambiar_los_listos(listos: int, total: int) -> void:
	if Tutorial.instance == null or not Tutorial.instance.esperando_a_los_demas():
		return
	cuenta.text = "%d / %d" % [listos, total]


func _al_terminar() -> void:
	set_process(false)
	set_process_input(false)
	senal.soltar()
	if _foco:
		_foco.apagar()
		_foco.queue_free()
		_foco = null
	hide()


# El botón se apaga en cuanto este jugador votó, porque su voto ya está puesto y el
# tutorial se corta recién cuando voten todos.
func _refrescar_el_boton_de_saltar() -> void:
	if Tutorial.instance == null:
		return
	boton_saltar.disabled = Tutorial.instance.ya_voto()


func _dibujar_las_teclas(nombres: Array) -> void:
	for viejo: Node in teclas.get_children():
		viejo.queue_free()
	for nombre: String in nombres:
		teclas.add_child(_dibujo_de_la_tecla(nombre))


# La caja en la que entra el dibujo de una tecla, con su propia proporción respetada: todas
# quedan del mismo alto y cada una del ancho que le toca.
func _caja_de_la_tecla(textura: Texture2D, alto_pedido: float) -> Vector2:
	var alto: float = float(textura.get_height())
	if alto <= 0.0:
		return Vector2(alto_pedido, alto_pedido)
	return Vector2(alto_pedido * float(textura.get_width()) / alto, alto_pedido)


func _dibujo_de_la_tecla(nombre: String, alto_pedido: float = ALTO_DE_LAS_TECLAS) -> Control:
	if DIBUJOS_DE_TECLAS.has(nombre):
		var dibujo: TextureRect = TextureRect.new()
		var textura: Texture2D = DIBUJOS_DE_TECLAS[nombre]
		dibujo.texture = textura
		dibujo.custom_minimum_size = _caja_de_la_tecla(textura, alto_pedido)
		dibujo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		dibujo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		dibujo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dibujo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		return dibujo
	# Las teclas sin dibujo propio llevan la tapa armada a su ancho, con el nombre encima.
	# Queda igual que las del cuento de entrada y la del menú.
	var ancho: float = ANCHO_DE_LAS_TECLAS.get(nombre, ANCHO_CUADRADO)
	var caja: Control = Control.new()
	caja.custom_minimum_size = Vector2(alto_pedido * ancho, alto_pedido)
	caja.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caja.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var tapa: TextureRect = TAPA_DE_TECLA.new()
	tapa.set_anchors_preset(Control.PRESET_FULL_RECT)
	caja.add_child(tapa)
	var letra: Label = Label.new()
	letra.text = nombre
	letra.theme_type_variation = &"Pista"
	letra.add_theme_font_size_override("font_size",
			int(round(alto_pedido * LETRA_DE_LA_TECLA / ALTO_DE_LAS_TECLAS)))
	letra.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	letra.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	letra.set_anchors_preset(Control.PRESET_FULL_RECT)
	letra.offset_bottom = -4.0
	letra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caja.add_child(letra)
	return caja


# El aviso de la esquina con lo que el que mira puede hacer con su cámara. Se arma una
# sola vez, porque no cambia en todo el tutorial.
func _armar_la_ayuda_de_la_camara() -> void:
	for vieja: Node in filas_de_la_ayuda.get_children():
		vieja.queue_free()
	var titulo: Label = Label.new()
	titulo.text = "Tu cámara"
	titulo.theme_type_variation = &"Kicker"
	titulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	filas_de_la_ayuda.add_child(titulo)
	for que: Dictionary in AYUDA_DE_LA_CAMARA:
		var fila: HBoxContainer = HBoxContainer.new()
		fila.add_theme_constant_override("separation", 6)
		fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for nombre: String in que["teclas"]:
			fila.add_child(_dibujo_de_la_tecla(nombre, ALTO_DE_LAS_TECLAS_DE_LA_AYUDA))
		var dice: Label = Label.new()
		dice.text = que["que_hace"]
		dice.theme_type_variation = &"Pista"
		dice.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		dice.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fila.add_child(dice)
		filas_de_la_ayuda.add_child(fila)


# El foco cuelga de la panadería y no de esta tarjeta. Es local: lo arma cada máquina para
# su propio jugador, porque cada uno va en un paso distinto y alumbra un mueble distinto.
func _poner_el_foco() -> void:
	var panaderia: Node = get_tree().current_scene
	if panaderia == null:
		return
	_foco = ESCENA_DEL_FOCO.instantiate() as FocoTutorial
	panaderia.add_child(_foco)

