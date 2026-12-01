extends Camera3D

@export var seguimiento := 6.0         # Hechizo: duplícalo a 12
@export var distancia := 9.0
@export var altura_foco := 1.5
@export var sensibilidad := 0.004
@export var velocidad_giro := 2.0      # giro con Q/E

@onready var objetivo = $"../Personaje"
@onready var terreno = $"../Mundo/Terreno"

var yaw := 0.0          # giro horizontal alrededor del personaje
var pitch := 0.4        # inclinación
var foco := Vector3.ZERO


func _ready() -> void:
	foco = objetivo.global_position + Vector3.UP * altura_foco


func _unhandled_input(evento: InputEvent) -> void:
	if evento is InputEventMouseButton and evento.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if evento is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= evento.relative.x * sensibilidad
		pitch = clampf(pitch + evento.relative.y * sensibilidad, 0.1, 1.2)


func _process(dt: float) -> void:
	if Input.is_physical_key_pressed(KEY_Q):
		yaw += velocidad_giro * dt
	if Input.is_physical_key_pressed(KEY_E):
		yaw -= velocidad_giro * dt

	# El foco sigue al personaje con suavizado que no depende de los fps.
	var meta: Vector3 = objetivo.global_position + Vector3.UP * altura_foco
	foco = foco.lerp(meta, 1.0 - exp(-seguimiento * dt))

	# Órbita: un vector hacia atrás, inclinado por pitch y girado por yaw.
	var desplazamiento := Vector3(0, 0, distancia)
	desplazamiento = desplazamiento.rotated(Vector3.RIGHT, -pitch)
	desplazamiento = desplazamiento.rotated(Vector3.UP, yaw)
	var pos := foco + desplazamiento
	pos.y = maxf(pos.y, terreno.altura(pos.x, pos.z) + 1.0)    # no se mete bajo el terreno
	global_position = pos
	look_at(foco)
