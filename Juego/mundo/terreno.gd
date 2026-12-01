extends MeshInstance3D

const ESCALA := 2.0             # sube este número para una isla más grande
const TAM := 70.0 * ESCALA      # lado de la isla
const DIV := 120                # celdas por lado
const ALTURA_VOLCAN := 8.0

const HIELO := Color(0.82, 0.93, 1.0)
const ROCA := Color(0.2, 0.11, 0.1)
const LAVA := Color(1.0, 0.35, 0.05)


func _ready() -> void:
	mesh = _construir()


# Altura del terreno en el mundo: izquierda hielo, derecha volcán.
func altura(x: float, z: float) -> float:
	return _altura_base(x / ESCALA, z / ESCALA)


func _altura_base(x: float, z: float) -> float:
	var hielo := sin(x * 0.3) * cos(z * 0.3) * 1.2 + 1.5
	var d := Vector2(x - 15.0, z).length()
	var volcan := ALTURA_VOLCAN * exp(-pow((d - 9.0) / 5.0, 2.0)) - 3.0 * exp(-pow(d / 4.0, 2.0))
	var h := lerpf(hielo, volcan, smoothstep(-1.0, 3.0, x))
	var borde := 1.0 - smoothstep(22.0, 29.0, Vector2(x, z).length())   # la isla se hunde en la orilla
	return lerpf(-3.0, h, borde)


# Normal por pendiente (diferencias finitas).
func _normal(x: float, z: float) -> Vector3:
	var e := 0.5 * ESCALA
	return Vector3(
		altura(x - e, z) - altura(x + e, z),
		2.0 * e,
		altura(x, z - e) - altura(x, z + e)
	).normalized()


func _color(x: float, y: float, z: float) -> Color:
	var lado := smoothstep(0.0, 3.0, x / ESCALA)    # 0 = hielo, 1 = volcán
	var c := HIELO.lerp(ROCA, lado)
	if y < 0.0 and Vector2(x - 15.0 * ESCALA, z).length() < 10.0 * ESCALA:   # solo el cráter
		c = c.lerp(LAVA, clampf(-y / 2.0, 0.0, 1.0))
	return c

func _construir() -> ArrayMesh:
	var vertices := PackedVector3Array()
	var normales := PackedVector3Array()
	var colores := PackedColorArray()
	var indices := PackedInt32Array()
	var paso := TAM / DIV

	for i in range(DIV + 1):
		for j in range(DIV + 1):
			var x := -TAM / 2.0 + i * paso
			var z := -TAM / 2.0 + j * paso
			var y := altura(x, z)
			vertices.append(Vector3(x, y, z))
			normales.append(_normal(x, z))
			colores.append(_color(x, y, z))

	# Cada celda son dos triángulos.
	for i in DIV:
		for j in DIV:
			var a := i * (DIV + 1) + j
			var b := a + 1
			var c := a + (DIV + 1)
			var d := c + 1
			indices.append_array([a, c, b, b, c, d])

	var arreglos := []
	arreglos.resize(Mesh.ARRAY_MAX)
	arreglos[Mesh.ARRAY_VERTEX] = vertices
	arreglos[Mesh.ARRAY_NORMAL] = normales
	arreglos[Mesh.ARRAY_COLOR] = colores
	arreglos[Mesh.ARRAY_INDEX] = indices

	var malla := ArrayMesh.new()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arreglos)
	var material := ShaderMaterial.new()
	material.shader = load("res://shaders/bandas.gdshader")
	malla.surface_set_material(0, material)
	return malla
