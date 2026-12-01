shader_type spatial;

uniform int bandas : hint_range(2, 8) = 2;           // cambio en vivo: 2 a 4
uniform float ambiente : hint_range(0.0, 0.5) = 0.15;

varying vec3 color_vertice;

void vertex() {
	color_vertice = COLOR.rgb;
}

void fragment() {
	ALBEDO = color_vertice;
	ROUGHNESS = 1.0;
	EMISSION = color_vertice * ambiente;
}

void light() {
	float n_dot_l = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	float escalon = min(floor(n_dot_l * float(bandas)), float(bandas - 1));
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * (escalon / float(bandas - 1)) * 0.8;
}