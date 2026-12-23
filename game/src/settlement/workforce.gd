extends RefCounted

# A forecast owns its own roster. A failed hiring attempt has no effect on
# the next site in the town's priority order.
var people = {}
var crews = {}
var components
var walk
var wards

func _init(t,network,range_in_lots,neighbourhoods):
	components = network.components
	walk = range_in_lots
	wards = neighbourhoods
	for p in t.homes:
		var h = t.homes[p]
		var capacity = h.count if h.group in ["Peasants","Townspeople"] else 0
		var worker = {"capacity":capacity,"jobs":{},"assigned":0,"gates":{}}
		people[p] = worker
		if not capacity: continue
		# Neighbours can walk to a common road entrance. There is no
		# transfer between disconnected roads or across open water.
		for gate in wards[p].homes:
			if gate not in components: continue
			var key = components[gate]
			if key not in worker.gates or p.distance_squared_to(gate)<p.distance_squared_to(worker.gates[key]):
				worker.gates[key] = gate

func nearby(a,b):
	return (a.x<6)==(b.x<6) and a.distance_to(b)<=walk

func hire(site,amount):
	if amount==0: return ""
	var component = components.get(site,-1)
	var local = {}
	for home in people:
		if nearby(site,home): local[wards[home].anchor] = true
	var candidates = []
	var room = 0
	for p in people:
		var family = people[p]
		var spare = family.capacity-family.assigned
		if not spare: continue
		var gate = family.gates.get(component)
		if gate==null and wards[p].anchor not in local: continue
		candidates.append({"p":p,"gate":gate,"distance":p.distance_to(site),"count":0})
		room += spare
	if room<amount: return "Need %d reachable workers"%(amount-room)
	# Favour a short commute while sharing work among neighbouring homes.
	crews[site] = {}
	for n in amount:
		var best = INF
		var pick
		for candidate in candidates:
			var family = people[candidate.p]
			if family.assigned==family.capacity: continue
			var score = candidate.distance+2.0*family.assigned
			if score<best:
				best = score
				pick = candidate
		pick.count += 1
		people[pick.p].assigned += 1
	for entry in candidates:
		if not entry.count: continue
		people[entry.p].jobs[site] = {"count":entry.count,"gate":entry.gate}
		crews[site][entry.p] = entry.count
	return ""

# The same centre lines and bridge ramps used by loaded carts. Only the
# short walk from a house to the network is off-road.
static func route(routes,home,site,job):
	if job.gate!=null:
		var road = routes.path(job.gate,site)
		if road:
			var line = road.line.duplicate()
			if job.gate!=home:
				var access = alley(Vector2(home),line[1])
				access.append_array(line.slice(2))
				line = access
			return line
	if (home.x<6)!=(site.x<6): return PackedVector2Array()
	var line = alley(Vector2(home),Vector2(site))
	line[-1] = line[-1].move_toward(line[-2],.34)
	return line

static func alley(a,b):
	# Foot traffic uses the margins between lots, leaving the centre
	# of each plot free for the building.
	var corner = a+Vector2(.5 if b.x>a.x else -.5,.5 if b.y>a.y else -.5)
	var end = b.round()+Vector2(-.5 if b.x>a.x else .5,-.5 if b.y>a.y else .5)
	if absf(b.x-a.x)<.55: end.x = corner.x
	if absf(b.y-a.y)<.55: end.y = corner.y
	var path = PackedVector2Array([a.move_toward(corner,.36),corner])
	for point in [Vector2(end.x,corner.y),end,Vector2(end.x,b.y),b]:
		if path[-1].distance_to(point)>.01: path.append(point)
	return path

