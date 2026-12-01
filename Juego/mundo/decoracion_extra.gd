extends Node3D

@export var grupos_rocas := 6        # grupos de rocas alrededor del cráter
@export var niveles_roca := 3         # Hechizo: súbelo a 3
@export var brasas := 70

# Sin tipo a propósito, para poder leer ESCALA y altura() del terreno.
@onready var terreno = $"../Terreno"
@onready var luz_lava: OmniLight3D = $"../LuzLava"

var _e := 2.0
var _centro := Vector2.ZERO
var _mat_roca: StandardMaterial3D
var _t := 0.0
var _energia_base := 4.0
const LAVA_NIVEL := 12.8

func _ready() -> void:
	_e = terreno.ESCALA
	_centro = Vector2(15.0 * _e, 0.0)         # centro del cráter
	_energia_base = luz_lava.light_energy
	_crear_material_roca()
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	_rocas(rng)

	_crater_efectos()


# La luz de lava late como si el volcán respirara.
func _process(dt: float) -> void:
	_t += dt
	luz_lava.light_energy = _energia_base * (0.85 + 0.15 * sin(_t * 3.0) + 0.05 * sin(_t * 11.0))


# ---------- TEXTURA: ruido celular generado por código ----------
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
	tex.width = 256
	tex.height = 256
	_mat_roca = StandardMaterial3D.new()
	_mat_roca.albedo_texture = tex
	_mat_roca.uv1_triplanar = true            # la textura no depende de los UV
	_mat_roca.roughness = 1.0


# ---------- ROCAS FRACTALES ----------
func _rocas(rng: RandomNumberGenerator) -> void:
	var puestos := 0
	var intentos := 0
	while puestos < grupos_rocas and intentos < 600:
		intentos += 1
		var ang := rng.randf() * TAU
		var r := rng.randf_range(7.0, 16.0) * _e
		var p := _centro + Vector2.from_angle(ang) * r
		if p.x < 2.0 or terreno.altura(p.x, p.y) < 0.5:
			continue
		_roca(p, rng.randf_range(1.6, 2.6), niveles_roca, rng)
		puestos += 1


# LA REGLA: una roca; alrededor salen 3 rocas hijas, de 0.55 del tamaño.
# Total = 1 + 3 + 9 + ... = suma de 3^k, igual que las ramas de los árboles.
func _roca(xz: Vector2, tam: float, nivel: int, rng: RandomNumberGenerator) -> void:
	var y: float = terreno.altura(xz.x, xz.y)
	if y < 0.0:
		return
	var esfera := SphereMesh.new()
	esfera.radius = 1
	esfera.height = 6.0
	esfera.radial_segments = 6                # pocos lados = aspecto de roca
	esfera.rings = 3
	var mi := MeshInstance3D.new()
	mi.mesh = esfera
	mi.material_override = _mat_roca
	mi.scale = Vector3(tam * rng.randf_range(0.8, 1.3), tam * rng.randf_range(0.6, 1.0), tam * rng.randf_range(0.8, 1.3))
	mi.rotation = Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU)
	mi.position = Vector3(xz.x, y + tam * 0.25, xz.y)
	mi.add_to_group("solido")
	mi.set_meta("radio", tam * 0.55)
	mi.set_meta("alto", tam * 0.6)
	mi.set_meta("pisable", true)
	add_child(mi)
	if nivel <= 0:
		return
	for k in 3:
		var a := TAU * k / 3.0 + rng.randf() * 0.8
		_roca(xz + Vector2.from_angle(a) * tam * 0.7, tam * 0.55, nivel - 1, rng)





# ---------- HUMO Y BRASAS sobre el cráter ----------
func _crater_efectos() -> void:
	var borde_y: float = terreno.altura(_centro.x + 9.0 * _e, 0.0)
	var base := Vector3(_centro.x, maxf(LAVA_NIVEL, borde_y * 0.7) + 0.5, _centro.y)
	#var base := Vector3(_centro.x, LAVA_NIVEL + 0.5, _centro.y)

	# Brasas: salen de toda la superficie de lava y suben alto.
	var rampa_b := Gradient.new()
	rampa_b.set_color(0, Color(1.0, 0.8, 0.2, 1.0))
	rampa_b.set_color(1, Color(1.0, 0.2, 0.05, 0.0))
	var esf := SphereMesh.new()
	esf.radius = 0.14
	esf.height = 0.28
	esf.radial_segments = 6
	esf.rings = 3
	esf.material = _mat_particula(true)
	var b := CPUParticles3D.new()
	b.mesh = esf
	b.amount = 140
	b.lifetime = 4.0
	b.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	b.emission_sphere_radius = 11.0
	b.direction = Vector3.UP
	b.spread = 30.0
	b.initial_velocity_min = 6.0
	b.initial_velocity_max = 14.0
	b.gravity = Vector3(0, -1.5, 0)
	b.color_ramp = rampa_b
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.visibility_aabb = AABB(Vector3(-40, -10, -40), Vector3(80, 100, 80))
	b.position = base
	add_child(b)

	# Humo: una columna grande de bocanadas suaves que crecen y se desvanecen.
	var textura := GradientTexture2D.new()
	textura.fill = GradientTexture2D.FILL_RADIAL
	textura.fill_from = Vector2(0.5, 0.5)
	textura.fill_to = Vector2(0.5, 0.0)
	textura.width = 128
	textura.height = 128
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	textura.gradient = g

	var mat := StandardMaterial3D.new()
	mat.albedo_texture = textura
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var bocanada := QuadMesh.new()
	bocanada.size = Vector2(1, 1)
	bocanada.material = mat


	var rampa_h := Gradient.new()
	rampa_h.set_color(0, Color(0.55, 0.3, 0.2, 0.0))
	rampa_h.set_color(1, Color(0.12, 0.12, 0.12, 0.0))
	rampa_h.add_point(0.12, Color(0.35, 0.3, 0.28, 0.9))
	rampa_h.add_point(0.7, Color(0.2, 0.19, 0.19, 0.75))

	var crece := Curve.new()
	crece.add_point(Vector2(0.0, 0.4))
	crece.add_point(Vector2(1.0, 1.6))

	var h := CPUParticles3D.new()
	h.mesh = bocanada
	h.amount = 160
	h.lifetime = 14.0
	h.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	h.emission_sphere_radius = 11.0
	h.direction = Vector3(0.15, 1.0, 0.0)                   # sube y el viento la inclina un poco
	h.spread = 12.0
	h.initial_velocity_min = 3.0
	h.initial_velocity_max = 5.5
	h.gravity = Vector3.ZERO
	h.scale_amount_min = 14.0
	h.scale_amount_max = 17.0
	h.scale_amount_curve = crece
	h.color_ramp = rampa_h
	h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	h.visibility_aabb = AABB(Vector3(-50, -10, -50), Vector3(100, 140, 100))
	h.position = base
	add_child(h)


func _mat_particula(sin_luz: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true       # toma el color de la rampa
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if sin_luz:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m
