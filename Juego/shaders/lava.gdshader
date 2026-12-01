shader_type spatial;
render_mode cull_disabled;

uniform float escala = 0.3;
uniform float velocidad = 0.12;
uniform float intensidad = 2.5;

varying vec3 mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
			   mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// Ruido fractal: 4 capas, cada una al doble de frecuencia y la mitad de fuerza.
float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * ruido(p);
		p = p * 2.0 + vec2(5.2, 1.3);
		a *= 0.5;
	}
	return v;
}

void fragment() {
	vec2 p = mundo.xz * escala;
	float deforma = fbm(p + TIME * velocidad * 0.5);
	float n = fbm(p + vec2(deforma * 2.0) + TIME * velocidad);   // se ve como corriente

	float corteza = 1.0 - smoothstep(0.30, 0.52, n);            // zonas frías y oscuras
	float calor = smoothstep(0.35, 0.8, n);
	vec3 magma = mix(vec3(0.8, 0.1, 0.0), vec3(1.0, 0.55, 0.05), calor);
	vec3 roca = vec3(0.05, 0.02, 0.015);

	ALBEDO = mix(magma * 0.3, roca, corteza);
	EMISSION = mix(magma * intensidad, roca * 0.4, corteza * 0.9);
}