extends RefCounted

const Streets = preload("../streets.gd")
const Town = preload("../town.gd")
const PAVING = preload("paving.gdshader")
const WIDTH = .35
var surface = SurfaceTool.new()
var used = false

func _init():
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_normal(Vector3.UP)

func triangle(a,b,c,h):
	if (b-a).cross(c-a)<0:
		var old = a
		a = b
		b = old
	for v in [a,b,c]: surface.add_vertex(Streets.world(v,h))
	used = true

func cap(p,r,h):
	for j in 12:
		triangle(p,p+Vector2.RIGHT.rotated(j*PI/6)*r,p+Vector2.RIGHT.rotated((j+1)*PI/6)*r,h)

func stroke(line,width=WIDTH,h=.025):
	var r = width*.5
	if line.size()==1:
		cap(line[0],r,h)
		return
	var before = Vector2.ZERO
	for j in range(1,line.size()):
		var a = line[j-1]
		var b = line[j]
		if a.is_equal_approx(b): continue
		var n = a.direction_to(b).orthogonal()*r
		if j>1:
			triangle(a,a+n,a+before,h)
			triangle(a,a-n,a-before,h)
		triangle(a+n,a-n,b+n,h)
		triangle(b+n,a-n,b-n,h)
		before = n
	cap(line[0],r,h)
	cap(line[-1],r,h)

func finish(parent,tint=""):
	if not used: return
	var obj = MeshInstance3D.new()
	obj.mesh = surface.commit()
	obj.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if tint:
		var mat = StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.no_depth_test = true
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(tint)
		obj.material_override = mat
	else:
		var mat = ShaderMaterial.new()
		mat.shader = PAVING
		obj.material_override = mat
	parent.add_child(obj)

func draw_town(parent,t,net):
	for p in t.cells:
		if t.cells[p]!="Road": continue
		var a = Streets.center(p)
		cap(a,.185,.025)
		for d in [Vector2i.RIGHT,Vector2i.DOWN]:
			if t.cells.get(p+d)=="Road": stroke([a,Streets.center(p+d)])
	for line in t.streets: stroke(line)
	for p in net.doors:
		stroke([net.doors[p],Vector2(p)],.156,.019)
	for p in net.ramps:
		stroke([net.ramps[p],Vector2(6+.52*signi(p.x-6),p.y)],.402)
	finish(parent)
