class_name Cutscene
extends Control

# El cuento del juego contado en láminas: un dibujo arriba, una línea de texto abajo y dos
# teclas en la esquina para pasar de lámina o saltarse el cuento entero. Se usa dos veces,
# al entrar a jugar y al terminar el quinto día, con las mismas piezas y distinto
# contenido.
#
# Los dibujos se nombran por su ruta y no se guardan como referencia, a propósito: así una
# lámina que todavía no tiene su acuarela muestra solo el texto, y el día que el archivo
# aparezca en la carpeta la lámina lo toma sola, sin tocar nada de código.
#
# El cuento del final lo ven los cuatro a la vez, así que la lámina la pasa cualquiera y
# corre en las cuatro pantallas. El aviso sale por el nodo que lo pidió, que es el único
# con la misma ruta en todas las máquinas, y de ahí cada una se lo entrega a la cutscene
# que tiene puesta, que es la del gato de esa máquina y no la del que apretó.
#
# El cuento de entrada va por fuera de eso. Se cuenta en el menú, donde esta copia no
# existe en las otras máquinas, así que ahí el aviso no sale a la red: quien lo pide lo
# resuelve solo.

## Se emite al pasar la última lámina o al saltarse el cuento.
signal terminada

## Dónde viven los dibujos. Los nombres de archivo salen del documento de prompts.
const CARPETA: String = "res://assets/ui/cutscenes/"

## Todas las cutscenes vivas se suman acá. Cada máquina tiene una por gato y solo la
## del gato propio está a la vista, que es la que hay que adelantar.
const GRUPO: StringName = &"cutscenes"

## Lo que dice la cinta de arriba en cada uno de los dos cuentos.
const TITULO_APERTURA: String = "La historia"
const TITULO_CIERRE: String = "El final"

## El cuento de entrada: por qué tres gatos terminaron atendiendo una panadería.
const APERTURA: Array[Dictionary] = [
	{
		"dibujo": "intro_1_crianza.png",
		"texto": "El viejo nos recogió de cachorros y nos crió en su panadería. Toda la vida lo miramos amasar desde el mesón, y de tanto verlo nos aprendimos las recetas.",
	},
	{
		"dibujo": "intro_2_fiebre.png",
		"texto": "Una mañana no bajó a abrir. Le agarró una fiebre rara que no le cedía con nada y el remedio que necesitaba costaba caro.",
	},
	{
		"dibujo": "intro_3_cerrado.png",
		"texto": "La panadería quedó cerrada y la caja vacía. Sin vender pan no había cómo pagar el remedio, ni la harina, ni la luz.",
	},
	{
		"dibujo": "intro_4_abrigo.png",
		"texto": "Así que decidimos abrirla nosotros. Hornear sabíamos, el problema era otro: nadie le compra pan a un gato.",
	},
	{
		"dibujo": "intro_5_disfraz.png",
		"texto": "Entonces nos acordamos de su abrigo viejo. Los tres adentro no cabíamos. Dos sí: uno encima del otro, de lejos pasan por persona.",
	},
	{
		"dibujo": "intro_6_apertura.png",
		"texto": "Tenemos cinco días para juntar lo del remedio antes de que empeore. Hoy abrimos la panadería.",
	},
]

## El cierre, que se cuenta al pasar el último día de la historia.
const CIERRE: Array[Dictionary] = [
	{
		"dibujo": "final_1_caja_llena.png",
		"texto": "Al quinto día contamos la caja y alcanzaba. Estaba lo del remedio y sobraba para la harina del mes.",
	},
	{
		"dibujo": "final_2_farmacia.png",
		"texto": "A la mañana siguiente entró a la farmacia un cliente muy alto, muy peludo y con un abrigo que le quedaba grande. Pagó en monedas y se fue rápido.",
	},
	{
		"dibujo": "final_3_recuperado.png",
		"texto": "El viejo se mejoró en unos días y volvió a abrir él mismo. Nunca supo quién atendió su panadería esa semana, pero dice que el pan estaba bueno.",
	},
]

@onready var dibujo: TextureRect = %Dibujo
@onready var texto: Label = %Texto
@onready var paso: Label = %Paso
@onready var titulo: Label = %Titulo
@onready var texto_siguiente: Label = %TextoSiguiente
@onready var pista_saltar: Control = %PistaSaltar

# Las láminas que se están contando y en cuál va.
var _laminas: Array[Dictionary] = []
var _actual: int = 0

# Si este cuento se está contando dentro de una partida, donde hay que avisarle al
# resto, o en el menú, donde no hay a quién avisarle.
var _en_red: bool = false


func _ready() -> void:
	hide()
	add_to_group(GRUPO)


# Con el cuento encima se consume todo lo que no haya usado la interfaz, para que el gato
# no siga caminando por detrás mientras alguien lee.
func _unhandled_input(evento: InputEvent) -> void:
	if not visible:
		return
	if evento.is_action_pressed("E_Interactuar"):
		_pedir_adelanto(false)
	elif evento.is_action_pressed("jump") or evento.is_action_pressed("Menu"):
		_pedir_adelanto(true)
	get_viewport().set_input_as_handled()


## Cuenta esas láminas desde la primera. Una lista vacía termina al tiro, así nadie se
## queda esperando una pantalla que no tiene nada que mostrar.
func reproducir(laminas: Array[Dictionary], nombre: String = "",
		musica: AudioStream = null, en_red: bool = false) -> void:
	_laminas = laminas
	_actual = 0
	_en_red = en_red
	if _laminas.is_empty():
		terminada.emit()
		return
	if not nombre.is_empty():
		titulo.text = nombre
	if musica:
		AudioManager.play_music(musica)
	show()
	_mostrar_la_lamina()


func cerrar() -> void:
	hide()


func _mostrar_la_lamina() -> void:
	var lamina: Dictionary = _laminas[_actual]
	texto.text = lamina.get("texto", "")
	paso.text = "%d de %d" % [_actual + 1, _laminas.size()]
	dibujo.texture = _buscar_el_dibujo(lamina.get("dibujo", ""))
	# La última lámina ya no invita a seguir leyendo sino a jugar, y desde ahí saltarse
	# lo que queda es lo mismo que pasarla.
	var ultima: bool = _actual == _laminas.size() - 1
	texto_siguiente.text = "Empezar" if ultima else "Siguiente"
	pista_saltar.visible = not ultima


# El dibujo de esa lámina, o null si todavía no existe. Se pregunta antes de cargar para
# no llenar la consola de errores mientras el arte está a medio hacer.
func _buscar_el_dibujo(nombre: String) -> Texture2D:
	if nombre.is_empty():
		return null
	var ruta: String = CARPETA + nombre
	if not ResourceLoader.exists(ruta):
		return null
	return load(ruta) as Texture2D


# Pide adelantar el cuento. En el menú no hay nadie más escuchando y se resuelve acá
# mismo; en la partida el aviso da la vuelta por la red para que las cuatro pantallas
# pasen la lámina juntas.
func _pedir_adelanto(saltar: bool) -> void:
	if not _en_red or multiplayer.get_peers().is_empty():
		_adelantar(saltar)
		return
	_avisar_el_adelanto.rpc(saltar)


@rpc("any_peer", "call_local", "reliable")
func _avisar_el_adelanto(saltar: bool) -> void:
	for nodo: Node in get_tree().get_nodes_in_group(GRUPO):
		var otra: Cutscene = nodo as Cutscene
		if otra and otra.visible:
			otra._adelantar(saltar)


func _adelantar(saltar: bool) -> void:
	if saltar:
		AudioManager.play_ui(AudioManager.sfx_back)
		_terminar()
		return
	AudioManager.play_ui(AudioManager.sfx_pagina)
	_actual += 1
	if _actual >= _laminas.size():
		_terminar()
		return
	_mostrar_la_lamina()


func _terminar() -> void:
	cerrar()
	terminada.emit()
