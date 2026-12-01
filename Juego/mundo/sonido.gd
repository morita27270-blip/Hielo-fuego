extends Node

var _sonidos := {}
var _voces: Array[AudioStreamPlayer] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 6:                                   # 6 voces: pueden sonar varios a la vez
		var p := AudioStreamPlayer.new()
		add_child(p)
		_voces.append(p)
	# nombre = _onda(duración, frecuencia inicial, frecuencia final, cantidad de ruido)
	_sonidos["salto"] = _onda(0.18, 300.0, 700.0, 0.0)
	_sonidos["salto2"] = _onda(0.2, 450.0, 950.0, 0.0)
	_sonidos["llave"] = _onda(0.35, 900.0, 1800.0, 0.0)
	_sonidos["dano"] = _onda(0.4, 220.0, 60.0, 0.4)
	_sonidos["pisoton"] = _onda(0.15, 500.0, 150.0, 0.1)
	_sonidos["ganar"] = _onda(0.9, 523.0, 1047.0, 0.0)
	_sonidos["perder"] = _onda(0.9, 400.0, 100.0, 0.2)
	var musica := AudioStreamPlayer.new()
	musica.stream = _musica()
	musica.volume_db = -14.0
	add_child(musica)
	musica.play()


func tocar(nombre: String, vol_db := 0.0, tono := 1.0) -> void:
	if not _sonidos.has(nombre):
		return
	for p in _voces:
		if not p.playing:
			p.stream = _sonidos[nombre]
			p.volume_db = vol_db
			p.pitch_scale = tono
			p.play()
			return


# Un seno cuya frecuencia barre de f0 a f1, con envolvente y algo de ruido.
func _onda(dur: float, f0: float, f1: float, ruido: float) -> AudioStreamWAV:
	var tasa := 22050
	var n := int(dur * tasa)
	var datos := PackedByteArray()
	datos.resize(n * 2)
	var fase := 0.0
	for i in n:
		var t := float(i) / n
		fase += TAU * lerpf(f0, f1, t) / tasa
		var env := minf(t * 30.0, 1.0) * pow(1.0 - t, 2.0)      # ataque rápido, caída suave
		var s := (sin(fase) * (1.0 - ruido) + randf_range(-1.0, 1.0) * ruido) * env * 0.5
		datos.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 32767.0))
	return _wav(datos, false)


func _wav(datos: PackedByteArray, repetir: bool) -> AudioStreamWAV:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = 22050
	w.data = datos
	if repetir:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = int(datos.size() * 0.5)
	return w


# "Jingle Bells": [nota MIDI, duración en tiempos]. f = 440 · 2^((m − 69)/12)
func _musica() -> AudioStreamWAV:
	var tasa := 22050
	var beat := 0.4
	var melodia := [
		[64, 1], [64, 1], [64, 2], [64, 1], [64, 1], [64, 2],
		[64, 1], [67, 1], [60, 1.5], [62, 0.5], [64, 4],
		[65, 1], [65, 1], [65, 1.5], [65, 0.5],
		[65, 1], [64, 1], [64, 1], [64, 0.5], [64, 0.5],
		[64, 1], [62, 1], [62, 1], [64, 1], [62, 2], [67, 2],
	]
	var total := 0.0
	for nota in melodia:
		total += nota[1]
	var n := int(total * beat * tasa)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var inicio := 0.0
	for nota in melodia:
		var f: float = 440.0 * pow(2.0, (float(nota[0]) - 69.0) / 12.0)
		var dur: float = float(nota[1]) * beat
		var a := int(inicio * tasa)
		for i in int((dur + 0.4) * tasa):
			if a + i >= n:
				break
			var t := float(i) / tasa
			var env := minf(t * 200.0, 1.0) * exp(-t * 5.0)
			buf[a + i] += (sin(TAU * f * t) + 0.3 * sin(TAU * f * 2.0 * t)) * env * 0.3
		inicio += dur
	var datos := PackedByteArray()
	datos.resize(n * 2)
	for i in n:
		datos.encode_s16(i * 2, int(clampf(buf[i], -1.0, 1.0) * 32767.0))
	return _wav(datos, true)
