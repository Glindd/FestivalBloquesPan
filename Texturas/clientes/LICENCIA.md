# Fotos de los clientes

Los clientes de la panadería se muestran con la foto de una persona entera recortada contra
fondo transparente, en vez de la figura de colores que traían antes. Cada cliente que llega
saca una al azar de esta carpeta.

Llegaron treinta y dos fotos y quedaron veintiséis. Dos venían cortadas a media pierna, y
una foto así se estira igual hasta el alto de un cliente y queda gigante y hundida en el
piso. Las otras cuatro tenían un hueco de fondo encerrado entre el brazo y el cuerpo, con
sombra encima: ese hueco no se despega del todo y deja una mancha blanca sobre la ropa.

Las fotos las entregó el equipo. No se pudo establecer bajo qué licencia está cada una: lo
único que se sabe de su origen es lo que dice el nombre del archivo con que llegaron, y por
eso la tabla dice "según el nombre" y no afirma más que eso. Varias vienen de las vistas
previas que los bancos de imágenes dejan descargar sin pagar, y esas previas suelen traer
impresa la marca de agua del banco. Antes de publicar el juego fuera del ramo hay que
revisar cada foto y reemplazar las que no se puedan usar.

Las que vienen de Dreamstime traen la marca de agua cruzada sobre el cuerpo. Al tamaño que
el cliente se ve en el juego no se alcanza a leer, pero está ahí.

Preparación de cada archivo:

- El fondo blanco se despegó inundando desde el borde de la imagen y quedó transparente.
- Se sacó un píxel de contorno, porque el jpg deja un halo claro pegado a la silueta.
- Se recortó al calce de la figura y se llevó a 192 píxeles de alto, que es el tamaño al que
  todas quedan parejas en pantalla.

El alto en metros se fija en `objetos/NPC/npc.gd`, no en el archivo: todas se escalan al
alto de un cliente de pie, venga del tamaño que venga.

Para agregar o sacar fotos no basta con dejar el archivo en esta carpeta: la lista que el
cliente sortea está en la propiedad `caras` de `objetos/NPC/NPC.tscn`, y ahí hay que
agregarlo también.

| Archivo        | Procedencia según el nombre            | Nombre original |
| -------------- | -------------------------------------- | -------------------- |
| cliente_01.png | Adobe Stock (vista previa)             | 360_F_278199435_cyzionsKErFoCJsgIPcDjCJDxNe8UmAx.jpg |
| cliente_02.png | Llegó por WhatsApp, sin origen         | WhatsApp Image 2026-12-07 at 01.11.45.jpeg |
| cliente_03.png | Llegó por WhatsApp, sin origen         | WhatsApp Image 2026-12-07 at 01.16.58.jpeg |
| cliente_04.png | Llegó por WhatsApp, sin origen         | WhatsApp Image 2026-12-07 at 01.18.47.jpeg |
| cliente_05.png | Llegó por WhatsApp, sin origen         | WhatsApp Image 2026-12-07 at 01.20.00.jpeg |
| cliente_06.png | Llegó por WhatsApp, sin origen         | WhatsApp Image 2026-12-07 at 01.27.24.jpeg |
| cliente_07.png | Banco de fotos gratis, sin identificar | a-young-woman-in-a-white-shirt-and-black-skirt-stands-with-her-arms-crossed-on-a-white-background-free-photo.jpg |
| cliente_08.png | Freepik (vista previa)                 | casual-relaxed-man-black-tshirt-looking-straight-into-camera-isolated-white-background-full-body-shot_1077885-174.avif |
| cliente_09.png | Dreamstime (vista previa)              | elderly-woman-standing-full-body-senior-citizen-length-brown-pants-sweater-isolated-white-background-69354713.webp |
| cliente_10.png | Dreamstime (vista previa)              | front-view-full-body-asian-man-standing-isolated-white-backgr-background-photo-34206366.webp |
| cliente_11.png | Dreamstime (vista previa)              | full-body-confident-happy-black-woman-standing-white-background-portrait-118890037.webp |
| cliente_12.png | Dreamstime (vista previa)              | full-body-portrait-smiling-young-woman-curly-hair-standing-against-isolated-white-background-full-body-smiling-young-woman-120172341.webp |
| cliente_13.png | Freepik (vista previa)                 | full-length-portrait-happy-successful-woman_171337-6151.avif |
| cliente_14.png | Banco de fotos gratis, sin identificar | handsome-manager-full-length-isolated-on-white-photo.jpg |
| cliente_15.png | Sin identificar                        | hjdnvdf.jpg |
| cliente_16.png | Sin identificar                        | images.jpg |
| cliente_17.png | Sin identificar                        | imageskfvdfjbf.jpg |
| cliente_18.png | iStock (vista previa)                  | istockphoto-1135773946-612x612.jpg |
| cliente_19.png | iStock (vista previa)                  | istockphoto-538201071-612x612hjdfj.jpg |
| cliente_20.png | iStock (vista previa)                  | istockphoto-590611550-612x612.jpg |
| cliente_21.png | iStock (vista previa)                  | istockphoto-610678206-612x612.jpg |
| cliente_22.png | iStock (vista previa)                  | istockphoto-695789866-612x612.jpg |
| cliente_23.png | Dreamstime (vista previa)              | smiling-full-body-portrait-young-asian-girl-standing-barefoot-her-arms-raised-palms-open-against-white-background-421020260.webp |
| cliente_24.png | Freepik (vista previa)                 | surprised-shocked-young-woman-standing-looking_171337-17938.avif |
| cliente_25.png | Dreamstime (vista previa)              | young-latin-man-success-successful-smiling-happy-full-body-portrait-thumbs-up-people-isolated-white-young-latin-man-success-148353817.webp |
| cliente_26.png | Banco de fotos gratis, sin identificar | young-woman-stands-in-a-full-length-studio-portrait-against-a-clean-white-background-photo.jpg |
