class_name PinRumbo
extends Node3D

# Una marca que el gato de arriba deja en el suelo para guiar al de abajo.
#
# Dura poco a propósito. El de arriba no marca el destino una vez y se desentiende: va
# guiando todo el rato, pin a pin, esquivándole los muebles al que no ve. Esa es la
# mecánica, no un detalle de balance.
#
# El pin lo crean todas las máquinas con el mismo nombre y la misma duración, así que
# cada una lo borra sola cuando se le acaba el tiempo. No hace falta que nadie avise.

## Cuánto dura antes de apagarse, y cuánto de ese tiempo se va en el desvanecido final.
const SEGUNDOS_DE_VIDA: float = 6.0
const SEGUNDOS_DE_APAGADO: float = 1.2

## Qué tan grande es el trozo de cocina que alumbra, en metros. Es el radio que el velo
## del gato de abajo le abre alrededor.
const RADIO_QUE_ALUMBRA: float = 1.9

## Cuántos puede tener vivos a la vez cada guía. Pocos a propósito: con tres alcanza para
## mostrar un tramo con un doblez, que es lo que pide una cocina, y no para alumbrar la
## sala entera. Al poner uno de más se borra el más viejo, así el rastro lo va siguiendo
## en vez de dejarle el clic muerto.
const PINES_A_LA_VEZ: int = 3

@onready var dibujo: Sprite3D = $Dibujo

## De qué jugador es este pin, y qué número lleva en su cuenta. Los pines son de quien los
## pone: con dos torres a la vez, cada gato de abajo tiene que ver los de su propio guía y
## no los del otro. El número ordena cuál es el más viejo sin mirar relojes, que en cada
## máquina andan distinto.
var de_quien: int = 0
var numero: int = 0

var _vivido: float = 0.0


func _process(delta: float) -> void:
	_vivido += delta
	if _vivido >= SEGUNDOS_DE_VIDA:
		queue_free()
		return
	dibujo.modulate.a = fuerza()
	# Un cabeceo chico para que se note que está vivo y no es parte del decorado.
	dibujo.position.y = 0.28 + sin(_vivido * 4.0) * 0.04


## Cuánta vida le queda, de 1 a 0. Lo mira el velo para apagar su círculo junto con el
## pin, en vez de que el contorno desaparezca de golpe.
func fuerza() -> float:
	var queda: float = SEGUNDOS_DE_VIDA - _vivido
	if queda >= SEGUNDOS_DE_APAGADO:
		return 1.0
	return clampf(queda / SEGUNDOS_DE_APAGADO, 0.0, 1.0)
