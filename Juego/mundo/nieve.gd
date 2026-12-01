extends Node3D


func _ready() -> void:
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
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	var copo := QuadMesh.new()
	copo.size = Vector2(0.22, 0.22)
	copo.material = mat

	var n := CPUParticles3D.new()
	n.mesh = copo
	n.amount = 1500
	n.lifetime = 6.0
	n.preprocess = 6.0                       # al arrancar ya hay nieve cayendo
	n.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	n.emission_box_extents = Vector3(26.0, 0.5, 50.0)
	n.direction = Vector3(-0.25, -1.0, 0.0)
	n.spread = 18.0
	n.initial_velocity_min = 5.0
	n.initial_velocity_max = 8.5
	n.gravity = Vector3.ZERO
	n.scale_amount_min = 0.6
	n.scale_amount_max = 1.6
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.visibility_aabb = AABB(Vector3(-70, -10, -60), Vector3(80, 60, 120))
	n.position = Vector3(-30.0, 30.0, 0.0)   # solo sobre el lado del hielo
	add_child(n)
