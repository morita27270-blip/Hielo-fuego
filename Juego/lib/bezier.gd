class_name Bezier
extends RefCounted

# Un nivel de De Casteljau: entre cada pareja de puntos vecinos, el punto que
# está a la fracción t del camino. Con n puntos salen n - 1.
static func _siguiente_nivel(nivel: Array, t: float) -> Array:
	var resultado := []
	for i in range(nivel.size() - 1):
		resultado.append(nivel[i] * (1.0 - t) + nivel[i + 1] * t)
	return resultado


# El punto de la curva en el parámetro t (de 0 a 1): se repite el nivel hasta
# que quede un solo punto.
static func bezier(puntos: Array, t: float) -> Vector2:
	if puntos.is_empty():
		return Vector2.ZERO
	var nivel := puntos.duplicate()
	for _paso in range(puntos.size() - 1):
		nivel = _siguiente_nivel(nivel, t)
	return nivel[0]


# La curva como una polilínea: n tramos, así que n + 1 puntos, con t = 0, 1/n, 2/n... 1.
static func muestrear(puntos: Array, n: int) -> PackedVector2Array:
	var polilinea := PackedVector2Array()
	for i in range(n + 1):
		polilinea.append(bezier(puntos, float(i) / n))
	return polilinea


# Calcula la longitud total de la polilínea sumando la distancia entre cada par de puntos consecutivos.
static func largo(polilinea: PackedVector2Array) -> float:
	var total := 0.0
	for i in range(polilinea.size() - 1):
		total += polilinea[i].distance_to(polilinea[i + 1])
	return total


# Encuentra el punto sobre la polilínea que se encuentra a una distancia acumulada 'd'.
static func punto_a_distancia(polilinea: PackedVector2Array, d: float) -> Vector2:
	if polilinea.is_empty():
		return Vector2.ZERO
	if d <= 0.0:
		return polilinea[0]
	
	var acumulada := 0.0
	for i in range(polilinea.size() - 1):
		var p0 := polilinea[i]
		var p1 := polilinea[i + 1]
		var tramo := p0.distance_to(p1)
		
		if acumulada + tramo >= d:
			var t_local := (d - acumulada) / tramo if tramo > 0.0 else 0.0
			return p0.lerp(p1, t_local)
		acumulada += tramo
		
	return polilinea[polilinea.size() - 1]


# Vector tangente a la curva en el parámetro t, calculado mediante diferencias finitas.
static func tangente(puntos: Array, t: float) -> Vector2:
	var dt := 0.001
	var t_adelante = min(t + dt, 1.0)
	var t_atras = max(t - dt, 0.0)
	
	if t_adelante == t_atras:
		return Vector2.RIGHT
		
	var p_adelante := bezier(puntos, t_adelante)
	var p_atras := bezier(puntos, t_atras)
	
	return (p_adelante - p_atras).normalized()
