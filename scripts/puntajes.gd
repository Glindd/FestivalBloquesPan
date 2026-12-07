class_name Puntajes
extends RefCounted

# La tabla de puntajes altos de esta máquina. Se guarda en user:// y no viaja por la red:
# cada quien lleva su propia cuenta de hasta dónde llegó.
#
# Una corrida vale por los días que la panadería aguantó cumpliendo la meta, y la plata
# de la caja desempata entre dos corridas que llegaron igual de lejos.

## Dónde queda el archivo. Es de la máquina, no de la partida.
const RUTA: String = "user://puntajes.cfg"

## La sección del archivo. Está suelta a propósito, por si más adelante hay que guardar
## otra cosa al lado sin pisar la tabla.
const SECCION: String = "tabla"

## Cuántas marcas se guardan. Las que quedan abajo se pierden.
const CUANTOS_SE_GUARDAN: int = 10


## Anota una corrida terminada y deja la tabla ordenada y recortada.
static func anotar(dias: int, monedas: int) -> void:
	var marcas: Array[Dictionary] = tabla()
	marcas.append({
		"dias": maxi(dias, 0),
		"monedas": maxi(monedas, 0),
		"fecha": Time.get_date_string_from_system(),
	})
	marcas.sort_custom(_va_antes)
	marcas.resize(mini(marcas.size(), CUANTOS_SE_GUARDAN))
	var archivo: ConfigFile = ConfigFile.new()
	archivo.set_value(SECCION, "marcas", marcas)
	archivo.save(RUTA)


## Las marcas guardadas, de la mejor a la peor. Sin archivo devuelve la lista vacía, que
## es lo que ve quien abre la pantalla antes de terminar su primera corrida.
static func tabla() -> Array[Dictionary]:
	var marcas: Array[Dictionary] = []
	var archivo: ConfigFile = ConfigFile.new()
	if archivo.load(RUTA) != OK:
		return marcas
	for marca: Variant in archivo.get_value(SECCION, "marcas", []):
		if marca is Dictionary:
			marcas.append(marca)
	marcas.sort_custom(_va_antes)
	return marcas


# Primero el que aguantó más días. Entre dos que llegaron al mismo día gana el que dejó
# más plata en la caja.
static func _va_antes(una: Dictionary, otra: Dictionary) -> bool:
	var dias_una: int = una.get("dias", 0)
	var dias_otra: int = otra.get("dias", 0)
	if dias_una != dias_otra:
		return dias_una > dias_otra
	return una.get("monedas", 0) > otra.get("monedas", 0)
