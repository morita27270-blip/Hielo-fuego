extends Node3D

@export var angulo_inicio_grados := -60.0   # donde empieza (lado de la sombra)
@export var sentido := -1.0                 # -1 o 1: hacia dónde gira
@export var vueltas := 1.0
@export var paso_altura := 1.2              # tu salto llega a ~2.1
@export var radio_plataforma := 1.7
@export var margen := 3.5                   # distancia entre el hielo y las plataformas

@onready var iceberg = $"../Iceberg"
@onready var terreno = $"../Terreno"

var puntos: Array[Vector3] = []             # el juego pone llaves aquí
var cima := Vector3.ZERO


func _ready() -> void:
	call_deferred("_construir")             # espera a que el iceberg ya exista


func _construir() -> void:
	var c: Vector2 = iceberg.posicion_xz
	var r_esp: float = iceberg.radio_maximo + margen
	var ang0 := deg_to_rad(angulo_inicio_grados)
	var p0 := c + Vector2.from_angle(ang0) * r_esp
	var h0: float = maxf(terreno.altura(p0.x, p0.y), 0.2) + paso_altura
	var h1: float = iceberg.tope_y - 1.0

	# Suficientes plataformas para subir y para que no queden muy lejos entre sí.
	var n := maxi(ceili((h1 - h0) / paso_altura), ceili(TAU * vueltas * r_esp / 5.5))
	for i in n + 1:
		var f := float(i) / n
		var a := ang0 + sentido * TAU * vueltas * f
		var p := c + Vector2.from_angle(a) * r_esp
		var y := maxf(lerpf(h0, h1, f), terreno.altura(p.x, p.y) + 0.8)
		_plataforma(Vector3(p.x, y, p.y), 2.6 if i == n else radio_plataforma)
	cima = puntos[puntos.size() - 1]


func _plataforma(pos: Vector3, radio: float) -> void:
	var cil := CylinderMesh.new()
	cil.top_radius = radio
	cil.bottom_radius = radio * 0.75
	cil.height = 0.5
	cil.radial_segments = 8
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.75, 0.92, 1.0)
	mat.roughness = 0.15
	mat.emission_enabled = true
	mat.emission = Color(0.3, 0.65, 1.0)
	mat.emission_energy_multiplier = 0.5
	var mi := MeshInstance3D.new()
	mi.mesh = cil
	mi.material_override = mat
	mi.position = Vector3(pos.x, pos.y - 0.25, pos.z)     # pos.y es la cara de arriba
	mi.add_to_group("solido")
	mi.set_meta("radio", radio)
	mi.set_meta("tope", pos.y)
	mi.set_meta("pisable", true)   
	mi.set_meta("base", pos.y - 0.5)                      # parte baja: se puede pasar por debajo                       # te puedes parar encima
	add_child(mi)
	puntos.append(pos)
