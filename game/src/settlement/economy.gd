extends RefCounted

const Catalog = preload("catalog.gd")
const Streets = preload("../streets.gd")
const Districts = preload("../districts.gd")
const Freight = preload("freight.gd")
const Workforce = preload("workforce.gd")
const Households = preload("households.gd")
const WALK = 2.5
const PRIORITY = ["Farm","Warehouse","Mill","Bakery","Timber","Quarry","Market","Workshop","Watch","School","Chapel","Granary","Garrison","Cathedral","Hall","Palace","Well"]
const UPGRADES = {"Farm":8,"Timber":3,"Quarry":2,"Market":2,"Granary":30,"Well":1,"Workshop":1,"Watch":1,"School":1,"Chapel":1,"Garrison":1,"Cathedral":4,"Hall":4,"Palace":8,"Mill":12,"Bakery":24,"Warehouse":1}

var book
var balance
var census

func _init(rules):
	book = rules.settlement
	balance = rules.balance
	census = Households.new(rules)

func create():
	var s = book.supplies
	var t = {"settlement":true,"coins":s.coins,"wood":s.wood,"stone":s.stone,"tools":s.tools,"stock":s.grain,
		"cells":{},"levels":{},"streets":[],"charters":{},"governor":"",
		"homes":{},"paused":{},"relief":-1}
	census.ensure(t)
	return t

static func population(t):
	var numbers = {}
	for id in Catalog.GROUPS: numbers[id] = 0
	for home in t.homes.values(): numbers[home.group] += home.count
	return numbers

func price(t,kind,pledged):
	var result = book.sites[kind].duplicate()
	if kind=="Bridge" and pledged:
		for key in Catalog.COST_KEYS: result[key] = 0
	return result

static func shortage(t,cost):
	for key in Catalog.COST_KEYS:
		if cost.get(key,0)>t[key]:
			return "Need %d more %s."%[cost[key]-t[key],"timber" if key=="wood" else key]
	return ""

static func spend(t,cost):
	for key in Catalog.COST_KEYS: t[key] -= cost.get(key,0)

func check(t,kind,pledged):
	if not t.has("freight") and kind in ["Warehouse","Mill","Bakery"]: return "Enable freight first."
	if kind=="House": return shortage(t,book.sites.House)
	if t.homes.is_empty(): return "Build your first house to welcome peasants."
	if kind=="Road": return ""
	var required = Catalog.unlocked_by(kind)
	if not required: return "Unknown site."
	if population(t)[required]==0: return "Requires "+Catalog.title(required).to_lower()+"."
	if kind=="Palace" and "Palace" in t.cells.values(): return "The capital already has a palace."
	return shortage(t,price(t,kind,pledged))

func place(t,p,kind,pledged):
	spend(t,price(t,kind,pledged))
	t.cells[p] = kind
	if t.has("freight"): Freight.register(t,p)
	if kind=="House":
		t.homes[p] = {"group":"Peasants","count":book.groups.Peasants.base}
		census.enrol(t,p)

func remove(t,p):
	var kind = t.cells[p]
	if t.has("freight"): Freight.demolish(t,p)
	t.homes.erase(p)
	t.paused.erase(p)
	if kind in book.sites:
		for key in ["wood","stone","tools"]: t[key] += floori(book.sites[kind][key]*.5)

func amount(t,p):
	var kind = t.cells[p]
	var site = book.sites[kind]
	var base = site.radius if kind in ["Well","Watch","School","Chapel","Garrison"] else site.output
	if Catalog.deposit(p)==kind: base += book.land[kind]
	return base+(t.levels.get(p,1)-1)*UPGRADES.get(kind,0)

func radius(t,p):
	var kind = t.cells[p]
	return book.sites[kind].radius+(t.levels.get(p,1)-1 if kind in ["Well","Watch","School","Chapel","Garrison"] else 0)

static func same_bank(a,b):
	return (a.x<6)==(b.x<6)

static func reachable(t,p,network):
	if network.connected.has(p): return true
	for home in t.homes:
		if same_bank(home,p) and home.distance_to(p)<=WALK: return true
	return false

func report(t,imports=0):
	var hauling = t.has("freight")
	var network = Streets.analyze(t)
	var labour = Workforce.new(t,network,WALK,census.wards(t))
	var groups = population(t)
	var residents = 0
	for n in groups.values(): residents += n
	var workers = groups.Peasants+groups.Townspeople
	var free = workers
	var jobs = 0
	var working = {}
	var idle = {}
	var bridges = 0
	var services = []
	var output = {"Timber":0,"Farm":0,"Quarry":0,"Workshop":0,"Granary":0,"Market":0,"Hall":0,"Palace":0,"Cathedral":0}
	for p in t.cells:
		if t.cells[p]=="Bridge":
			if network.connected.has(p):
				working[p] = true
				bridges += 1
			else: idle[p] = "Connect both ramps"
		if t.cells[p]=="House": working[p] = true
	for kind in PRIORITY:
		var spec = book.sites[kind]
		for p in t.cells:
			if t.cells[p]!=kind: continue
			if t.paused.has(p):
				idle[p] = "Paused"
				continue
			if kind!="Well" and not reachable(t,p,network):
				idle[p] = "Needs a path to a home"
				continue
			jobs += spec.jobs
			if free<spec.jobs:
				idle[p] = "Short %d workers"%(spec.jobs-free)
				continue
			if not hauling and kind=="Workshop" and t.wood+output.Timber<2:
				idle[p] = "Needs 2 timber"
				continue
			var problem = labour.hire(p,spec.jobs)
			if problem:
				idle[p] = problem
				continue
			free -= spec.jobs
			working[p] = true
			if spec.radius: services.append(p)
			if kind in output: output[kind] += amount(t,p)
			if not hauling and kind=="Workshop": output.Timber -= 2
	var districts = Districts.calculate(t,working,balance)
	var harvest = output.Farm+(districts[0].bonus if output.Farm else 0)
	var storage = book.supplies.storage+output.Granary+districts[1].bonus
	if hauling: storage = maxi(storage,book.start.provisions)
	var supply = t.stock+imports+(0 if hauling else harvest)
	var spent = {}
	var fed = 0
	var meals = {}
	var covered = {}
	var unmet = {}
	var dry = {}
	var happy = 0
	var missing = {}
	var food_left = supply
	for p in t.homes:
		var family = t.homes[p]
		var access = {}
		for place_pos in services:
			if not same_bank(place_pos,p) or place_pos.distance_to(p)>radius(t,place_pos): continue
			var kind = t.cells[place_pos]
			access[kind] = true
			if kind=="Garrison": access.Watch = true
			if kind=="Cathedral": access.Chapel = true
		covered[p] = access
		var remaining = family.count
		if hauling:
			for market in services:
				if t.cells[market]!="Market" or not same_bank(market,p) or market.distance_to(p)>radius(t,market): continue
				var used = mini(remaining,Freight.qty(t,market,"bread")-spent.get(market,0))
				spent[market] = spent.get(market,0)+used
				remaining -= used
				if not remaining: break
		var provided = mini(remaining,food_left)
		food_left -= provided
		remaining -= provided
		fed += family.count-remaining
		var has_meals = remaining==0
		var needs = []
		if not has_meals: needs.append("Bread" if hauling else "Grain")
		if not access.has("Well"): dry[p] = true
		for service in Catalog.NEEDS[family.group]:
			if not access.has(service): needs.append(service)
		for need in needs: missing[need] = missing.get(need,0)+1
		unmet[p] = needs
		meals[p] = has_meals
		if needs.is_empty(): happy += family.count
	var households = census.report(t,labour.people,unmet,meals,labour.wards)
	var income = households.tax+households.bonus+output.Cathedral+output.Palace+output.Hall-t.charters.size()*balance.toll
	if fed: income += output.Market
	if fed and fed==residents: income += districts[2].bonus
	return {"network":network,"working":working,"idle":idle,"residents":residents,"groups":groups,
		"workers":workers,"free":free,"jobs":jobs,"happy":happy,"covered":covered,"unmet":unmet,"missing":missing,
		"harvest":harvest,"supply":supply,"need":residents,"fed":fed,"stock":mini(storage,food_left),"storage":storage,
		"spent":spent,"imports":imports,"households":households,"crews":labour.crews,
		"capacity":storage,"income":income,"bridges":bridges,"districts":districts,"dry":dry,"inactive":idle.size(),
		"wood":output.Timber,"stone":output.Quarry,"tools":output.Workshop}

func can_promote(t,p,target,r,family_pays=false):
	if not t.homes.has(p) or target not in Catalog.NEXT.get(t.homes[p].group,[]):
		return "This home cannot take that title."
	if target=="Monarchs" and r.groups.Monarchs: return "Only one royal household may reign."
	var spec = book.groups[target]
	if r.residents<spec.threshold: return "Grow to %d residents."%spec.threshold
	if not r.unmet[p].is_empty(): return "Needs "+Catalog.line(r.unmet[p])+"."
	var missing = []
	# Law enforcement is a new need after the first town charter. Peasants
	# cannot commission a watch post until a town household has moved in.
	var required = Catalog.NEEDS.Peasants if target=="Townspeople" else Catalog.NEEDS[target]
	for service in required:
		if not r.covered[p].has(service): missing.append(service)
	if missing: return "Needs "+Catalog.line(missing)+" nearby."
	if r.fed<r.need: return "Feed the settlement first."
	if family_pays:
		var error = census.mobility_error(t,p,target)
		if error: return error
		return shortage(t,{"tools":spec.tools})
	return shortage(t,spec)

func promote(t,p,target,family_pays=false):
	var spec = book.groups[target]
	var home = t.homes[p]
	if family_pays:
		home.family.cash -= spec.coins
		t.tools -= spec.tools
	else: spend(t,spec)
	home.family.promotions.append({"season":t.civic.tick,"from":home.group,"to":target,"family_paid":family_pays})
	home.family.secure = 0
	home.group = target
	home.count = spec.base

func settle(t,r):
	census.settle(t,r.households)
	if t.has("freight"):
		for p in r.spent: Freight.adjust(t.freight,p,"bread",-r.spent[p])
	else:
		for key in ["wood","stone","tools"]: t[key] += r[key]
	var change = 0
	for p in t.homes:
		var h = t.homes[p]
		var spec = book.groups[h.group]
		var before = h.count
		if r.unmet[p].is_empty():
			h.count = mini(spec.base+spec.growth,h.count+1)
		else: h.count = maxi(spec.base,h.count-1)
		change += h.count-before
	return change
