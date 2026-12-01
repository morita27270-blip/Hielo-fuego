extends Node3D

@export var velocidad := 9.0
@export var fuerza_salto := 11.0      # Hechizo: salto más corto
@export var fuerza_salto2 := 9.0
@export var gravedad := 28.0
@export var radio_isla := 60.0        # límite físico: no sales al mar
@export var inicio_xz := Vector2(0.0, 0.0)

const RADIO := 0.9                    # radio de colisión del personaje
const ESCALA_MODELO := 0.7
const MAX_SALTOS := 2                 # 1 = salto normal, 2 = doble salto
const LAVA_CENTRO := Vector2(30.0, 0.0)
const LAVA_RADIO := 12.5
const LAVA_NIVEL := 12.8              # igual que "nivel" en lava_crater.gd
const ALTO_PERSONAJE := 1.6

@onready var terreno = $"../Mundo/Terreno"
@onready var camara = $"../Camara"
@onready var juego = $"../Juego"

var vel_y := 0.0
var en_suelo := true
var saltos := 0
var vidas := 3
var invulnerable := 0.0
var modelo: Node3D
var anim: AnimationPlayer


func _ready() -> void:
	_construir_modelo()
	_crear_animacion()
	_ir_al_inicio()


func _ir_al_inicio() -> void:
	var y: float = terreno.altura(inicio_xz.x, inicio_xz.y)
	position = Vector3(inicio_xz.x, y, inicio_xz.y)
	vel_y = 0.0
	en_suelo = true


func _process(dt: float) -> void:
	if juego.estado != 0:
		return                                   # ganaste o perdiste: se queda quieto
	invulnerable = maxf(invulnerable - dt, 0.0)
	modelo.visible = invulnerable <= 0.0 or int(invulnerable * 10.0) % 2 == 0   # parpadea

	# 1. Teclado, NORMALIZADO: en diagonal no se va más rápido.
	var dir := Vector3.ZERO
	if Input.is_action_pressed("ui_right") or Input.is_physical_key_pressed(KEY_D):
		dir.x += 1.0
	if Input.is_action_pressed("ui_left") or Input.is_physical_key_pressed(KEY_A):
		dir.x -= 1.0
	if Input.is_action_pressed("ui_down") or Input.is_physical_key_pressed(KEY_S):
		dir.z += 1.0
	if Input.is_action_pressed("ui_up") or Input.is_physical_key_pressed(KEY_W):
		dir.z -= 1.0
	dir = dir.normalized().rotated(Vector3.UP, camara.yaw)   # "adelante" = hacia donde mira la cámara

	# 2. Mover con dt y limitar a la isla.
	position += dir * velocidad * dt
	var plano := Vector2(position.x, position.z)
	if plano.length() > radio_isla:
		plano = plano.normalized() * radio_isla
		position.x = plano.x
		position.z = plano.y
	_colisiones()

	# 3. Salto con gravedad (también con dt).
	var suelo: float = _suelo_en(position.x, position.z)
	if Input.is_action_just_pressed("ui_accept"):
		if en_suelo:
			vel_y = fuerza_salto
			en_suelo = false
			saltos = 1
			Sonido.tocar("salto")
		elif saltos < MAX_SALTOS:
			vel_y = fuerza_salto2
			saltos += 1
			Sonido.tocar("salto2")
	if en_suelo:
		if position.y > suelo + 0.05:
			en_suelo = false                      # se salió del borde de una plataforma: cae
			saltos = 1
		else:
			position.y = suelo
	if not en_suelo:
		vel_y -= gravedad * dt
		position.y += vel_y * dt
		if vel_y <= 0.0 and position.y <= suelo:
			position.y = suelo
			vel_y = 0.0
			en_suelo = true
			saltos = 0

	# 4. La lava del cráter quema.
	var dc := Vector2(position.x, position.z).distance_to(LAVA_CENTRO)
	if dc < LAVA_RADIO and position.y < LAVA_NIVEL + 0.4:
		perder_vida()

	# 5. Girar hacia donde camina, animación y estirar al saltar.
	if dir != Vector3.ZERO:
		var objetivo := atan2(-dir.x, -dir.z)
		modelo.rotation.y = lerp_angle(modelo.rotation.y, objetivo, 1.0 - exp(-12.0 * dt))
	if dir != Vector3.ZERO and en_suelo:
		if not anim.is_playing():
			anim.play("caminar")
	else:
		anim.stop()
	var estira := 1.0 if en_suelo else 1.0 + clampf(absf(vel_y) * 0.012, 0.0, 0.15)
	modelo.scale = modelo.scale.lerp(Vector3(1.0, estira, 1.0) * ESCALA_MODELO, 1.0 - exp(-15.0 * dt))

# Altura de la cara de arriba de un sólido (acepta el formato nuevo y el viejo).
func _tope(s: Node3D) -> float:
	if s.has_meta("tope"):
		return float(s.get_meta("tope"))
	var c := s.global_position
	return terreno.altura(c.x, c.z) + float(s.get_meta("alto", 2.0))


# Colisión círculo contra círculo en X-Z.
# Colisión círculo contra círculo en X-Z.
func _colisiones() -> void:
	for s in get_tree().get_nodes_in_group("solido"):
		var tope := _tope(s)
		# En lo pisable se acepta subir un escalón de 0.4, igual que _suelo_en.
		var tolerancia := 0.4 if s.get_meta("pisable", false) else 0.05
		if position.y >= tope - tolerancia:
			continue                              # vas por encima del objeto
		if s.has_meta("base") and position.y + ALTO_PERSONAJE <= float(s.get_meta("base")):
			continue                              # pasas por debajo de la plataforma
		var centro := Vector2(s.global_position.x, s.global_position.z)
		var d := Vector2(position.x, position.z) - centro
		var minimo: float = float(s.get_meta("radio", 1.0)) + RADIO
		if d.length() < minimo:
			if d.length() < 0.001:
				d = Vector2.RIGHT
			var p := centro + d.normalized() * minimo
			position.x = p.x
			position.z = p.y

# El suelo bajo el personaje: terreno u objeto pisable, lo que quede más alto.
func _suelo_en(x: float, z: float) -> float:
	var y: float = terreno.altura(x, z)
	for s in get_tree().get_nodes_in_group("solido"):
		if not s.get_meta("pisable", false):
			continue
		var tope := _tope(s)
		if position.y < tope - 0.4:
			continue                              # viene de abajo: no se sube de golpe
		if Vector2(x - s.global_position.x, z - s.global_position.z).length() < float(s.get_meta("radio", 1.0)):
			y = maxf(y, tope)
	return y

# Quita una vida y regresa al inicio. 1.5 s de invulnerabilidad para no perder varias seguidas.
func perder_vida() -> void:
	if invulnerable > 0.0:
		return
	vidas -= 1
	invulnerable = 1.5
	Sonido.tocar("dano")
	_ir_al_inicio()


# ---------- Modelo: una ardilla de colmillos hecha con esferas y cajas (mira hacia -Z) ----------
func _mat(color: Color, rugoso := 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rugoso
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


func _caja(padre: Node3D, pos: Vector3, tam: Vector3, mat: StandardMaterial3D) -> void:
	var b := BoxMesh.new()
	b.size = tam
	var mi := MeshInstance3D.new()
	mi.mesh = b
	mi.material_override = mat
	mi.position = pos
	padre.add_child(mi)


func _cono(padre: Node3D, pos: Vector3, r_arriba: float, r_abajo: float, alto: float, mat: StandardMaterial3D, rot := Vector3.ZERO) -> void:
	var c := CylinderMesh.new()
	c.top_radius = r_arriba
	c.bottom_radius = r_abajo
	c.height = alto
	c.radial_segments = 10
	var mi := MeshInstance3D.new()
	mi.mesh = c
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	padre.add_child(mi)


# Un pivote es un nodo vacío que gira; lo que cuelga de él gira con él.
func _pivote(nombre: String, pos: Vector3) -> Node3D:
	var p := Node3D.new()
	p.name = nombre
	p.position = pos
	modelo.add_child(p)
	return p


func _construir_modelo() -> void:
	modelo = Node3D.new()
	modelo.name = "Modelo"
	modelo.scale = Vector3.ONE * ESCALA_MODELO
	add_child(modelo)
	var pelo := _mat(Color("#a8733f"), 1.0)
	var oscuro := _mat(Color("#8a5a2e"), 1.0)
	var crema := _mat(Color("#e6dec8"), 1.0)
	var piel := _mat(Color("#d9a78b"), 0.4)
	var nariz := _mat(Color("#2a1a14"), 0.08)      # húmeda: rugosidad muy baja
	var marfil := _mat(Color("#f2ead3"), 0.35)
	var blanco := _mat(Color("#f6f6f0"), 0.1)
	var ambar := _mat(Color("#c8873a"), 0.15)
	var negro := _mat(Color("#050505"), 0.05)
	var cola_clara := _mat(Color("#b8824a"), 1.0)

	# Cuerpo y cabeza
	_esf(modelo, Vector3(0, 1.0, 0.35), 0.42, pelo, Vector3(1.15, 0.95, 1.1))     # pelvis
	_esf(modelo, Vector3(0, 1.3, -0.15), 0.3, pelo, Vector3(1.0, 1.5, 1.0))       # torso
	_esf(modelo, Vector3(0, 1.1, -0.35), 0.22, crema, Vector3(0.9, 1.2, 0.8))     # pecho
	_esf(modelo, Vector3(0, 1.55, -0.95), 0.42, pelo, Vector3(1.0, 0.9, 1.1))     # cabeza

	# Hocico largo, punta rosada y nariz grande
	_cono(modelo, Vector3(0, 1.47, -1.8), 0.16, 0.2, 0.9, pelo, Vector3(PI / 2.0, 0, 0))
	_esf(modelo, Vector3(0, 1.47, -2.27), 0.19, piel)
	_esf(modelo, Vector3(0, 1.62, -2.2), 0.17, nariz)

	# Colmillos, ojos y orejas
	for lado: int in [-1, 1]:
		_cono(modelo, Vector3(lado * 0.13, 1.17, -1.85), 0.06, 0.0, 0.6, marfil, Vector3(0.2, 0, 0))
		_esf(modelo, Vector3(lado * 0.15, 1.9, -1.12), 0.2, blanco)
		_esf(modelo, Vector3(lado * 0.15, 1.93, -1.26), 0.12, ambar)
		_esf(modelo, Vector3(lado * 0.16, 1.95, -1.36), 0.055, negro)
		_esf(modelo, Vector3(lado * 0.34, 1.82, -0.72), 0.15, pelo, Vector3(0.5, 1.0, 1.0))
		_esf(modelo, Vector3(lado * 0.37, 1.82, -0.72), 0.11, piel, Vector3(0.3, 0.8, 0.8))

	# Brazos finos
	for par in [["BrazoI", -1], ["BrazoD", 1]]:
		var lado: int = par[1]
		var p := _pivote(par[0], Vector3(lado * 0.25, 1.5, -0.5))
		_caja(p, Vector3(0, -0.27, 0), Vector3(0.1, 0.55, 0.1), pelo)
		_esf(p, Vector3(0, -0.58, 0), 0.09, piel)

	# Piernas: muslo grueso, pantorrilla fina, pie largo
	for par in [["PiernaI", -1], ["PiernaD", 1]]:
		var lado: int = par[1]
		var p := _pivote(par[0], Vector3(lado * 0.38, 1.0, 0.4))
		_esf(p, Vector3(0, -0.25, 0), 0.22, pelo, Vector3(1, 1.4, 1))
		_cono(p, Vector3(0, -0.68, 0.05), 0.1, 0.05, 0.5, piel)
		_caja(p, Vector3(0, -0.97, -0.1), Vector3(0.2, 0.07, 0.6), piel)

	# Cola gigante en forma de signo de interrogación (esferas sobre un arco)
	var cola := _pivote("Cola", Vector3(0, 1.0, 0.65))
	var n := 12
	for i in n:
		var f := float(i) / (n - 1)
		var a := lerpf(-1.35, 0.85 * PI, f)
		var pos := Vector3(0, 1.8 + 0.9 * sin(a), 1.5 + 0.9 * cos(a)) - Vector3(0, 1.0, 0.65)
		_esf(cola, pos, 0.3 + 0.34 * pow(f, 0.8), cola_clara if i >= n - 3 else oscuro, Vector3(1, 1, 1.15))


# ---------- Animación por CUADROS CLAVE ----------
func _crear_animacion() -> void:
	var a := Animation.new()
	a.length = 0.6
	a.loop_mode = Animation.LOOP_LINEAR
	# [nodo, ángulo]: piernas y brazos van en diagonal.
	for par in [["PiernaI", 0.6], ["PiernaD", -0.6], ["BrazoD", 0.6], ["BrazoI", -0.6]]:
		var t := a.add_track(Animation.TYPE_VALUE)
		a.track_set_path(t, NodePath("Modelo/%s:rotation:x" % par[0]))
		a.track_insert_key(t, 0.0, par[1])
		a.track_insert_key(t, 0.3, -par[1])
		a.track_insert_key(t, 0.6, par[1])
	var tc := a.add_track(Animation.TYPE_VALUE)
	a.track_set_path(tc, NodePath("Modelo/Cola:rotation:y"))
	a.track_insert_key(tc, 0.0, 0.25)
	a.track_insert_key(tc, 0.3, -0.25)
	a.track_insert_key(tc, 0.6, 0.25)
	var lib := AnimationLibrary.new()
	lib.add_animation("caminar", a)
	anim = AnimationPlayer.new()
	add_child(anim)
	anim.add_animation_library("", lib)
