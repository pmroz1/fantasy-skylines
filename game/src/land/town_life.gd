extends Node3D

# Decorative figures follow the same connected paths that supply the city.
const Streets = preload("../streets.gd")
const Batch = preload("batch.gd")
var walkers = []
var decorative_carts = true

func populate(t,network):
	decorative_carts = not t.has("freight")
	for index in t.streets.size():
		if network.connected.has(index): spawn(t.streets[index],index)
	for side in [1,7]:
		var points = []
		for x in range(side,side+5):
			var p = Vector2i(x,4)
			if not network.connected.has(p) or t.cells.get(p)!="Road": break
			points.append(Streets.center(p))
		if points.size()>1: spawn(points,side+3)

func spawn(points,index):
	var path = Curve3D.new()
	for p in points: path.add_point(Streets.world(p,.031))
	var length = path.get_baked_length()
	if length<1: return
	var model = Node3D.new()
	add_child(model)
	var b = Batch.new()
	if decorative_carts and index%2==0:
		b.box(Vector3.UP*.086,.142,.08,.20,"5e3925")
		b.box(Vector3.UP*.14,.12,.065,.167,"d9b469")
		for side in [-1,1]:
			b.add("cylinder",Vector3(.077*side,.052,0),Vector3(.111,.022,.111),"362825",Vector3(0,0,PI/2))
	for side in [-1,1]:
		var o = Vector3(.033*side,0,.2)
		b.cylinder(o+Vector3.UP*.063,.052,.098,"773a32" if side==1 else "385168")
		b.add("stone",o+Vector3.UP*.135,Vector3(.056,.063,.056),"d9aa7a")
		b.cylinder(o+Vector3.UP*.17,.083,.02,"87542e")
	b.submit(model)
	walkers.append({"model":model,"curve":path,"distance":length*.42,"length":length,"speed":.23+index*.014})

func _process(delta):
	for walker in walkers:
		var curve = walker.curve
		var length = walker.length
		var d = fposmod(walker.distance+delta*walker.speed,length*2.0)
		walker.distance = d
		var sample = minf(d,2*length-d)
		var heading = curve.sample_baked(minf(length,sample+.06))-curve.sample_baked(maxf(0,sample-.06))
		walker.model.position = curve.sample_baked(sample)
		walker.model.rotation.y = atan2(heading.x,heading.z)+(PI if d>length else 0.0)
