extends Node3D

# Backdrop on the far side of the charter boundary. No production or collision.
const Batch = preload("batch.gd")
var mill
var b = Batch.new()

func wall(a,z):
	var length = a.distance_to(z)
	var count = ceili(length/.18)
	var yaw = -atan2(z.z-a.z,z.x-a.x)
	var rotation = Vector3(0,yaw,0)
	b.box((a+z)*.5,length,.66,.173,"8a8076",rotation)
	b.box((a+z)*.5+Vector3.UP*.326,length,.085,.198,"a19885",rotation)
	for j in count:
		var v = a.lerp(z,float(j)/count)
		b.box(v+Vector3.UP*.411,.093,.099,.156,"988977",rotation)
		for row in 2:
			b.box(v+Vector3.UP*(.108+row*.118),.169,.092,.183,"86796a" if (j+row)%3 else "988d7e",rotation)

func tower(p,colour):
	b.cylinder(p+Vector3.UP*.227,.449,.86,"988b79")
	b.cylinder(p+Vector3.UP*.621,.531,.164,"a59983")
	for j in 8:
		var a = j*PI/4
		var point = p+Vector3(sin(a)*.222,.431,cos(a)*.222)
		b.box(point,.046,.128,.03,"302725",Vector3(0,a,0))
	b.cone(p+Vector3.UP*.988,.642,.65,"454253")
	b.box(p+Vector3(0,.3,.238),.127,.37,.025,colour)
	b.box(p+Vector3(0,.38,.254),.071,.071,.013,"e6bb65",Vector3(0,0,.785))

func windmill(p):
	b.cylinder(p+Vector3.UP*.54,.556,1.22,"cab497")
	b.cylinder(p+Vector3.UP*1.1,.625,.19,"67443a")
	b.cone(p+Vector3.UP*1.395,.735,.557,"554348")
	b.box(p+Vector3(0,.197,.26),.146,.382,.06,"5e422c")
	b.box(p+Vector3(.269,.61,0),.044,.194,.115,"5e422c")
	b.cylinder(p+Vector3.UP*.794,.731,.071,"826044")
	mill = Node3D.new()
	add_child(mill)
	mill.position = p+Vector3(0,1.043,.455)
	var blades = Batch.new()
	for j in 4:
		var a = PI*j*.5
		var rot = Vector3(0,0,a)
		var axis = Vector3(0,0,1)
		blades.box(Vector3(.495,0,0).rotated(axis,a),1.03,.04,.063,"563827",rot)
		blades.box(Vector3(.612,.094,0).rotated(axis,a),.75,.166,.032,"e7d4a9",rot)
		for i in 6:
			blades.box(Vector3(.26+i*.145,.085,0).rotated(axis,a),.016,.205,.048,"7a5a43",rot)
	blades.add("cylinder",Vector3.ZERO,Vector3(.166,.15,.166),"603d26",Vector3(PI/2,0,0))
	blades.submit(mill)

func setup(land,field,season):
	var points = [Vector3(1,.085,-4.88),Vector3(2.18,.104,-4.84),Vector3(4.5,.088,-4.84),Vector3(6.76,.11,-4.85),Vector3(6.84,.12,-2.61),Vector3(6.89,.1,.28),Vector3(6.84,.09,3.8)]
	for j in points.size():
		tower(points[j],field)
		if j>0 and j!=2: wall(points[j-1],points[j])
	windmill(Vector3(-5.4,.08,-4.94))
	var rng = RandomNumberGenerator.new()
	rng.seed = 2483
	for row in 27:
		for col in 12:
			var x = -6.38+.175*row
			var z = -5.05-.204*col-.15*sin(x*2)
			if Vector2(x,z).distance_to(Vector2(-5.4,-4.94))<.5: continue
			var y = land.height(x,z)
			var golden = "c39144" if row%3 else "c59843"
			if season==3: golden = "c4c0af"
			if season==0: golden = "8b913e" if row%2 else "a29246"
			if season==2: golden = "8b6a44"
			var base = Vector3(x,y,z)
			b.box(base,.161,.075,.208,"846340" if season!=3 else "cdcac4")
			if season==3: continue
			for j in 9:
				var pos = base+Vector3(rng.randf_range(-.047,.047),.077,rng.randf_range(-.097,.097))
				var crop = Color(golden).darkened(rng.randf_range(-.06,.21))
				b.add("stone",pos,Vector3(.069,rng.randf_range(.15,.26),.086),crop)
	for i in 23:
		var p = Vector3(-6.51+i*.228,.087,-4.59)
		b.box(p,.04,.233,.038,"64503a")
		b.box(p+Vector3.UP*.045,.24,.046,.033,"886548")
	b.submit(self)

func _process(delta):
	if mill: mill.rotation.z -= delta*.337
