extends Node3D

# Commute paths belong to the current staffing forecast. The figures
# illustrate repeated journeys and do not advance the seasonal payroll.
const Workforce = preload("../settlement/workforce.gd")
const Routes = preload("../settlement/haul_routes.gd")
const Streets = preload("../streets.gd")
const Batch = preload("batch.gd")
const CLOTH = ["963e28","425e8e","703c63","ad713a","386358","bd8355"]
var paths = {}
var residents = []

func populate(t,r):
	var routes = Routes.new(t,r.network)
	for home in r.households.accounts:
		paths[home] = {}
		var a = r.households.accounts[home]
		for site in a.jobs:
			var job = a.jobs[site]
			var path = Workforce.route(routes,home,site,job)
			if path.size()<2: continue
			paths[home][site] = path
			var curve = Curve3D.new()
			for p in path:
				var pos = Streets.world(p,.035)
				pos.y += .06*(1.0-smoothstep(.45,.87,absf(pos.x)))
				curve.add_point(pos)
			var length = curve.get_baked_length()
			if length<.1: continue
			# Bound the visible crowd on heavily modded maps.
			for n in mini(job.count,2):
				if residents.size()>=64: break
				spawn(curve,length,t.homes[home].family.face,n)

func spawn(curve,length,face,order):
	var model = Node3D.new()
	add_child(model)
	var b = Batch.new()
	var coat = CLOTH[face%CLOTH.size()]
	var skin = "865337" if face in [2,4,9] else "dfa477"
	b.cylinder(Vector3.UP*.116,.089,.092,coat)
	b.box(Vector3.UP*.098,.094,.018,.079,"5b3e31")
	b.add("stone",Vector3.UP*.198,Vector3(.081,.091,.081),skin)
	b.cylinder(Vector3.UP*.237,.126,.019,"ceaa68")
	b.cone(Vector3.UP*.258,.083,.05,"ac7942")
	b.box(Vector3(0,.141,-.056),.074,.069,.056,"6e4932")
	b.submit(model)
	var limbs = []
	for side in [-1,1]:
		var leg = Node3D.new()
		leg.position = Vector3(.021*side,.087,0)
		model.add_child(leg)
		b.box(Vector3(0,-.041,0),.028,.086,.029,"332c32")
		b.box(Vector3(0,-.078,.011),.033,.021,.047,"332522")
		b.submit(leg)
		var arm = Node3D.new()
		arm.position = Vector3(.053*side,.149,0)
		model.add_child(arm)
		b.box(Vector3(0,-.029,0),.029,.064,.03,coat)
		b.add("stone",Vector3(0,-.071,0),Vector3(.031,.035,.034),skin)
		b.submit(arm)
		limbs.append([leg,arm])
	var start = fposmod(face*.173+order*.39+residents.size()*.14,1.0)
	residents.append({"node":model,"curve":curve,"length":length,"limbs":limbs,
		"distance":start*length*2,"speed":.43+.03*(face%5)})

func _process(delta):
	for person in residents:
		var length = person.length
		var cycle = 2.0*(length+.4)
		person.distance = fposmod(person.distance+delta*person.speed,cycle)
		var returning = person.distance>=length+.4
		var d = person.distance-length-.4 if returning else person.distance
		var current = clampf(length-d if returning else d,0,length)
		var curve = person.curve
		var pos = curve.sample_baked(current)
		var heading = curve.sample_baked(minf(length,current+.05))-curve.sample_baked(maxf(0,current-.05))
		heading = heading.normalized()*(-1 if returning else 1)
		var stride = sin(d*21.0) if d<length else 0
		pos += Vector3(heading.z,0,-heading.x)*.084
		pos.y += absf(stride)*.009
		person.node.position = pos
		person.node.rotation.y = atan2(heading.x,heading.z)
		for pair in person.limbs:
			pair[0].rotation.x = .55*stride
			pair[1].rotation.x = -.35*stride
			stride = -stride

