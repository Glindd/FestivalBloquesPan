class_name MenuAjustes
extends Control

# Ajustes de quien juega: el volumen de cada capa de sonido, la sensibilidad del mouse y
# la pantalla completa.
#
# Vive en su propia escena porque se abre desde dos lados, el menú principal y la pausa
# de la partida, y en los dos tiene que verse igual y guardar en el mismo sitio.
#
# Lo que se mueve acá no es de la partida sino del computador de quien juega, así que se
# guarda a través de Configuracion y no se le avisa a nadie más.

## Se emite al cerrarse, para que quien lo abrió recupere el foco de sus botones.
signal cerrado

## Una barra por cada capa de sonido, con la misma clave que usa Configuracion.
@onready var barras_de_volumen: Dictionary[String, HSlider] = {
	"general": %BarraVolumen,
	"musica": %BarraMusica,
	"efectos": %BarraEfectos,
	"interfaz": %BarraInterfaz,
}
@onready var barra_sensibilidad: HSlider = %BarraSensibilidad
@onready var marca_pantalla_completa: CheckButton = %PantallaCompleta
@onready var boton_volver: Button = %BotonVolver


func _ready() -> void:
	hide()
	boton_volver.pressed.connect(cerrar)
	for capa: String in barras_de_volumen:
		barras_de_volumen[capa].value_changed.connect(_al_mover_volumen.bind(capa))
	barra_sensibilidad.value_changed.connect(_al_mover_sensibilidad)
	marca_pantalla_completa.toggled.connect(_al_marcar_pantalla_completa)


# Se escucha en _unhandled_input para que Escape cierre primero este panel y recién
# después lo que haya quedado debajo, que en la partida es el menú de pausa.
func _unhandled_input(evento: InputEvent) -> void:
	if not visible:
		return
	if evento.is_action_pressed("Menu"):
		cerrar()
	get_viewport().set_input_as_handled()


func abrir() -> void:
	_leer_configuracion()
	show()
	barras_de_volumen["general"].grab_focus()


func cerrar() -> void:
	hide()
	cerrado.emit()


# Las barras se llenan con lo que ya estaba guardado, sin disparar los avisos de cambio:
# si no, abrir el panel contaría como mover la barra y volvería a guardar lo mismo.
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
