extends RefCounted

# A planner exists only for a single preview or seasonal decision.
const Sites = preload("sites.gd")
const Projects = preload("projects.gd")
const C = preload("../settlement/catalog.gd")
const PRODUCTION = ["Farm","Mill","Bakery","Market","Warehouse","Quarry","Timber","Workshop"]

var sim
var i
var t
var r
var role
var officer
var cfg
var sites
var options = []
var blocked = []
var placed = {}

func _init(campaign,town,office,delegate=-1):
	sim = campaign
	i = town
	t = sim.s.towns[i]
	r = sim.report(i)
	role = office
	cfg = sim.rules.governors
	officer = delegate if delegate>=0 else sim.dynasty.officer(sim.s.dynasty,role)
	sites = Sites.new(t,r,cfg.defaults.road_limit)
	for p in t.cells:
		var kind = t.cells[p]
		if not placed.has(kind): placed[kind] = []
		placed[kind].append(p)

func count(kind):
	return placed.get(kind,[]).size()

func active(kind):
	for p in placed.get(kind,[]):
		if p in r.working: return true
	return false

func factors(kind,category,base):
	var p = sim.s.dynasty.people[officer]
	var parts = {"Public need":base,"Office":cfg.weights[role][category]}
	for trait_name in p.traits:
		var amount = cfg.weights[trait_name][category]
		if amount: parts[trait_name] = amount
	if t.orders.priority==category: parts["Your priority"] = cfg.defaults.mandate_bonus
	if i==0 and sim.dynasty.request(sim.s,officer)==kind and not sim.dynasty.bond(sim.s,officer).get("project",false):
		parts["Personal request"] = cfg.defaults.request_bonus
	return parts

func offer(action,kind,category,base,why,choices):
	var parts = factors(kind,category,base)
	var points = 0
	for value in parts.values(): points += value
	var issue = "No suitable unreserved site within road range."
	var tries = 0
	for location in choices:
		var p = location.p
		if p in t.orders.protected or p in t.get("paused",{}): continue
		var path = location.roads
		var spur = sites.spurs.get(path[0],PackedVector2Array()) if path else PackedVector2Array()
		var cost = Projects.price(sim,i,action,kind,p,path,spur)
		var shortfall = Projects.funds(sim,i,cost)
		if shortfall:
			issue = shortfall
			continue
		var job = {"action":action,"kind":kind,"lot":p,"roads":path,"spur":spur,"cost":cost,"why":why,
			"category":category,"score":points,"parts":parts,"role":role,"officer":officer}
		issue = Projects.validate(sim,i,job,r)
		if not issue:
			options.append(job)
			return
		tries += 1
		if tries>=12: break
	blocked.append({"score":points,"kind":kind,"reason":issue})

func build(kind,category,base,why,targets=[]):
	var radius = 0
	if t.has("settlement"):
		var spec = sim.rules.settlement.sites[kind]
		if spec.jobs>r.free:
			blocked.append({"score":base,"kind":kind,"reason":"Need %d more workers."%(spec.jobs-r.free)})
			return
		if kind!="House" and r.groups.get(C.unlocked_by(kind),0)==0: return
		radius = spec.radius
	elif kind=="Well": radius = 3
	offer("Build",kind,category,base,why,sites.locations(kind,radius,targets,sim.rules.balance))

func upgrade(kind,category,base,why):
	var choices = []
	for p in placed.get(kind,[]):
		if p in r.working and sim.upgrade_price(i,p)>0:
			choices.append({"p":p,"roads":[]})
	if choices: offer("Upgrade",kind,category,base,why,choices)

func repair():
	for kind in placed:
		if kind in ["Well","Bridge","Road"]: continue
		if t.has("settlement") and kind not in PRODUCTION: continue
		for p in placed[kind]:
			if p in r.network.connected or p in t.get("paused",{}) or p in t.orders.protected: continue
			var path = sites.connections(p)
			if not path: continue
			offer("Connect",kind,"Trade",145,"Restore a road to an existing "+C.title(kind).to_lower()+".",[{"p":p,"roads":path}])
			break

func frontier():
	if not t.homes:
		build("House","Growth",200,"The first household supplies the town’s workforce.")
		return
	var freight = t.has("freight")
	if r.dry: build("Well","Services",100,"Bring clean water to homes outside well coverage.",r.dry.keys())
	if not count("Farm"): build("Farm","Food",106,"Start a grain harvest to replace emergency meals.")
	if freight and not count("Warehouse"):
		build("Warehouse","Trade",96,"Give carts a depot for grain and building supplies.")
	if freight and count("Farm") and not count("Mill"):
		build("Mill","Food",105,"Mill local grain into flour for the bakery.")
	if freight and count("Mill") and not count("Bakery"):
		build("Bakery","Food",109,"Turn flour into bread for local markets.")
	var food_ready = active("Farm") and (not freight or (active("Mill") and active("Bakery")))
	if r.missing.has("Market") and food_ready:
		var homes = []
		for p in r.unmet:
			if "Market" in r.unmet[p]: homes.append(p)
		build("Market","Trade",108,"Connect households to a local market.",homes)
	var supplied = food_ready and active("Market") and (not freight or active("Warehouse"))
	var small = count("House")<2
	var potential = r.harvest
	if freight:
		var mill = 0
		var bakery = 0
		for p in r.working:
			if t.cells[p]=="Mill": mill += sim.economy.amount(t,p)
			if t.cells[p]=="Bakery": bakery += sim.economy.amount(t,p)
		potential = mini(mini(potential,mill)*sim.rules.settlement.haul.bread_per_flour,bakery)
	var target = cfg.defaults.target_homes
	var demand = r.need+sim.rules.settlement.groups.Peasants.base
	if supplied and potential<demand and count("House")<target:
		upgrade("Farm","Food",85,"Increase harvests before expanding housing.")
		if i>=2 and count("Farm")<3:
			build("Farm","Food",82,"Plant fields for the next households.")
		if freight: upgrade("Mill","Food",77,"Raise the flour quota for a larger population.")
	if count("House")<target and r.fed==r.need and (supplied or (r.free<2 and not food_ready)):
		if potential>=demand or small:
			build("House","Growth",95 if small else 43,"Welcome more workers." if small else "Food output can support another family.")
	if not supplied: return
	if not count("Timber"): build("Timber","Trade",88,"Replenish timber for local construction.")
	if not count("Quarry"): build("Quarry","Trade",74,"Supply stone for services and workshops.")
	if r.groups.Townspeople>0 and not count("Workshop") and active("Timber"):
		build("Workshop","Trade",74,"Convert local timber into tools.")
	if t.orders.priority=="Growth" and count("House")>=3 and r.groups.Townspeople==0 and r.groups.Peasants>0:
		var choices = []
		for p in t.homes:
			if t.homes[p].group=="Peasants": choices.append({"p":p,"roads":[]})
		offer("Promote","House","Growth",74,"Bring townspeople into the city and unlock civic services.",choices)
	for service in ["Watch","School","Chapel","Garrison","Cathedral","Hall"]:
		if r.groups.get(C.unlocked_by(service),0)==0: continue
		var needs = []
		for p in r.unmet:
			if service in r.unmet[p]: needs.append(p)
		if needs: build(service,"Services",117,"Meet residents’ need for a "+C.title(service).to_lower()+".",needs)
	if count("House")>=3 and r.fed==r.need:
		upgrade("Market","Trade",19,"Raise receipts at a working market.")
		if freight: upgrade("Warehouse","Trade",12,"Increase the depot’s available storage.")

func established():
	var b = sim.rules.balance
	var desired = mini(cfg.defaults.target_homes,count("House")+1)
	var next_need = r.need+(b.households if count("House")<desired else 0)
	if i==1: next_need += sim.shipments()
	if r.dry: build("Well","Services",165,"Restore water to an inactive household.",r.dry.keys())
	if not count("Market"): build("Market","Trade",160,"Open a market so grain can reach homes.")
	if r.harvest<next_need:
		build("Farm","Food",97,"Expand harvests to meet local demand and exports.")
		upgrade("Farm","Food",94,"Raise farm output without taking more land.")
	if r.capacity<next_need:
		upgrade("Bridge","Trade",117,"Increase freight capacity across the river.")
		if not (i==0 and sim.s.pledged): build("Bridge","Trade",109,"Link both banks with another public crossing.")
	if count("House")<desired and r.fed==r.need and r.capacity>=next_need and r.harvest>=next_need:
		build("House","Growth",72,"Settle households with road, food and water access.")
	if r.fed>0:
		upgrade("Market","Trade",55,"Earn more from the grain reaching the market.")
		if count("House")<desired and not r.dry:
			upgrade("Well","Services",53,"Extend water coverage before new families arrive.")

func plan():
	repair()
	if t.has("settlement"): frontier()
	else: established()
	options.sort_custom(func(a,b): return a.score>b.score)
	blocked.sort_custom(func(a,b): return a.score>b.score)
	var hold = "Current needs are met. No further work planned."
	if blocked: hold = C.title(blocked[0].kind)+"   •   "+blocked[0].reason
	elif not options and t.has("settlement") and r.idle: hold = "Check idle sites and paused jobs in the city."
	return {"options":options,"blocked":blocked,"hold":hold}

