extends RefCounted

# Map coordinates are continuous. (0,0) is the centre of the north-west lot.
# Original roads stay individually removable. Each old piece consists of
# a centre and half of each connected edge. Curves share that same network.
const HUBS = [Vector2i(3,4),Vector2i(9,4)]
const CARDINALS = [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]
const ACCESS = 1.12
const CLEARANCE = .665
const JOIN = .235
const SNAP = .39
const MIN_LENGTH = .32
const RIVER_X = 6

static func center(p):
	# A slight meander between original junctions. Keep bridge approaches level.
	var v = Vector2(p)
	if p in HUBS or p.x==5 or p.x==7: return v
	return v+Vector2(.089*sin(2.4*p.y+p.x),.097*cos(1.42*p.x+p.y))

static func world(point,y=.024):
	return Vector3(point.x-6,y,point.y-4)

static func approach(p,side):
	return Vector2(RIVER_X+side*.79,p.y)

static func smooth_line(points):
	# Two corner-cutting passes preserve the exact start and end positions.
	var line = PackedVector2Array(points)
	if line.size()<3: return line
	for pass_id in 2:
		var result = PackedVector2Array([line[0]])
		for j in range(1,line.size()):
			var a = line[j-1]
			var b = line[j]
			result.append(a.lerp(b,.25))
			result.append(a.lerp(b,.75))
		result.append(line[-1])
		line = result
	return line

static func starter(hill):
	var lanes = [
		[center(Vector2i(1,4)),Vector2(.48,2.8),Vector2(1.34,1.58),Vector2(2.14,1.47),center(Vector2i(3,2))],
		[center(Vector2i(9,2)),Vector2(10.52,1.51),Vector2(11.62,2.45),center(Vector2i(11,4))],
		[center(Vector2i(7,4)),Vector2(6.95,5.62),Vector2(7.46,6.58),center(Vector2i(9,6))]
	]
	if hill: lanes.remove_at(1)
	var result = []
	for line in lanes: result.append(smooth_line(line))
	return result

static func closest(line,point):
	var nearest = line[0]
	var best = nearest.distance_squared_to(point)
	for j in range(1,line.size()):
		var foot = Geometry2D.get_closest_point_to_segment(point,line[j-1],line[j])
		var dist = point.distance_squared_to(foot)
		if dist < best:
			nearest = foot
			best = dist
	return nearest

static func nearest(t,point,limit):
	var best = {"index":-1,"point":point}
	for i in t.streets.size():
		var foot = closest(t.streets[i],point)
		var d = foot.distance_to(point)
		if d<=limit:
			limit = d
			best = {"index":i,"point":foot}
	return best

static func spokes(cells,p):
	var line = PackedVector2Array([center(p)])
	for d in CARDINALS:
		var n = p+d
		if cells.get(n)=="Road":
			line.append(center(p).lerp(center(n),.5))
			line.append(center(p))
	return line

static func snap(t,point):
	var lane = nearest(t,point,SNAP)
	var result = lane.point
	var distance = SNAP if lane.index<0 else point.distance_to(result)
	for p in t.cells:
		var foot
		match t.cells[p]:
			"Road": foot = closest(spokes(t.cells,p),point)
			"Bridge": foot = approach(p,-1 if point.x<RIVER_X else 1)
			_: continue
		if foot.distance_to(point)<distance:
			distance = foot.distance_to(point)
			result = foot
	return result

static func snap_ramp(t,points,start):
	# A stroke starting on the deck may include several cursor samples over
	# the water. Start at the correct bank rather than drawing over the deck.
	var i = 0 if start else points.size()-1
	var side = signf(points[-1 if start else 0].x-RIVER_X)
	if side==0 or abs(points[i].x-RIVER_X)>.79: return
	for p in t.cells:
		if t.cells[p]!="Bridge" or abs(points[i].y-p.y)>.38: continue
		if (points[i].x-RIVER_X)*side<-.32: return
		while i>=0 and i<points.size() and abs(points[i].x-RIVER_X)<.79 and abs(points[i].y-p.y)<.40:
			points[i] = approach(p,side)
			i += 1 if start else -1
		break

static func follows_road(t,p):
	if nearest(t,p,.17).index>=0: return true
	var lot = Vector2i(p.round())
	return t.cells.get(lot)=="Road" and closest(spokes(t.cells,lot),p).distance_to(p)<.17

static func plan(t,points,unit_price):
	var raw = PackedVector2Array(points)
	if raw.is_empty(): return {"path":raw,"length":0.0,"cost":0,"error":"Choose a starting point."}
	if raw.size()>1:
		snap_ramp(t,raw,true)
		snap_ramp(t,raw,false)
		raw[0] = snap(t,raw[0])
		raw[-1] = snap(t,raw[-1])
	var clean = PackedVector2Array([raw[0]])
	for i in range(1,raw.size()):
		if raw[i].distance_to(clean[-1])>.001: clean.append(raw[i])
	var line = smooth_line(clean)
	var length = 0.0
	var error = ""
	var novel = false
	for i in line.size():
		var p = line[i]
		var padding = Vector2(4,3) if t.has("settlement") else Vector2.ZERO
		if p.x<-.30-padding.x or p.x>12.30+padding.x or p.y<-.3-padding.y or p.y>8.3+padding.y:
			error = "Keep the road inside town."
		if abs(p.x-RIVER_X)<.73 or (p.x-RIVER_X)*(line[0].x-RIVER_X)<0:
			error = "Cross the river with a bridge."
		if i:
			var segment_length = p.distance_to(line[i-1])
			length += segment_length
			if not novel:
				var steps = maxi(1,ceili(segment_length/.22))
				for j in steps:
					if not follows_road(t,line[i-1].lerp(p,float(j+.5)/steps)):
						novel = true
						break
	if length<MIN_LENGTH: error = "Drag farther to lay a road."
	elif not novel: error = "A lane already follows this route."
	for p in t.cells:
		if t.cells[p] in ["Bridge","Road"]: continue
		if closest(line,Vector2(p)).distance_to(Vector2(p))<CLEARANCE:
			error = "Route blocked by "+t.cells[p].to_lower()+"."
			break
	var cost = ceili(length*unit_price)
	if t.coins<cost: error = "Not enough coins."
	return {"path":line,"cost":cost,"length":length,"error":error}

static func touches(a,b):
	if a.size()==1: return a[0].distance_to(closest(b,a[0]))<=JOIN
	if b.size()==1: return b[0].distance_to(closest(a,b[0]))<=JOIN
	for i in range(1,a.size()):
		for j in range(1,b.size()):
			if maxf(a[i].x,a[i-1].x)+JOIN<minf(b[j].x,b[j-1].x) or maxf(b[j].x,b[j-1].x)+JOIN<minf(a[i].x,a[i-1].x):
				continue
			var feet = Geometry2D.get_closest_points_between_segments(a[i-1],a[i],b[j-1],b[j])
			if feet[0].distance_squared_to(feet[1])<=JOIN*JOIN: return true
	return false

static func analyze(t):
	var c = t.cells
	var lines = {}
	var neighbours = {}
	for p in c:
		if c[p]!="Road": continue
		lines[p] = spokes(c,p)
		neighbours[p] = []
		for d in CARDINALS:
			if c.get(p+d)=="Road": neighbours[p].append(p+d)
	for i in t.streets.size():
		neighbours[i] = []
		for other in lines:
			if touches(t.streets[i],lines[other]):
				neighbours[i].append(other)
				neighbours[other].append(i)
		lines[i] = t.streets[i]
	var seen = {}
	var queue = HUBS.duplicate()
	if t.has("settlement"):
		queue.clear()
		for home in t.homes:
			for key in lines:
				if key is Vector2i:
					if Vector2(home).distance_to(Vector2(key))<=1.01: queue.append(key)
				elif closest(lines[key],Vector2(home)).distance_to(Vector2(home))<=ACCESS:
					queue.append(key)
		# Join the two road components through a completed bridge.
		for p in c:
			if c[p]!="Bridge": continue
			var left = entrance(p+Vector2i.LEFT,lines,seen,true)
			var right = entrance(p+Vector2i.RIGHT,lines,seen,true)
			if left!=null and right!=null:
				neighbours[left.key].append(right.key)
				neighbours[right.key].append(left.key)
	# Homes can feed separate road systems. Keep each component distinct
	# so the labour market knows which doors actually share a road.
	var components = {}
	var number = 0
	for seed in queue:
		if seed in seen: continue
		number += 1
		var visit = [seed]
		while visit:
			var key = visit.pop_back()
			if seen.has(key): continue
			seen[key] = true
			components[key] = number
			visit.append_array(neighbours.get(key,[]))
	var doors = {}
	var ramps = {}
	for p in c:
		if c[p]=="Road": continue
		if c[p]=="Bridge":
			var both = true
			for side in [-1,1]:
				var foot = entrance(p+Vector2i(side,0),lines,seen,true)
				if foot==null or not seen.has(foot.key): both = false
				if foot!=null: ramps[p+Vector2i(side,0)] = foot.pos
			if both: seen[p] = true
		else:
			var door = entrance(p,lines,seen,false)
			if door!=null:
				doors[p] = door.pos
				if seen.has(door.key):
					seen[p] = true
					components[p] = components[door.key]
	return {"connected":seen,"doors":doors,"ramps":ramps,"components":components}

static func entrance(p,lines,seen,bridge):
	var result = null
	var best = INF
	var point = Vector2(p)
	var target = approach(p,signi(p.x-RIVER_X)) if bridge else point
	for key in lines:
		var foot
		if key is Vector2i:
			if bridge and key!=p: continue
			if not bridge and point.distance_to(Vector2(key))>1.01: continue
			foot = center(key)
		else:
			foot = closest(lines[key],target)
			if target.distance_to(foot)>(.39 if bridge else ACCESS): continue
		var distance = target.distance_to(foot)+(0 if seen.has(key) else 5)
		if distance<best:
			best = distance
			result = {"pos":foot,"key":key}
	return result
