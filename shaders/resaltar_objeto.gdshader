shader_type spatial;
render_mode cull_front, unshaded, depth_draw_always;

uniform vec4 outline_color : source_color = vec4(1.0, 1.0, 0.0, 1.0);
uniform float outline_width : hint_range(0.0, 10.0) = 0.2; // Grosor en píxeles de pantalla

void vertex() {
    // Transforma el vértice al espacio de clip de la pantalla
    vec4 clip_position = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
    // Transforma la normal al espacio de clip
    vec3 clip_normal = mat3(PROJECTION_MATRIX) * mat3(MODELVIEW_MATRIX) * NORMAL;
    
    // Desplaza en base a los píxeles de la pantalla, reduciendo el quiebre de esquinas
    vec2 offset = normalize(clip_normal.xy) * outline_width * clip_position.w * VIEWPORT_SIZE;
    clip_position.xy += offset * 0.0001; 
    
    POSITION = clip_position;
}

void fragment() {
    ALBEDO = outline_color.rgb;
    ALPHA = outline_color.a;
}
