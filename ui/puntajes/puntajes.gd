class_name PantallaPuntajes
extends Control

# La tabla de puntajes altos de esta máquina. Muestra lo que guardó Puntajes y no calcula
# nada: hasta dónde llegó cada corrida se decide al terminarla, no acá.
#
# Vive como panel del menú principal, igual que los ajustes, porque se abre y se cierra
# sin salir del menú.

## Se emite al cerrarse, para que quien lo abrió recupere el foco de sus botones.
signal cerrado

## Cuántas filas caben en la hoja. Puntajes guarda esa misma cantidad.
const FILAS_QUE_CABEN: int = 10

@onready var filas: VBoxContainer = %Filas
@onready var aviso_vacio: Label = %AvisoVacio
@onready var boton_volver: Button = %BotonVolver


func _ready() -> void:
	hide()
	boton_volver.pressed.connect(cerrar)


func _unhandled_input(evento: InputEvent) -> void:
	if not visible:
		return
	if evento.is_action_pressed("Menu"):
		cerrar()
	get_viewport().set_input_as_handled()


func abrir() -> void:
	_llenar_la_tabla()
	show()
	boton_volver.grab_focus()


func cerrar() -> void:
	hide()
	cerrado.emit()


func _llenar_la_tabla() -> void:
	for hijo: Node in filas.get_children():
		hijo.queue_free()
	var marcas: Array[Dictionary] = Puntajes.tabla()
	aviso_vacio.visible = marcas.is_empty()
	for puesto: int in range(mini(marcas.size(), FILAS_QUE_CABEN)):
		filas.add_child(_armar_la_fila(puesto + 1, marcas[puesto]))


# Una fila de la tabla. Se arma acá y no en una escena aparte porque son cuatro etiquetas
# en una línea y no hay nada que configurar desde el editor.
func _armar_la_fila(puesto: int, marca: Dictionary) -> HBoxContainer:
	var fila: HBoxContainer = HBoxContainer.new()
	fila.add_theme_constant_override("separation", 12)
	fila.add_child(_etiqueta("%d." % puesto, 60, HORIZONTAL_ALIGNMENT_RIGHT))
	var dias: int = marca.get("dias", 0)
	fila.add_child(_etiqueta("Día %d" % dias if dias > 0 else "Ningún día", 200, HORIZONTAL_ALIGNMENT_LEFT))
	fila.add_child(_etiqueta("%d monedas" % marca.get("monedas", 0), 220, HORIZONTAL_ALIGNMENT_LEFT))
	var fecha: Label = _etiqueta(marca.get("fecha", ""), 0, HORIZONTAL_ALIGNMENT_RIGHT)
	fecha.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila.add_child(fecha)
	return fila


func _etiqueta(texto: String, ancho: int, alineacion: HorizontalAlignment) -> Label:
	var letrero: Label = Label.new()
	letrero.text = texto
	letrero.custom_minimum_size = Vector2(ancho, 0)
	letrero.horizontal_alignment = alineacion
	return letrero
