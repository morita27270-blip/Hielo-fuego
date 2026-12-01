extends Node3D

@export var niveles_arbol := 3     
@export var niveles_cristal := 3
@export var cantidad := 5           # por lado
@export var cantidad_rocas := 13

@onready var terreno = $"../Terreno"

var _color := Color.WHITE
var _mat_roca: StandardMaterial3D


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	_crear_material_roca()
	_sembrar(rng, -52.0, -8.0, cantidad, "cristal")
	_sembrar(rng, 8.0, 52.0, cantidad, "arbol")
	_sembrar(rng, -50.0, 50.0, cantidad_rocas, "roca")


func _sembrar(rng: RandomNumberGenerator, x0: float, x1: float, cuantos: int, tipo: String) -> void:
	var puestas := 0
	var intentos := 0
	while puestas < cuantos and intentos < 800:
		intentos += 1
		var x := rng.randf_range(x0, x1)
		var z := rng.randf_range(-44.0, 44.0)
		var y: float = terreno.altura(x, z)
		if y < 0.4 or Vector2(x, z).length() > 48.0 or Vector2(x, z).length() < 6.0:
			continue
		if Vector2(x - 30.0, z).length() < 20.0:            # no sobre el cráter
			continue
		if Vector2(x + 34.0, z + 10.0).length() < 18.0:     # ni en el iceberg
			continue

		var mi := MeshInstance3D.new()
		var radio := 1.0
		var tope := y + 3.0
		var pisable := false
		if tipo == "cristal":
			mi.mesh = _planta(rng, niveles_cristal, 3, 0.7, 3.5, 0.5, Color(0.7, 0.9, 1.0), true)
			mi.position = Vector3(x, y, z)
		elif tipo == "arbol":
			mi.mesh = _planta(rng, niveles_arbol, 2, 0.5, 4.5, 0.4, Color(0.25, 0.14, 0.08), false)
			mi.position = Vector3(x, y, z)
		else:
			var tam := rng.randf_range(1.5, 3.0)
			var esfera := SphereMesh.new()
			esfera.radius = 0.5
			esfera.height = 1.0
			esfera.radial_segments = 6
			esfera.rings = 3
			mi.mesh = esfera
			mi.material_override = _mat_roca
			mi.scale = Vector3(tam, tam * 0.7, tam)
			mi.rotation.y = rng.randf() * TAU
			mi.position = Vector3(x, y + tam * 0.2, z)
			radio = tam * 0.5
			tope = y + tam * 0.55
			pisable = true                                   # te puedes subir a las rocas
		mi.add_to_group("solido")
		mi.set_meta("radio", radio)
		mi.set_meta("tope", tope)
		mi.set_meta("pisable", pisable)
		add_child(mi)
		puestas += 1


# TEXTURA: ruido celular generado por código.
func _crear_material_roca() -> void:
	var ruido := FastNoiseLite.new()
	ruido.noise_type = FastNoiseLite.TYPE_CELLULAR
	ruido.frequency = 0.04
	var rampa := Gradient.new()
	rampa.set_color(0, Color(0.10, 0.07, 0.06))
	rampa.set_color(1, Color(0.50, 0.42, 0.38))
	var tex := NoiseTexture2D.new()
	tex.noise = ruido
	tex.color_ramp = rampa
	tex.seamless = true
	_mat_roca = StandardMaterial3D.new()
	_mat_roca.albedo_texture = tex
	_mat_roca.uv1_triplanar = true
	_mat_roca.roughness = 1.0


func _planta(rng: RandomNumberGenerator, niveles: int, ramas: int, apertura: float, largo: float, radio: float, color: Color, brilla: bool) -> ArrayMesh:
	_color = color
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_rama(st, Vector3.ZERO, Vector3.UP, largo, radio, niveles, ramas, apertura, rng)
	st.generate_normals()
	var malla := st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.2 if brilla else 0.9
	if brilla:
		m.emission_enabled = true
		m.emission = Color(0.3, 0.6, 1.0)
		m.emission_energy_multiplier = 0.4
	malla.surface_set_material(0, m)
	return malla


# LA REGLA RECURSIVA: dibuja una rama y de su punta salen `ramas` hijas,
# más cortas y delgadas (x0.7). Total de ramas = 1 + r + r² + ... + r^niveles.
func _rama(st: SurfaceTool, origen: Vector3, dir: Vector3, largo: float, radio: float, nivel: int, ramas: int, apertura: float, rng: RandomNumberGenerator) -> void:
	var fin := origen + dir * largo
	_prisma(st, origen, fin, radio, radio * 0.7)
	if nivel <= 0:
		return
	var perp := dir.cross(Vector3.RIGHT)
	if perp.length() < 0.01:
		perp = dir.cross(Vector3.FORWARD)
	perp = perp.normalized()
	for k in ramas:
		var giro := TAU * k / ramas + rng.randf() * 0.5
		var eje := perp.rotated(dir, giro)
		var nueva := dir.rotated(eje, apertura).normalized()
		_rama(st, fin, nueva, largo * 0.7, radio * 0.7, nivel - 1, ramas, apertura, rng)


# Una rama es un prisma de 4 caras entre dos puntos.
func _prisma(st: SurfaceTool, a: Vector3, b: Vector3, r0: float, r1: float) -> void:
	var dir := (b - a).normalized()
	var u := dir.cross(Vector3.RIGHT)
	if u.length() < 0.01:
		u = dir.cross(Vector3.FORWARD)
	u = u.normalized()
	var v := dir.cross(u).normalized()
	for i in 4:
		var a0 := i * PI / 2.0
		var a1 := (i + 1) * PI / 2.0
		var d0 := u * cos(a0) + v * sin(a0)
		var d1 := u * cos(a1) + v * sin(a1)
		for p in [a + d0 * r0, b + d0 * r1, a + d1 * r0, a + d1 * r0, b + d0 * r1, b + d1 * r1]:
			st.set_color(_color)
			st.add_vertex(p)
