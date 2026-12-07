class_name MenuPausa
extends Control

# Menú de pausa de la partida, con sus ajustes adentro.
#
# No pausa nada. En un juego de varios no se puede parar el mundo, porque los otros tres
# gatos siguen cocinando y el día sigue corriendo. Lo que hace es tapar la pantalla y
# soltarle el control al jugador, igual que la tienda: su gato deja de caminar y deja de
# girar la cámara mientras el panel está abierto.
#
# Los ajustes no son de la partida sino de quien juega, así que se guardan en su
# computador a través de Configuracion y no se le avisan a nadie más.

## Alto del panel en cada una de sus dos páginas. Los ajustes llevan una barra por cada
## capa de sonido y no caben en lo que ocupan los tres botones de la pausa, así que el
## panel y su cinta se estiran al entrar y vuelven a lo suyo al salir.
const ALTO_DE_LA_PAUSA: float = 420.0
const ALTO_DE_LOS_AJUSTES: float = 530.0

## Cuánto de la cinta del título queda montado sobre el borde de arriba del panel.
const MONTURA_DE_LA_CINTA: float = 50.0

## Se emite al abrirse, para que el HUD se esconda y suelte el control del gato.
signal abierto
## Se emite al cerrarse, para devolverle el control al gato.
signal cerrado

@onready var marco: Panel = $Marco
@onready var cinta: TextureRect = $Cinta

@onready var pagina_principal: Control = %PaginaPrincipal
@onready var pagina_ajustes: Control = %PaginaAjustes
@onready var titulo: Label = %Titulo

@onready var boton_continuar: Button = %BotonContinuar
@onready var boton_ajustes: Button = %BotonAjustes
@onready var boton_salir: Button = %BotonSalir
@onready var boton_volver: Button = %BotonVolver

## Una barra por cada capa de sonido, con la misma clave que usa Configuracion.
@onready var barras_de_volumen: Dictionary[String, HSlider] = {
	"general": %BarraVolumen,
	"musica": %BarraMusica,
	"efectos": %BarraEfectos,
	"interfaz": %BarraInterfaz,
}
@onready var barra_sensibilidad: HSlider = %BarraSensibilidad
@onready var marca_pantalla_completa: CheckButton = %PantallaCompleta


func _ready() -> void:
	hide()
	boton_continuar.pressed.connect(cerrar)
	boton_ajustes.pressed.connect(_mostrar_ajustes.bind(true))
	boton_volver.pressed.connect(_mostrar_ajustes.bind(false))
	boton_salir.pressed.connect(_salir_al_menu)
	for capa: String in barras_de_volumen:
		barras_de_volumen[capa].value_changed.connect(_al_mover_volumen.bind(capa))
	barra_sensibilidad.value_changed.connect(_al_mover_sensibilidad)
	marca_pantalla_completa.toggled.connect(_al_marcar_pantalla_completa)


# Se escucha en _unhandled_input a propósito: así los paneles que ya están abiertos, como
# la tienda o la rueda de emotes, se quedan con la tecla antes y Escape cierra lo de más
# arriba en vez de abrir el menú por encima de todo.
func _unhandled_input(evento: InputEvent) -> void:
	if not visible:
		if evento.is_action_pressed("Menu"):
			abrir()
			get_viewport().set_input_as_handled()
		return
	if evento.is_action_pressed("Menu"):
		if pagina_ajustes.visible:
			_mostrar_ajustes(false)
		else:
			cerrar()
	get_viewport().set_input_as_handled()


func abrir() -> void:
	_leer_configuracion()
	_mostrar_ajustes(false)
	show()
	boton_continuar.grab_focus()
	abierto.emit()


func cerrar() -> void:
	hide()
	cerrado.emit()


func _mostrar_ajustes(mostrar: bool) -> void:
	_acomodar_el_panel(ALTO_DE_LOS_AJUSTES if mostrar else ALTO_DE_LA_PAUSA)
	pagina_ajustes.visible = mostrar
	pagina_principal.visible = not mostrar
	titulo.text = "Ajustes" if mostrar else "Pausa"
	if mostrar:
		barras_de_volumen["general"].grab_focus()
	else:
		boton_continuar.grab_focus()


# Las barras se llenan con lo que ya estaba guardado, sin disparar los avisos de cambio:
# si no, abrir el menú contaría como mover la barra y volvería a guardar lo mismo.
func _leer_configuracion() -> void:
	if Configuracion.instance == null:
		return
	for capa: String in barras_de_volumen:
		barras_de_volumen[capa].set_value_no_signal(Configuracion.instance.volumen_de(capa) * 100.0)
	barra_sensibilidad.set_value_no_signal(Configuracion.instance.sensibilidad_en_fraccion() * 100.0)
	marca_pantalla_completa.set_pressed_no_signal(Configuracion.instance.pantalla_completa)


func _al_mover_volumen(valor: float, capa: String) -> void:
	if Configuracion.instance:
		Configuracion.instance.fijar_volumen_de(capa, valor / 100.0)


func _al_mover_sensibilidad(valor: float) -> void:
	if Configuracion.instance:
		Configuracion.instance.fijar_sensibilidad_en_fraccion(valor / 100.0)


func _al_marcar_pantalla_completa(activada: bool) -> void:
	if Configuracion.instance:
		Configuracion.instance.fijar_pantalla_completa(activada)


# El panel está anclado al centro de la pantalla, así que estirarlo es mover sus dos
# bordes por igual y arrastrar la cinta con el de arriba.
func _acomodar_el_panel(alto: float) -> void:
	marco.offset_top = -alto / 2.0
	marco.offset_bottom = alto / 2.0
	cinta.offset_top = marco.offset_top - MONTURA_DE_LA_CINTA
	cinta.offset_bottom = marco.offset_top + MONTURA_DE_LA_CINTA


func _salir_al_menu() -> void:
	cerrar()
	if Lobby.instance:
		Lobby.instance.go_to_menu()
