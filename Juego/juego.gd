extends Node3D

enum Estado { JUGANDO, GANASTE, PERDISTE }

@export var total_llaves := 10
@export var llaves_en_escalera := 5
@export var tiempo_total := 90.0

@onready var terreno = $"../Mundo/Terreno"
@onready var personaje = $"../Personaje"

var estado := Estado.JUGANDO
var puntaje := 0
var recogidas := 0
var tiempo := 0.0
var _llaves: Array = []
var _t := 0.0


func _ready() -> void:
	tiempo = tiempo_total
	call_deferred("_crear_llaves")        # espera a que la escalera tenga sus plataformas


func _crear_llaves() -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.85, 0.1)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.8, 0.0)
	mat.emission_energy_multiplier = 3.0      # brilla
	mat.metallic = 0.6
	mat.roughness = 0.2

	# 1. Llaves sobre las plataformas; la última queda en la cima.
	var en_plataformas := 0
	var escalera = get_node_or_null("../Mundo/Escalera")
	if escalera != null and escalera.puntos.size() > 0:
		var pts: Array = escalera.puntos
		for k in llaves_en_escalera:
			var idx := clampi(int((k + 1) * pts.size() / float(llaves_en_escalera)) - 1, 0, pts.size() - 1)
			var p: Vector3 = pts[idx]
			_poner(p + Vector3(0, 1.3, 0), 10, mat)
			en_plataformas += 1

	# 2. El resto en el terreno, lejos de árboles y rocas. Las del volcán valen el doble.
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var puestas := 0
	var intentos := 0
	while puestas < total_llaves - en_plataformas and intentos < 3000:
		intentos += 1
		var x := rng.randf_range(-48.0, 48.0)
		var z := rng.randf_range(-48.0, 48.0)
		var y: float = terreno.altura(x, z)
		if y < 0.6 or Vector2(x, z).length() > 46.0 or Vector2(x, z).length() < 8.0:
			continue
		if Vector2(x - 30.0, z).length() < 17.0 or Vector2(x + 34.0, z + 10.0).length() < 18.0:
			continue                              # ni en el cráter ni junto al iceberg
		if _hay_solido_cerca(x, z):
			continue
		_poner(Vector3(x, y + 1.3, z), 20 if x > 0.0 else 10, mat)
		puestas += 1
	print("Llaves colocadas: ", _llaves.size())


func _hay_solido_cerca(x: float, z: float) -> bool:
	for s in get_tree().get_nodes_in_group("solido"):
		if Vector2(x - s.global_position.x, z - s.global_position.z).length() < float(s.get_meta("radio")) + 2.5:
			return true
	return false


# Una llave: aro arriba, vástago y dos dientes.
func _poner(pos: Vector3, valor: int, mat: StandardMaterial3D) -> void:
	var nodo := Node3D.new()
	var aro := TorusMesh.new()
	aro.inner_radius = 0.13
	aro.outer_radius = 0.32
	var m1 := MeshInstance3D.new()
	m1.mesh = aro
	m1.rotation.x = PI / 2.0
	m1.position.y = 0.5
	m1.material_override = mat
	nodo.add_child(m1)
	var vastago := CylinderMesh.new()
	vastago.top_radius = 0.07
	vastago.bottom_radius = 0.07
	vastago.height = 0.9
	vastago.radial_segments = 8
	var m2 := MeshInstance3D.new()
	m2.mesh = vastago
	m2.position.y = -0.1
	m2.material_override = mat
	nodo.add_child(m2)
	for y in [-0.45, -0.22]:
		var diente := BoxMesh.new()
		diente.size = Vector3(0.28, 0.1, 0.1)
		var m3 := MeshInstance3D.new()
		m3.mesh = diente
		m3.position = Vector3(0.14, y, 0)
		m3.material_override = mat
		nodo.add_child(m3)
	nodo.position = pos
	add_child(nodo)
	_llaves.append({"nodo": nodo, "valor": valor, "base": pos.y})


func _process(dt: float) -> void:
	if estado != Estado.JUGANDO:
		if Input.is_physical_key_pressed(KEY_R):
			get_tree().reload_current_scene()
		return

	_t += dt
	tiempo -= dt
	var yo: Vector3 = personaje.position + Vector3(0, 0.8, 0)
	for l in _llaves.duplicate():
		var n: Node3D = l["nodo"]
		n.rotation.y += 2.0 * dt
		n.position.y = l["base"] + sin(_t * 2.5 + n.position.x) * 0.2
		if yo.distance_to(n.position) < 1.6:
			puntaje += l["valor"]
			recogidas += 1
			Sonido.tocar("llave", 0.0, 1.0 + recogidas * 0.04)
			n.queue_free()
			_llaves.erase(l)

	if recogidas >= total_llaves:
		estado = Estado.GANASTE
		Sonido.tocar("ganar")
	elif tiempo <= 0.0 or personaje.vidas <= 0:
		tiempo = 0.0
		estado = Estado.PERDISTE
		Sonido.tocar("perder")
