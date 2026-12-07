class_name CierreDeDia
extends Control

# Panel que resume la jornada cuando se acaba el día. Muestra en qué día va la panadería,
# cuántas estrellas se ganó, las cifras del día y un sello según si llegó o no a la meta.
#
# El panel no calcula nada del juego. Recibe los números ya hechos y solo decide cómo se
# ven, así que quien lleve la cuenta de la jornada puede cambiar sin tocar esta pantalla.

## Cuántas veces la meta hay que ganar para cada estrella. La primera estrella es
## cumplir la meta y las otras dos son superarla.
const VECES_LA_META_POR_ESTRELLA: Array[float] = [1.0, 1.5, 2.0]

## Las acuarelas que acompañan al final de la partida. Se nombran por su ruta y no se
## guardan como referencia: una pantalla sin su dibujo muestra la partida de fondo, y el
## día que el archivo aparezca en la carpeta lo toma sola.
const FONDO_VICTORIA: String = "res://assets/ui/ilustraciones/fondo_victoria.png"
const FONDO_DERROTA: String = "res://assets/ui/ilustraciones/fondo_derrota.png"

## Cuánto del velo oscuro queda en pie cuando hay acuarela detrás. El velo está para
## apagar la cocina en 3D, que si no compite con las cifras. Una acuarela no compite
## igual, y a oscuras se pierde, así que en esas dos pantallas se deja apenas un velo.
const VELO_CON_ACUARELA: float = 0.3

## Cuánto queda del papel del marco cuando hay acuarela detrás. Se le baja solo al
## papel, así que el título, las estrellas, las filas, los botones y el sello se siguen
## viendo enteros y el dibujo asoma por detrás de las cifras.
const PAPEL_CON_ACUARELA: float = 0.68

## Se emite cuando el jugador aprieta seguir.
signal continuado

## Se emite cuando el jugador aprieta empezar de nuevo después de perder.
signal reiniciado

## Se emite cuando el jugador aprieta volver al menú.
signal salido

@export var dibujo_estrella_llena: Texture2D
@export var dibujo_estrella_vacia: Texture2D
@export var dibujo_sello_exito: Texture2D
@export var dibujo_sello_fracaso: Texture2D
@export var dibujo_monedas: Texture2D
@export var dibujo_clientes: Texture2D
@export var dibujo_panes: Texture2D
@export var dibujo_clientes_perdidos: Texture2D

@onready var oscurecer: Panel = $Oscurecer
@onready var marco: Panel = $Marco
@onready var titulo: Label = %Titulo
@onready var meta_mostrada: Label = %Meta
@onready var estrellas: HBoxContainer = %Estrellas
@onready var filas: VBoxContainer = %Filas
@onready var sello: TextureRect = %Sello
@onready var fondo: TextureRect = %Fondo
@onready var boton_seguir: Button = %BotonSeguir
@onready var boton_reiniciar: Button = %BotonReiniciar
@onready var boton_menu: Button = %BotonMenu

# Cómo se llama el botón de seguir en este cierre, sin la cuenta de los que ya
# apretaron, que se le arma encima.
var _texto_de_seguir: String = "Seguir"

# Si este jugador ya dijo que sigue, y cuántos van de cuántos. La cuenta se guarda acá
# porque el aviso puede llegar antes de que el panel se abra: el día que se gana, cada
# jugador ve primero el cuento del final y llega al resumen cuando alcanza.
var _ya_dijo_que_sigue: bool = false
var _listos: int = 0
var _del_total: int = 1


func _ready() -> void:
	hide()
	boton_seguir.pressed.connect(_al_seguir)
	boton_reiniciar.pressed.connect(_al_reiniciar)
	boton_menu.pressed.connect(_al_salir)


# Con el panel abierto se consume lo que no haya usado la interfaz, para que el gato no
# siga moviendo la cámara por detrás.
func _unhandled_input(_evento: InputEvent) -> void:
	if visible:
		get_viewport().set_input_as_handled()


# Muestra el resumen de la jornada. La meta es el dinero que había que juntar, y de
# compararla con lo ganado salen las estrellas y el sello.
func mostrar(numero_de_dia: int, monedas: int, clientes: int, panes: int, perdidos: int, meta: int, desenlace: Jornada.Desenlace = Jornada.Desenlace.SIGUE) -> void:
	_acomodar_los_botones(numero_de_dia, desenlace)
	_poner_el_fondo(desenlace)
	titulo.text = _titulo_del_cierre(numero_de_dia, desenlace)
	meta_mostrada.text = _resumen_del_cierre(meta, desenlace)
	var ganadas: int = _estrellas_ganadas(monedas, meta)
	_pintar_estrellas(ganadas)
	sello.texture = dibujo_sello_exito if ganadas > 0 else dibujo_sello_fracaso
	var lineas: Array[FilaEstadistica] = []
	for hijo: Node in filas.get_children():
		lineas.push_back(hijo as FilaEstadistica)
	lineas[0].mostrar(dibujo_monedas, "Monedas del día", monedas)
	lineas[1].mostrar(dibujo_clientes, "Clientes atendidos", clientes)
	lineas[2].mostrar(dibujo_panes, "Panes entregados", panes)
	lineas[3].mostrar(dibujo_clientes_perdidos, "Clientes que se fueron", perdidos)
	show()
	if boton_seguir.visible:
		boton_seguir.grab_focus()
	elif boton_reiniciar.visible:
		boton_reiniciar.grab_focus()
	else:
		boton_menu.grab_focus()


func cerrar() -> void:
	hide()


## Cuántos jugadores ya apretaron seguir y cuántos son en total. Lo manda la jornada
## para que el botón diga a cuántos se está esperando.
func mostrar_listos(listos: int, total: int) -> void:
	_listos = listos
	_del_total = total
	_pintar_el_boton_de_seguir()


# La cuenta sale solo cuando hay más de un jugador, que es cuando hay a quién esperar.
# Ya apretado, el botón queda apagado hasta que arranque el día siguiente.
func _pintar_el_boton_de_seguir() -> void:
	boton_seguir.disabled = _ya_dijo_que_sigue
	if _del_total <= 1:
		boton_seguir.text = _texto_de_seguir
		return
	var nombre: String = "Listos" if _ya_dijo_que_sigue else _texto_de_seguir
	boton_seguir.text = "%s (%d/%d)" % [nombre, _listos, _del_total]


func _estrellas_ganadas(monedas: int, meta: int) -> int:
	if meta <= 0:
		return VECES_LA_META_POR_ESTRELLA.size()
	var ganadas: int = 0
	for veces: float in VECES_LA_META_POR_ESTRELLA:
		if float(monedas) >= float(meta) * veces:
			ganadas += 1
	return ganadas


func _pintar_estrellas(ganadas: int) -> void:
	for i: int in range(estrellas.get_child_count()):
		var estrella: TextureRect = estrellas.get_child(i)
		estrella.texture = dibujo_estrella_llena if i < ganadas else dibujo_estrella_vacia


# El día corriente deja ver la panadería detrás. El último día de la historia, para bien
# o para mal, la tapa con su acuarela.
func _poner_el_fondo(desenlace: Jornada.Desenlace) -> void:
	var ruta: String = ""
	match desenlace:
		Jornada.Desenlace.VICTORIA:
			ruta = FONDO_VICTORIA
		Jornada.Desenlace.DERROTA:
			ruta = FONDO_DERROTA
	if ruta.is_empty() or not ResourceLoader.exists(ruta):
		fondo.texture = null
		fondo.hide()
		oscurecer.modulate.a = 1.0
		marco.self_modulate.a = 1.0
		return
	fondo.texture = load(ruta) as Texture2D
	fondo.show()
	oscurecer.modulate.a = VELO_CON_ACUARELA
	marco.self_modulate.a = PAPEL_CON_ACUARELA


# Qué botones tienen sentido según cómo terminó el día. Perdiendo no se sigue, y el
# día en que se gana no se cierra la puerta: quien quiera seguir juntando plata puede.
func _acomodar_los_botones(numero_de_dia: int, desenlace: Jornada.Desenlace) -> void:
	var perdio: bool = desenlace == Jornada.Desenlace.DERROTA
	boton_seguir.visible = not perdio
	_ya_dijo_que_sigue = false
	_texto_de_seguir = "Seguir jugando" if desenlace == Jornada.Desenlace.VICTORIA else "Seguir"
	_pintar_el_boton_de_seguir()
	# Empezar de nuevo solo se ofrece si hay algo de donde volver. Perder el primer día
	# deja la panadería justo donde empezaría el botón.
	boton_reiniciar.visible = perdio and numero_de_dia > 1
	boton_menu.visible = desenlace != Jornada.Desenlace.SIGUE


func _titulo_del_cierre(numero_de_dia: int, desenlace: Jornada.Desenlace) -> String:
	match desenlace:
		Jornada.Desenlace.DERROTA:
			return "Perdieron"
		Jornada.Desenlace.VICTORIA:
			return "¡Ganaron!"
		_:
			return "Día %d" % numero_de_dia


# La línea de abajo del título. En un día cualquiera basta con la meta, pero en las dos
# pantallas que terminan la partida hay que decir en palabras cómo quedó el dueño, que
# es lo que el jugador quiere saber y no se lee en una tabla de cifras.
func _resumen_del_cierre(meta: int, desenlace: Jornada.Desenlace) -> String:
	match desenlace:
		Jornada.Desenlace.DERROTA:
			return "No se juntó para el remedio. La meta del día era %d" % meta
		Jornada.Desenlace.VICTORIA:
			return "Se juntó para el remedio. La meta del día era %d" % meta
		_:
			return "Meta del día: %d" % meta


# El panel no se cierra acá. Se cierra cuando la jornada arranca el día siguiente, que
# es recién cuando apretaron todos.
func _al_seguir() -> void:
	_ya_dijo_que_sigue = true
	_pintar_el_boton_de_seguir()
	continuado.emit()


func _al_reiniciar() -> void:
	cerrar()
	reiniciado.emit()


func _al_salir() -> void:
	cerrar()
	salido.emit()
