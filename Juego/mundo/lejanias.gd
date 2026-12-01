extends Node3D

@export var cantidad_lado := 9          # montañas por lado (volcán / hielo)
@export var radio_min := 190.0          # el mar interior llega a ~150 y el barco orbita a 90
@export var radio_max := 330.0
@export var semilla := 31
@export var invertir_caras := false     # si se ven "huecas" o muy oscuras, ponlo en true

var _mat: ShaderMaterial


func _ready() -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/bandas.gdshader")
	_mat.set_shader_parameter("ambiente", 0.28)
	_mat.set_shader_parameter("detalle", 0.35)
	_mat.set_shader_parameter("bandas", 3)
	_mat.set_shader_parameter("brillo_grietas", 1.6)
	var rng := RandomNumberGenerator.new()
	rng.seed = semilla
	_lado(rng, true)
	_lado(rng, false)


# Reparte las montañas en media vuelta alrededor de la isla.
func _lado(rng: RandomNumberGenerator, lava: bool) -> void:
	for i in cantidad_lado:
		var f := (float(i) + rng.randf_range(0.1, 0.9)) / cantidad_lado
		var ang := (f - 0.5) * PI + (0.0 if lava else PI)
		var r := rng.randf_range(radio_min, radio_max)
		var esc := r / 220.0                 # las lejanas son más grandes para que se vean
		var estilo := ""
		var R := 0.0
		var H := 0.0
		if lava:
			if i % 3 == 0:
				estilo = "volcan"
				R = rng.randf_range(65.0, 90.0) * esc
				H = rng.randf_range(70.0, 105.0) * esc
			else:
				estilo = "cafe"
				R = rng.randf_range(50.0, 85.0) * esc
				H = rng.randf_range(35.0, 70.0) * esc
		else:
			if i % 3 == 0:
				estilo = "iceberg"
				R = rng.randf_range(35.0, 60.0) * esc
				H = rng.randf_range(14.0, 28.0) * esc
				r = rng.randf_range(radio_min, radio_min + 60.0)    # los icebergs, más cerca
			else:
				estilo = "nieve"
				R = rng.randf_range(50.0, 85.0) * esc
				H = rng.randf_range(45.0, 85.0) * esc
		_crear(estilo, R, H, Vector3(cos(ang) * r, -3.0, sin(ang) * r), rng)


func _crear(estilo: String, R: float, H: float, pos: Vector3, rng: RandomNumberGenerator) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = _malla(estilo, R, H, rng)
	mi.material_override = _mat
	mi.position = pos
	mi.rotation.y = rng.randf() * TAU
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

	# Los volcanes llevan un lago de lava en el cráter.
	if estilo == "volcan":
		var disco := CylinderMesh.new()
		disco.top_radius = R * 0.11
		disco.bottom_radius = R * 0.11
		disco.height = 0.5
		disco.radial_segments = 20
		var lava := ShaderMaterial.new()
		lava.shader = load("res://shaders/lava.gdshader")
		lava.set_shader_parameter("escala", 0.05)
		lava.set_shader_parameter("intensidad", 3.0)
		var d := MeshInstance3D.new()
		d.mesh = disco
		d.material_override = lava
		d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		d.position = Vector3(0, H * 0.94, 0)
		mi.add_child(d)


# Cada fila es (altura 0..1, radio 0..1, fuerza del ruido).
func _filas(estilo: String) -> Array:
	var filas: Array = []
	match estilo:
		"volcan":
			for i in 15:
				var h := float(i) / 14.0
				filas.append(Vector3(h, 0.2 + 0.8 * pow(1.0 - h, 1.5), 0.3 if h < 0.88 else 0.0))
			filas.append(Vector3(0.94, 0.12, 0.0))                 # el hueco del cráter
		"iceberg":
			filas = [Vector3(0.0, 1.0, 0.25), Vector3(0.45, 0.88, 0.45), Vector3(1.0, 0.55, 0.5), Vector3(1.0, 0.0, 0.0)]
		_:
			for i in 15:
				var h := float(i) / 14.0
				filas.append(Vector3(h, pow(1.0 - h, 1.15), 0.4))
	return filas


func _malla(estilo: String, R: float, H: float, rng: RandomNumberGenerator) -> ArrayMesh:
	var ruido := FastNoiseLite.new()
	ruido.seed = rng.randi()
	ruido.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	ruido.fractal_type = FastNoiseLite.FRACTAL_FBM
	ruido.fractal_octaves = 3
	ruido.frequency = 1.0

	var filas := _filas(estilo)
	var segs := 9 if estilo == "iceberg" else 32
	var liso := estilo != "iceberg"          # el iceberg lleva caras planas

	# Puntos y colores de toda la malla.
	var pts: Array = []
	var cols: Array = []
	for fila: Vector3 in filas:
		var fp: Array = []
		var fc: Array = []
		for j in segs + 1:
			var a := TAU * j / segs
			var n := ruido.get_noise_3d(cos(a) * 1.4, fila.x * 2.2, sin(a) * 1.4)
			var radio := R * fila.y * (1.0 + fila.z * n)
			var alto := H * fila.x
			if estilo == "iceberg":
				alto *= 1.0 + 0.7 * maxf(n, 0.0)                      # picos
			else:
				alto *= 1.0 + fila.z * 0.25 * n
			fp.append(Vector3(cos(a) * radio, alto, sin(a) * radio))
			fc.append(_color(estilo, fila.x, n))
		pts.append(fp)
		cols.append(fc)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in filas.size() - 1:
		for j in segs:
			var idx := [[i, j], [i, j + 1], [i + 1, j], [i, j + 1], [i + 1, j + 1], [i + 1, j]]
			if invertir_caras:
				idx = [[i, j], [i + 1, j], [i, j + 1], [i, j + 1], [i + 1, j], [i + 1, j + 1]]
			for k in idx:
				st.set_smooth_group(0 if liso else -1)
				st.set_color(cols[k[0]][k[1]])
				st.add_vertex(pts[k[0]][k[1]])
	st.generate_normals()
	return st.commit()


# El color sale de la altura: roca abajo, nieve o ceniza arriba. El alfa es "calor" para el shader.
func _color(estilo: String, h: float, n: float) -> Color:
	match estilo:
		"nieve":
			var roca := Color(0.38, 0.44, 0.54).lerp(Color(0.28, 0.32, 0.4), n * 0.5 + 0.5)
			var nieve := smoothstep(0.40, 0.58, h + n * 0.14)           # la línea de nieve ondula
			return Color(roca.lerp(Color(0.97, 0.98, 1.0), nieve), 0.0)
		"cafe":
			var base := Color(0.33, 0.2, 0.11).lerp(Color(0.5, 0.34, 0.2), n * 0.5 + 0.5)
			var arriba := smoothstep(0.65, 1.0, h)
			return Color(base.lerp(Color(0.6, 0.5, 0.4), arriba * 0.5), 0.0)
		"volcan":
			var roca := Color(0.1, 0.075, 0.075).lerp(Color(0.2, 0.1, 0.07), n * 0.5 + 0.5)
			return Color(roca, smoothstep(0.7, 1.0, h) * 0.8)           # grietas de magma arriba
		_:  # iceberg
			return Color(Color(0.72, 0.9, 1.0).lerp(Color(0.42, 0.66, 0.88), 1.0 - h), 0.0)
