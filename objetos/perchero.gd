class_name Perchero
extends Node3D

# El perchero de la panadería, con el abrigo que usan los gatos cuando se suben uno encima
# del otro para pasar por una persona.
#
# El perchero es además el que manda sobre dónde se puede armar la torre: solo se pueden
# apilar los gatos que estén dentro de su radio. Fuera de ahí no hay abrigo que ponerse,
# así que subirse encima de otro no sirve de nada.
#
# El abrigo late despacio para que se note desde lejos y el jugador sepa dónde ir. El
# resplandor es local y no se avisa por red: es una ayuda de pantalla, no parte del estado
# de la partida.

## El grupo por el que lo encuentran los gatos, sin tener que saber en qué parte de la
## escena quedó colgado.
const GRUPO: StringName = &"perchero"

## La tela dentro del modelo del abrigo. Es la misma malla que llevan puestos los gatos, así
## que se busca por el mismo camino.
const RUTA_DE_LA_TELA: NodePath = ^"ChaquetaTemporal/Cilindro"

## Cuánto demora un latido completo del resplandor, en segundos.
const SEGUNDOS_DEL_LATIDO: float = 2.4

## Entre qué dos valores se mueve la emisión de la tela a lo largo del latido. Va baja a
## propósito: subirla más le come el café al abrigo y lo deja de un beige plano.
const EMISION_MINIMA: float = 0.08
const EMISION_MAXIMA: float = 0.32

## Entre qué dos valores se mueve la luz que acompaña al abrigo. Es la que de verdad se ve
## de lejos, porque se derrama sobre la pared y el piso del rincón.
const LUZ_MINIMA: float = 0.25
const LUZ_MAXIMA: float = 0.8

## El color del resplandor. Es el mismo ámbar que usan los botones y las barras de la
## interfaz, para que se lea como "acá hay algo" y no como una luz de la panadería.
const COLOR_DEL_RESPLANDOR: Color = Color(0.878, 0.592, 0.227)

## Lo que dice el cartel. La primera línea nombra la zona y la segunda dice qué se puede
## hacer en ella, igual que los carteles de los demás muebles.
const TEXTO_DISPONIBLE: String = "Zona del abrigo\nSubirse a otro gato"
const TEXTO_EN_USO: String = "Zona del abrigo\nAbrigo en uso"

## A qué distancia del perchero se puede armar la torre. Se mide en el plano del suelo: lo
## que importa es estar al lado del perchero, no a qué altura.
@export var radio_para_apilarse: float = 1.6

## Si el abrigo está colgado acá.
@export var abrigo_colgado: bool = true:
	set(value):
		abrigo_colgado = value
		if is_node_ready():
			_mostrar_el_estado()

@onready var abrigo: Node3D = $Abrigo
@onready var resplandor: OmniLight3D = $Abrigo/Resplandor
@onready var aviso: Label3D = $Aviso

# El material del abrigo, guardado porque el latido le cambia el brillo cuadro a cuadro.
var _pintura: StandardMaterial3D = null

# Cuánto lleva corriendo el latido. No se reinicia nunca: solo sirve para sacar el seno.
var _fase_del_latido: float = 0.0


func _ready() -> void:
	add_to_group(GRUPO)
	_pintar_el_abrigo()
	_mostrar_el_estado()


func _process(delta: float) -> void:
	if not abrigo_colgado:
		return
	_fase_del_latido += delta
	var vuelta: float = _fase_del_latido * TAU / SEGUNDOS_DEL_LATIDO
	var paso: float = sin(vuelta) * 0.5 + 0.5
	if _pintura:
		_pintura.emission_energy_multiplier = lerpf(EMISION_MINIMA, EMISION_MAXIMA, paso)
	resplandor.light_energy = lerpf(LUZ_MINIMA, LUZ_MAXIMA, paso)


## Si el punto está lo bastante cerca como para armar la torre.
func tiene_cerca(punto: Vector3) -> bool:
	var desde: Vector2 = Vector2(punto.x, punto.z)
	var hasta: Vector2 = Vector2(global_position.x, global_position.z)
	return desde.distance_to(hasta) <= radio_para_apilarse


## Deja el abrigo colgado en el perchero.
func colgar_el_abrigo() -> void:
	abrigo_colgado = true


## Saca el abrigo del perchero.
func descolgar_el_abrigo() -> void:
	abrigo_colgado = false


# La malla del abrigo no trae material y se dibuja del blanco por defecto. El tono sale de
# los gatos para que el abrigo del perchero y el que llevan puesto sean el mismo abrigo.
#
# El proyecto dibuja en Compatibility, donde no hay resplandor de pantalla, así que el
# brillo va en la emisión del propio material y la luz de al lado lo acompaña derramándose
# sobre el piso y la pared.
# El abrigo colgado y el cartel dicen lo mismo, así que se acomodan juntos: mientras
# alguien lo lleve puesto, el perchero queda vacío y el cartel avisa que no hay con qué
# armar otra torre.
func _mostrar_el_estado() -> void:
	abrigo.visible = abrigo_colgado
	aviso.text = TEXTO_DISPONIBLE if abrigo_colgado else TEXTO_EN_USO


func _pintar_el_abrigo() -> void:
	var tela: MeshInstance3D = abrigo.get_node_or_null(RUTA_DE_LA_TELA) as MeshInstance3D
	if tela == null:
		return
	_pintura = StandardMaterial3D.new()
	_pintura.albedo_color = Player.COLOR_DEL_ABRIGO
	_pintura.emission_enabled = true
	_pintura.emission = COLOR_DEL_RESPLANDOR
	_pintura.emission_energy_multiplier = EMISION_MINIMA
	tela.material_override = _pintura
