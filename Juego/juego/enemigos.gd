extends Node3D

@export var cantidad := 6
@export var velocidad := 2.0
@export var radio_patrulla := 6.0
@export var rebote := 9.0
@export var tiempo_escondida := 4.0

@onready var terreno = $"../Mundo/Terreno"
@onready var personaje = $"../Personaje"
@onready var juego = $"../Juego"

var _lista: Array = []
var _t := 0.0


func _ready() -> void:
	call_deferred("_crear")


func _crear() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 321
	var intentos := 0
	while _lista.size() < cantidad and intentos < 1500:
		intentos += 1
		var x := rng.randf_range(-48.0, 48.0)
		var z := rng.randf_range(-48.0, 48.0)
		var y: float = terreno.altura(x, z)
		if y < 0.8 or y > 6.0 or Vector2(x, z).length() > 46.0 or Vector2(x, z).length() < 10.0:
			continue
		if Vector2(x - 30.0, z).length() < 20.0 or Vector2(x + 34.0, z + 10.0).length() < 20.0:
			continue
		var nodo := _hacer_tortuga(x > 0.0)
		add_child(nodo)
		_lista.append({
			"nodo": nodo, "centro": Vector2(x, z), "dir": Vector2.from_angle(rng.randf() * TAU),
			"fase": rng.randf() * TAU, "golpes": 0, "escondida": 0.0, "cooldown": 0.0, "muerta_t": 0.0,
		})


func _mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.85
	return m


func _esf(padre: Node3D, pos: Vector3, r: float, mat: StandardMaterial3D, esc := Vector3.ONE) -> void:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	var mi := MeshInstance3D.new()
	mi.mesh = s
	mi.material_override = mat
	mi.position = pos
	mi.scale = esc
	padre.add_child(mi)


# Mira hacia -Z. "Cabeza" y "Patas" son nodos aparte para poder esconderlos.
func _hacer_tortuga(volcan: bool) -> Node3D:
	var raiz := Node3D.new()
	var c := Color("#6b3d2e") if volcan else Color("#3f6b5c")
	var caparazon := _mat(c)
	var placa := _mat(c.lightened(0.25))
	var piel := _mat(Color("#a0714a") if volcan else Color("#8f9a5b"))
	var pico := _mat(Color("#d8b25a"))
	var blanco := _mat(Color("#f6f6f0"))
	var negro := _mat(Color("#050505"))

	_esf(raiz, Vector3(0, 0.75, 0), 0.95, caparazon, Vector3(1.0, 0.75, 1.2))
	for i in 5:                                                  # placas del lomo
		var a := TAU * i / 5.0
		_esf(raiz, Vector3(cos(a) * 0.5, 1.2, sin(a) * 0.6), 0.22, placa, Vector3(1, 0.5, 1))
	_esf(raiz, Vector3(0, 0.5, 1.25), 0.18, piel, Vector3(0.8, 0.8, 1.6))   # cola

	var cabeza := Node3D.new()
	cabeza.name = "Cabeza"
	cabeza.position = Vector3(0, 0.7, -0.95)
	raiz.add_child(cabeza)
	_esf(cabeza, Vector3(0, 0.2, -0.4), 0.2, piel, Vector3(1, 1, 2))       # cuello
	_esf(cabeza, Vector3(0, 0.4, -0.75), 0.3, piel, Vector3(1, 0.9, 1.15))
	_esf(cabeza, Vector3(0, 0.33, -1.05), 0.16, pico, Vector3(1, 0.7, 1.2))
	for lado: int in [-1, 1]:
		_esf(cabeza, Vector3(lado * 0.17, 0.55, -0.8), 0.1, blanco)
		_esf(cabeza, Vector3(lado * 0.17, 0.55, -0.89), 0.05, negro)

	var patas := Node3D.new()
	patas.name = "Patas"
	raiz.add_child(patas)
	for fila: int in [-1, 1]:
		for lado: int in [-1, 1]:
			_esf(patas, Vector3(lado * 0.6, 0.25, fila * 0.55), 0.25, piel, Vector3(1, 1.2, 1))
	return raiz


func _process(dt: float) -> void:
	if juego.estado != 0:
		return
	_t += dt
	for e in _lista.duplicate():
		var nodo: Node3D = e["nodo"]
		e["cooldown"] = maxf(e["cooldown"] - dt, 0.0)
		if e["golpes"] >= 2:
			_morir(e, dt)
			continue
		if e["escondida"] > 0.0:
			e["escondida"] -= dt                 # quieta, esperando para salir
		else:
			_patrullar(e)
		# Se esconde: cabeza y patas se achican con suavizado independiente de los fps.
		var meta := 0.05 if e["escondida"] > 0.0 else 1.0
		var k := 1.0 - exp(-12.0 * dt)
		var cab: Node3D = nodo.get_node("Cabeza")
		var pat: Node3D = nodo.get_node("Patas")
		cab.scale = cab.scale.lerp(Vector3.ONE * meta, k)
		pat.scale = pat.scale.lerp(Vector3(1.0, meta, 1.0), k)
		_contacto(e)


# Va y viene en una línea a través de su centro, pegada al terreno.
func _patrullar(e: Dictionary) -> void:
	var nodo: Node3D = e["nodo"]
	var dir: Vector2 = e["dir"]
	var f: float = _t * velocidad / radio_patrulla + float(e["fase"])
	var pos: Vector2 = Vector2(e["centro"]) + dir * sin(f) * radio_patrulla
	nodo.position = Vector3(pos.x, terreno.altura(pos.x, pos.y), pos.y)
	var mira := dir * signf(cos(f))
	nodo.rotation.y = atan2(-mira.x, -mira.y)


func _contacto(e: Dictionary) -> void:
	var nodo: Node3D = e["nodo"]
	var d := Vector2(personaje.position.x - nodo.position.x, personaje.position.z - nodo.position.z).length()
	if d > 1.5:
		return
	var sobre: float = personaje.position.y - nodo.position.y
	if sobre > 3.0:
		return                                   # vas muy por encima: ni la pisas ni te toca
	var pisada: bool = personaje.vel_y < 0.0 and sobre > 0.8
	if pisada and e["cooldown"] <= 0.0:
		personaje.vel_y = rebote
		personaje.en_suelo = false
		personaje.saltos = 1
		e["cooldown"] = 0.4                      # un salto cuenta un solo golpe
		e["golpes"] += 1
		e["escondida"] = tiempo_escondida
		juego.puntaje += 25 if e["golpes"] < 2 else 100
		Sonido.tocar("pisoton")
	elif not pisada and e["escondida"] <= 0.0:
		personaje.perder_vida()                  # escondida no hace daño


# Muere aplastada. Se saca de la lista ANTES de borrar el nodo.
func _morir(e: Dictionary, dt: float) -> void:
	e["muerta_t"] += dt
	var t: float = e["muerta_t"]
	var nodo: Node3D = e["nodo"]
	nodo.scale = Vector3(1.0 + minf(t * 5.0, 0.4), maxf(0.15 - t * 0.2, 0.01), 1.0 + minf(t * 5.0, 0.4))
	if t > 0.6:
		_lista.erase(e)
		nodo.queue_free()
