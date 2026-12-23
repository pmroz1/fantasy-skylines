extends CPUParticles3D

func _init():
	amount = 17
	lifetime = 2.6
	preprocess = 2.6
	local_coords = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	direction = Vector3(.35,1,0)
	spread = 12
	initial_velocity_min = .32
	initial_velocity_max = .49
	gravity = Vector3(.21,-.062,0)
	scale_amount_min = .17
	scale_amount_max = .4
	scale_amount_curve = Curve.new()
	scale_amount_curve.add_point(Vector2(0,.15))
	scale_amount_curve.add_point(Vector2(1,1))
	color_ramp = Gradient.new()
	color_ramp.colors = PackedColorArray([Color("eedcd961"),Color("e2d9d600")])
	var shape = SphereMesh.new()
	shape.radial_segments = 8
	shape.rings = 4
	shape.height = 1
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shape.material = mat
	mesh = shape
