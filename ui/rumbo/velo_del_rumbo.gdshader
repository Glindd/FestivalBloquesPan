shader_type canvas_item;

// Lo que le tapa la vista al gato que va abajo.
//
// La pantalla queda negra entera: el velo no abre agujeros a la escena. Donde el de
// arriba dejó un pin se dibuja, en amarillo y solo dentro de un radio chico, el contorno
// de lo que hay ahí. El de abajo alcanza a intuir la forma de la cocina sin llegar a
// verla, que es la gracia.
//
// El contorno sale de mirar la imagen que ya está dibujada y marcar los puntos donde el
// brillo cambia de golpe, que es justo donde termina un mueble y empieza el piso. Así no
// hay que tocar ninguna malla de la escena ni montar una segunda cámara: todo pasa en la
// pantalla de quien va abajo, y por eso nadie más lo ve.
//
// Se tapa en vez de apagar luces porque en Godot las luces son de la escena entera, no de
// una cámara: no se le puede apagar el sol a un solo jugador sin dejar a oscuras al resto.

// La cocina ya dibujada, tal como va quedando debajo del velo. El BackBufferCopy que
// cuelga de esta misma escena es el que la deja lista antes de que el velo se pinte.
uniform sampler2D pantalla : hint_screen_texture, repeat_disable, filter_linear;

// Cuántos círculos hay ahora mismo. Los que sobran del arreglo no se miran.
uniform int cuantos : hint_range(0, 4) = 0;
// Centro de cada círculo en coordenadas de pantalla, de 0 a 1.
uniform vec2 centros[4];
// Radio de cada uno, medido en alturas de pantalla.
uniform float radios[4];
// Cuánta vida le queda a su pin, para que el círculo se apague con él y no de golpe.
uniform float fuerzas[4];

uniform vec4 color_del_velo : source_color = vec4(0.015, 0.012, 0.02, 1.0);
uniform vec4 color_del_borde : source_color = vec4(1.0, 0.82, 0.3, 1.0);
uniform float grosor_del_borde : hint_range(0.0, 0.1) = 0.012;
// Qué parte del radio se va en el degradado del borde hacia adentro.
uniform float suavidad : hint_range(0.0, 1.0) = 0.38;
// Ancho dividido por alto, para que los círculos salgan redondos y no ovalados.
uniform float proporcion = 1.7778;

// Cuántos píxeles separan las muestras del detector de contornos. Más separación engorda
// el trazo y se come el ruido de las texturas, a cambio de perder los detalles finos.
uniform float paso_del_trazo : hint_range(1.0, 6.0) = 2.0;
// Desde qué salto de brillo se da por bueno un contorno, y cuánto tarda en llegar a pleno.
// Subir el umbral deja solo las siluetas grandes, bajarlo llega a dibujar hasta la trama
// del pasto.
uniform float umbral_del_trazo : hint_range(0.0, 1.0) = 0.18;
uniform float ancho_del_trazo : hint_range(0.01, 1.0) = 0.18;
// Un rescoldo dentro del círculo, para que igual se note cuando el pin quedó apuntando a
// una pared lisa donde no hay ningún contorno que dibujar.
uniform float rescoldo : hint_range(0.0, 0.5) = 0.06;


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

void fragment() {
	float alumbrado = 0.0;
	float anillo = 0.0;
	for (int i = 0; i < 4; i++) {
		if (i >= cuantos) {
			break;
		}
		vec2 hacia = UV - centros[i];
		hacia.x *= proporcion;
		float distancia = length(hacia);
		float radio = max(radios[i], 0.0001);
		float dentro = 1.0 - smoothstep(radio * (1.0 - suavidad), radio, distancia);
		alumbrado = max(alumbrado, dentro * fuerzas[i]);
		float orilla = 1.0 - smoothstep(0.0, grosor_del_borde, abs(distancia - radio));
		anillo = max(anillo, orilla * fuerzas[i]);
	}

	vec3 color = color_del_velo.rgb;
	// Fuera de los círculos no se saca ni una muestra. El detector cuesta ocho lecturas de
	// la imagen por píxel, y la pantalla es casi toda velo.
	if (alumbrado > 0.004) {
		float fuerza = canto(SCREEN_UV, SCREEN_PIXEL_SIZE * paso_del_trazo);
		float trazo = smoothstep(umbral_del_trazo, umbral_del_trazo + ancho_del_trazo, fuerza);
		color = mix(color, color_del_borde.rgb, clamp((trazo + rescoldo) * alumbrado, 0.0, 1.0));
	}
	color = mix(color, color_del_borde.rgb, anillo * 0.9);
	COLOR = vec4(color, color_del_velo.a);
}
