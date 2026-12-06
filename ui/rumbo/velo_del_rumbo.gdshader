shader_type canvas_item;

// Lo que le tapa la vista al gato que va abajo.
//
// El velo cubre la pantalla entera y no abre agujeros a la escena. Donde el de arriba dejó
// un pin se abre una ventana, y dentro de ella se dibuja el contorno de lo que hay. El de
// abajo no llega a ver la cocina: le adivina la forma, que es la gracia.
//
// Va oscuro porque va tapado por el abrigo del que lleva encima, y va plano a propósito. La
// primera versión tenía resplandores y degradados y quedaba de juego de terror: linterna en
// el pasillo. Lo que lo saca de ahí es que no brille nada, que el trazo sea de un grosor
// parejo y que el color de la línea sea una crema amarillenta y no un amarillo de alerta.
//
// El contorno sale de mirar la imagen que ya está dibujada y marcar los puntos donde el
// brillo cambia de golpe, que es justo donde termina un mueble y empieza el piso. Así no
// hay que tocar ninguna malla de la escena ni montar una segunda cámara: todo pasa en la
// pantalla de quien va abajo, y por eso nadie más lo ve.
//
// La imagen que llega acá viene sin texturas: el script del velo le pide a la ventana que
// mientras esté puesto dibuje la cocina con la luz nada más. Eso importa para el contorno,
// porque la trama del pasto y las etiquetas de los frascos cambian de brillo tanto como el
// canto de un mueble, y el detector las marcaba igual. Con la cocina plana solo quedan las
// siluetas, que es lo que el de abajo necesita para esquivar.
//
// Se tapa en vez de apagar luces porque en Godot las luces son de la escena entera, no de
// una cámara: no se le puede apagar el sol a un solo jugador sin dejar a oscuras al resto.

// La cocina ya dibujada, tal como va quedando debajo del velo. El BackBufferCopy que
// cuelga de esta misma escena es el que la deja lista antes de que el velo se pinte.
uniform sampler2D pantalla : hint_screen_texture, repeat_disable, filter_linear;

// Cuántas ventanas hay ahora mismo. Las que sobran del arreglo no se miran.
uniform int cuantos : hint_range(0, 4) = 0;
// Centro de cada ventana en coordenadas de pantalla, de 0 a 1.
uniform vec2 centros[4];
// Radio de cada una, medido en alturas de pantalla.
uniform float radios[4];
// Cuánta vida le queda a su pin, para que la ventana se cierre con él y no de golpe.
uniform float fuerzas[4];

// El velo va oscuro porque el de abajo está tapado por el abrigo del otro, no mirando una
// hoja de papel. Dentro de la ventana la penumbra se aclara apenas, lo justo para que se
// note dónde termina, y encima van las líneas en crema amarillenta. Todo plano: ni un
// degradado ni un resplandor, que es lo que hacía que se viera de terror.
uniform vec4 color_del_velo : source_color = vec4(0.118, 0.078, 0.063, 1.0);
uniform vec4 color_de_la_ventana : source_color = vec4(0.169, 0.114, 0.082, 1.0);
uniform vec4 color_del_trazo : source_color = vec4(0.969, 0.906, 0.722, 1.0);
uniform vec4 color_del_aro : source_color = vec4(0.941, 0.843, 0.604, 1.0);

// El aro va por fuera de la ventana y es fino a propósito: solo marca dónde termina lo que
// se alcanza a ver. Va en alturas de pantalla, como los radios.
uniform float grosor_del_aro : hint_range(0.0, 0.1) = 0.008;
// Cuánto se difumina cada canto. Va en alturas de pantalla y no en fracción del radio, para
// que una ventana grande tenga el filo igual de limpio que una chica.
uniform float suavidad : hint_range(0.0, 0.05) = 0.003;
// Ancho dividido por alto, para que las ventanas salgan redondas y no ovaladas.
uniform float proporcion = 1.7778;

// Cuántos píxeles separan las muestras del detector de contornos. Antes había que abrirlas
// para que la trama de las texturas dejara de contar como canto, y el trazo salía grueso y
// perdía los detalles finos. Ahora que la cocina llega plana no hace falta: con las muestras
// pegadas la línea sale fina y limpia. Queda en dos y no en uno porque con una sola el trazo
// resulta demasiado delgado para leerse a través de una ventana chica.
uniform float paso_del_trazo : hint_range(1.0, 6.0) = 2.0;
// Desde qué salto de brillo se da por bueno un contorno. Por debajo de una décima la sombra
// del piso se rellena y queda una mancha, y pasando de tres se empiezan a cortar las líneas
// largas, como la esquina de la pared. El ancho va casi en cero porque el trazo tiene que
// ser plano: o hay línea o no la hay. Con un degradado largo las líneas se desvanecen por
// los bordes y vuelve el aire de humo.
uniform float umbral_del_trazo : hint_range(0.0, 1.0) = 0.18;
uniform float ancho_del_trazo : hint_range(0.01, 1.0) = 0.06;


float brillo(vec2 donde) {
	vec3 color = texture(pantalla, donde).rgb;
	return dot(color, vec3(0.299, 0.587, 0.114));
}

// Sobel: compara el brillo de los ocho vecinos para saber cuánto cambia la imagen en este
// punto. Donde cambia mucho hay un canto.
float canto(vec2 donde, vec2 paso) {
	float arriba_izq = brillo(donde + vec2(-paso.x, -paso.y));
	float arriba = brillo(donde + vec2(0.0, -paso.y));
	float arriba_der = brillo(donde + vec2(paso.x, -paso.y));
	float izq = brillo(donde + vec2(-paso.x, 0.0));
	float der = brillo(donde + vec2(paso.x, 0.0));
	float abajo_izq = brillo(donde + vec2(-paso.x, paso.y));
	float abajo = brillo(donde + vec2(0.0, paso.y));
	float abajo_der = brillo(donde + vec2(paso.x, paso.y));
	float horizontal = (arriba_izq + 2.0 * izq + abajo_izq) - (arriba_der + 2.0 * der + abajo_der);
	float vertical = (arriba_izq + 2.0 * arriba + arriba_der) - (abajo_izq + 2.0 * abajo + abajo_der);
	return sqrt(horizontal * horizontal + vertical * vertical);
}

// Un anillo entre dos distancias, con los dos cantos difuminados por igual.
float banda(float distancia, float desde, float hasta) {
	return smoothstep(desde - suavidad, desde, distancia)
			* (1.0 - smoothstep(hasta - suavidad, hasta, distancia));
}

void fragment() {
	float ventana = 0.0;
	float aro = 0.0;
	for (int i = 0; i < 4; i++) {
		if (i >= cuantos) {
			break;
		}
		vec2 hacia = UV - centros[i];
		hacia.x *= proporcion;
		float distancia = length(hacia);
		float radio = max(radios[i], 0.0001);
		ventana = max(ventana, (1.0 - smoothstep(radio - suavidad, radio, distancia)) * fuerzas[i]);
		aro = max(aro, banda(distancia, radio, radio + grosor_del_aro) * fuerzas[i]);
	}

	vec3 color = color_del_velo.rgb;
	color = mix(color, color_de_la_ventana.rgb, ventana);
	// Fuera de las ventanas no se saca ni una muestra. El detector cuesta ocho lecturas de
	// la imagen por píxel, y la pantalla es casi toda velo.
	if (ventana > 0.004) {
		float fuerza = canto(SCREEN_UV, SCREEN_PIXEL_SIZE * paso_del_trazo);
		float trazo = smoothstep(umbral_del_trazo, umbral_del_trazo + ancho_del_trazo, fuerza);
		color = mix(color, color_del_trazo.rgb, trazo * ventana);
	}
	color = mix(color, color_del_aro.rgb, aro);
	COLOR = vec4(color, color_del_velo.a);
}
