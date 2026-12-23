extends RefCounted

const Batch = preload("batch.gd")
const Town = preload("../town.gd")
const STONE = "998a79"
const BEAM = "4e3226"
const ROOF = "384052"
const LIGHT = "ffbf5d"
var b = Batch.new()
var rng = RandomNumberGenerator.new()
var field
var emblem
var banner_layer
var snow
var smoke_layer

func insignia(p,width):
	var mark = Sprite3D.new()
	mark.texture = emblem
	mark.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mark.pixel_size = width/emblem.get_width()
	mark.position = p
	banner_layer.add_child(mark)

func banner(p,h):
	b.box(p+Vector3.UP*h*.5,.027,h,.027,BEAM)
	b.box(p+Vector3(.158,h-.154,0),.32,.25,.026,field)
	b.box(p+Vector3(.158,h-.052,0),.32,.026,.032,"d1a353")
	insignia(p+Vector3(.16,h-.173,.019),.206)
	b.cone(p+Vector3.UP*h,.095,.15,"c8a05b")

func cottage(o,scale_value,tall,roof):
	var plaster = ["d6bf96","c69872","d2b08b","bdb39d"][rng.randi_range(0,3)]
	var h = .79 if tall else .52
	if scale_value>.7:
		var smoke = preload("smoke.gd").new()
		smoke.position = o+Vector3(-.18,h+.51,-.136)*scale_value
		smoke_layer.add_child(smoke)
	var s = scale_value
	b.box(o+Vector3.UP*.05*s,.76*s,.12*s,.66*s,STONE)
	b.box(o+Vector3.UP*(h*.5)*s,.67*s,h*s,.57*s,plaster)
	for x in [-.31,0,.31]:
		for z in [-.29,.29]:
			b.box(o+Vector3(x,h*.5,z)*s,.034*s,h*s,.034*s,BEAM)
	for y in [.12,h-.03,h*.48]:
		b.box(o+Vector3.UP*y*s,.7*s,.034*s,.608*s,BEAM)
	# Cross braces, exposed beams and shutters.
	for face in [-1,1]:
		for side in [-1,1]:
			b.box(o+Vector3(.158*side,h*.30,.304*face)*s,.032*s,h*.49*s,.032*s,BEAM,Vector3(0,0,.79*side))
			b.box(o+Vector3(.341*face,h*.58,.163*side)*s,.024*s,h*.61*s,.031*s,BEAM,Vector3(.64*side,0,0))
			b.box(o+Vector3(.16*side,h*.70,.316*face)*s,.021*s,.125*s,.012*s,BEAM)
			b.box(o+Vector3(.16*side,h*.71,.302*face)*s,.13*s,.018*s,.032*s,BEAM)
			b.box(o+Vector3(.16*side,h*.71,-.291)*s,.113*s,.127*s,.014*s,LIGHT)
	b.box(o+Vector3(0,h+.125,.28)*s,.041*s,.277*s,.04*s,BEAM)
	for side in [-1,1]:
		for j in 2:
			var pos = o+Vector3(.34*side,h*(.31+j*.4),.036)*s
			b.box(pos,.017*s,.138*s,.133*s,BEAM)
			b.box(pos+Vector3(.01*side,0,0)*s,.017*s,.10*s,.081*s,LIGHT)
			pos = o+Vector3(.16*side,h*.71,.295)*s
			b.box(pos,.158*s,.13*s,.02*s,BEAM)
			b.box(pos+Vector3(0,0,.01)*s,.092*s,.09*s,.024*s,LIGHT)
		b.box(o+Vector3(.174*side,h+.152,0)*s,.578*s,.05*s,.754*s,"b4b1ac" if snow else roof,Vector3(0,0,-.856*side))
		for j in 5:
			b.box(o+Vector3(side*(.068+j*.065),h+.297-j*.075,0)*s,.032*s,.016*s,.75*s,"6c6966" if snow else Color(roof).darkened(.13))
		for z in [-.28,.28]:
			b.box(o+Vector3(.119*side,h+.133,z)*s,.38*s,.032*s,.045*s,BEAM,Vector3(0,0,-.86*side))
	for j in 6:
		b.box(o+Vector3.UP*(h+.029+j*.055)*s,(.531-.082*j)*s,.055*s,.54*s,plaster)
	b.box(o+Vector3(.163,.14,.30)*s,.135*s,.28*s,.05*s,BEAM)
	b.box(o+Vector3(0,h+.371,0)*s,.047*s,.057*s,.80*s,"584237")
	b.box(o+Vector3(-.18,h+.26,-.136)*s,.107*s,.46*s,.113*s,"935744")
	b.box(o+Vector3(-.18,h+.49,-.136)*s,.132*s,.07*s,.14*s,"794938")

func stall(o,shade):
	for j in 7:
		b.box(o+Vector3((j-3)*.061,.268,0),.062,.026,.31,shade if j%2 else "ead9b4",Vector3(.22,0,0))
	for side in [-1,1]:
		b.box(o+Vector3(side*.19,.12,.128),.022,.24,.022,BEAM)
	b.box(o+Vector3(0,.061,.092),.38,.118,.139,"81512f")
	for j in 7:
		b.add("stone",o+Vector3(j*.048-.145,.134,.10),Vector3(.054,.052,.061),"e6aa43" if j%2 else "ae5423")

func turret(o,h,roof):
	b.cylinder(o+Vector3.UP*h*.5,.34,h,STONE)
	b.cylinder(o+Vector3.UP*(h-.083),.393,.122,"c5af8b")
	for j in 6:
		var theta = TAU*j/6
		b.box(o+Vector3(.17*sin(theta),h-.27,.17*cos(theta)),.057,.144,.012,BEAM,Vector3(0,theta,0))
	b.cone(o+Vector3.UP*(h+.275),.47,.601,roof)
	b.cone(o+Vector3.UP*(h+.62),.068,.15,"e3b457")

func residence(o,level):
	var roof = [ROOF,"604439","534353","495663"][rng.randi_range(0,3)]
	cottage(o+Vector3(-.174,0,-.093),.72,level>1 or rng.randf()>.45,roof)
	cottage(o+Vector3(.211,0,.106),.59+.058*(level-1),level>1,ROOF)
	b.box(o+Vector3(0,.015,0),.917,.038,.862,"9b8b73")
	if level>=2:
		cottage(o+Vector3(.222,0,-.264),.516,true,"864436")
		stall(o+Vector3(-.21,0,.285),"3f675d")
	else:
		for i in 7:
			b.box(o+Vector3(i*.065-.43,.085,.38),.044,.17,.036,"795740")
			b.add("stone",o+Vector3(i*.065-.43,.091,.304),Vector3(.093,.135,.11),"687435")
	if level==3:
		turret(o+Vector3(.292,0,-.222),.925,ROOF)
		banner(o+Vector3(-.385,0,.305),.807)

func improvements(o,kind,level):
	if level==1: return
	match kind:
		"Market":
			stall(o+Vector3(-.24,0,.015),"5d456f")
			for s in [-1,1]:
				b.box(o+Vector3(.412*s,.373,0),.038,.68,.035,BEAM)
				b.cone(o+Vector3(.412*s,.743,0),.166,.152,"d3963f")
			if level==3: turret(o+Vector3(-.297,0,-.255),1.086,"903734")
		"House": pass
		"Granary":
			for j in range(1,level):
				var v = o+Vector3(.295*(2*j-3),0,.317)
				b.cylinder(v+Vector3.UP*.243,.262,.50,"aa7c44")
				b.cone(v+Vector3.UP*.623,.357,.273,"784127")
		"Farm":
			cottage(o+Vector3(.23,0,-.242),.447,level==3,ROOF)
			if level==3: banner(o+Vector3(.365,0,.347),.82)
		"Well":
			b.cylinder(o+Vector3.UP*.041,.868,.079,"b2a288")
			b.cylinder(o+Vector3.UP*.081,.709,.033,"478b9c")
			if level==3:
				for s in [-1,1]: b.cone(o+Vector3(s*.341,.272,.2),.178,.56,"33604c")
		"Timber":
			for s in [-1,1]: b.box(o+Vector3(s*.378,.235,.25),.044,.49,.044,BEAM)
			b.box(o+Vector3(0,.474,.261),.87,.06,.343,"634332",Vector3(.186,0,0))
			if level==3: banner(o+Vector3(-.405,0,.244),.997)
		"Bridge":
			for side in [-1,1]:
				var v = o+Vector3(.453*side,0,-.24)
				b.cylinder(v+Vector3.UP*.291,.193,.635,STONE)
				b.cone(v+Vector3.UP*.719,.255,.296,ROOF)
				if level==3:
					b.cylinder(v+Vector3(0,.291,.48),.193,.635,STONE)
					b.cone(v+Vector3(0,.719,.48),.255,.296,ROOF)
					b.box(v+Vector3(0,.51,.24),.108,.091,.501,BEAM)


func household(group,family):
	var stage = family.stage
	match group:
		"Peasants":
			cottage(Vector3.ZERO,.76+.054*stage,stage==2,["936042","9b4134","40536a"][stage])
			for i in 6:
				b.box(Vector3(.133*i-.34,.075,.397),.036,.15,.035,"805834")
		"Townspeople": residence(Vector3.ZERO,2)
		"Knights":
			cottage(Vector3(-.09,0,0),.82,true,ROOF)
			turret(Vector3(.26,0,.24),.83,"454a55")
			banner(Vector3(-.34,0,.28),1.02)
		"Clergy":
			cottage(Vector3.ZERO,.92,true,"456966")
			turret(Vector3(-.23,0,-.235),1.06,"4e8875")
			b.box(Vector3(0,.61,.279),.17,.23,.033,"cb9849")
		"Nobility": residence(Vector3.ZERO,3)
		"Monarchs":
			cottage(Vector3.ZERO,.95,true,"60405c")
			for s in [-1,1]:
				turret(Vector3(.307*s,0,-.211),1.09,"633657")
			banner(Vector3(.324,0,.326),1.356)
	if stage:
		b.box(Vector3(0,.024,0),.91,.042,.92,"ab987b" if stage==1 else "c3b292")
		for i in 5:
			b.box(Vector3(.35,.069,-.32+.17*i),.146,.089,.142,"a29478")
			b.add("stone",Vector3(.35,.144,-.32+.17*i),Vector3(.153,.166,.146),"50733d")
			b.add("stone",Vector3(.35,.231,-.32+.17*i),Vector3(.07,.058,.069),"ffb97a" if i%2 else "eeeeae")
	if stage==2:
		b.cylinder(Vector3(-.355,.303,.375),.046,.59,BEAM)
		b.box(Vector3(-.355,.568,.375),.137,.167,.137,LIGHT)
		b.cone(Vector3(-.355,.711,.375),.234,.163,"3c474c")
	if family.garden:
		# A flowering pollard and raised beds mark the garden's host plot.
		b.cylinder(Vector3(-.38,.29,-.25),.082,.58,"543528")
		for j in 6:
			var leaf = Vector3(-.38+cos(j*1.7)*.109,.61+.059*j,-.25+sin(j*1.7)*.123)
			b.add("stone",leaf,Vector3(.308,.293,.311),"f0dddd" if snow else ("bf7381" if j%2 else "efa6a7"))
		b.box(Vector3(-.39,.075,.05),.14,.11,.39,"83604a")
		for j in 5:
			b.add("stone",Vector3(-.39,.16,-.098+.075*j),Vector3(.105,.119,.113),"5c833e")

func civic(kind,level):
	var o = Vector3.ZERO
	b.box(Vector3.UP*.021,.934,.05,.91,"9d9078")
	match kind:
		"Mill":
			var mill = preload("outskirts.gd").new()
			banner_layer.add_child(mill)
			mill.scale = Vector3.ONE*.77
			mill.windmill(Vector3.ZERO)
			mill.b.submit(mill)
		"Warehouse":
			cottage(Vector3(0,0,-.106),1.04,true,"394d58")
			b.box(Vector3(0,.229,.23),.53,.449,.076,"49332c")
			for j in 7: b.box(Vector3((j-3)*.07,.227,.28),.059,.417,.047,"85553b")
			b.box(Vector3(0,.527,.29),.80,.056,.323,"875b43",Vector3(.32,0,0))
			for x in [-.34,.34]:
				b.box(Vector3(x,.13,.303),.207,.235,.215,"c4935a")
				b.box(Vector3(x,.17,.303),.216,.025,.225,BEAM)
		"Bakery":
			cottage(Vector3(-.125,0,-.103),.781,true,"9c4835")
			b.cylinder(Vector3(.245,.532,-.18),.162,1.094,"a35c3a")
			b.add("stone",Vector3(.245,.23,.123),Vector3(.46,.61,.49),"ad684d")
			b.box(Vector3(.245,.16,.344),.202,.19,.038,"ff9d42")
			stall(Vector3(-.18,0,.29),"c28437")
		"Quarry":
			for i in 15:
				b.add("stone",Vector3(rng.randf_range(-.35,.35),.126,rng.randf_range(-.34,.34)),Vector3(.32,rng.randf_range(.27,.59),.31),"888787" if i%2 else "a39d92")
			for j in 3:
				b.box(Vector3(.26,j*.104+.085,.273),.32,.095,.154,"b2aaa0")
			b.box(Vector3(-.29,.328,.25),.074,.674,.069,BEAM)
			b.box(Vector3(-.032,.644,.25),.646,.062,.074,BEAM)
		"Watch","Garrison":
			turret(o,.93+level*.118,ROOF)
			banner(Vector3(-.208,0,.214),1.1)
			if kind=="Garrison":
				for s in [-1,1]:
					turret(Vector3(.31*s,0,-.19),.73,ROOF)
					b.box(Vector3(.31*s,.237,.148),.127,.45,.54,STONE)
		"School":
			cottage(Vector3(0,0,-.203),.689,false,"4a5266")
			for s in [-1,1]:
				b.box(Vector3(.32*s,.30,.29),.052,.61,.054,BEAM)
			b.box(Vector3(0,.6,.29),.883,.082,.107,"984731")
			b.box(Vector3(0,.646,.29),.96,.044,.148,ROOF)
			b.cylinder(Vector3(0,.052,.23),.37,.024,"ddc299")
		"Chapel","Cathedral":
			var large = kind=="Cathedral"
			cottage(o,.96 if large else .77,large,"315360")
			var height = 1.21 if large else .781
			turret(Vector3(0,0,-.184),height,"326564")
			if large:
				for s in [-1,1]: turret(Vector3(.314*s,0,.219),1.025,"466976")
			b.box(Vector3(0,height+.674,-.184),.029,.271,.039,"f3bd61")
			b.box(Vector3(0,height+.709,-.184),.152,.031,.035,"f3bd61")
		"Hall","Palace":
			cottage(o,1.04,true,"654360")
			for s in [-1,1]:
				banner(Vector3(.344*s,0,.369),1.131)
				if kind=="Palace":
					turret(Vector3(.321*s,0,-.267),1.36,"6e4269")
					turret(Vector3(.329*s,0,.20),.762,"743458")
		"Workshop":
			cottage(Vector3(-.061,0,-.047),.883,false,"8e412f")
			for j in 2:
				b.box(Vector3(.242,.56,j*.18-.255),.137,1.106,.151,"784934")
			stall(Vector3(-.14,0,.29),"9f5635")
	if level>1: banner(Vector3(.383,0,-.32),.58+.14*level)
