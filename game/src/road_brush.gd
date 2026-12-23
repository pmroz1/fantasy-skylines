extends RefCounted

const Streets = preload("streets.gd")
const SPACING = .27
const MAX_POINTS = 90

var samples = PackedVector2Array()

func begin(point):
	samples = PackedVector2Array([point])

func active():
	return not samples.is_empty()

func cancel():
	samples.clear()

func sample(point):
	if point.distance_to(samples[-1])>=SPACING and samples.size()<MAX_POINTS:
		samples.append(point)

func points(point):
	var path = samples.duplicate()
	if path[-1].distance_to(point)>.035 or path.size()==1: path.append(point)
	return path

func preview(g,point):
	sample(point)
	var t = g.sim.s.towns[g.town]
	if t.has("settlement") and t.homes.is_empty():
		g.hint.text = "Build a house before laying roads."
		return
	var plan = Streets.plan(t,points(point),g.rules.cost.Road)
	g.board.show_path(plan.path,"ff6446b0" if plan.error else "ffe188af")
	if plan.error:
		g.hint.text = plan.error+"     •     Right-click to cancel"
	else:
		var r = g.sim.forecast(g.town,func(copy): copy.streets.append(plan.path))
		if t.has("settlement"):
			g.hint.text = "%d coins   •   %d idle sites   •   %d workers free   •   Release to build or right-click to cancel"%[plan.cost,r.inactive,r.free]
		else:
			g.hint.text = "%d coins   •   %d / %d fed   •   Crossings %d   •   Release to build or right-click to cancel"%[plan.cost,r.fed,r.need,r.bridges]

func commit(g,point):
	if samples.size()==1 and samples[0].distance_to(point)<.14:
		return g.sim.build(g.town,Vector2i(point.round()),"Road")
	return g.sim.lay_street(g.town,points(point))
