extends Control

@onready var juego = $"../Juego"
@onready var personaje = $"../Personaje"


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_dt: float) -> void:
	queue_redraw()


func _draw() -> void:
	var f := ThemeDB.fallback_font
	var tam := get_viewport_rect().size

	draw_rect(Rect2(12, 12, 300, 92), Color(0, 0, 0, 0.45))
	draw_string(f, Vector2(24, 40), "Puntaje: %d" % juego.puntaje, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.WHITE)
	draw_string(f, Vector2(24, 64), "Llaves: %d/%d" % [juego.recogidas, juego.total_llaves], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.7, 0.9, 1.0))

	# Tiempo: el matiz (HSV) va de verde (0.33) a rojo (0.0) según lo que queda.
	var frac := clampf(juego.tiempo / juego.tiempo_total, 0.0, 1.0)
	var color_t := Color.from_hsv(0.33 * frac, 0.9, 1.0)
	draw_string(f, Vector2(24, 92), "Tiempo: %d s" % int(ceil(juego.tiempo)), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, color_t)
	draw_rect(Rect2(170, 78, 130 * frac, 12), color_t)
	draw_rect(Rect2(170, 78, 130, 12), Color(1, 1, 1, 0.5), false, 1.5)

	# Vidas: corazones con dos círculos y un triángulo.
	for i in 3:
		var c := Vector2(tam.x - 40 - i * 42, 36)
		var col := Color(0.95, 0.2, 0.3) if i < personaje.vidas else Color(0.3, 0.3, 0.3)
		draw_circle(c + Vector2(-6, -4), 7, col)
		draw_circle(c + Vector2(6, -4), 7, col)
		draw_colored_polygon(PackedVector2Array([c + Vector2(-13, -1), c + Vector2(13, -1), c + Vector2(0, 16)]), col)
	# Pantallas de fin: un cartel con borde y la frase según el resultado.
	if juego.estado != 0:
		var ganaste: bool = juego.estado == 1
		var acento := Color(0.45, 0.95, 0.6) if ganaste else Color(1.0, 0.4, 0.35)
		var titulo := "¡MISIÓN CUMPLIDA!" if ganaste else "FIN DEL JUEGO"
		var frase := "Todas las llaves son tuyas." if ganaste else "Esta vez la isla ganó."
		if not ganaste:
			frase = "Se acabó el tiempo." if juego.tiempo <= 0.0 else "Te quedaste sin vidas."

		draw_rect(Rect2(Vector2.ZERO, tam), Color(0, 0, 0, 0.55))             # oscurece el fondo
		var cartel := Rect2(tam.x * 0.5 - 260, tam.y * 0.5 - 130, 520, 260)
		draw_rect(cartel, Color(0.06, 0.09, 0.15, 0.95))                       # fondo del cartel
		draw_rect(cartel, acento, false, 4.0)                                  # borde de color
		draw_rect(Rect2(cartel.position.x, cartel.position.y, 520, 10), acento) # franja superior

		var cx := cartel.position.x
		var cy := cartel.position.y
		draw_string(f, Vector2(cx, cy + 75), titulo, HORIZONTAL_ALIGNMENT_CENTER, 520, 44, acento)
		draw_string(f, Vector2(cx, cy + 112), frase, HORIZONTAL_ALIGNMENT_CENTER, 520, 20, Color(0.85, 0.9, 1.0))
		draw_string(f, Vector2(cx, cy + 165), "Puntaje: %d     Llaves: %d/%d" % [juego.puntaje, juego.recogidas, juego.total_llaves], HORIZONTAL_ALIGNMENT_CENTER, 520, 22, Color.WHITE)
		draw_string(f, Vector2(cx, cy + 225), "Pulsa R para volver a jugar", HORIZONTAL_ALIGNMENT_CENTER, 520, 18, Color(0.7, 0.75, 0.85))
