extends RefCounted

# Accumulate instances by mesh, then submit one MultiMesh for each silhouette.
var groups = {}
var local = Transform3D.IDENTITY
var material = StandardMaterial3D.new()

func _init():
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = .96

func add(kind,p,size,tint,rotation=Vector3.ZERO):
	if not groups.has(kind): groups[kind] = []
	var xform = Transform3D(Basis.from_euler(rotation).scaled_local(size),p)
	groups[kind].append([local*xform,Color(tint) if tint is String else tint])

func box(p,x,y,z,tint,rotation=Vector3.ZERO):
	add("box",p,Vector3(x,y,z),tint,rotation)

func cone(p,w,h,tint):
	add("cone",p,Vector3(w,h,w),tint)

func cylinder(p,w,h,tint):
	add("cylinder",p,Vector3(w,h,w),tint)

func shape(kind):
	if kind=="box": return BoxMesh.new()
	if kind=="stone":
		var sphere = SphereMesh.new()
		sphere.radial_segments = 6
		sphere.rings = 3
		sphere.height = 1
		return sphere
	var mesh = CylinderMesh.new()
	mesh.radial_segments = 9
	mesh.top_radius = 0 if kind=="cone" else .5
	mesh.bottom_radius = .5
	mesh.height = 1
	return mesh

func submit(parent):
	for kind in groups:
		var list = groups[kind]
		var instance = MultiMeshInstance3D.new()
		var mm = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = shape(kind)
		mm.instance_count = list.size()
		for i in list.size():
			mm.set_instance_transform(i,list[i][0])
			mm.set_instance_color(i,list[i][1])
		instance.multimesh = mm
		instance.material_override = material
		parent.add_child(instance)
	groups.clear()
