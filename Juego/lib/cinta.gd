# Convierte una polilínea en una cinta de triángulos pegada al terreno.
static func malla(poli: PackedVector2Array, ancho: float, terreno, sobre: float, minimo: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := poli.size()
	var izq := PackedVector3Array()
	var der := PackedVector3Array()
	for i in n:
		var a := poli[maxi(i - 1, 0)]
		var b := poli[mini(i + 1, n - 1)]
		var tang := (b - a).normalized()
		var nor := Vector2(-tang.y, tang.x)            # perpendicular
		var l := poli[i] + nor * ancho * 0.5
		var r := poli[i] - nor * ancho * 0.5
		izq.append(Vector3(l.x, maxf(terreno.altura(l.x, l.y), minimo) + sobre, l.y))
		der.append(Vector3(r.x, maxf(terreno.altura(r.x, r.y), minimo) + sobre, r.y))
	for i in n - 1:
		for v in [izq[i], der[i], izq[i + 1], izq[i + 1], der[i], der[i + 1]]:
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
	return st.commit()


# Borra árboles y rocas que quedaron encima de la curva.
static func limpiar(deco: Node, poli: PackedVector2Array, margen: float) -> void:
	if deco == null:
		return
	for n in deco.get_children():
		var n3 := n as Node3D
		if n3 == null:
			continue
		var p := Vector2(n3.position.x, n3.position.z)
		for q in poli:
			if p.distance_to(q) < margen:
				n3.queue_free()
				break
