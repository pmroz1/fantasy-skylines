extends RefCounted

# Split the actual paved centre lines at gates, intersections and ramps.
# Only a road can be a through-route. Doorways are endpoints, never shortcuts.
const Streets = preload("../streets.gd")
var graph = AStar2D.new()
var ids = {}
var edges = []
var stops = {}
var routes = {}

func vertex(p):
	var key = Vector2i((p*10000.0).round())
	if not ids.has(key):
		ids[key] = ids.size()
		graph.add_point(ids[key],p)
	return ids[key]

func link(a,b):
	if a!=b and not graph.are_points_connected(a,b): graph.connect_points(a,b)

func segment(a,b,owner):
	if a.distance_squared_to(b)<.000001: return
	var edge = {"a":a,"b":b,"owner":owner,"cuts":[vertex(a),vertex(b)],"bounds":Rect2(a,b-a).abs().grow(.001)}
	for other in edges:
		# Drawn streets use integer IDs, grid roads use Vector2i keys.
		if typeof(other.owner)==typeof(owner) and other.owner==owner: continue
		if not edge.bounds.grow(Streets.JOIN).intersects(other.bounds): continue
		var feet = Geometry2D.get_closest_points_between_segments(a,b,other.a,other.b)
		if feet[0].distance_to(feet[1])<=Streets.JOIN:
			var first = vertex(feet[0])
			var second = vertex(feet[1])
			edge.cuts.append(first)
			other.cuts.append(second)
			link(first,second)
	edges.append(edge)

func cut(p):
	var id = vertex(p)
	for edge in edges:
		if edge.bounds.has_point(p) and Geometry2D.get_closest_point_to_segment(p,edge.a,edge.b).distance_to(p)<.0002:
			edge.cuts.append(id)
	return id

func _init(t,network):
	for p in t.cells:
		if t.cells[p]!="Road": continue
		var a = Streets.center(p)
		vertex(a)
		for d in [Vector2i.RIGHT,Vector2i.DOWN]:
			if t.cells.get(p+d)=="Road": segment(a,Streets.center(p+d),p)
	for i in t.streets.size():
		var line = t.streets[i]
		for j in range(1,line.size()):
			segment(line[j-1],line[j],i)
	for p in t.cells:
		if t.cells[p]=="Road":
			# A lone road tile can be the end of a freehand street.
			var a = Streets.center(p)
			for line in t.streets:
				var foot = Streets.closest(line,a)
				if a.distance_to(foot)<=Streets.JOIN: link(vertex(a),cut(foot))
		elif t.cells[p]=="Bridge":
			var l = network.ramps.get(p+Vector2i.LEFT)
			var r = network.ramps.get(p+Vector2i.RIGHT)
			if l==null or r==null: continue
			var start = vertex(Vector2(5.48,p.y))
			var finish = vertex(Vector2(6.52,p.y))
			link(cut(l),start)
			link(start,finish)
			link(finish,cut(r))
	for p in network.doors: stops[p] = cut(network.doors[p])
	for edge in edges:
		var start = edge.a
		edge.cuts.sort_custom(func(i,j): return graph.get_point_position(i).distance_squared_to(start)<graph.get_point_position(j).distance_squared_to(start))
		for j in range(1,edge.cuts.size()): link(edge.cuts[j-1],edge.cuts[j])

func path(a,b):
	if not stops.has(a) or not stops.has(b): return {}
	if not routes.has(a): routes[a] = {}
	if routes[a].has(b): return routes[a][b]
	var line = graph.get_point_path(stops[a],stops[b])
	if line.is_empty():
		routes[a][b] = {}
		return {}
	# Begin and end at the loading apron rather than inside the building.
	line.insert(0,Vector2(a).move_toward(line[0],.46))
	line.append(Vector2(b).move_toward(line[-1],.46))
	var length = 0.0
	for j in range(1,line.size()): length += line[j-1].distance_to(line[j])
	var route = {"line":line,"length":length}
	routes[a][b] = route
	return route

static func sample(job,offset=0.0):
	var points = job.line
	var remaining = job.distance+offset
	for j in range(1,points.size()):
		var length = points[j-1].distance_to(points[j])
		if remaining<=length:
			return [points[j-1].move_toward(points[j],remaining),points[j-1].direction_to(points[j])]
		remaining -= length
	return [points[-1],points[-2].direction_to(points[-1])]
