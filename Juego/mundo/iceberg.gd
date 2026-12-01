extends Node3D

@export var posicion_xz := Vector2(-34.0, -10.0)
@export var radio := 12.0
@export var altura_extra := 1.4
@export var opacidad := 0.9

@onready var terreno = $"../Terreno"

const ANILLOS := 15
const SEGMENTOS := 28

var tope_y := 0.0           # altura de la punta (la usa la escalera)
var radio_maximo := 0.0     # radio más ancho (la usa la escalera)
var _suelo := 0.0


func _ready() -> void:
	_suelo = maxf(terreno.altura(posicion_xz.x, posicion_xz.y), -1.0)
	var mi := MeshInstance3D.new()
	mi.mesh = _malla()
	mi.position = Vector3(posicion_xz.x, _suelo - radio * 0.15, posicion_xz.y)
	mi.add_to_group("solido")                     # pared: no se atraviesa
	mi.set_meta("radio", radio * 0.8)
	mi.set_meta("tope", 999.0)
	mi.set_meta("pisable", false)
	add_child(mi)
	_trex()


# Una esfera cuyos puntos se mueven con ruido y se estira hacia arriba.
func _malla() -> ArrayMesh:
	var ruido := FastNoiseLite.new()
	ruido.seed = 5
	ruido.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	ruido.fractal_type = FastNoiseLite.FRACTAL_FBM
	ruido.fractal_octaves = 3
	ruido.frequency = 1.4
	var base_y := _suelo - radio * 0.15

	var puntos := []
	for i in ANILLOS + 1:
		var th := PI * i / ANILLOS
		for j in SEGMENTOS + 1:
			var ph := TAU * j / SEGMENTOS
			var dir := Vector3(sin(th) * cos(ph), cos(th), sin(th) * sin(ph))
			var p := dir * radio * (1.0 + 0.25 * ruido.get_noise_3dv(dir))
			p.y *= altura_extra if p.y > 0.0 else 0.5
			puntos.append(p)
			tope_y = maxf(tope_y, base_y + p.y)
			radio_maximo = maxf(radio_maximo, Vector2(p.x, p.z).length())

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in ANILLOS:
		for j in SEGMENTOS:
			var tl: Vector3 = puntos[i * (SEGMENTOS + 1) + j + 1]
			var arr_der: Vector3 = puntos[i * (SEGMENTOS + 1) + j]
			var bl: Vector3 = puntos[(i + 1) * (SEGMENTOS + 1) + j + 1]
			var br: Vector3 = puntos[(i + 1) * (SEGMENTOS + 1) + j]
			_tri(st, tl, arr_der, br)
			_tri(st, tl, br, bl)
	st.generate_normals()
	var malla := st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	m.roughness = 0.1
	malla.surface_set_material(0, m)
	return malla


func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	for v in [a, b, c]:
		var k := clampf(-v.y / radio, 0.0, 1.0)
		var col := Color(0.78, 0.93, 1.0).lerp(Color(0.3, 0.6, 0.9), k)
		st.set_smooth_group(-1)                    # cara plana
		st.set_color(Color(col, opacidad))
		st.add_vertex(v)


# T-rex congelado hecho con cajas, dentro del hielo (mira hacia -Z).
func _trex() -> void:
	var t := Node3D.new()
	t.position = Vector3(posicion_xz.x, _suelo + 0.5, posicion_xz.y)
	t.rotation.y = 0.6
	t.scale = Vector3.ONE * 0.8
	add_child(t)
	var piel := StandardMaterial3D.new()
	piel.albedo_color = Color(0.32, 0.42, 0.28)
	piel.emission_enabled = true
	piel.emission = Color(0.2, 0.45, 0.8)
	piel.emission_energy_multiplier = 0.35
	_caja(t, Vector3(0, 4.2, 0), Vector3(2.2, 2.4, 4.0), piel)           # torso
	_caja(t, Vector3(0, 5.6, -2.2), Vector3(1.6, 2.0, 1.6), piel)        # cuello
	_caja(t, Vector3(0, 6.6, -3.4), Vector3(1.9, 1.6, 2.6), piel)        # cabeza
	_caja(t, Vector3(0, 4.0, 3.2), Vector3(1.6, 1.6, 2.5), piel)         # cola
	_caja(t, Vector3(0, 3.5, 5.5), Vector3(1.0, 1.0, 2.5), piel)
	for lado in [-1, 1]:
		_caja(t, Vector3(lado * 0.9, 1.7, 0.3), Vector3(0.9, 3.0, 1.0), piel)    # patas
		_caja(t, Vector3(lado * 0.8, 4.2, -1.9), Vector3(0.25, 0.9, 0.25), piel) # brazos


func _caja(padre: Node3D, pos: Vector3, tam: Vector3, mat: StandardMaterial3D) -> void:
	var b := BoxMesh.new()
	b.size = tam
	var mi := MeshInstance3D.new()
	mi.mesh = b
	mi.material_override = mat
	mi.position = pos
	padre.add_child(mi)
