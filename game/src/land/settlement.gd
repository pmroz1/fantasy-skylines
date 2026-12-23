extends "architecture.gd"

const Roads = preload("roads.gd")
const Streets = preload("../streets.gd")

func stronghold():
	# A landmark beyond the last buildable row, visible from both riverbanks.
	var o = Vector3.ZERO
	b.box(o,4.3,1.3,2.7,"766957")
	b.box(o+Vector3.UP*.56,4.5,.36,2.9,STONE)
	for x in [-2,2]:
		for z in [-1,1]:
			var p = o+Vector3(x,.3,z)
			b.cylinder(p,.72,2.6,STONE)
			b.cylinder(p+Vector3.UP*1.14,.86,.27,"b3a087")
			b.cone(p+Vector3.UP*1.91,.96,1.29,ROOF)
			b.box(p+Vector3(0,.71,.36),.084,.26,.04,"342b2d")
			banner(p+Vector3.UP*2.52,.62)
	for i in 3:
		for j in 17:
			b.box(o+Vector3((j-8)*.235+.04*(i%2),i*.155+.26,1.455),.223,.13,.035,"86796a" if j%3 else "b5a393")
	for i in 16:
		b.box(o+Vector3(i*.25-1.88,.89,1.31),.14,.31,.19,"b3a087")
	b.box(o+Vector3(.1,1.02,0),2.7,1.82,1.36,STONE)
	b.box(o+Vector3(.1,1.83,0),2.76,.18,1.46,"baad92")
	for j in 8:
		b.box(o+Vector3(-1+j*.31,1.42,.685),.12,.44,.03,"322b29")
		b.box(o+Vector3(-1+j*.31,1.45,.706),.06,.22,.02,LIGHT)
	for side in [-1,1]:
		b.box(o+Vector3(.1,2.29,.40*side),2.99,.105,1.29,ROOF,Vector3(side*.84,0,0))
	b.cylinder(o+Vector3(.3,1.95,-.22),1.01,2.75,"a59680")
	b.cylinder(o+Vector3(.3,3.2,-.22),1.12,.23,STONE)
	b.cone(o+Vector3(.3,4,-.22),1.28,1.6,ROOF)
	banner(o+Vector3(.3,4.74,-.22),.78)
	for side in [-1,1]:
		b.box(o+Vector3(side*1.1,1.15,.72),.25,.84,.03,field)
		insignia(o+Vector3(side*1.1,1.19,.744),.248)

func bridge(o):
	b.box(o+Vector3.UP*.04,1.28,.075,.495,"8f7966")
	for s in [-1,1]:
		for j in 13:
			var x = (j-6)*.098
			b.box(o+Vector3(x,.121,.24*s),.093,.138,.07,"afa08d")
			b.box(o+Vector3(x,-.022,.222*s),.097,.05+x*x*.9,.098,STONE)
		for x in [-.53,.53]:
			b.box(o+Vector3(x,.1,s*.235),.113,.4,.114,STONE)
			b.cone(o+Vector3(x,.342,s*.235),.2,.138,ROOF)
			b.box(o+Vector3(x,.27,s*.235),.118,.062,.118,LIGHT)
	banner(o+Vector3(-.54,.35,-.24),.59)

func site(o,kind,level):
	match kind:
		"House": residence(o,level)
		"Bridge": bridge(o)
		"Market":
			cottage(o+Vector3(0,0,-.19),.83,true,"804036")
			b.box(o+Vector3.UP*.014,.96,.04,.94,"b69c81")
			for i in 9:
				b.box(o+Vector3((i-4)*.096,.387,.219),.097,.053,.46,"a3392b" if i%2 else "ead9b4",Vector3(.235,0,0))
			for s in [-1,1]:
				b.box(o+Vector3(s*.36,.18,.4),.035,.36,.035,BEAM)
			b.box(o+Vector3(0,.095,.33),.7,.19,.207,"96643b")
			banner(o+Vector3(.4,0,-.2),1.17)
		"Well":
			b.cylinder(o+Vector3.UP*.096,.5,.195,STONE)
			b.cylinder(o+Vector3.UP*.195,.377,.018,"234255")
			for s in [-1,1]:
				b.box(o+Vector3(s*.199,.32,0),.034,.41,.035,BEAM)
			b.cone(o+Vector3.UP*.61,.79,.307,"45636c")
			b.box(o+Vector3.UP*.4,.47,.045,.045,BEAM)
		"Granary":
			b.cylinder(o+Vector3.UP*.34,.68,.69,"b58a54")
			for i in 3: b.cylinder(o+Vector3.UP*(.121+i*.23),.706,.063,BEAM)
			b.cone(o+Vector3.UP*.91,.94,.561,"925237")
			b.box(o+Vector3(0,.175,.332),.21,.35,.065,BEAM)
		"Farm":
			b.box(o,.976,.06,.979,"85623d")
			for i in 10:
				for j in 9:
					b.box(o+Vector3((i-4.5)*.094,.083,(j-4)*.102),.068,rng.randf_range(.138,.271),.084,"c99a3c" if (i+j)%3 else "e5b753")
			cottage(o+Vector3(-.195,0,-.211),.578,false,"8b4232")
		"Timber":
			cottage(o+Vector3(0,0,-.19),.683,false,"66544c")
			for i in 3:
				for j in 4-i:
					var v = o+Vector3(0,.061+i*.092,.078+j*.10+i*.05)
					b.add("cylinder",v,Vector3(.103,.77,.103),"704635",Vector3(0,0,PI/2))
					b.box(v+Vector3(.389,0,0),.013,.071,.071,"d4a36a")

	improvements(o,kind,level)

func draw_town(parent,town,land,arms,season,net):
	var cells = town.cells
	smoke_layer = parent
	field = arms.field
	emblem = preload("../ui/glyphs.gd").get_icon(arms.motif)
	snow = season==3
	var frontier = town.has("settlement")
	if not frontier:
		var outskirts = preload("outskirts.gd").new()
		parent.add_child(outskirts)
		outskirts.setup(land,field,season)
		var fort = Node3D.new()
		parent.add_child(fort)
		fort.position = Vector3(3.29,.17,-5.95)
		fort.scale = Vector3.ONE*.555
		banner_layer = fort
		stronghold()
		b.submit(fort)
	banner_layer = parent
	Roads.new().draw_town(parent,town,net)
	for x in range(-4,17) if frontier else range(Town.WIDTH):
		for z in range(-3,12) if frontier else range(Town.HEIGHT):
			var p = Vector2i(x,z)
			var o = Vector3(x-6,0,z-4)
			var kind = cells.get(p,"")
			rng.seed = 8466+x*59+z*13
			match kind:
				"Road": pass
				"":
					if x==6 or Streets.nearest(town,Vector2(p),.63).index>=0: continue
					land.rng.seed = rng.seed
					if frontier:
						var deposit = preload("../settlement/catalog.gd").deposit(p)
						if deposit=="Quarry":
							for j in 6:
								var at = o+Vector3(rng.randf_range(-.29,.29),.032,rng.randf_range(-.28,.28))
								b.add("stone",at,Vector3(.32,rng.randf_range(.27,.59),.34),"8d8881" if j%2 else "b5afa2")
							continue
						if deposit=="Timber":
							for j in 4:
								land.tree(b,o+Vector3(.22*(j%2*2-1),0,.22*(floori(j/2.)*2-1)),rng.randf_range(.76,1.22),true)
							continue
					if rng.randf()<(.47 if frontier else .33):
						for j in rng.randi_range(1,3):
							land.tree(b,o+Vector3(rng.randf_range(-.27,.27),0,rng.randf_range(-.27,.27)),rng.randf_range(.45,.94),rng.randf()<.5)
					else:
						for j in rng.randi_range(0,2):
							b.add("stone",o+Vector3(rng.randf_range(-.37,.37),.02,rng.randf_range(-.37,.37)),Vector3(.15,.128,.166),land.colours[1])
				_:
					var v = net.doors.get(p,Vector2(p)+Vector2.DOWN)-Vector2(p)
					var angle = 0.0 if kind=="Bridge" else atan2(v.x,v.y)
					var local_site = Node3D.new()
					parent.add_child(local_site)
					local_site.position = o
					local_site.rotation.y = angle
					banner_layer = local_site
					smoke_layer = local_site
					b.local = local_site.transform
					var level = town.levels.get(p,1)
					if frontier and kind=="House":
						household(town.homes[p].group,town.homes[p].family)
					elif frontier and not (kind in ["Bridge","Well","Farm","Granary","Timber","Market"]):
						civic(kind,level)
					else: site(Vector3.ZERO,kind,level)
					b.local = Transform3D.IDENTITY
	b.submit(parent)


