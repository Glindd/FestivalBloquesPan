class_name Perchero
extends Node3D

# El perchero de la panadería, con el abrigo que usan los gatos cuando se suben uno encima
# del otro para pasar por una persona.
#
# Por ahora es decorado: el abrigo cuelga acá y la torre saca el suyo por su cuenta. El día
# que el abrigo haya que venir a buscarlo, lo que cambia es quién llama a colgar_el_abrigo
# y a descolgar_el_abrigo; el perchero ya sabe mostrarlo y esconderlo.

## La tela dentro del modelo del abrigo. Es la misma malla que llevan puesta los gatos, así
## que se busca por el mismo camino.
const RUTA_DE_LA_TELA: NodePath = ^"ChaquetaTemporal/Cilindro"

## Si el abrigo está colgado acá.
@export var abrigo_colgado: bool = true:
	set(value):
		abrigo_colgado = value
		if is_node_ready():
			abrigo.visible = abrigo_colgado

@onready var abrigo: Node3D = $Abrigo


func _ready() -> void:
	_pintar_el_abrigo()
	abrigo.visible = abrigo_colgado


## Deja el abrigo colgado en el perchero.
func colgar_el_abrigo() -> void:
	abrigo_colgado = true


## Saca el abrigo del perchero.
func descolgar_el_abrigo() -> void:
	abrigo_colgado = false


# La malla del abrigo no trae material y se dibuja del blanco por defecto. El tono sale de
# los gatos para que el abrigo del perchero y el que llevan puesto sean el mismo abrigo.
func _pintar_el_abrigo() -> void:
	var tela: MeshInstance3D = abrigo.get_node_or_null(RUTA_DE_LA_TELA) as MeshInstance3D
	if tela == null:
		return
	var pintura: StandardMaterial3D = StandardMaterial3D.new()
	pintura.albedo_color = Player.COLOR_DEL_ABRIGO
	tela.material_override = pintura
