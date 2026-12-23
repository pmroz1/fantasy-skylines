extends RefCounted

const Batch = preload("batch.gd")
const River = preload("river.gdshader")
const EXTENT = 22
const DIVS = 220
var noise = FastNoiseLite.new()
var rng = RandomNumberGenerator.new()
var colours
var hill
var frontier = false

func setup(is_hill, season,wide=false,town=0):
	frontier = wide
	hill = is_hill
	noise.seed = 572 if hill else 345
	if town>=2: noise.seed += 37*town
	noise.frequency = .29
	rng.seed = noise.seed
	colours = [
		["78854a","455033","779142","a7a752","e0cba9"],
		["93954a","626839","60803c","a0ac4a","cfb75a"],
		["a48a53","6b633e","a95929","c38b37","b54226"],
		["d0d5cf","868e85","53684e","9aa48a","dfdfd1"]][season]

func river_x(z):
	return .045*sin(z*2.1)+sin(z*.54)*minf(2.5,maxf(0,abs(z)-(7.5 if frontier else 4.5))*.37)

func radius(z):
	return .50+.043*sin(z*3.4)+.065*maxf(0,abs(z)-(7.5 if frontier else 4.5))

func height(x,z):
	var margin = maxf(abs(x)-6.5,abs(z)-4.5)
	if frontier: margin = maxf(abs(x)-10.5,abs(z)-7.5)
	var lift = smoothstep(0,7,margin)
	var n = noise.get_noise_2d(x,z)
	var bank = abs(x-river_x(z))-radius(z)
	return lerpf(-.36,lift*(1.55+2.6*n)+.013*n,smoothstep(-.2,.095,bank))

func draw_ground(parent):
	var surface = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in DIVS+1:
		var z = -EXTENT + row*.2
		for col in DIVS+1:
			var x = -EXTENT + col*.2
			var y = height(x,z)
			var n = noise.get_noise_2d(x*.9,z*.9)+.25*noise.get_noise_2d(x*4,z*4)
			var grass = Color(colours[0]).lerp(Color(colours[1]),clampf(.42+n,0,1))
			if hill: grass = grass.lerp(Color("445444"),.21)
			if abs(x-river_x(z))-radius(z)<.13: grass = Color("7a715c")
			surface.set_color(grass.lightened(rng.randf_range(-.045,.04)))
			surface.add_vertex(Vector3(x,y,z))
			if row and col:
				var p = row*(DIVS+1)+col
				for idx in [p-DIVS-2,p-DIVS-1,p,p-DIVS-2,p,p-1]: surface.add_index(idx)
	surface.generate_normals()
	var land = MeshInstance3D.new()
	land.mesh = surface.commit()
	var mat = ShaderMaterial.new()
	mat.shader = preload("grass.gdshader")
	land.material_override = mat
	parent.add_child(land)
	var flow = SurfaceTool.new()
	flow.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 441:
		var z = -EXTENT+j*.1
		for side in [-1,1]:
			flow.set_uv(Vector2((side+1)*.5,z))
			flow.add_vertex(Vector3(river_x(z)+side*(radius(z)+.055),-.103,z))
		if j>0:
			var i = j*2
			for idx in [i-2,i-1,i+1,i-2,i+1,i]: flow.add_index(idx)
	flow.generate_normals()
	var stream = MeshInstance3D.new()
	stream.mesh = flow.commit()
	var water = ShaderMaterial.new()
	water.shader = River
	stream.material_override = water
	parent.add_child(stream)

func tree(b,p,h,pine):
	b.box(p+Vector3.UP*h*.25,.075,h*.55,.075,"58412b")
	if pine:
		var base = Color("214637").lerp(Color("495635"),rng.randf())
		for j in 3:
			b.cone(p+Vector3.UP*h*(.41+j*.18),h*(.52-.112*j),h*.51,base.lightened(.044*j))
	else:
		var leaf = Color(colours[rng.randi_range(2,4)])
		for j in 5:
			var offset = Vector3(sin(j*2.4)*.17,.54+.068*j,cos(j*2.4)*.16)
			b.add("stone",p+offset*h,Vector3(.51,.52,.52)*h,leaf.darkened(.24-.055*j))

func scenery(parent):
	draw_ground(parent)
	var b = Batch.new()
	for i in 2350:
		var x = rng.randf_range(-17,17)
		var z = rng.randf_range(-16,16)
		if frontier and abs(x)<10.93 and abs(z)<7.96: continue
		if abs(x)<6.95 and abs(z)<5.05: continue
		if x>1.7 and x<4.96 and z< -4.7 and z> -7.3: continue
		if x> -6.9 and x< -1.35 and z< -4.5 and z> -7.94: continue
		if x>6.48 and x<7.6 and abs(z)<5.4: continue
		if abs(x-river_x(z))-radius(z)<.36 or noise.get_noise_2d(x*.65,z*.65)<-.16: continue
		var p = Vector3(x,height(x,z)-.13,z)
		var h = rng.randf_range(.65,1.95)
		if z>4.5 and z<8: h *= .72
		tree(b,p,h,rng.randf()<(.88 if hill else .6))
	for i in 475:
		var z = rng.randf_range(-13,13)
		var x = river_x(z)+(radius(z)+rng.randf_range(-.065,.105))*([-1,1][i%2])
		var h = rng.randf_range(.045,.19)
		b.add("stone",Vector3(x,-.063,z),Vector3(h,h*.88,h*1.3),Color("8b8475").darkened(rng.randf()*.34))
	for i in 1000:
		var x = rng.randf_range(-7,7)
		var z = rng.randf_range(-5,5)
		if abs(x)<.57: continue
		var h = rng.randf_range(.016,.052)
		b.cone(Vector3(x,h*.43,z),.052,h,colours[1] if i%7 else "e5cc84")
	b.submit(parent)
