shader_type spatial;
render_mode blend_mix, cull_disabled;

uniform vec4 color : source_color = vec4(0.05, 0.3, 0.5, 0.85);
uniform vec3 color_cielo : source_color = vec3(1.0, 0.65, 0.4);
uniform float velocidad = 1.0;
uniform float amplitud = 0.25;
uniform vec2 crater = vec2(30.0, 0.0);      // el agua no tapa el cráter
uniform float radio_crater = 16.0;

varying vec3 mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float f1 = mundo.x * 0.2 + TIME * velocidad;
	float f2 = mundo.z * 0.3 + TIME * velocidad * 1.3;
	VERTEX.y += sin(f1) * amplitud + sin(f2) * amplitud * 0.6;
	// La normal sale de la derivada de las olas.
	float dx = cos(f1) * 0.2 * amplitud;
	float dz = cos(f2) * 0.3 * amplitud * 0.6;
	NORMAL = normalize(vec3(-dx, 1.0, -dz));
}

void fragment() {
	if (length(mundo.xz - crater) < radio_crater) {
		discard;
	}
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);   // reflejo del cielo
	ALBEDO = color.rgb;
	EMISSION = color_cielo * fres * 0.5;
	ROUGHNESS = 0.1;
	ALPHA = color.a;
}