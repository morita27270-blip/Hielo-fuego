extends Node3D

const BS := preload("res://lib/bspline.gd")
const Curva := preload("res://lib/bezier.gd")
const Cinta := preload("res://lib/cinta.gd")

@export var ancho := 6.0
@export var cantidad := 1
@export var velocidad := 4.0          # Hechizo: cámbiala

# Puntos de control (x, z). La B-spline se ACERCA a ellos pero no pasa por ellos.
const CONTROL := [
	Vector2(-38, -12), Vector2(-32, -8), Vector2(-24, -2), Vector2(-18, 8),
	Vector2(-22, 22), Vector2(-30, 36), Vector2(-27, 50), Vector2(-30, 58), Vector2(-32, 64),
]

@onready var terreno = $"../Terreno"
@onready var personaje = $"../../Personaje"

var _poli := PackedVector2Array()
var _largo := 0.0
var _tempanos: Array = []
var _t := 0.0


func _ready() -> void:
	_poli = BS.bspline_abierta(Array(CONTROL), 16)
	_largo = Curva.largo(_poli)

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.2, 0.55, 0.9, 0.85)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.1
	mat.emission_enabled = true
	mat.emission = Color(0.1, 0.35, 0.7)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var cinta := MeshInstance3D.new()
	cinta.mesh = Cinta.malla(_poli, ancho, terreno, 0.1, 0.3)
	cinta.material_override = mat
	cinta.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cinta)

	var hielo := StandardMaterial3D.new()
	hielo.albedo_color = Color(0.85, 0.95, 1.0)
	hielo.emission_enabled = true
	hielo.emission = Color(0.3, 0.6, 1.0)
	hielo.emission_energy_multiplier = 0.3
	for k in cantidad:
		var caja := BoxMesh.new()
		caja.size = Vector3(2.4, 0.9, 2.4)
		var mi := MeshInstance3D.new()
		mi.mesh = caja
		mi.material_override = hielo
		add_child(mi)
		_tempanos.append({"nodo": mi, "offset": _largo * k / cantidad})

	call_deferred("_limpiar")


func _limpiar() -> void:
	Cinta.limpiar(get_node_or_null("../Decoracion"), _poli, ancho * 0.5 + 2.0)


# Cada témpano avanza por DISTANCIA (velocidad · tiempo), no por t.
# fposmod hace que al llegar al final vuelva a empezar.
func _process(dt: float) -> void:
	_t += dt
	for tp in _tempanos:
		var d := fposmod(velocidad * _t + tp["offset"], _largo)
		var p := Curva.punto_a_distancia(_poli, d)
		var y: float = maxf(terreno.altura(p.x, p.y), 0.3) + 0.5
		var nodo: MeshInstance3D = tp["nodo"]
		nodo.position = Vector3(p.x, y, p.y)
		# Choque: cerca en X-Z y sin saltarlo..
				# Choque: cerca en X-Z y con los pies por debajo de su cara de arriba.
		var yo: Vector3 = personaje.position
		if Vector2(yo.x - p.x, yo.z - p.y).length() < 1.4 and yo.y < y + 0.6:
			personaje.perder_vida()
