class_name Tutorial
extends Node

# El tutorial de entrada: la lista de pasos, en cuál va el gato de esta máquina y qué se
# puede tocar mientras tanto.
#
# Cada jugador lo recorre a su ritmo en su propia pantalla, porque los pasos se cierran
# con las manos y no leyendo: lo que termina el paso de la harina es que ese gato levante
# la harina, y eso no pasa a la vez en todas las máquinas. Lo que sí se comparte es el
# final. La panadería abre cuando terminaron todos, y si todos votan saltárselo se corta
# para todos de una vez.
#
# Los muebles no le avisan nada al tutorial: él mira el estado del juego cuadro a cuadro
# y se da cuenta solo. Así enseñar a hacer el pan no obliga a la mesa ni al horno a saber
# que existe un tutorial.
#
# Mientras corre, el paso que toca manda sobre lo que se puede tocar: los demás muebles
# quedan sordos a la E y a la Q para que nadie se pierda metiendo harina al horno en el
# paso de la mesa. La compuerta la preguntan el área de interacción y el gato, y con el
# tutorial apagado deja pasar todo.

static var instance: Tutorial


## Cambió el paso en el que va este jugador. Lo escucha el panel para redibujarse.
signal paso_cambiado(indice: int, total: int)

## Cuántos votaron saltarse el tutorial, de cuántos son. Se ve en la pantalla de todos.
signal votos_cambiados(votos: int, total: int)

## Cuántos ya terminaron, de cuántos son. Lo mira el que va esperando a los demás.
signal listos_cambiados(listos: int, total: int)

## El tutorial se acabó para todos, sea porque terminaron o porque lo saltaron.
signal encuentro_cambiado(llegaron: int, total: int)
signal espera_cambiada(listos: int, total: int)
signal terminado


## Qué cierra cada paso. Casi todos se cierran haciendo la cosa que enseñan, que es la
## única manera de saber que se entendió. Los de SIGUIENTE son los de puro leer.
## Qué le toca a este gato en la parte que se hace de a dos. Mientras no se repartan, y
## jugando solo, todos son SOLO y el tutorial se comporta como siempre.
enum Rol { SOLO, ABAJO, ARRIBA, MIRANDO }

enum Cierre {
	SIGUIENTE,
	CAMINAR,
	CORRER,
	SALTAR,
	TOMAR_HARINA,
	TOMAR_AGUA,
	DEJAR_UNO_EN_LA_MESA,
	DEJAR_DOS_EN_LA_MESA,
	AMASAR,
	TOMAR_LA_MASA,
	METER_AL_HORNO,
	SACAR_DEL_HORNO,
	ABRIR_TIENDA,
	CERRAR_TIENDA,
	ABRIR_ARBOL,
	CERRAR_ARBOL,
	SUBIRSE,
	MARCAR_RUMBO,
	TODOS_EN_EL_PERCHERO,
	LLEGAR_A_LA_MARCA,
	PREGUNTAR_EL_PEDIDO,
	ENTREGAR,
	EMOTEAR,
}


## A qué mueble se le pone el foco y cuál queda interactuable. Vacío quiere decir que en
## ese paso no hay nada que tocar, y entonces no se puede tocar nada.
const SIN_OBJETIVO: StringName = &""
const ESTANTE_HARINA: StringName = &"estante_harina"
const ESTANTE_AGUA: StringName = &"estante_agua"
const ESTANTE_LEVADURA: StringName = &"estante_levadura"
const ESTANTE_MANTEQUILLA: StringName = &"estante_mantequilla"
const MESA: StringName = &"mesa"
const HORNO: StringName = &"horno"
const PERCHERO: StringName = &"perchero"
const MOSTRADOR: StringName = &"mostrador"


## Cuánto tiene que caminar el gato para dar por sabido el paso de caminar, en metros.
## Las cuatro direcciones. El paso de caminar se da por aprendido cuando las probaron
## todas, que es cosa de cuatro toques, y no caminando una distancia: dar la vuelta a la
## panadería para que se cierre se hacía eterno.
const DIRECCIONES: Array[StringName] = [&"move_forward", &"move_backward", &"move_left", &"move_right"]

## Qué tan cerca de la marca cuenta como haber llegado hasta ella.
const METROS_PARA_LLEGAR_A_LA_MARCA: float = 1.8

## Qué pan se le pide al cliente del tutorial. Es el único que se enseña a hacer y el
## único que viene desbloqueado de entrada, así que es el que el jugador tiene en la mano
## cuando llega a ese paso.
const PAN_DEL_TUTORIAL: StringName = &"pan_amasado"

## La cámara que mira a los dos de la torre desde fuera, para el que no está en ella.
const ESCENA_DE_LA_CAMARA: PackedScene = preload("res://objetos/camara_de_miron.tscn")


## Los pasos, en orden. Cada uno dice de qué capítulo es, qué explica, qué teclas dibuja,
## a qué mueble le pone el foco y qué lo cierra.
##
## El orden sigue un pedido entero, de principio a fin: armar la torre, preguntarle al
## cliente qué quiere, mirar en la tienda qué lleva ese pan, hacerlo y volver a armar la
## torre para entregarlo. Cada mecánica aparece cuando hace falta para el pedido que ya
## está en marcha, y no como una lista de cosas sueltas.
##
## Los marcados con companero necesitan otro gato al lado: armar la torre y atender el
## mostrador no se pueden hacer solo. Jugando solo esos pasos se cuentan igual, pero se
## pasan leyendo, para que el tutorial no deje encerrado a nadie.
const PASOS: Array[Dictionary] = [
	{
		"capitulo": "La panadería",
		"texto": "¡El dueño amaneció enfermo y la panadería queda en sus manos! Son cinco días y cada uno pide juntar más dinero que el anterior. Esto es un repaso de todo lo que hay que saber antes de abrir.",
		"teclas": [],
		"objetivo": SIN_OBJETIVO,
		"cierra": Cierre.SIGUIENTE,
		"companero": false,
	},
	{
		"capitulo": "La panadería",
		"texto": "Arriba a la derecha está el dinero que llevan juntado y la barra de la meta del día. El reloj de arriba al medio dice cuánto tiempo queda para que cierre la panadería. Si el día cierra sin la meta, se acabó la partida.",
		"teclas": [],
		"objetivo": SIN_OBJETIVO,
		"cierra": Cierre.SIGUIENTE,
		"companero": false,
	},
	{
		"capitulo": "Moverse",
		"texto": "Camina con W, A, S y D, o con las flechas. Prueba las cuatro.",
		"teclas": ["W", "A", "S", "D"],
		"objetivo": SIN_OBJETIVO,
		"cierra": Cierre.CAMINAR,
		"companero": false,
	},
	{
		"capitulo": "Moverse",
		"texto": "Shift activa y desactiva el correr. Se aprieta una vez y el gato queda corriendo, no hay que mantenerlo. En la panadería se corre casi todo el tiempo, porque el cliente que espera de más, ¡se aburre y se va!",
		"teclas": ["Shift"],
		"objetivo": SIN_OBJETIVO,
		"cierra": Cierre.CORRER,
		"companero": false,
	},
	{
		"capitulo": "Moverse",
		"texto": "Presiona Espacio para saltar. Si estás arriba de una torre gatuna, úsalo para bajar.",
		"teclas": ["Espacio"],
		"objetivo": SIN_OBJETIVO,
		"cierra": Cierre.SALTAR,
		"companero": false,
	},
	{
		"capitulo": "Moverse",
		"texto": "Mueve el mouse para mirar alrededor. Con Alt sueltas el puntero para apretar los botones de la pantalla, y con Alt lo vuelves a tomar. Con Esc abres el menú de pausa.",
		"teclas": ["Alt", "Esc"],
		"objetivo": SIN_OBJETIVO,
		"cierra": Cierre.SIGUIENTE,
		"companero": false,
	},
	{
		"capitulo": "Hacer la torre",
		"texto": "Nadie le compra pan a un gato. Al lado del perchero, dos gatos se suben uno encima del otro y con el abrigo puesto pasan por persona. Vayan todos al perchero iluminado.",
		"teclas": [],
		"objetivo": PERCHERO,
		"cierra": Cierre.TODOS_EN_EL_PERCHERO,
		"companero": false,
		"junta": true,
	},
	{
		"capitulo": "Hacer la torre",
		"texto": "Acérquense entre ustedes en la zona del perchero para armar la torre.",
		"roles": {
			Rol.ABAJO: "Te tocó abajo. Quédate quieto al lado del perchero y deja que {arriba} te salte al lomo.",
			Rol.ARRIBA: "Te tocó arriba. Ve donde {abajo}, al lado del perchero, y sáltale al lomo. Caminar hasta él no basta. ¡Hay que saltar encima!",
			Rol.MIRANDO: "Esta vez te toca mirar. {arriba} le salta al lomo a {abajo}, al lado del perchero, y así queda armada la torre gatuna que atiende el mostrador.",
		},
		"teclas": [],
		"objetivo": PERCHERO,
		"cierra": Cierre.SUBIRSE,
		"companero": true,
		"junta": true,
	},
	{
		"capitulo": "Hacer la torre",
		"texto": "Hay un solo abrigo, así que mientras una torre lo utiliza, nadie más puede armar otra. Al de abajo el abrigo le tapa la vista, y el de arriba es el que ve.",
		"roles": {
			Rol.ABAJO: "El abrigo te tapa la vista. No vas a ver nada más que las marcas que deje {arriba}. Caminar sí puedes, y de hecho la torre la mueves tú. Como hay un solo abrigo, mientras lo lleven nadie más puede armar otra torre.",
			Rol.ARRIBA: "Tú eres los ojos. Ves todo, pero no caminas, porque la torre la mueve {abajo}. Con Espacio te bajas, y para volver a subirte sáltale al lomo de nuevo en la zona del perchero.",
			Rol.MIRANDO: "{abajo} camina sin ver y {arriba} ve sin caminar. Uno guía y el otro avanza. Hay un solo abrigo, así que mientras esa torre lo use, nadie más puede armar otra.",
		},
		"teclas": [],
		"objetivo": SIN_OBJETIVO,
		"cierra": Cierre.SIGUIENTE,
		"companero": false,
		"junta": true,
		"torre": true,
	},
	{
		"capitulo": "Hacer la torre",
		"texto": "El de arriba guía apuntando con la vista y dejando una marca con F o con el clic derecho donde esté mirando. Marca un punto.",
		"roles": {
			Rol.ABAJO: "Lo único que vas a ver con el abrigo puesto es la marca que ponga el de arriba. Espera a que marque una.",
			Rol.ARRIBA: "Mira hacia donde quieras ir y deja una marca con F o con el clic derecho. Esa señal es lo único que ve el de abajo.",
			Rol.MIRANDO: "El de arriba mira hacia donde ir y deja marcas con F o con el clic derecho. Esas señales son lo único que ve el de abajo.",
		},
		"teclas": ["F", "ClicDerecho"],
		"objetivo": SIN_OBJETIVO,
		"cierra": Cierre.MARCAR_RUMBO,
		"companero": true,
		"junta": true,
		"torre": true,
	},
	{
		"capitulo": "Hacer la torre",
		"texto": "Caben tres marcas a la vez y duran poco, así que hay que ir marcando constantemente y de manera estratégica. Lleven la torre hasta la marca.",
		"roles": {
			Rol.ABAJO: "Ahí está la marca. Camina hasta ella. Con el abrigo puesto es lo único que tienes para guiarte.",
			Rol.ARRIBA: "Ahora guía tú. Sigue marcando, esquiva los muebles y lleva la torre hasta la marca. Puedes marcar tres a la vez y duran poco.",
			Rol.MIRANDO: "El de abajo camina hasta donde le marcan. Se pueden hacer tres marcas a la vez y duran poco, así que hay que ir marcando de manera estratégica, constantemente.",
		},
		"teclas": [],
		"objetivo": SIN_OBJETIVO,
		"cierra": Cierre.LLEGAR_A_LA_MARCA,
		"companero": true,
		"junta": true,
		"torre": true,
	},
	{
		"capitulo": "Hacer la torre",
		"texto": "El de abajo también se cansa. Cargar a alguien gasta aguante, y si se acaba, la torre se cae. Con Espacio el de arriba se baja, ¡pero no se bajen todavía, que el mostrador los necesita armados!",
		"roles": {
			Rol.ABAJO: "Cargar a alguien te gasta el aguante, y si se te acaba, la torre se cae. ¡Que tu compañero no se baje todavía, que el mostrador los necesita armados!",
			Rol.ARRIBA: "A {abajo} le gasta el aguante cargarte, y si se le acaba, la torre se cae. Con Espacio te bajas y saltándole al lomo vuelves a subir pero solamente en la zona del perchero. ¡No te bajes todavía, que el mostrador los necesita armados!",
			Rol.MIRANDO: "El de abajo se cansa de cargar, y si se le acaba el aguante, la torre se cae.",
		},
		"teclas": ["Espacio"],
		"objetivo": SIN_OBJETIVO,
		"cierra": Cierre.SIGUIENTE,
		"companero": false,
		"junta": true,
		"torre": true,
	},
	{
		"capitulo": "El mostrador",
		"texto": "Ahí llegó un cliente. Solo una torre con el abrigo alcanza el mostrador, así que vayan hasta allá y el de arriba pregunta qué quiere con E.",
		"roles": {
			Rol.ABAJO: "Llegó un cliente. Sigue las marcas hasta el mostrador iluminado y deja que el de arriba le hable.",
			Rol.ARRIBA: "Llegó un cliente. Guía la torre hasta el mostrador iluminado y pregúntale qué quiere con E. Desde abajo no alcanzan.",
			Rol.MIRANDO: "Solo una torre con el abrigo alcanza el mostrador, y el que le habla al cliente es el de arriba.",
		},
		"teclas": ["E"],
		"objetivo": MOSTRADOR,
		"cierra": Cierre.PREGUNTAR_EL_PEDIDO,
		"companero": true,
		"junta": true,
		"torre": true,
	},
	{
		"capitulo": "El mostrador",
		"texto": "El globo sobre el cliente muestra el pedido que solicitó, y ese es el que hay que hacer. Mientras no se lo lleven, se queda esperando. El de arriba se baja con Espacio y vamos a ver qué lleva ese pan.",
		"roles": {
			Rol.ABAJO: "El globo sobre el cliente muestra el pedido que solicitó, y ese es el que hay que hacer. Desde acá vuelven a andar sueltos los tres.",
			Rol.ARRIBA: "El globo sobre el cliente muestra el pedido que solicitó, y ese es el que hay que hacer. Bájate con Espacio. Desde acá vuelven a andar sueltos los tres.",
			Rol.MIRANDO: "Ya viste cómo se atiende. Desde acá vuelven a andar sueltos los tres y vuelves a controlar a tu gato.",
		},
		"teclas": ["Espacio"],
		"objetivo": SIN_OBJETIVO,
		"cierra": Cierre.SIGUIENTE,
		"companero": false,
		"junta": true,
		"cansa": true,
	},
	{
		"capitulo": "Las recetas",
		"texto": "Lo que lleva cada pan se mira en la tienda. Suelta el puntero con Alt y ábrela con el botón del toldo, arriba a la izquierda.",
		"teclas": ["Alt"],
		"objetivo": SIN_OBJETIVO,
		"cierra": Cierre.ABRIR_TIENDA,
		"companero": false,
	},
	{
		"capitulo": "Las recetas",
		"texto": "Cada carta muestra los ingredientes que lleva esa receta y lo que paga cada producto preparado. Pasando el mouse por encima de un ingrediente sale su nombre. El pan amasado viene de fábrica y es el que menos paga. Las otras tres recetas hay que comprarlas acá y pagan bastante más.",
		"teclas": [],
		"objetivo": SIN_OBJETIVO,
		"cierra": Cierre.SIGUIENTE,
		"companero": false,
	},
	{
		"capitulo": "Las recetas",
		"texto": "El cliente pidió el pan amasado, que lleva harina y agua. Cierra la tienda y vamos a hacerlo.",
		"teclas": [],
		"objetivo": SIN_OBJETIVO,
		"cierra": Cierre.CERRAR_TIENDA,
		"companero": false,
	},
	{
		"capitulo": "Hacer el pan",
		"texto": "Los cuatro estantes de la cocina reparten los ingredientes. Ve al estante iluminado y saca harina con E.",
		"teclas": ["E"],
		"objetivo": ESTANTE_HARINA,
		"cierra": Cierre.TOMAR_HARINA,
		"companero": false,
	},
	{
		"capitulo": "Hacer el pan",
		"texto": "Lleva la harina a la mesa de trabajo y suéltala ahí con Q.",
		"teclas": ["Q"],
		"objetivo": MESA,
		"cierra": Cierre.DEJAR_UNO_EN_LA_MESA,
		"companero": false,
	},
	{
		"capitulo": "Hacer el pan",
		"texto": "Falta el agua. Mismo movimiento: presiona E en el estante iluminado.",
		"teclas": ["E"],
		"objetivo": ESTANTE_AGUA,
		"cierra": Cierre.TOMAR_AGUA,
		"companero": false,
	},
	{
		"capitulo": "Hacer el pan",
		"texto": "Y llévala a la mesa con Q, al lado de la harina. En la mesa caben tres ingredientes.",
		"teclas": ["Q"],
		"objetivo": MESA,
		"cierra": Cierre.DEJAR_DOS_EN_LA_MESA,
		"companero": false,
	},
	{
		"capitulo": "Hacer el pan",
		"texto": "Con los dos ingredientes puestos, presiona E para amasar. La mesa junta lo que haya encima y arma la masa si calza con alguna receta.",
		"teclas": ["E"],
		"objetivo": MESA,
		"cierra": Cierre.AMASAR,
		"companero": false,
	},
	{
		"capitulo": "Hacer el pan",
		"texto": "Ahí está la masa cruda. Tómala con E.",
		"teclas": ["E"],
		"objetivo": MESA,
		"cierra": Cierre.TOMAR_LA_MASA,
		"companero": false,
	},
	{
		"capitulo": "Hacer el pan",
		"texto": "La masa cruda no se vende. Todos los productos deben hornearse antes de entregarse a los clientes. Lleva la masa al horno con Q.",
		"teclas": ["Q"],
		"objetivo": HORNO,
		"cierra": Cierre.METER_AL_HORNO,
		"companero": false,
	},
	{
		"capitulo": "Hacer el pan",
		"texto": "Con E enciendes el horno y con E sacas el pan cuando esté listo. Mientras se hornea, pueden ir armando el siguiente.",
		"teclas": ["E"],
		"objetivo": HORNO,
		"cierra": Cierre.SACAR_DEL_HORNO,
		"companero": false,
	},
	{
		"capitulo": "Entregar",
		"texto": "El pan lo entrega el gato que esté arriba de la torre, por lo que este debe sostenerlo. Vuelvan todos al perchero iluminado con el pan en la mano. Recuerden que la torre solo se puede armar ahí.",
		"teclas": [],
		"objetivo": PERCHERO,
		"cierra": Cierre.TODOS_EN_EL_PERCHERO,
		"companero": false,
		"junta": true,
	},
	{
		"capitulo": "Entregar",
		"texto": "Armen la torre de nuevo, al lado del perchero.",
		"roles": {
			Rol.ABAJO: "Esta vez te toca abajo a ti. Quédate quieto al lado del perchero y deja que {arriba} te salte al lomo.",
			Rol.ARRIBA: "Ahora vas tú arriba. Sáltale al lomo a {abajo}, al lado del perchero, y acuérdate de llevar el pan en la mano. ¡Siempre entrega el de arriba!",
			Rol.MIRANDO: "Van de nuevo: ahora {arriba} se sube encima de {abajo}. El pedido siempre lo debe entregar el de arriba.",
		},
		"teclas": [],
		"objetivo": PERCHERO,
		"cierra": Cierre.SUBIRSE,
		"companero": true,
		"junta": true,
	},
	{
		"capitulo": "Entregar",
		"texto": "Lleven la torre al mostrador y entreguen el pan con E.",
		"roles": {
			Rol.ABAJO: "Camina, que la torre la mueves tú, y sigue las marcas que deje {arriba} hasta el mostrador.",
			Rol.ARRIBA: "Guía a {abajo} hasta el mostrador marcando el rumbo, y ahí entrega el pan con E.",
			Rol.MIRANDO: "{abajo} camina sin ver y {arriba} lo guía hasta el mostrador. El pan se entrega con E.",
		},
		"teclas": ["E"],
		"objetivo": MOSTRADOR,
		"cierra": Cierre.ENTREGAR,
		"companero": true,
		"junta": true,
		"torre": true,
	},
	{
		"capitulo": "Entregar",
		"texto": "Los clientes se van si esperan demasiado, y el que se aburre de esperar y se retira les cuenta en contra. Entregar sin pausas encadena una racha que multiplica lo que paga cada pan, pero se corta sola si se demoran.",
		"teclas": [],
		"objetivo": SIN_OBJETIVO,
		"cierra": Cierre.SIGUIENTE,
		"companero": false,
	},
	{
		"capitulo": "Las mejoras",
		"texto": "Debajo del botón de la tienda está el del árbol de mejoras. Suelta el puntero con Alt y ábrelo.",
		"teclas": ["Alt"],
		"objetivo": SIN_OBJETIVO,
		"cierra": Cierre.ABRIR_ARBOL,
		"companero": false,
	},
	{
		"capitulo": "Las mejoras",
		"texto": "El árbol compra cosas que duran toda la partida: correr más, aguantar más peso, que los clientes tengan más paciencia. Cada mejora pide la de antes de su rama correspondiente.",
		"teclas": [],
		"objetivo": SIN_OBJETIVO,
		"cierra": Cierre.SIGUIENTE,
		"companero": false,
	},
	{
		"capitulo": "Las mejoras",
		"texto": "¡Ojo con una cosa! Lo que gasten en la tienda y en el árbol sale de la caja, y la caja es la meta del día. Conviene comprar cuando ya tengan el día resuelto. Cierra el árbol para seguir.",
		"teclas": [],
		"objetivo": SIN_OBJETIVO,
		"cierra": Cierre.CERRAR_ARBOL,
		"companero": false,
	},
	{
		"capitulo": "Hablar",
		"texto": "Manteniendo T se abre la rueda de emotes. Apunta con el mouse y al soltar sale el del gajo marcado, o ninguno si sueltas en el centro. Prueba uno.",
		"teclas": ["T"],
		"objetivo": SIN_OBJETIVO,
		"cierra": Cierre.EMOTEAR,
		"companero": false,
	},
	{
		"capitulo": "Hablar",
		"texto": "Son seis: hola, ven, listo, espera, ayuda y no. K manda el saludo y L manda el no sin abrir la rueda, que sirve cuando tengas las manos ocupadas.",
		"teclas": ["K", "L"],
		"objetivo": SIN_OBJETIVO,
		"cierra": Cierre.SIGUIENTE,
		"companero": false,
	},
	{
		"capitulo": "A trabajar",
		"texto": "¡Eso es todo! Acaban de hacer una vuelta completa. Uno amasa, otro hornea y la torre atiende. Repartirse el trabajo es lo que hace la diferencia. ¡Suerte con los cinco días!",
		"teclas": [],
		"objetivo": SIN_OBJETIVO,
		"cierra": Cierre.SIGUIENTE,
		"companero": false,
	},
]


# El gato de esta máquina. Lo deja la interfaz al arrancar, y es contra el que se miran
# los pasos para saber si ya se hicieron.
var _jugador: Player = null

# En qué paso va este jugador, y si el tutorial está corriendo en esta máquina.
var _paso: int = 0
var _corriendo: bool = false

# Dónde estaba el gato cuando empezó el paso de caminar. Sirve para medir cuánto anduvo
# sin guardar un recorrido entero.
# Las direcciones que ya probaron en este paso.
var _direcciones_probadas: Array[StringName] = []

# Cuántas marcas de rumbo había puestas al entrar al paso de marcar, para darlo por hecho
# recién cuando ponga una nueva y no por las que ya estaban en el piso.
var _marcas_al_empezar: int = 0

# Cuántos panes llevaba entregados la panadería al entrar al paso. El de entregar se cierra
# cuando ese número cambia.
var _panes_al_empezar: int = 0

# Desde qué paso corre el aguante, buscado una sola vez.
var _paso_que_cansa: int = -1

# Quiénes votaron saltarse el tutorial y quiénes ya lo terminaron. Las dos listas las
# lleva el servidor, igual que las de la jornada, y de ahí salen los números que ve todo
# el mundo.
var _saltos: Array[int] = []
var _terminados: Array[int] = []

# Los muebles que ya se encontraron, guardados por su llave. Buscarlos recorre la escena
# entera, y el foco pregunta por el suyo cuadro a cuadro: sin esta memoria el tutorial
# andaría rastrillando la panadería sesenta veces por segundo. Los mostradores van aparte
# porque cuál lleva el foco depende de dónde esté el cliente.
var _muebles: Dictionary = {}
var _puestos_guardados: Array[PuestoCliente] = []

# Lo mismo para la tienda y el árbol, que cuelgan del gato de esta máquina.
var _paneles: Dictionary = {}

# Si al cliente del tutorial ya se le pidió al servidor que apareciera. Se pregunta una
# vez por jugador, porque cada uno llega al mostrador cuando llega.
var _cliente_pedido: bool = false

# Si el servidor ya mandó al cliente del tutorial. En todo el tutorial llega uno solo: los
# tres jugadores lo piden cada uno por su cuenta, y sin esto aparecerían tres clientes en
# tres mostradores distintos.
var _cliente_puesto: bool = false
# Si el paso actual arrancó con su acción ya apretada. Ver _pide_soltar_primero.
var _falta_soltar: bool = false

# Qué le tocó a cada jugador en la parte de a dos, guardado por id, y qué le tocó a este.
# Los reparte el servidor cuando todos llegaron al perchero, para que las tres máquinas
# muestren el mismo reparto.
var _roles: Dictionary = {}
var _mi_rol: Rol = Rol.SOLO

# Quiénes llegaron al punto de encuentro, y si este ya avisó que llegó. La lista la lleva
# el servidor, igual que la de los votos y la de los que terminaron.
var _en_el_encuentro: Array[int] = []

# Cómo quedó el reparto la vez pasada, para armar la segunda torre al revés. Lo lleva el
# servidor, que es el que reparte.
var _reparto_anterior: Dictionary = {}
var _ya_avise: bool = false

# El gato por cuya cámara está mirando este jugador mientras le toca mirar.
var _mirando_a: Player = null

# La cámara con la que mira el que queda fuera de la torre. Se arma una sola vez y se
# queda ahí apagada, porque el mismo jugador puede volver a quedar fuera más adelante.
var _camara: CamaraDeMiron = null

# Quiénes ya apretaron seguir en el paso de ahora, y si este jugador es uno de ellos. Solo
# cuenta en la parte que se hace de a dos, donde el paso no cambia hasta que lo aprietan
# todos. La lista la lleva el servidor y la marca propia la lleva cada máquina.
var _listos_para_seguir: Array[int] = []
var _ya_aprete: bool = false

# Si este jugador ya avisó que el paso de a tres se cumplió. Se avisa una sola vez por
# paso: el aviso se repite en cada cuadro mientras la condición siga dándose.
var _ya_avise_el_cierre: bool = false


func _ready() -> void:
	if instance == null:
		instance = self
	else:
		queue_free()
		return
	set_process(false)
	multiplayer.peer_disconnected.connect(_al_irse_un_jugador)


## Arranca el tutorial en esta máquina para el gato que le pasen. Lo llama la interfaz
## apenas se termina el cuento de entrada.
func empezar(jugador: Player) -> void:
	_jugador = jugador
	_paso = 0
	_corriendo = true
	_cliente_pedido = false
	_cliente_puesto = false
	_falta_soltar = false
	_ya_avise = false
	_soltar_los_roles()
	_muebles.clear()
	_puestos_guardados.clear()
	_paneles.clear()
	set_process(true)
	_entrar_al_paso()
	votos_cambiados.emit(_saltos.size(), _cuantos_jugadores())
	listos_cambiados.emit(_terminados.size(), _cuantos_jugadores())


## Si el tutorial está corriendo en esta máquina. Lo preguntan los muebles antes de
## dejarse tocar.
func corriendo() -> bool:
	return _corriendo


## En qué paso va, de cuántos. Lo dibuja el panel.
func paso_actual() -> int:
	return _paso


func cuantos_pasos() -> int:
	return PASOS.size()


## Los datos del paso en el que va. Vacío si el tutorial no está corriendo.
func paso() -> Dictionary:
	if not _corriendo or _paso >= PASOS.size():
		return {}
	return PASOS[_paso]


## El texto que le toca leer a este jugador. En la parte de a dos cada rol lee el suyo,
## porque al de abajo y al de arriba no se les pide lo mismo. Los pasos que no traen
## textos por rol los lee igual todo el mundo.
func texto_del_paso() -> String:
	var actual: Dictionary = paso()
	if actual.is_empty():
		return ""
	var por_rol: Dictionary = actual.get("roles", {})
	if por_rol.has(_mi_rol):
		return _con_los_nombres(por_rol[_mi_rol])
	return _con_los_nombres(actual["texto"])


## Si este gato se puede subir arriba de ese otro ahora. Con los roles repartidos sube solo
## el que quedó de arriba, y nada más que encima del que quedó de abajo.
##
## Son dos cosas distintas: al de abajo le toca cargar, así que si se sube él la torre
## queda al revés de lo que el paso enseña, y el que está mirando no carga a nadie, porque
## esa torre no es la suya.
##
## Jugando solo, o fuera de la parte que se hace de a dos, se suben todos como siempre.
func deja_subirse(otro: Player) -> bool:
	if not _corriendo:
		return true
	# Sin roles repartidos no se sube nadie. El reparto se hace recién cuando llegaron
	# todos al perchero, así que antes de eso una torre armada por su cuenta deja al que
	# iba arriba abajo, o al que tenía que mirar metido en la torre, y el paso siguiente
	# le pide a cada uno algo que ya no puede hacer.
	if _roles.is_empty():
		return false
	if _mi_rol == Rol.SOLO:
		return true
	if _mi_rol != Rol.ARRIBA:
		return false
	return otro == _gato_con_rol(Rol.ABAJO)


## Si los gatos ya se pueden cansar. Durante el tutorial, recién una vez atendido el primer
## cliente: de ahí en adelante el aguante corre igual que en la partida.
##
## Antes la torre se vendría abajo en mitad de una explicación, o peor, mientras le están
## preguntando el pedido al cliente, que es el momento que el paso enseña. Pasado eso sí
## conviene que se caiga, porque es la mecánica: quedándose parados demasiado rato la torre
## se cae y hay que volver al perchero a rearmarla, y para eso está el aviso en pantalla.
func deja_cansarse() -> bool:
	if not _corriendo:
		return true
	return _paso >= _cual_paso_cansa()


# En qué paso empieza a correr el aguante. Se busca una vez, porque la pregunta llega
# cuadro a cuadro desde el gato y la lista de pasos no cambia.
func _cual_paso_cansa() -> int:
	if _paso_que_cansa >= 0:
		return _paso_que_cansa
	_paso_que_cansa = PASOS.size()
	for i: int in PASOS.size():
		if PASOS[i].get("cansa", false):
			_paso_que_cansa = i
			break
	return _paso_que_cansa


# El texto con los nombres de los jugadores puestos donde van. Mientras no se repartan los
# roles no hay a quién nombrar, pero esos textos tampoco se muestran.
func _con_los_nombres(texto: String) -> String:
	if not texto.contains("{"):
		return texto
	return texto.replace("{abajo}", _nombre_de(Rol.ABAJO)).replace("{arriba}", _nombre_de(Rol.ARRIBA))


# Cómo se llama el jugador que lleva ese rol. Es el mismo nombre que le cuelga al gato
# encima, para que el que lee sepa a cuál de los otros tiene que arrimarse.
func _nombre_de(rol: Rol) -> String:
	for id: int in _roles:
		if _roles[id] != rol:
			continue
		var datos: Statics.PlayerData = Game.instance.get_player(id)
		if datos and not datos.name.is_empty():
			return datos.name
	return "el otro gato"


## Qué le tocó a este jugador. SOLO mientras no se repartan los roles.
func mi_rol() -> Rol:
	return _mi_rol


## Si este jugador ya llegó al punto de encuentro y está esperando a los demás, con
## cuántos llegaron. Mientras tanto el panel muestra la cuenta en vez del botón.
func esperando_en_el_encuentro() -> bool:
	return _ya_avise and _es_de_a_dos() and _roles.is_empty()


## Si el paso de ahora se puede pasar con la tecla. Son los de puro leer y también los que
## piden otro gato, mientras no haya roles repartidos.
##
## Los de compañero se cumplen solos cuando la pareja arma la torre o atiende al cliente,
## pero se dejan pasar leyendo mientras cada uno anda a su ritmo: al que llegó antes no se
## le puede dejar el tutorial trancado esperando a alguien que va cinco pasos más atrás, y
## jugando solo no hay con quién armar nada.
##
## Con los roles repartidos eso se acaba. Ahí los tres están en el mismo paso y cada uno
## sabe qué le toca, así que el paso se cierra haciéndolo y no leyéndolo.
func paso_de_lectura() -> bool:
	var actual: Dictionary = paso()
	if actual.is_empty():
		return false
	if actual["cierra"] == Cierre.SIGUIENTE:
		return true
	return actual["companero"] and _mi_rol == Rol.SOLO


## Si la E le pertenece a la tarjeta en este momento, y los muebles tienen que dejarla
## pasar.
##
## Parado al lado del mostrador, el puesto se quedaba con la E antes de que la tarjeta la
## viera, y el paso no avanzaba nunca. En los pasos de leer no hay nada que hacer en la
## panadería, así que la tecla es de la tarjeta y de nadie más.
func la_tecla_es_de_la_tarjeta() -> bool:
	return _corriendo and avanza_con_la_tecla()


## Si la tecla de adelantar sirve en este paso. Sirve en los mismos pasos en los que sale
## el botón: teniéndolo a la vista, la tecla tiene que hacer lo mismo.
##
## En los pasos que se cierran haciendo algo no sirve, porque ahí la E es la del juego, con
## la que se le pregunta al cliente y se le entrega. Si además adelantara, el gato que la
## aprieta en el mostrador se saltaría el paso en vez de atender. Esos pasos no se leen,
## así que quedan fuera solos. Al que juega sin compañero sí se le leen, y para él la E no
## tiene otro trabajo: la tarjeta se queda con ella y el gato no la recibe.
func avanza_con_la_tecla() -> bool:
	return paso_de_lectura()


## Pasa al siguiente paso. Solo tiene efecto en los pasos de leer: los demás se cierran
## haciendo lo que enseñan.
func siguiente() -> void:
	if not _corriendo or not paso_de_lectura():
		return
	# En la parte que se hace de a dos nadie se adelanta por su cuenta. Si el que lee
	# rápido pasara solo, terminaría leyendo instrucciones de un paso mientras el otro
	# todavía va en el anterior, y los dos se pierden: al de arriba le llegaría la orden
	# de marcar el rumbo cuando el de abajo ya está en el mostrador.
	if _es_de_a_dos() and not _roles.is_empty():
		if _ya_aprete:
			return
		_ya_aprete = true
		_pedir_seguir.rpc_id(1, _paso)
		return
	_avanzar()


## Si a este jugador le toca mirar mientras los otros dos arman la torre. Es el único que
## maneja una cámara, así que es el único al que se le muestra cómo.
func mirando() -> bool:
	return _corriendo and _mi_rol == Rol.MIRANDO


# Los pasos de la parte de a tres se cierran para los tres a la vez. Uno solo hace lo que
# el paso pide, y los demás no tienen cómo cumplirlo por su cuenta: el que marca el rumbo
# es el de arriba, el que camina es el de abajo. Dejando que cada máquina decida sola, el
# que no puede cumplirlo se queda atrás y la tarjeta se le queda pegada.
#
# Así que el primero que lo ve hecho avisa al servidor, y el servidor mueve a los tres.
func _cerrar_el_paso() -> void:
	if not _es_de_a_dos() or _roles.is_empty():
		_avanzar()
		return
	if _ya_avise_el_cierre:
		return
	_ya_avise_el_cierre = true
	_pedir_cerrar.rpc_id(1, _paso)


# Cuántas marcas lleva puestas el que guía. Es el de arriba, que es el único que marca, y
# su cuenta vale lo mismo en las tres máquinas. Sin torre armada manda la del propio gato,
# que es lo que pasa jugando solo.
func _marcas_del_guia() -> int:
	var guia: Player = _gato_con_rol(Rol.ARRIBA)
	if guia == null:
		guia = _jugador
	if guia == null:
		return 0
	return guia.marcas_puestas


## Si este jugador ya apretó seguir y está esperando a su compañero.
func esperando_al_companero() -> bool:
	return _ya_aprete and _es_de_a_dos() and not _roles.is_empty()


## Si hay más gatos en la partida. Sin compañeros no se puede armar la torre ni atender
## el mostrador, así que esos pasos se cuentan leídos.
func hay_companeros() -> bool:
	return _cuantos_jugadores() > 1


## Vota por saltarse el tutorial. Se corta para todos recién cuando votaron todos, para
## que a nadie le saquen de encima el tutorial que quería leer.
func votar_saltar() -> void:
	_pedir_salto.rpc_id(1)


## Si este jugador ya votó saltárselo. El panel lo usa para apagar el botón.
func ya_voto() -> bool:
	return multiplayer.get_unique_id() in _saltos


## Cuántos terminaron el tutorial y cuántos son en total. Es lo que ve en pantalla el que
## llegó al final antes que el resto.
func cuantos_listos() -> int:
	return _terminados.size()


func cuantos_son() -> int:
	return _cuantos_jugadores()


## Si este jugador ya llegó al final y está esperando a los demás.
func esperando_a_los_demas() -> bool:
	return _corriendo and _paso >= PASOS.size()


## El mueble que lleva el foco en este paso, si lo hay. Lo busca el foco para alumbrarlo.
func objetivo_actual() -> Node3D:
	# Desarmada la torre en un paso que la necesita, lo que hay que mirar deja de ser el
	# mueble del paso y pasa a ser el perchero, que es el único lugar donde se vuelve a
	# armar. Así la luz y la flecha los llevan de vuelta solas.
	if hay_que_volver_al_perchero():
		return _buscar(PERCHERO)
	var actual: Dictionary = paso()
	if actual.is_empty():
		return null
	return _buscar(actual["objetivo"])


## Si la pareja se desarmó en un paso que necesita la torre armada.
##
## La torre solo se arma al lado del perchero, porque el abrigo está ahí, y para cuando
## llegan al mostrador eso les queda lejos y no se ve. Sin avisarles, el de arriba le salta
## al lomo al otro donde está, no pasa nada, y no tienen cómo saber por qué.
func hay_que_volver_al_perchero() -> bool:
	if not _corriendo or _roles.is_empty():
		return false
	if _mi_rol != Rol.ABAJO and _mi_rol != Rol.ARRIBA:
		return false
	var actual: Dictionary = paso()
	if actual.is_empty() or not actual.get("torre", false):
		return false
	var abajo: Player = _gato_con_rol(Rol.ABAJO)
	return abajo != null and abajo.posicion_actual == Player.Posicion.LIBRE


## Si el tutorial deja tocar ese mueble ahora. Con el tutorial apagado deja todo, y
## corriendo deja solo el del paso, para que nadie se pierda apretando otra cosa.
func deja_tocar(mueble: Node3D) -> bool:
	if not _corriendo:
		return true
	if mueble == null:
		return false
	return mueble == objetivo_actual()


## Si el tutorial deja levantar cosas del suelo ahora.
##
## Con las manos ocupadas, solo en los pasos que mandan a tomar algo. El juego cambia lo
## que uno lleva por lo que agarra, así que en el paso del horno apuntar mal significaría
## soltar la masa para quedarse con un saco de harina.
func deja_levantar() -> bool:
	if not _corriendo:
		return true
	# Con las manos vacías se levanta siempre. Lo que se cayó al suelo tiene que poder
	# recogerse en el paso que sea: si no, el paso siguiente lo pide en la mano y no hay
	# cómo recuperarlo.
	if _jugador == null or _jugador.objeto_en_mano == null:
		return true
	var actual: Dictionary = paso()
	if actual.is_empty():
		return false
	match actual["cierra"]:
		Cierre.TOMAR_HARINA, Cierre.TOMAR_AGUA, Cierre.TOMAR_LA_MASA, \
		Cierre.SACAR_DEL_HORNO, Cierre.ENTREGAR:
			return true
	return false


# El gato de esta máquina, mientras siga en pie y dentro de la panadería. Se pregunta
# antes de mirarle la posición o las manos, porque un jugador que se va deja el nodo a
# medio sacar del árbol y ahí no tiene ni posición.
func _vivo_el_jugador() -> bool:
	return _jugador != null and is_instance_valid(_jugador) and _jugador.is_inside_tree()


func _process(_delta: float) -> void:
	if not _corriendo or not _vivo_el_jugador():
		return
	if _paso >= PASOS.size():
		return
	_avisar_si_llegue()
	_anotar_las_direcciones()
	var hecho: bool = _esta_hecho()
	# Mientras el pestillo esté puesto el paso no se cierra, y se saca recién cuando el
	# jugador suelta lo que venía apretando.
	if _falta_soltar:
		if not hecho:
			_falta_soltar = false
		return
	if hecho:
		_cerrar_el_paso()


# Se va anotando qué direcciones probaron, porque el paso de caminar se cierra con eso.
func _anotar_las_direcciones() -> void:
	for accion: StringName in DIRECCIONES:
		if Input.is_action_pressed(accion) and not accion in _direcciones_probadas:
			_direcciones_probadas.push_back(accion)


# Lo que hay que preparar al entrar a cada paso: de dónde se empieza a medir lo caminado,
# cuántas marcas había puestas y, llegando al mostrador, pedirle al servidor que mande al
# cliente del tutorial.
func _entrar_al_paso() -> void:
	paso_cambiado.emit(_paso, PASOS.size())
	if _paso >= PASOS.size():
		return
	_direcciones_probadas.clear()
	# Cada paso empieza sin haber avisado nada: el perchero se visita dos veces y la
	# segunda hay que volver a anunciarse.
	_ya_avise = false
	_ya_aprete = false
	_listos_para_seguir.clear()
	espera_cambiada.emit(0, _cuantos_jugadores())
	_marcas_al_empezar = _marcas_del_guia()
	_ya_avise_el_cierre = false
	_panes_al_empezar = Jornada.instance.panes_entregados() if Jornada.instance else 0
	# El que llega corriendo al paso de correr ya cumple la condición en el primer cuadro,
	# y la tarjeta se cerraría antes de que alcance a leerla. Con el pestillo puesto el
	# paso espera a que suelte y lo vuelva a hacer, que es lo que había que enseñar.
	_falta_soltar = _pide_soltar_primero(PASOS[_paso]["cierra"]) and _esta_hecho()
	# Pasada la parte de a dos cada uno vuelve a andar por su cuenta: se devuelven las
	# cámaras y el que miraba vuelve a mandar su gato.
	if not _es_de_a_dos() and not _roles.is_empty():
		_soltar_los_roles()
	if PASOS[_paso]["objetivo"] == MOSTRADOR and not _cliente_pedido:
		_cliente_pedido = true
		_pedir_el_cliente.rpc_id(1)


func _avanzar() -> void:
	_paso += 1
	if _paso >= PASOS.size():
		_dar_por_terminado()
		return
	_entrar_al_paso()


# Al llegar al final este jugador queda esperando a los demás. La panadería no abre hasta
# que estén todos, igual que el día siguiente no arranca hasta que aprietan seguir todos.
func _dar_por_terminado() -> void:
	paso_cambiado.emit(_paso, PASOS.size())
	_avisar_que_termine.rpc_id(1)


## Si el paso de ahora es de los que se hacen de a dos. Son los del perchero y los del
## mostrador: ahí los tres van en el mismo paso y cada uno con lo suyo.
func _es_de_a_dos() -> bool:
	var actual: Dictionary = paso()
	if actual.is_empty():
		return false
	return actual.get("junta", false)


# El que llega al perchero avisa una sola vez y se queda esperando. Los roles los reparte
# el servidor recién cuando llegaron todos, para que nadie empiece a armar la torre
# mientras el tercero viene llegando.
func _avisar_si_llegue() -> void:
	if _ya_avise or not _es_de_a_dos() or not _roles.is_empty():
		return
	if not _esta_en_el_perchero():
		return
	_ya_avise = true
	_avisar_que_llegue.rpc_id(1)


# Deja a todos sin rol y devuelve las cámaras. Se llama al salir de la parte de a dos, al
# empezar el tutorial y al cortarlo.
func _soltar_los_roles() -> void:
	_roles.clear()
	_mi_rol = Rol.SOLO
	# Se borra también quién había llegado, porque más adelante hay otro encuentro en el
	# mismo perchero. Sin borrarlo quedaría dado por cumplido antes de que caminen.
	_en_el_encuentro.clear()
	_acomodar_la_mirada()


# Pone a este jugador a mirar por la cámara del gato de arriba mientras le toca mirar, y
# se la devuelve cuando se le acaba el turno de mirar.
#
# Quedarse quieto usa la misma marca que la tienda y el árbol, que es la que el gato ya
# mira para no moverse, así que no hay una segunda forma de dejar a alguien plantado.
func _acomodar_la_mirada() -> void:
	var toca_mirar: bool = _mi_rol == Rol.MIRANDO
	if _vivo_el_jugador() and _jugador.input_synchronizer:
		_jugador.input_synchronizer.interfaz_abierta = toca_mirar
	if not toca_mirar:
		_mirando_a = null
		if _camara:
			_camara.soltar()
		if _vivo_el_jugador() and _jugador.camera_3d:
			_jugador.camera_3d.current = true
		return
	_mirando_a = _gato_con_rol(Rol.ARRIBA)
	var carga: Player = _gato_con_rol(Rol.ABAJO)
	# Mirando desde fuera se ve la torre entera, que es lo que el paso enseña. Por los ojos
	# del de arriba no se ve ni quién carga a quién.
	if _mirando_a and carga:
		_camara_de_miron().mirar(carga, _mirando_a)
		return
	if _mirando_a and _mirando_a.camera_3d:
		_mirando_a.camera_3d.current = true


# La cámara del que mira, armada la primera vez que hace falta. Cuelga de la panadería y no
# del gato, porque no es de nadie: se queda atrás de los dos que arman la torre.
func _camara_de_miron() -> CamaraDeMiron:
	if _camara and is_instance_valid(_camara) and _camara.is_inside_tree():
		return _camara
	_camara = ESCENA_DE_LA_CAMARA.instantiate() as CamaraDeMiron
	var panaderia: Node = get_tree().current_scene
	if panaderia:
		panaderia.add_child(_camara)
	return _camara


# El gato al que le tocó ese rol, o null si ese rol no se repartió o su dueño ya no está.
func _gato_con_rol(rol: Rol) -> Player:
	for id: int in _roles:
		if _roles[id] != rol:
			continue
		for nodo: Node in get_tree().get_nodes_in_group(&"players"):
			var gato: Player = nodo as Player
			if gato and gato.get_multiplayer_authority() == id:
				return gato
	return null


# Si la torre llegó hasta alguna de las marcas que puso su guía. Se mide contra el gato de
# abajo, que es el que camina, y solo contra los pines del de arriba, que son los únicos
# que el de abajo ve.
func _la_torre_llego_a_una_marca() -> bool:
	var abajo: Player = _gato_con_rol(Rol.ABAJO)
	var arriba: Player = _gato_con_rol(Rol.ARRIBA)
	if abajo == null or arriba == null:
		return false
	var guia: int = arriba.get_multiplayer_authority()
	for nodo: Node in get_tree().get_nodes_in_group(&"pines"):
		var pin: PinRumbo = nodo as PinRumbo
		if pin == null or pin.de_quien != guia:
			continue
		if abajo.global_position.distance_to(pin.global_position) <= METROS_PARA_LLEGAR_A_LA_MARCA:
			return true
	return false


## Si este paso se cierra con algo que el jugador mantiene apretado, y no con algo que
## queda hecho en el mundo. Esos son los que pueden venir cumplidos desde el paso anterior.
##
## Los demás no lo necesitan: caminar se mide desde donde arrancó el paso, las marcas se
## cuentan contra las que había, y lo que pasa en la panadería no se deshace solo.
func _pide_soltar_primero(cierra: Cierre) -> bool:
	match cierra:
		Cierre.CORRER, Cierre.SALTAR, Cierre.EMOTEAR:
			return true
	return false


# Si el paso en el que va ya se cumplió. Un paso que pide otro gato, jugando solo, nunca
# se cumple haciendo: se pasa con la tecla, igual que los de leer.
func _esta_hecho() -> bool:
	var actual: Dictionary = PASOS[_paso]
	if actual["cierra"] == Cierre.SIGUIENTE:
		return false
	match actual["cierra"]:
		Cierre.CAMINAR:
			return _direcciones_probadas.size() >= DIRECCIONES.size()
		Cierre.CORRER:
			return _jugador.input_synchronizer != null \
					and _jugador.input_synchronizer.correr and _jugador.esta_caminando
		Cierre.SALTAR:
			return not _jugador.is_on_floor()
		Cierre.TOMAR_HARINA:
			return _trae_en_la_mano("harina")
		Cierre.TOMAR_AGUA:
			return _trae_en_la_mano("agua")
		Cierre.DEJAR_UNO_EN_LA_MESA:
			return _cuantos_hay_en_la_mesa() >= 1
		Cierre.DEJAR_DOS_EN_LA_MESA:
			return _cuantos_hay_en_la_mesa() >= 2
		Cierre.AMASAR:
			return _hay_masa_en_la_mesa()
		Cierre.TOMAR_LA_MASA:
			return _trae_en_la_mano("amasado_crudo")
		Cierre.METER_AL_HORNO:
			return _hay_algo_en_el_horno()
		Cierre.SACAR_DEL_HORNO:
			return _trae_en_la_mano(String(PAN_DEL_TUTORIAL))
		Cierre.ABRIR_TIENDA:
			return _tienda_abierta()
		Cierre.CERRAR_TIENDA:
			return not _tienda_abierta()
		Cierre.ABRIR_ARBOL:
			return _arbol_abierto()
		Cierre.CERRAR_ARBOL:
			return not _arbol_abierto()
		Cierre.SUBIRSE:
			return _hay_una_torre()
		Cierre.MARCAR_RUMBO:
			return _marcas_del_guia() > _marcas_al_empezar
		Cierre.TODOS_EN_EL_PERCHERO:
			return not _roles.is_empty()
		Cierre.LLEGAR_A_LA_MARCA:
			return _la_torre_llego_a_una_marca()
		Cierre.PREGUNTAR_EL_PEDIDO:
			return _hay_pedido_revelado()
		Cierre.ENTREGAR:
			# Cierra con la entrega misma, que es la que cuenta la panadería, y no solo
			# con que el mostrador quede vacío: así el paso no depende de cuándo el
			# cliente termine de irse. Si el cliente se va sin que le entreguen, el paso
			# igual se cierra, porque ya no hay a quién entregarle.
			return _panes_al_empezar != Jornada.instance.panes_entregados() \
					or not _hay_cliente_esperando()
		Cierre.EMOTEAR:
			return _jugador.is_emoteando
	return false


# Si hay una torre armada en la panadería. Se mira el mundo y no el propio gato porque
# armarla es cosa de a dos y en la torre solo caben dos: el de abajo no queda ARRIBA_DE y
# un tercero no queda en ninguna parte. Visto así el paso se cumple para los tres cuando
# la pareja la arma, que es lo que había que aprender.
func _hay_una_torre() -> bool:
	for nodo: Node in get_tree().get_nodes_in_group(&"players"):
		var gato: Player = nodo as Player
		if gato and gato.posicion_actual == Player.Posicion.ARRIBA_DE:
			return true
	return false


func _trae_en_la_mano(nombre: String) -> bool:
	if _jugador.objeto_en_mano == null:
		return false
	return _jugador.objeto_en_mano.nombre_ingrediente == nombre


func _cuantos_hay_en_la_mesa() -> int:
	var mesa: MesaCocina = _buscar(MESA) as MesaCocina
	if mesa == null:
		return 0
	return mesa.ingredientes.size()


func _hay_masa_en_la_mesa() -> bool:
	var mesa: MesaCocina = _buscar(MESA) as MesaCocina
	return mesa != null and mesa.ingrediente_listo != null


func _hay_algo_en_el_horno() -> bool:
	var horno: Horno = _buscar(HORNO) as Horno
	return horno != null and horno.ingrediente != null


## Si hay abierto alguno de los paneles que tapan la pantalla. La tarjeta se achica
## mientras tanto, porque si no cae justo encima de lo que el paso manda a mirar.
func hay_un_panel_abierto() -> bool:
	return _tienda_abierta() or _arbol_abierto()


func _tienda_abierta() -> bool:
	return _panel_visible(&"Tienda")


func _arbol_abierto() -> bool:
	return _panel_visible(&"PanelArbol")


# Los paneles que tapan la pantalla cuelgan del gato de esta máquina, así que se buscan
# ahí y no en la escena entera: con dos gatos en pantalla el de al lado trae los suyos
# escondidos y daría lo mismo cuál se encontrara primero. Se guardan por lo mismo que los
# muebles, porque esto se pregunta cuadro a cuadro.
func _panel_visible(nombre: StringName) -> bool:
	if not _vivo_el_jugador():
		return false
	var panel: CanvasItem = _paneles.get(nombre) as CanvasItem
	if panel == null or not is_instance_valid(panel):
		panel = _jugador.find_child(String(nombre), true, false) as CanvasItem
		if panel == null:
			return false
		_paneles[nombre] = panel
	return panel.visible


func _esta_en_el_perchero() -> bool:
	var perchero: Perchero = _buscar(PERCHERO) as Perchero
	if perchero == null:
		return false
	return perchero.tiene_cerca(_jugador.global_position)


func _hay_pedido_revelado() -> bool:
	for puesto: PuestoCliente in _puestos():
		if puesto.ocupado and puesto.pedido_revelado:
			return true
	return false


func _hay_cliente_esperando() -> bool:
	for puesto: PuestoCliente in _puestos():
		if puesto.ocupado:
			return true
	return false


func _puestos() -> Array[PuestoCliente]:
	for puesto: PuestoCliente in _puestos_guardados:
		if not is_instance_valid(puesto):
			_puestos_guardados.clear()
			break
	if not _puestos_guardados.is_empty():
		return _puestos_guardados
	for nodo: Node in _todos_de_clase("PuestoCliente"):
		var puesto: PuestoCliente = nodo as PuestoCliente
		if puesto:
			_puestos_guardados.push_back(puesto)
	return _puestos_guardados


# Busca el mueble que lleva el foco. Los estantes se distinguen por lo que reparten,
# porque los cuatro son el mismo mueble con distinto contenido.
func _buscar(llave: StringName) -> Node3D:
	if llave == SIN_OBJETIVO:
		return null
	# El mostrador que toca cambia solo, porque el cliente llega y se va, así que ese no
	# se guarda. Los demás muebles se quedan donde están toda la partida.
	if llave == MOSTRADOR:
		return _mostrador_con_cliente()
	var guardado: Node3D = _muebles.get(llave) as Node3D
	if guardado != null and is_instance_valid(guardado):
		return guardado
	var encontrado: Node3D = _encontrar(llave)
	if encontrado != null:
		_muebles[llave] = encontrado
	return encontrado


func _encontrar(llave: StringName) -> Node3D:
	match llave:
		ESTANTE_HARINA:
			return _estante_de("harina")
		ESTANTE_AGUA:
			return _estante_de("agua")
		ESTANTE_LEVADURA:
			return _estante_de("levadura")
		ESTANTE_MANTEQUILLA:
			return _estante_de("mantequilla")
		MESA:
			return _primero_de_clase("MesaCocina") as Node3D
		HORNO:
			return _primero_de_clase("Horno") as Node3D
		PERCHERO:
			return _primero_de_clase("Perchero") as Node3D
	return null


func _estante_de(ingrediente: String) -> Estante:
	for nodo: Node in _todos_de_clase("Estante"):
		var estante: Estante = nodo as Estante
		if estante == null or estante.tipo_de_ingrediente == null:
			continue
		if estante.tipo_de_ingrediente.resource_path.get_file().get_basename() == ingrediente:
			return estante
	return null


# Los muebles se buscan por su clase y no por su nombre en la escena, para que moverlos
# o renombrarlos no deje el tutorial apuntando al vacío.
func _todos_de_clase(clase: String) -> Array[Node]:
	var desde: Node = get_tree().current_scene
	if desde == null:
		desde = get_tree().root
	return desde.find_children("*", clase, true, false)


func _primero_de_clase(clase: String) -> Node:
	var nodos: Array[Node] = _todos_de_clase(clase)
	if nodos.is_empty():
		return null
	return nodos[0]


# El mostrador que lleva el foco es el que tiene al cliente esperando. Sin nadie esperando
# se alumbra el primero, para que el jugador sepa igual hacia dónde mirar.
func _mostrador_con_cliente() -> Node3D:
	var puestos: Array[PuestoCliente] = _puestos()
	for puesto: PuestoCliente in puestos:
		if puesto.ocupado:
			return puesto
	if puestos.is_empty():
		return null
	return puestos[0]


# Cuántos gatos hay en la partida. Una escena de prueba corrida sola no trae lista de
# jugadores, y ahí el tutorial lo hace uno solo.
func _cuantos_jugadores() -> int:
	if Game.instance == null or Game.instance.players.is_empty():
		return 1
	return Game.instance.players.size()


func _al_irse_un_jugador(id: int) -> void:
	if not multiplayer.is_server():
		return
	_saltos.erase(id)
	_terminados.erase(id)
	_en_el_encuentro.erase(id)
	_listos_para_seguir.erase(id)
	_fijar_votos.rpc(_saltos.size())
	_fijar_listos.rpc(_terminados.size())
	_fijar_encuentro.rpc(_en_el_encuentro.size())
	_fijar_espera.rpc(_listos_para_seguir.size())
	# El que se fue podía ser el que faltaba para pasar de paso, y los que quedan no tienen
	# por qué quedarse trancados leyendo lo mismo.
	if not _listos_para_seguir.is_empty() and _listos_para_seguir.size() >= _cuantos_jugadores():
		_seguir_todos.rpc(_paso)
	# Si el que se fue tenía un rol, la torre ya no se puede armar como estaba pedido. Se
	# sueltan los roles en todas las máquinas para que el paso vuelva a poder leerse y
	# nadie quede esperando a un gato que no existe.
	if _roles.has(id):
		_repartir_los_roles.rpc({})
	# El que se fue puede haber sido el último que faltaba, y los que quedan no tienen por
	# qué quedarse esperando a alguien que ya no está.
	_revisar_si_estan_todos()


@rpc("any_peer", "call_local", "reliable")
func _pedir_salto() -> void:
	if not multiplayer.is_server():
		return
	var quien: int = _quien_pregunta()
	if quien in _saltos:
		return
	_saltos.push_back(quien)
	_fijar_votos.rpc(_saltos.size())
	if _saltos.size() < _cuantos_jugadores():
		return
	_cortar.rpc()


@rpc("any_peer", "call_local", "reliable")
func _avisar_que_termine() -> void:
	if not multiplayer.is_server():
		return
	var quien: int = _quien_pregunta()
	if quien in _terminados:
		return
	_terminados.push_back(quien)
	_fijar_listos.rpc(_terminados.size())
	_revisar_si_estan_todos()


func _revisar_si_estan_todos() -> void:
	if not multiplayer.is_server():
		return
	if not _corriendo:
		return
	if _terminados.size() < _cuantos_jugadores():
		return
	_cortar.rpc()


# El cliente del tutorial lo manda el servidor al mostrador libre que haya, con el pan que
# el jugador acaba de aprender a hacer. Mientras la panadería no abra no se le acaba la
# paciencia, así que puede esperar lo que el jugador tarde en llegar.
#
# Es uno solo en todo el tutorial, y es el mismo al que después se le entrega el pan. Los
# tres jugadores lo piden por separado, así que el servidor atiende el primer pedido y
# deja pasar los demás.
@rpc("any_peer", "call_local", "reliable")
func _pedir_el_cliente() -> void:
	if not multiplayer.is_server():
		return
	if _cliente_puesto:
		return
	var libres: Array[PuestoCliente] = []
	for puesto: PuestoCliente in _puestos():
		if not puesto.ocupado:
			libres.push_back(puesto)
	if libres.is_empty():
		return
	var elegido: PuestoCliente = libres.pick_random()
	var cara: int = elegido.cara_al_azar(PuestoCliente.caras_en_uso(_puestos()))
	_cliente_puesto = true
	elegido.configurar_pedido_rpc.rpc(true, String(PAN_DEL_TUTORIAL), false, cara)


# El punto de encuentro del perchero. Los roles se reparten una sola vez, cuando ya
# llegaron todos, y el sorteo lo hace el servidor para que las tres máquinas muestren el
# mismo reparto.
@rpc("any_peer", "call_local", "reliable")
func _avisar_que_llegue() -> void:
	if not multiplayer.is_server():
		return
	var quien: int = _quien_pregunta()
	if quien in _en_el_encuentro:
		return
	_en_el_encuentro.push_back(quien)
	_fijar_encuentro.rpc(_en_el_encuentro.size())
	if _en_el_encuentro.size() < _cuantos_jugadores():
		return
	_repartir_los_roles.rpc(_sortear_los_roles())


# Abajo, arriba y los que miran. La primera vez se sortea, para que no le toque cargar
# siempre al mismo, y jugando solo no hay nada que repartir.
#
# La segunda torre se arma al revés de la primera: el que cargó va arriba y el que fue
# arriba carga. Así los dos hacen las dos cosas, que son distintas, y el paso de entregar
# no se lo lleva el mismo que ya atendió al cliente.
func _sortear_los_roles() -> Dictionary:
	var reparto: Dictionary = _dar_vuelta_el_reparto()
	if reparto.is_empty():
		reparto = _repartir_desde_cero()
	_reparto_anterior = reparto
	return reparto


# El reparto de la vez pasada, con abajo y arriba cambiados. Devuelve vacío si no hay con
# qué, o si los que llegaron no son los mismos que la vez pasada, y ahí se sortea de nuevo.
func _dar_vuelta_el_reparto() -> Dictionary:
	if _reparto_anterior.size() != _en_el_encuentro.size():
		return {}
	var reparto: Dictionary = {}
	for id: int in _en_el_encuentro:
		if not _reparto_anterior.has(id):
			return {}
		var antes: Rol = _reparto_anterior[id]
		if antes == Rol.ABAJO:
			reparto[id] = Rol.ARRIBA
		elif antes == Rol.ARRIBA:
			reparto[id] = Rol.ABAJO
		else:
			reparto[id] = antes
	return reparto


func _repartir_desde_cero() -> Dictionary:
	var ids: Array[int] = _en_el_encuentro.duplicate()
	ids.shuffle()
	var reparto: Dictionary = {}
	for i: int in ids.size():
		if ids.size() < 2:
			reparto[ids[i]] = Rol.SOLO
		elif i == 0:
			reparto[ids[i]] = Rol.ABAJO
		elif i == 1:
			reparto[ids[i]] = Rol.ARRIBA
		else:
			reparto[ids[i]] = Rol.MIRANDO
	return reparto


@rpc("authority", "call_local", "reliable")
func _fijar_encuentro(cuantos: int) -> void:
	encuentro_cambiado.emit(cuantos, _cuantos_jugadores())


# El que apretó seguir se anota, y cuando están todos el servidor los manda a los dos al
# mismo paso. Se manda el paso de destino y no un simple avisa que siga, porque si alguno
# venía corrido lo que hace falta es volver a juntarlos, no empujarlo uno más.
@rpc("any_peer", "call_local", "reliable")
func _pedir_seguir(en_que_paso: int) -> void:
	if not multiplayer.is_server():
		return
	if en_que_paso != _paso:
		return
	var quien: int = _quien_pregunta()
	if quien in _listos_para_seguir:
		return
	_listos_para_seguir.push_back(quien)
	_fijar_espera.rpc(_listos_para_seguir.size())
	if _listos_para_seguir.size() < _cuantos_jugadores():
		return
	_seguir_todos.rpc(_paso)


@rpc("authority", "call_local", "reliable")
func _fijar_espera(listos: int) -> void:
	espera_cambiada.emit(listos, _cuantos_jugadores())


@rpc("authority", "call_local", "reliable")
func _seguir_todos(desde: int) -> void:
	_paso = desde
	_avanzar()


# El primero que cumple un paso de a tres avisa acá, y el servidor mueve a los tres. Si el
# que avisa venía atrasado, no se mueve a nadie: se lo pone al día a él solo, que si no se
# saltaría el paso en el que están los demás.
@rpc("any_peer", "call_local", "reliable")
func _pedir_cerrar(en_que_paso: int) -> void:
	if not multiplayer.is_server():
		return
	if en_que_paso < _paso:
		_ponerse_en.rpc_id(_quien_pregunta(), _paso)
		return
	_seguir_todos.rpc(en_que_paso)


# Deja a un jugador en el paso en el que van los demás. Es el remiendo para el que se
# quedó atrás, que si no se queda mirando una tarjeta que ya nadie puede cerrar.
@rpc("authority", "call_local", "reliable")
func _ponerse_en(cual: int) -> void:
	if cual == _paso or cual >= PASOS.size():
		return
	_paso = cual
	_entrar_al_paso()


@rpc("authority", "call_local", "reliable")
func _repartir_los_roles(reparto: Dictionary) -> void:
	_roles = reparto
	_mi_rol = _roles.get(multiplayer.get_unique_id(), Rol.SOLO)
	_acomodar_la_mirada()
	# El panel vuelve a preguntar el texto, que con los roles repartidos ya no es el mismo
	# para los tres.
	paso_cambiado.emit(_paso, PASOS.size())


@rpc("authority", "call_local", "reliable")
func _fijar_votos(cuantos: int) -> void:
	votos_cambiados.emit(cuantos, _cuantos_jugadores())


@rpc("authority", "call_local", "reliable")
func _fijar_listos(cuantos: int) -> void:
	listos_cambiados.emit(cuantos, _cuantos_jugadores())


@rpc("authority", "call_local", "reliable")
func _cortar() -> void:
	if not _corriendo:
		return
	_corriendo = false
	set_process(false)
	# Saltarse el tutorial no puede dejar a nadie mirando por la cámara de otro ni sin
	# poder moverse, así que los roles se sueltan pase lo que pase.
	_soltar_los_roles()
	# Y la cámara del que miraba se saca de la panadería: terminado el tutorial no vuelve a
	# hacer falta y no tiene por qué quedarse colgando de la escena.
	if _camara and is_instance_valid(_camara):
		_camara.queue_free()
	_camara = null
	terminado.emit()


func _quien_pregunta() -> int:
	var quien: int = multiplayer.get_remote_sender_id()
	if quien == 0:
		quien = 1
	return quien
