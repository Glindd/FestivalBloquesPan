class_name Jornada
extends Node

# Lleva la cuenta del día de la panadería: en qué día va, cuánto se juntó, a cuántos
# clientes se atendió y cuántos panes salieron. Cuando el reloj llega a cero cierra el
# día y avisa, para que la interfaz muestre el resumen.
#
# No calcula nada del juego por su cuenta. Los demás sistemas le avisan lo que pasó con
# anotar_cliente_atendido y anotar_pan_entregado, y ella solo suma. Así llevar la cuenta
# no obliga a nadie a conocer la pantalla de cierre.
#
# El día lo cierra y lo arranca siempre el servidor, igual que la compra de recetas, para
# que todas las máquinas pasen de día al mismo tiempo y con los mismos números.

static var instance: Jornada

## Cuánto dura un día en segundos. Es un número de relleno hasta que el equipo decida
## la dificultad.
@export var duracion_del_dia: int = 240

## Cuántas monedas pide cada día. El primero es suave y de ahí los saltos crecen, así
## que cada día cuesta más que el anterior y no solo un poco más.
const METAS_POR_DIA: Array[int] = [50, 85, 135, 200, 280]

## Cuántos días dura la historia. Si la panadería llega al último habiendo cumplido
## todas las metas, el dueño se mejora y de ahí en adelante ya no se puede perder: lo
## que se siga juntando es de propina.
const DIAS_DE_LA_HISTORIA: int = 5

## En qué quedó el día que recién se cerró.
enum Desenlace {SIGUE, DERROTA, VICTORIA}

## Cuántas monedas hay que juntar en el día que se está jugando. Sale de METAS_POR_DIA
## y se acomoda sola cada vez que empieza un día.
var meta_de_monedas: int = METAS_POR_DIA[0]

## Se emite en todas las máquinas cuando termina el día, con las cifras ya calculadas.
signal dia_terminado(numero_de_dia: int, monedas: int, clientes: int, panes: int, perdidos: int, meta: int)

## Se emite cada vez que cambia lo juntado, para que el HUD mueva su barra de meta.
signal avance_cambiado(monedas: int, meta: int)

## Se emite en todas las máquinas cuando arranca un día, para que la interfaz cierre el
## resumen del día anterior aunque el botón lo haya apretado otro jugador.
signal dia_empezado(numero_de_dia: int)

## Se emite en todas las máquinas cuando cambia cuántos jugadores ya apretaron seguir
## en la pantalla de cierre, para que el botón diga a cuántos se está esperando.
signal listos_cambiados(listos: int, total: int)

## Por cuánto se multiplica lo que paga cada pan según el largo de la racha. La primera
## entrega paga normal y de ahí sube, hasta quedarse en el último valor de la lista.
const MULTIPLICADORES_DE_RACHA: Array[float] = [1.0, 1.5, 2.0, 3.0]

## Cuántos segundos hay para encadenar la siguiente entrega antes de que la racha se
## corte. Va casillero a casillero con la lista de multiplicadores y se acorta a
## propósito: mientras más alto el multiplicador, menos margen queda. Si no, llegar una
## vez al x3 alcanzaba para quedarse ahí el resto del día entregando sin apuro, y el
## premio por arriesgarse dejaba de ser un premio.
##
## Las dos listas se leen con el mismo índice, así que un escalón nuevo se agrega en las
## dos a la vez.
const SEGUNDOS_DE_RACHA: Array[float] = [8.0, 6.0, 4.5, 3.5]

## Se emite en todas las máquinas cuando cambia la racha, para que el HUD la muestre. Los
## segundos que manda son los de la racha recién alcanzada, que es el plazo con el que
## queda el jugador de ahí en adelante.
signal racha_cambiada(entregas_seguidas: int, multiplicador: float, segundos: float)

var numero_de_dia: int = 1

# La caja del GameManager es acumulada, así que lo del día sale de restar con cuánto se
# empezó. Si alguien compra una receta, esa plata también se descuenta del día.
var _caja_al_empezar: int = 0
var _clientes_atendidos: int = 0
var _panes_entregados: int = 0
var _clientes_perdidos: int = 0
var _dia_cerrado: bool = false

# Quiénes ya apretaron seguir en la pantalla de cierre. La lista la lleva el servidor,
# que es el que decide cuándo arranca el día siguiente.
var _listos_para_el_dia: Array[int] = []

# Si la panadería todavía no abre. Antes de abrir se cuenta el cuento de entrada y se
# hace el tutorial, y eso dura lo que cada uno se demore. El reloj del juego corre desde
# que se abre la ventana, así que sin esta marca el día se podría cerrar mientras alguien
# todavía está leyendo o aprendiendo.
var _antes_de_abrir: bool = false

# Cuántas entregas seguidas lleva la panadería sin que se le enfríe la racha.
var _racha: int = 0

# Cuándo fue la última entrega. Solo lo usa el servidor, que es el que decide si la
# siguiente encadena o si la racha ya se cortó.
var _momento_de_la_ultima_entrega: float = 0.0


func _ready() -> void:
	if instance == null:
		instance = self
	else:
		queue_free()
		return
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	if GameManager.instance:
		_conectar_game_manager()
	else:
		await get_tree().process_frame
		if GameManager.instance:
			_conectar_game_manager()

func _on_peer_connected(id: int) -> void:
	if multiplayer.is_server():
		_sincronizar_jornada.rpc_id(id, numero_de_dia, _caja_al_empezar, _clientes_atendidos, _panes_entregados, _clientes_perdidos, _dia_cerrado)
		# Entrando con el resumen del día abierto, el que llega también tiene que ver a
		# cuántos se está esperando.
		if _dia_cerrado:
			_fijar_listos.rpc_id(id, _listos_para_el_dia.size())

# Quien se va deja de contar entre los que ya apretaron seguir, porque si no la
# cuenta del cierre quedaría arrastrando a alguien que no está.
func _on_peer_disconnected(id: int) -> void:
	if multiplayer.is_server():
		_listos_para_el_dia.erase(id)

@rpc("authority", "call_local", "reliable")
func _sincronizar_jornada(dia: int, caja: int, clientes: int, panes: int, perdidos: int, cerrado: bool) -> void:
	numero_de_dia = dia
	meta_de_monedas = meta_del_dia(dia)
	_caja_al_empezar = caja
	_clientes_atendidos = clientes
	_panes_entregados = panes
	_clientes_perdidos = perdidos
	_dia_cerrado = cerrado
	avance_cambiado.emit(monedas_del_dia(), meta_de_monedas)
	
	# Si el día ya estaba cerrado cuando el jugador entró, emitimos la señal
	# para que su interfaz abra la pantalla de resumen.
	if _dia_cerrado:
		dia_terminado.emit(numero_de_dia, monedas_del_dia(), _clientes_atendidos, _panes_entregados, _clientes_perdidos, meta_de_monedas)
## Cuántas monedas pide ese día. Pasado el último día de la historia la meta sigue
## subiendo con el mismo salto con que venía creciendo, para que la barra del HUD siga
## queriendo decir algo aunque ya no se pueda perder.
func meta_del_dia(numero: int) -> int:
	if numero <= METAS_POR_DIA.size():
		return METAS_POR_DIA[maxi(numero, 1) - 1]
	var ultima: int = METAS_POR_DIA[METAS_POR_DIA.size() - 1]
	var salto: int = ultima - METAS_POR_DIA[METAS_POR_DIA.size() - 2]
	return ultima + salto * (numero - METAS_POR_DIA.size())


## En qué quedó el día que se acaba de cerrar. Lo pregunta la interfaz para saber qué
## pantalla abrir, y lo responde la jornada porque es la que sabe en qué día va.
func desenlace(numero: int, monedas: int) -> Desenlace:
	if numero > DIAS_DE_LA_HISTORIA:
		return Desenlace.SIGUE
	if monedas < meta_del_dia(numero):
		return Desenlace.DERROTA
	if numero == DIAS_DE_LA_HISTORIA:
		return Desenlace.VICTORIA
	return Desenlace.SIGUE


## Cuántas monedas lleva juntadas el día, descontando lo que se haya gastado.
func monedas_del_dia() -> int:
	if GameManager.instance == null:
		return 0
	return GameManager.instance.dinero_recaudado - _caja_al_empezar


func clientes_atendidos() -> int:
	return _clientes_atendidos


func panes_entregados() -> int:
	return _panes_entregados


## Cuántos clientes se fueron sin que los atendieran.
func clientes_perdidos() -> int:
	return _clientes_perdidos


## Lo llama quien atienda a un cliente. Cualquiera puede avisar, el servidor lleva la
## cuenta de verdad y la reparte.
func anotar_cliente_atendido() -> void:
	_anotar.rpc(1, 0, 0)


## Lo llama quien entregue un pan.
func anotar_pan_entregado() -> void:
	_anotar.rpc(0, 1, 0)


## Lo llama el puesto cuando un cliente se cansa de esperar y se va.
func anotar_cliente_perdido() -> void:
	_anotar.rpc(0, 0, 1)


## Lo llama la interfaz al entrar a la partida, antes del cuento y del tutorial. Hasta que
## la panadería abra el día no corre, así que leer y aprender no cuestan jornada.
func retener_la_apertura() -> void:
	if not multiplayer.is_server():
		return
	_fijar_la_espera.rpc(true)


## Si la panadería todavía no abre. Lo preguntan la música, que hasta que el día arranque
## no tiene que mirar el reloj, y el reloj mismo, que no corre hasta que se abra.
func todavia_no_abre() -> bool:
	return _antes_de_abrir


## Si la panadería no está atendiendo a nadie. Son los dos ratos en que el mostrador está
## parado: antes de abrir, mientras se cuenta el cuento y se hace el tutorial, y entre un
## día y el siguiente, con el resumen en pantalla.
##
## Lo preguntan la recepción, que en esos ratos no manda clientes, y los clientes, que no
## se impacientan: el tiempo que se va leyendo un resumen no es tiempo de nadie, y un
## cliente que se cansa ahí se pierde en un día que todavía no empieza.
func no_esta_atendiendo() -> bool:
	return _antes_de_abrir or _dia_cerrado


## Lo llama la interfaz cuando se acabaron el cuento y el tutorial, que es cuando la
## panadería abre de verdad. El primer día arranca ahí, con el reloj entero.
func empezar_la_partida() -> void:
	_empezar_la_partida.rpc()


## Lo llama la interfaz cuando el jugador aprieta seguir en la pantalla de cierre. El
## día siguiente arranca recién cuando lo apretaron todos.
func pedir_siguiente_dia() -> void:
	_pedir_siguiente_dia.rpc()


## Lo llama la interfaz cuando el jugador aprieta reiniciar después de perder. La
## panadería vuelve al primer día con la caja en cero, en todas las máquinas a la vez.
func pedir_reinicio() -> void:
	_pedir_reinicio.rpc()


## Lo llama el puesto justo antes de cobrar un pan. Suma esa entrega a la racha y
## devuelve por cuánto hay que multiplicar su precio. Solo tiene sentido en el servidor,
## que es el único que mueve el dinero, así que en los demás devuelve el multiplicador
## neutro y no toca nada.
func encadenar_entrega() -> float:
	if not multiplayer.is_server():
		return 1.0
	var ahora: float = _ahora()
	# El plazo que se mira es el de la racha como está ahora, que es el que el jugador
	# venía viendo correr en la barra, y no el de la entrega que recién llega.
	var sigue_la_racha: bool = _racha > 0 and ahora - _momento_de_la_ultima_entrega <= segundos_de_racha(_racha)
	_momento_de_la_ultima_entrega = ahora
	var largo: int = _racha + 1 if sigue_la_racha else 1
	_fijar_racha.rpc(largo)
	return multiplicador_de_racha(largo)


## Cuántas entregas seguidas lleva la panadería.
func racha() -> int:
	return _racha


## Por cuánto multiplica una racha de ese largo.
func multiplicador_de_racha(largo: int) -> float:
	if largo <= 0:
		return 1.0
	return MULTIPLICADORES_DE_RACHA[mini(largo - 1, MULTIPLICADORES_DE_RACHA.size() - 1)]


## Cuántos segundos quedan para encadenar cuando la racha va en ese largo. Sin racha
## devuelve el plazo más ancho, que es con el que arranca la primera entrega.
func segundos_de_racha(largo: int) -> float:
	var base: float = SEGUNDOS_DE_RACHA[0]
	if largo > 0:
		base = SEGUNDOS_DE_RACHA[mini(largo - 1, SEGUNDOS_DE_RACHA.size() - 1)]
	# El plazo se estira con lo que la panadería haya comprado en el árbol. Va acá y no
	# en cada lugar que lo usa, para que el servidor y la barra del HUD midan lo mismo.
	if Mejoras.instance:
		return base * Mejoras.instance.factor_de_ventana_de_racha()
	return base


# La racha se enfría sola. El que lleva el reloj es el servidor, y cuando se le acaba el
# plazo avisa a todas las máquinas, igual que con cualquier otro cambio del día.
func _process(_delta: float) -> void:
	if not multiplayer.is_server() or _racha <= 0:
		return
	if _ahora() - _momento_de_la_ultima_entrega > segundos_de_racha(_racha):
		_fijar_racha.rpc(0)


@rpc("authority", "call_local", "reliable")
func _fijar_racha(largo: int) -> void:
	_racha = largo
	racha_cambiada.emit(_racha, multiplicador_de_racha(_racha), segundos_de_racha(_racha))


func _ahora() -> float:
	return float(Time.get_ticks_msec()) / 1000.0


func _conectar_game_manager() -> void:
	var gestor: GameManager = GameManager.instance
	gestor.timer_updated.connect(_al_cambiar_el_reloj)
	gestor.money_updated.connect(_al_cambiar_la_caja)
	_caja_al_empezar = gestor.dinero_recaudado


@rpc("any_peer", "call_local", "reliable")
func _anotar(clientes: int, panes: int, perdidos: int) -> void:
	if not multiplayer.is_server():
		return
	_sumar.rpc(clientes, panes, perdidos)


@rpc("authority", "call_local", "reliable")
func _sumar(clientes: int, panes: int, perdidos: int) -> void:
	_clientes_atendidos += clientes
	_panes_entregados += panes
	_clientes_perdidos += perdidos


@rpc("any_peer", "call_local", "reliable")
func _pedir_reinicio() -> void:
	if not multiplayer.is_server():
		return
	if GameManager.instance:
		GameManager.instance.update_money_rpc.rpc(0)
	_empezar_dia.rpc(1)
	if GameManager.instance:
		GameManager.instance.update_time_rpc.rpc(duracion_del_dia)


@rpc("any_peer", "call_local", "reliable")
func _empezar_la_partida() -> void:
	if not multiplayer.is_server():
		return
	_fijar_la_espera.rpc(false)
	_empezar_dia.rpc(1)
	if GameManager.instance:
		GameManager.instance.update_time_rpc.rpc(duracion_del_dia)


@rpc("authority", "call_local", "reliable")
func _fijar_la_espera(esperando: bool) -> void:
	_antes_de_abrir = esperando


@rpc("any_peer", "call_local", "reliable")
func _pedir_siguiente_dia() -> void:
	if not multiplayer.is_server():
		return
	if not _dia_cerrado:
		return
	# El día siguiente arranca cuando apretaron seguir todos, así que a nadie le cierran
	# el resumen en la cara por ser más lento leyendo.
	var quien: int = multiplayer.get_remote_sender_id()
	if quien == 0:
		quien = 1
	if quien in _listos_para_el_dia:
		return
	_listos_para_el_dia.push_back(quien)
	_fijar_listos.rpc(_listos_para_el_dia.size())
	if _listos_para_el_dia.size() < _cuantos_jugadores():
		return
	_empezar_dia.rpc(numero_de_dia + 1)
	if GameManager.instance:
		GameManager.instance.update_time_rpc.rpc(duracion_del_dia)


@rpc("authority", "call_local", "reliable")
func _fijar_listos(cuantos: int) -> void:
	listos_cambiados.emit(cuantos, _cuantos_jugadores())


# Cuántos jugadores hay en la partida. Una escena de prueba corrida sola no trae lista
# de jugadores, y ahí la panadería la atiende uno solo.
func _cuantos_jugadores() -> int:
	if Game.instance == null or Game.instance.players.is_empty():
		return 1
	return Game.instance.players.size()


@rpc("authority", "call_local", "reliable")
func _empezar_dia(numero: int) -> void:
	numero_de_dia = numero
	_listos_para_el_dia.clear()
	meta_de_monedas = meta_del_dia(numero)
	_clientes_atendidos = 0
	_panes_entregados = 0
	_clientes_perdidos = 0
	_dia_cerrado = false
	_racha = 0
	racha_cambiada.emit(0, 1.0, segundos_de_racha(0))
	if GameManager.instance:
		_caja_al_empezar = GameManager.instance.dinero_recaudado
	avance_cambiado.emit(0, meta_de_monedas)
	dia_empezado.emit(numero)


func _al_cambiar_el_reloj(segundos_restantes: int) -> void:
	if _antes_de_abrir:
		return
	if segundos_restantes > 0 or _dia_cerrado:
		return
	if not multiplayer.is_server():
		return
	_cerrar_dia.rpc(numero_de_dia, monedas_del_dia(), _clientes_atendidos, _panes_entregados, _clientes_perdidos)


@rpc("authority", "call_local", "reliable")
func _cerrar_dia(numero: int, monedas: int, clientes: int, panes: int, perdidos: int) -> void:
	_dia_cerrado = true
	_listos_para_el_dia.clear()
	dia_terminado.emit(numero, monedas, clientes, panes, perdidos, meta_de_monedas)
	listos_cambiados.emit(0, _cuantos_jugadores())


func _al_cambiar_la_caja(_cantidad: int) -> void:
	avance_cambiado.emit(monedas_del_dia(), meta_de_monedas)
