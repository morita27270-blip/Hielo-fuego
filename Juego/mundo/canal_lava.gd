extends Node3D

const Curva := preload("res://lib/bezier.gd")
const Cinta := preload("res://lib/cinta.gd")

@export var ancho := 4.0
@export var cantidad := 3
@export var velocidad := 6.0          # Hechizo: cámbiala

# Bézier cúbica: 4 puntos de control (x, z). Pasa por el primero y el último.
const CONTROL := [Vector2(26, 10), Vector2(8, 22), Vector2(22, 38), Vector2(8, 56)]

@onready var terreno = $"../Terreno"
@onready var personaje = $"../../Personaje"

var _poli := PackedVector2Array()
var _largo := 0.0
var _bolas: Array = []
var _t := 0.0


func _ready() -> void:
	_poli = Curva.muestrear(Array(CONTROL), 100)
	_largo = Curva.largo(_poli)

	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/lava.gdshader")
	var cinta := MeshInstance3D.new()
	cinta.mesh = Cinta.malla(_poli, ancho, terreno, 0.15, 0.2)
	cinta.material_override = mat
	cinta.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cinta)

	var brillo := StandardMaterial3D.new()
	brillo.albedo_color = Color(1.0, 0.45, 0.1)
	brillo.emission_enabled = true
	brillo.emission = Color(1.0, 0.4, 0.05)
	brillo.emission_energy_multiplier = 2.5
	for k in cantidad:
		var esfera := SphereMesh.new()
		esfera.radius = 0.8
		esfera.height = 1.6
		var mi := MeshInstance3D.new()
		mi.mesh = esfera
		mi.material_override = brillo
		add_child(mi)
		_bolas.append({"nodo": mi, "offset": 2.0 * _largo * k / cantidad})

	call_deferred("_limpiar")


func _limpiar() -> void:
	Cinta.limpiar(get_node_or_null("../Decoracion"), _poli, ancho * 0.5 + 2.5)


# Ida y vuelta por DISTANCIA: sube de 0 a L y baja de L a 0.
func _ida_y_vuelta(avance: float) -> float:
	var v := fposmod(avance, 2.0 * _largo)
	return v if v <= _largo else 2.0 * _largo - v


func _process(dt: float) -> void:
	_t += dt
	var yo: Vector3 = personaje.position

	# Bolas de lava: ida y vuelta por distancia, y quitan una vida si las tocas.
	for b in _bolas:
		var d := _ida_y_vuelta(velocidad * _t + b["offset"])
		var p := Curva.punto_a_distancia(_poli, d)
		var nodo: MeshInstance3D = b["nodo"]
		nodo.position = Vector3(p.x, maxf(terreno.altura(p.x, p.y), 0.2) + 1.0, p.y)
		if (yo + Vector3(0, 0.7, 0)).distance_to(nodo.position) < 1.5:
			personaje.perder_vida()

	# El canal también quema si lo pisas; se puede saltar encima.
	var piso: float = terreno.altura(yo.x, yo.z)
	if yo.y - piso < 0.5 and _dist_al_canal(Vector2(yo.x, yo.z)) < ancho * 0.5:
		personaje.perder_vida()
		
# Distancia del punto p a la polilínea del canal (punto-segmento).
func _dist_al_canal(p: Vector2) -> float:
	var mejor := INF
	for i in range(1, _poli.size()):
		var a := _poli[i - 1]
		var ab := _poli[i] - a
		var l2 := ab.length_squared()
		var u := 0.0 if l2 == 0.0 else clampf((p - a).dot(ab) / l2, 0.0, 1.0)
		mejor = minf(mejor, p.distance_to(a + ab * u))
	return mejor
