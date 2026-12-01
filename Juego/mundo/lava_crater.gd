extends Node3D

@export var radio := 13.5
@export var nivel := 12.8          # altura de la lava (si la cambias, cambia LAVA_NIVEL en personaje.gd)

@onready var terreno = $"../Terreno"


func _ready() -> void:
	var disco := CylinderMesh.new()
	disco.top_radius = radio
	disco.bottom_radius = radio
	disco.height = 0.05
	disco.radial_segments = 64
	disco.cap_bottom = false
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/lava.gdshader")
	mat.set_shader_parameter("escala", 0.25)
	var mi := MeshInstance3D.new()
	mi.mesh = disco
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(15.0 * terreno.ESCALA, nivel, 0.0)
	add_child(mi)
	_humo(mi.position + Vector3(0, 1.0, 0))


# Humo: cuadritos que miran a la cámara, con textura radial, que suben y se desvanecen.
func _humo(base: Vector3) -> void:
	var tex := GradientTexture2D.new()
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	tex.gradient = g
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	var quad := QuadMesh.new()
	quad.material = mat
	var rampa := Gradient.new()
	rampa.set_color(0, Color(0.35, 0.3, 0.28, 0.0))
	rampa.set_color(1, Color(0.15, 0.15, 0.15, 0.0))
	rampa.add_point(0.15, Color(0.35, 0.3, 0.28, 0.8))
	var h := CPUParticles3D.new()
	h.mesh = quad
	h.amount = 70
	h.lifetime = 12.0
	h.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	h.emission_sphere_radius = 9.0
	h.direction = Vector3(0.15, 1.0, 0.0)
	h.spread = 12.0
	h.initial_velocity_min = 3.0
	h.initial_velocity_max = 5.0
	h.gravity = Vector3.ZERO
	h.scale_amount_min = 12.0
	h.scale_amount_max = 22.0
	h.color_ramp = rampa
	h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	h.visibility_aabb = AABB(Vector3(-50, -10, -50), Vector3(100, 140, 100))
	h.position = base
	add_child(h)
