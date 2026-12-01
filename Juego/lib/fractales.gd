# Fractales: formas que se repiten a sí mismas en cada escala. Koch usa
# recursión; Sierpinski aplica tres matrices una y otra vez (un sistema de
# funciones iteradas, IFS), con las matrices de la Misión 7.
const Matrices := preload("res://lib/matrices.gd")


# El triángulo equilátero de lado 1 con el que empieza Sierpinski. La punta va
# hacia arriba: en Godot eso es una y negativa.
static func triangulo_base() -> PackedVector2Array:
	return PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(0.5, -sqrt(3.0) / 2.0)])


# La curva de Koch entre a y b con n niveles: una polilínea de 4^n tramos, es
# decir, 4^n + 1 puntos. Cada tramo se cambia por cuatro tramos de un tercio del
# largo, con una punta en el medio. Los extremos a y b no se mueven.
static func koch(a: Vector2, b: Vector2, n: int) -> PackedVector2Array:
	# Caso base: sin niveles, la curva es el tramo recto.
	if n == 0:
		return PackedVector2Array([a, b])
	var tercio := (b - a) / 3.0
	var p1 := a + tercio
	var p3 := a + tercio * 2.0
	var punta := p1 + tercio.rotated(-PI / 3.0)
	var resultado := koch(a, p1, n - 1)
	# Cada parte nueva empieza donde terminó la anterior: se salta su primer punto.
	for parte in [koch(p1, punta, n - 1), koch(punta, p3, n - 1), koch(p3, b, n - 1)]:
		resultado.append_array(parte.slice(1))
	return resultado


# Lo que mide una polilínea: la suma de lo que mide cada tramo.
static func longitud(polilinea: PackedVector2Array) -> float:
	var total := 0.0
	for i in range(1, polilinea.size()):
		total += polilinea[i].distance_to(polilinea[i - 1])
	return total


# Las tres matrices de Sierpinski: cada una contrae el triángulo a la mitad hacia
# uno de sus vértices. Primero escalar a 0.5, después trasladar la mitad del vértice.
static func mapas_sierpinski() -> Array:
	var mapas := []
	for vertice in triangulo_base():
		mapas.append(Matrices.componer([Matrices.escalar(Vector2(0.5, 0.5)), Matrices.trasladar(vertice * 0.5)]))
	return mapas


# Los triángulos de Sierpinski con n niveles: 3^n triángulos de lado 1 / 2^n.
# Cada nivel aplica las tres matrices a todos los triángulos del nivel anterior.
static func sierpinski(n: int) -> Array:
	var triangulos := [triangulo_base()]
	var mapas := mapas_sierpinski()
	for _nivel in range(n):
		var siguientes := []
		for triangulo in triangulos:
			for mapa in mapas:
				var nuevo := PackedVector2Array()
				for punto in triangulo:
					nuevo.append(Matrices.aplicar(mapa, punto))
				siguientes.append(nuevo)
		triangulos = siguientes
	return triangulos


# La dimensión de similitud: con n_copias copias de razón r, vale log(n) / log(1 / r).
static func dimension(n_copias: float, razon: float) -> float:
	return log(n_copias) / log(1.0 / razon)
