extends CanvasLayer

# static: se conserva al reiniciar la escena, así R no vuelve a mostrar el inicio.
static var ya_jugo := false

var _inicio: Control
var _pausa: Control


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS     # sigue funcionando con el juego pausado
	layer = 20
	_inicio = _panel("ISLA HIELO Y FUEGO",
		"Junta las 10 llaves antes de que se acabe el tiempo\n\nWASD o flechas: mover   Espacio: saltar (doble salto)\nMouse o Q / E: girar la cámara   Esc o P: pausa   R: reiniciar\nPisa dos veces a las tortugas para vencerlas",
		[["Jugar", _jugar], ["Salir", _salir]])
	_pausa = _panel("PAUSA", "", [["Reanudar", _reanudar], ["Reiniciar", _reiniciar], ["Salir", _salir]])
	_inicio.visible = not ya_jugo
	_pausa.visible = false
	if not ya_jugo:
		get_tree().paused = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	# Derechos de autor, letra chica.
	var derechos := Label.new()
	derechos.text = "© 2026 Tu Nombre · Proyecto final de Graficación"
	derechos.add_theme_font_size_override("font_size", 13)
	derechos.add_theme_color_override("font_color", Color(0.75, 0.82, 0.95, 0.65))
	derechos.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	derechos.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	derechos.grow_vertical = Control.GROW_DIRECTION_BEGIN
	derechos.offset_right = -14
	derechos.offset_bottom = -10
	_inicio.add_child(derechos)


# Arma un panel con título, texto y botones: botones = [["texto", función], ...]
func _panel(titulo: String, texto: String, botones: Array) -> Control:
	var raiz := Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(raiz)
	var fondo := ColorRect.new()
	fondo.color = Color(0.05, 0.08, 0.14, 0.85)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.add_child(fondo)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.add_child(centro)
	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", 14)
	centro.add_child(caja)

	var t := Label.new()
	t.text = titulo
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 50)
	t.add_theme_color_override("font_color", Color(1.0, 0.8, 0.4))
	caja.add_child(t)
	if texto != "":
		var sub := Label.new()
		sub.text = texto
		sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sub.add_theme_font_size_override("font_size", 18)
		sub.add_theme_color_override("font_color", Color(0.75, 0.88, 1.0))
		caja.add_child(sub)
	for b in botones:
		var boton := Button.new()
		boton.text = b[0]
		boton.custom_minimum_size = Vector2(280, 54)
		boton.add_theme_font_size_override("font_size", 24)
		boton.pressed.connect(b[1])
		caja.add_child(boton)
	return raiz


func _input(evento: InputEvent) -> void:
	if not (evento is InputEventKey and evento.pressed and not evento.echo):
		return
	if evento.keycode != KEY_ESCAPE and evento.keycode != KEY_P:
		return
	if _inicio.visible:
		return
	if _pausa.visible:
		_reanudar()
	elif get_node("../Juego").estado == 0:      # no se pausa en ganaste / perdiste
		get_tree().paused = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_pausa.visible = true


func _jugar() -> void:
	ya_jugo = true
	_inicio.visible = false
	get_tree().paused = false


func _reanudar() -> void:
	_pausa.visible = false
	get_tree().paused = false


func _reiniciar() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func _salir() -> void:
	get_tree().quit()                           # en el navegador no cierra la pestaña
