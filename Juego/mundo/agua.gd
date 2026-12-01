extends MeshInstance3D


func _ready() -> void:
	var plano := PlaneMesh.new()
	plano.size = Vector2(800, 800)
	plano.subdivide_width = 200
	plano.subdivide_depth = 200
	mesh = plano
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/agua.gdshader")
	material_override = m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
