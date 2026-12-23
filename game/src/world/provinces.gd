extends RefCounted

const Trade = preload("trade.gd")
const Planner = preload("../governance/planner.gd")
const Projects = preload("../governance/projects.gd")
const HOME = ["Reedbank","Highpine"]

static func name(sim,i):
	return HOME[i] if i<2 else sim.rules.provinces.towns[i].city

static func delegate(sim,i):
	return sim.s.dynasty.slots[4+sim.rules.dynasty.HOUSES.find(sim.s.realm.lands[i].key)]

static func owner(sim,i):
	if i<2 or sim.s.realm.lands[i].owned: return sim.s.clan
	return sim.s.dynasty.people[delegate(sim,i)].house

static func arms(sim,i):
	if i<2 or sim.s.realm.lands[i].owned: return sim.s.arms
	var h = sim.rules.dynasty.houses[sim.s.realm.lands[i].key]
	return {"field":h.field,"motif":h.motif}

static func record(sim,i,message):
	var rows = sim.s.realm.history
	rows.push_front({"season":sim.s.season,"city":i,"text":message})
	if rows.size()>48: rows.pop_back()
	return message

static func settlement(sim,i):
	var t = sim.economy.create()
	var y = [4,2,6,5][i-2]
	var mirror = i in [3,5]
	var sites = {Vector2i(9,1):"House",Vector2i(10,1):"House",Vector2i(8,1):"Well",
		Vector2i(9,-1):"Market",Vector2i(5,-1):"Farm",Vector2i(3,1):"Timber"}
	match i:
		2:
			sites[Vector2i(2,-1)] = "Timber"
		3:
			sites[Vector2i(5,1)] = "Farm"
			sites[Vector2i(2,-1)] = "Granary"
		4:
			sites[Vector2i(4,-1)] = "Quarry"
			sites[Vector2i(2,1)] = "Quarry"
		5:
			sites[Vector2i(4,1)] = "Workshop"
			sites[Vector2i(8,-1)] = "Watch"
	for x in range(1,12):
		t.cells[Vector2i(x,y)] = "Bridge" if x==6 else "Road"
	for point in sites:
		var p = Vector2i(12-point.x if mirror else point.x,y+point.y)
		t.cells[p] = sites[point]
		if sites[point]=="House":
			var group = "Townspeople" if i==5 and point.x==10 else "Peasants"
			t.homes[p] = {"group":group,"count":sim.rules.settlement.groups[group].base}
	t.tools = 8
	sim.economy.census.ensure(t)
	return t

static func ensure(sim):
	var s = sim.s
	if s.has("realm"): return
	s.realm = {"lands":{},"loads":[],"serial":0,"history":[]}
	for i in sim.rules.provinces.towns:
		var spec = sim.rules.provinces.towns[i]
		var t = settlement(sim,i)
		s.towns.append(t)
		s.realm.lands[i] = {"key":spec.house,"owned":false,"auto":true,"delivered":0,"volume":0,
			"reopen":0,"contract":{},"counter":{},"last":"","recent":"The town joined the river council.",
			"works":0,"next":s.season+spec.interval,"change":0}
	sim.governors.ensure(sim)
	for i in s.realm.lands:
		s.towns[i].orders.priority = sim.rules.provinces.towns[i].priority

static func charter_error(sim,i):
	var land = sim.s.realm.lands[i]
	var cfg = sim.rules.provinces.caravans
	if land.owned: return "Already part of your house."
	var issue = sim.foreign.charter_error(sim,i)
	if issue: return issue
	if land.delivered<cfg.charter_deliveries: return "Complete %d more deliveries."%(cfg.charter_deliveries-land.delivered)
	if Trade.standing(sim,i).value<cfg.charter_standing: return "Improve relations with the delegate."
	if land.contract or land.counter: return "Conclude trade talks and close the active route first."
	if Trade.shipments(sim.s,i): return "Wait for the final caravan."
	if sim.s.towns[0].coins<cfg.charter_price: return "Reedbank cannot afford this charter."
	return ""

static func charter(sim,i):
	if i not in sim.s.realm.lands: return "Unknown province."
	var error = charter_error(sim,i)
	if error: return error
	var land = sim.s.realm.lands[i]
	var cost = sim.rules.provinces.caravans.charter_price
	sim.s.towns[0].coins -= cost
	land.owned = true
	sim.foreign.incorporated(sim,i)
	land.auto = false
	land.last = ""
	var msg = "House %s took control of %s for %d coins."%[sim.s.clan,name(sim,i),cost]
	sim.remember(msg)
	return record(sim,i,msg)

static func toggle(sim,i):
	var land = sim.s.realm.lands[i]
	if not land.owned: return "A town charter is required."
	land.auto = not land.auto
	land.next = sim.s.season+1
	return "Local steward resumed construction." if land.auto else "You control construction."

static func develop(sim,i):
	var land = sim.s.realm.lands[i]
	if not land.auto or sim.s.season<land.next: return
	var spec = sim.rules.provinces.towns[i]
	var id = delegate(sim,i)
	# This scoped campaign view can issue orders only for this house's town.
	# The player's campaign never gains that authority without a charter.
	var local = sim.get_script().new(sim.rules)
	local.s = sim.s
	local.local_town = i
	var plan = Planner.new(local,i,spec.role,id).plan()
	land.next = sim.s.season+spec.interval
	if not plan.options:
		land.next += 4
		return
	var job = plan.options[0]
	if Projects.execute(local,i,job): return
	land.works += 1
	land.recent = "%s   •   %s"%[sim.s.dynasty.people[id].name,Projects.title(job)]
	record(sim,i,land.recent)

static func advance(sim):
	var reports = {}
	for i in sim.s.realm.lands:
		var t = sim.s.towns[i]
		var report = sim.report(i)
		reports[i] = report
		t.stock = report.stock
		t.coins += report.income
		sim.s.realm.lands[i].change = sim.economy.settle(t,report)
	Trade.advance(sim)
	sim.foreign.advance(sim,reports)
	for i in sim.s.realm.lands: develop(sim,i)

