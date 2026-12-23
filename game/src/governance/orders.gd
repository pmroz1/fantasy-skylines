extends RefCounted

const Planner = preload("planner.gd")
const Projects = preload("projects.gd")
const NAMES = ["Reedbank","Highpine"]

static func ensure(sim):
	var defaults = sim.rules.governors.defaults
	for t in sim.s.towns:
		if t.has("orders"): continue
		# Existing appointments predate the ability to delegate spending.
		t.orders = {"mode":"Review" if t.governor else "Auto","priority":defaults.priority,
			"ceiling":defaults.ceiling,"reserve":defaults.reserve,"protected":{},"queued":{},
			"ledger":[],"hold":"","last":-1}

static func plan(sim,i,role):
	if role not in sim.rules.PEOPLE or sim.dynasty.officer(sim.s.dynasty,role) not in sim.dynasty.council(sim.s.dynasty):
		return {"options":[],"blocked":[],"hold":"Select an available courtier."}
	return Planner.new(sim,i,role).plan()

static func set_policy(sim,i,key,value):
	if i>=2: return "Use the town charter to manage local construction."
	var orders = sim.s.towns[i].orders
	match key:
		"ceiling","reserve":
			if not value is int or value<0 or value>10000: return "Choose an amount from 0 to 10,000 coins."
		"mode":
			if value not in ["Auto","Review"]: return "Invalid order."
		"priority":
			if value not in sim.rules.governors.PRIORITIES: return "Invalid mandate."
		_: return "Unknown order."
	if orders[key]==value: return ""
	orders[key] = value
	orders.hold = ""
	if orders.queued:
		orders.queued = {}
		return "Orders changed. The previous approval was cancelled."
	return ""

static func protect(sim,i,p):
	if i>=2: return "Land reservations are limited to the two council seats."
	var t = sim.s.towns[i]
	if not sim.Town.inside(p,t): return "Choose a lot inside town."
	var order = t.orders
	if order.protected.has(p):
		order.protected.erase(p)
		order.hold = ""
		return "Released for governor projects."
	order.protected[p] = true
	if order.queued and (p==order.queued.lot or p in order.queued.roads):
		order.queued = {}
		return "Lot reserved. Conflicting approval cancelled."
	return "Reserved for your own construction."

static func release(t):
	t.orders.queued = {}
	t.orders.hold = ""
	t.governor = ""

static func dismiss(sim,i):
	var t = sim.s.towns[i]
	if not t.governor: return "You already govern this town."
	var id = sim.dynasty.officer(sim.s.dynasty,t.governor)
	release(t)
	sim.dynasty.change(sim,id,-5,-3,"Stepped down as governor of "+NAMES[i]+".")
	return "You govern "+NAMES[i]+" directly."

static func approve(sim,i,job):
	var t = sim.s.towns[i]
	if not t.governor or job.get("role")!=t.governor: return "Appoint this governor first."
	if job.get("officer")!=sim.dynasty.officer(sim.s.dynasty,t.governor): return "The governor has changed."
	var issue = Projects.validate(sim,i,job,sim.report(i))
	if issue: return issue
	t.orders.queued = job.duplicate(true)
	t.orders.hold = ""
	return "Approved for the next season. The town will recheck the full cost."

static func note(sim,i,job,message):
	var t = sim.s.towns[i]
	var id = sim.dynasty.officer(sim.s.dynasty,t.governor)
	var name = sim.s.dynasty.people[id].name
	var item = {"season":sim.s.season,"id":id,"name":name,"text":message,"job":job}
	t.orders.ledger.push_front(item)
	if t.orders.ledger.size()>24: t.orders.ledger.pop_back()
	sim.remember("%s   •   %s   •   %s"%[NAMES[i],name,message])

static func advance(sim,i):
	var t = sim.s.towns[i]
	var policy = t.orders
	if not t.governor or policy.last==sim.s.season: return
	if policy.mode=="Review" and not policy.queued: return
	policy.last = sim.s.season
	var job = policy.queued
	policy.queued = {}
	if job:
		if job.role!=t.governor or job.officer!=sim.dynasty.officer(sim.s.dynasty,t.governor):
			note(sim,i,{},"The previous governor’s order lapsed.")
			return
	else:
		var proposal = plan(sim,i,t.governor)
		if not proposal.options:
			if proposal.hold!=policy.hold:
				policy.hold = proposal.hold
				note(sim,i,{},proposal.hold)
			return
		job = proposal.options[0]
	policy.hold = ""
	var issue = Projects.execute(sim,i,job)
	if issue:
		note(sim,i,{},"Order held. "+issue)
		return
	var route = " + 1 road lot" if job.roads.size()==1 else " + %d road lots"%job.roads.size() if job.roads else ""
	note(sim,i,job,"%s%s   •   %d coins"%[Projects.title(job),route,job.cost.coins])

