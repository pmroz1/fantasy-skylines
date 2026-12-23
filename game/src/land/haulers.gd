extends Node3D

const Batch = preload("batch.gd")
const Freight = preload("../settlement/freight.gd")
const Streets = preload("../streets.gd")
var carts = {}
var tags = CanvasLayer.new()
var leaders = Node2D.new()
var lines = []

func _ready():
	add_child(tags)
	tags.add_child(leaders)
	leaders.draw.connect(func():
		for ends in lines:
			leaders.draw_line(ends[0],ends[1],Color("1c1219ad"),2.6,true)
			leaders.draw_line(ends[0],ends[1],Color("ffe5a7cd"),1.1,true))

func create(job):
	var wagon = Node3D.new()
	add_child(wagon)
	var b = Batch.new()
	var cargo = Freight.COLOUR[job.good]
	b.box(Vector3.UP*.135,.203,.037,.307,"543323")
	for s in [-1,1]:
		b.box(Vector3(.096*s,.193,0),.021,.106,.315,"955b2c")
		b.box(Vector3(0,.179,.146*s),.193,.08,.019,"704027")
		b.box(Vector3(.066*s,.137,.221),.015,.016,.222,"62371c")
	match job.good:
		"wood":
			for j in 3:
				b.add("cylinder",Vector3((j-1)*.063,.252,0),Vector3(.069,.357,.069),cargo,Vector3(PI/2,0,0))
		"tools": b.box(Vector3.UP*.249,.168,.132,.224,cargo)
		_:
			for j in 3:
				b.add("stone",Vector3((j-1)*.024,.257,(j-1)*.081),Vector3(.154,.143,.143),cargo)
				if job.good in ["grain","flour"]:
					b.cylinder(Vector3((j-1)*.024,.329,(j-1)*.081),.045,.032,"6a4731")
	b.submit(wagon)
	var wheels = Node3D.new()
	wagon.add_child(wheels)
	wheels.position.y = .107
	for s in [-1,1]:
		b.add("cylinder",Vector3(.131*s,0,0),Vector3(.215,.029,.215),"38251d",Vector3(0,0,PI/2))
		for j in 4:
			b.box(Vector3(.149*s,0,0),.018,.194,.013,"cb9359",Vector3(j*PI/4,0,0))
	b.submit(wheels)
	var carter = Node3D.new()
	wagon.add_child(carter)
	carter.position.z = .322
	b.cylinder(Vector3.UP*.127,.112,.149,"5c3754")
	b.add("stone",Vector3.UP*.229,Vector3(.092,.099,.098),"eabb88")
	b.cylinder(Vector3.UP*.283,.165,.029,"c49452")
	b.cone(Vector3.UP*.314,.10,.079,"c59550")
	for s in [-1,1]: b.box(Vector3(.067*s,.135,-.034),.034,.093,.041,"754739",Vector3(.85,0,0))
	b.submit(carter)
	var legs = []
	for s in [-1,1]:
		var leg = Node3D.new()
		carter.add_child(leg)
		leg.position = Vector3(s*.024,.087,0)
		b.box(Vector3(0,-.041,0),.032,.092,.032,"433131")
		b.submit(leg)
		legs.append(leg)
	var tag = Label.new()
	tag.text = "%d %s"%[job.amount,job.good]
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tag.add_theme_font_size_override("font_size",14)
	tag.add_theme_color_override("font_color",Color("fff4df"))
	var box = StyleBoxFlat.new()
	box.bg_color = Color("171421ee")
	box.set_border_width_all(1)
	box.set_corner_radius_all(4)
	box.border_color = Color(cargo)
	tag.add_theme_stylebox_override("normal",box)
	tag.size = Vector2(65,23)
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tags.add_child(tag)
	return {"wagon":wagon,"tag":tag,"legs":legs,"wheels":wheels,"good":job.good,"amount":job.amount}

func update(f,camera,alpha,labels):
	var active = {}
	var boxes = []
	lines.clear()
	for job in f.trips:
		active[job.id] = true
		if not carts.has(job.id): carts[job.id] = create(job)
		var view = carts[job.id]
		var point = Freight.Routes.sample(job,alpha)
		var pos = Streets.world(point[0],.035)
		pos.y += .06*(1.0-smoothstep(.45,.87,absf(pos.x)))
		var direction = point[1]
		pos += Vector3(direction.y,0,-direction.x)*.051
		view.wagon.position = pos
		view.wagon.rotation.y = atan2(direction.x,direction.y)
		view.wheels.rotation.x = (job.distance+alpha)/.107
		view.legs[0].rotation.x = .55*sin((job.distance+alpha)*23)
		view.legs[1].rotation.x = -view.legs[0].rotation.x
		var tag = view.tag
		tag.visible = labels
		if labels:
			var anchor = camera.unproject_position(pos+Vector3.UP*.345)
			var rect = Rect2(anchor-Vector2(32,34),tag.size)
			# Limit stacking over a busy junction. Untagged carts can still be selected.
			for j in 3:
				var clash = false
				for other in boxes:
					if rect.grow(2).intersects(other): clash = true
				if not clash: break
				rect.position.y -= 25
				if j==2: tag.visible = false
			if tag.visible:
				boxes.append(rect)
				tag.position = rect.position
				lines.append([anchor,rect.position+Vector2(32,23)])
	leaders.queue_redraw()
	for id in carts.keys():
		if not active.has(id):
			carts[id].wagon.queue_free()
			carts[id].tag.queue_free()
			carts.erase(id)

func hit(camera,pos):
	for id in carts:
		var view = carts[id]
		if view.tag.visible and view.tag.get_rect().has_point(pos): return id
		if camera.unproject_position(view.wagon.position+Vector3.UP*.2).distance_to(pos)<18: return id
	return -1
