extends RefCounted

# A multi-source search finds short extensions from existing streets. The
# campaign checks the proposed lots and actual connections again before work.
const Streets = preload("../streets.gd")
const C = preload("../settlement/catalog.gd")
const Town = preload("../town.gd")
const DIRS = [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]

var t
var frontier
var r
var limit
var homes = []
var anchor
var vacant = {}
var access = {}
var roads = {}
var spurs = {}
var prepared = false
var outlet = null

func _init(town,report,road_limit):
	t = town
	r = report
	limit = road_limit
	frontier = t.has("settlement")
	for p in t.cells:
		if t.cells[p]=="House": homes.append(p)
	anchor = homes[0] if homes else Vector2i(9,5)

func prepare():
	if prepared: return
	prepared = true
	var bounds = Rect2i(-4,-3,21,15) if frontier else Rect2i(0,0,13,9)
	var lanes = []
	var queue = []
	for key in r.network.connected:
		if key is int: lanes.append(t.streets[key])
		elif t.cells.get(key)=="Road":
			roads[key] = []
			queue.append(key)
	for y in range(bounds.position.y,bounds.end.y):
		for x in range(bounds.position.x,bounds.end.x):
			var p = Vector2i(x,y)
			if x==6 or p in t.cells or p in t.orders.protected: continue
			if Streets.nearest(t,Vector2(p),Streets.CLEARANCE).index>=0: continue
			vacant[p] = true
			for lane in lanes:
				if Streets.closest(lane,Vector2(p)).distance_to(Vector2(p))<=Streets.ACCESS:
					access[p] = []
					break
	# On empty land put the first road next to a home. A single gate
	# keeps all subsequent deliveries on the same road network.
	if frontier and not queue and not lanes and homes:
		for home in homes:
			for d in [Vector2i.UP,Vector2i.DOWN,Vector2i.RIGHT,Vector2i.LEFT]:
				var p = home+d
				if p not in vacant: continue
				roads[p] = [p]
				queue.append(p)
				break
			if queue: break
	# A player-drawn lane may be the only road. Join the centre of a
	# future grid tile to the nearest point of that lane with a short spur.
	if not queue and lanes and limit>0:
		for p in access:
			var end = Streets.center(p)
			for lane in lanes:
				var start = Streets.closest(lane,end)
				if start.distance_to(end)>Streets.ACCESS+.15: continue
				var points = PackedVector2Array([start,end])
				if Streets.plan(t,points,1).error: continue
				spurs[p] = points
				roads[p] = [p]
				queue.append(p)
				break
	# Save one open exit for the next street extension. Without it a
	# densely built hamlet can surround its entire road with six sites.
	if frontier:
		var best = -1
		for p in queue:
			for d in [Vector2i.RIGHT,Vector2i.LEFT,Vector2i.UP,Vector2i.DOWN]:
				if p+d not in vacant: continue
				var run = 1
				while p+d*(run+1) in vacant: run += 1
				var score = run + (4 if d.y==0 and p.y==anchor.y-1 else 0)
				if score>best:
					best = score
					outlet = p if p in spurs else p+d
	var index = 0
	while index<queue.size():
		var p = queue[index]
		index += 1
		var path = roads[p]
		for d in DIRS:
			var n = p+d
			if n not in access and (n in vacant or n in t.cells): access[n] = path
			if n in vacant and n not in roads and path.size()<limit:
				roads[n] = path+[n]
				queue.append(n)

func connections(p):
	prepare()
	var path = access.get(p,[])
	return path if not path.has(p) and path.size()<=limit else []

func bridge_sites():
	prepare()
	var results = []
	for y in range(-3 if frontier else 0,12 if frontier else 9):
		var p = Vector2i(6,y)
		if p in t.cells or p in t.orders.protected: continue
		var path = []
		var possible = true
		for side in [Vector2i.LEFT,Vector2i.RIGHT]:
			if p+side not in roads:
				possible = false
				break
			path.append_array(roads[p+side])
		if possible and path.size()<=limit: results.append({"p":p,"roads":path,"rank":-path.size()})
	return results

func locations(kind,radius,targets,balance):
	prepare()
	if kind=="Bridge": return bridge_sites()
	var results = []
	var first = frontier and homes.is_empty() and kind=="House"
	for p in vacant:
		if not frontier:
			if p.x<6 and kind in ["House","Well","Market"]: continue
			if p.x>6 and kind in ["Farm","Timber","Granary"]: continue
			if kind=="House" and not Town.watered(t,p,balance): continue
		var path = []
		if kind!="Well" and not first:
			if p not in access or p in access[p] or access[p].size()>limit: continue
			path = access[p]
		var coverage = 0
		if targets:
			for home in targets:
				if (home.x<6)==(p.x<6) and p.distance_to(home)<=radius: coverage += 1
			if not coverage: continue
		var value = coverage*75 - 8*path.size() - p.distance_to(anchor)*1.5
		if frontier:
			if p==outlet: value -= 500
			if C.deposit(p)==kind: value += 13
			if kind=="Well" and p in access and access[p].is_empty(): value -= 8
			if kind=="House" and not first:
				for place in r.working:
					var service = t.cells[place]
					if service in ["Well","Market"] and (p.x<6)==(place.x<6) and p.distance_to(place)<=3:
						value += 8
			if (p.x<6)!=(anchor.x<6): value -= 9
		# Prefer a compact spine with side lots for homes and production.
		if path and path.back().x==p.x: value += 1
		results.append({"p":p,"roads":path,"rank":value})
	results.sort_custom(func(a,b): return a.rank>b.rank)
	return results

