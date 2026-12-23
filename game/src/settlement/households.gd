extends RefCounted

const Catalog = preload("catalog.gd")
const STAGES = ["Cottage","Established","Prosperous"]
const WARDS = ["Lane","Quarter","Borough"]
var cfg
var book

func _init(rules):
	cfg = rules.households
	book = rules.settlement

# Register only at construction, initial seeding and save migration. Reading
# city reports or governor forecasts must never issue an ID or move money.
func ensure(t):
	if not t.has("settlement"): return
	if not t.has("civic"):
		var bands = {}
		for group in Catalog.GROUPS: bands[group] = "Standard"
		t.civic = {"serial":0,"tick":0,"bands":bands,"last_tax":0,"last_bonus":0}
	for p in t.homes:
		if not t.homes[p].has("family"): enrol(t,p)

func enrol(t,p):
	var id = t.civic.serial
	t.civic.serial += 1
	var names = cfg.families
	var face = posmod(id*5+p.x+3*p.y,12)
	var faces = {}
	for other in t.homes.values():
		if other.has("family"): faces[other.family.face] = faces.get(other.family.face,0)+1
	for n in 12:
		if faces.get(face,0)<=floori(id/12.0): break
		face = (face+1)%12
	var name = names.surnames[id%names.surnames.size()]
	if id>=names.surnames.size(): name += " "+str(1+floori(id/float(names.surnames.size())))
	t.homes[p].family = {"id":id,"name":name,"given":names.given[face],"face":face,
		"since":t.civic.tick,"cash":names.savings,"stage":0,"secure":0,"distress":0,
		"garden":false,"aid":-1,"history":[],"promotions":[]}

# Neighbourhoods are local, same-bank clusters. A bridge carries workers
# but cannot extend the range of local amenities across the river.
func wards(t):
	var result = {}
	var remaining = {}
	for p in t.homes: remaining[p] = true
	var radius = cfg.neighbourhoods.radius
	for root in t.homes:
		if root not in remaining: continue
		remaining.erase(root)
		var queue = [root]
		var members = []
		var garden = false
		while queue:
			var p = queue.pop_back()
			members.append(p)
			if t.homes[p].family.garden: garden = true
			for other in remaining.keys():
				if (other.x<6)!=(p.x<6) or other.distance_squared_to(p)>radius*radius: continue
				remaining.erase(other)
				queue.append(other)
		var w = {"anchor":root,"homes":members,"garden":garden,"population":0,"employed":0,
			"tax":0,"cash":0,"secure":0,"established":0,"prosperous":0,"level":0,"bonus":0}
		for p in members: result[p] = w
	return result

func tax_due(group,needs,food,band):
	if not food: return 0
	var base = book.groups[group].tax
	if needs: base = maxi(1,floori(base*.5))
	return roundi(base*cfg.taxes[band]*.01)

func account(t,p,roster,needs,food,garden):
	var h = t.homes[p]
	var f = h.family
	var policy = t.civic.bands[h.group]
	var budget = cfg.budgets[h.group]
	var wages = roster.assigned*cfg.families.wage
	var available = f.cash+budget.income+wages
	var bills = budget.cost+needs.size()*cfg.families.shortage_cost
	if garden: bills = maxi(0,bills-cfg.neighbourhoods.garden_saving)
	var spent = mini(available,bills)
	var due = tax_due(h.group,needs,food,policy)
	var paid = mini(available-spent,due)
	var cash = available-spent-paid
	var secure = needs.is_empty() and spent==bills and paid==due and cash>=f.cash
	var streak = f.secure+1 if secure else 0
	var distress = f.distress+1 if cash==0 and (paid<due or spent<bills or not food) else 0
	var stage = f.stage
	var invest = 0
	var dev = cfg.development
	if stage<2 and streak>=(stage+1)*dev.secure_seasons and cash>=dev.renovation+dev.reserve:
		stage += 1
		invest = dev.renovation
		cash -= invest
	elif stage and distress>=dev.distress_seasons:
		stage -= 1
		distress = 0
	return {"paid":paid,"due":due,"private_income":budget.income,"wages":wages,"spent":spent,
		"bills":bills,"invest":invest,"cash":cash,"delta":cash-f.cash,"secure":streak,
		"distress":distress,"stage":stage,"band":policy,"food":food,"jobs":roster.jobs,
		"assigned":roster.assigned,"workers":roster.capacity}

func report(t,roster,unmet,meals,map):
	var families = {}
	var taxes = 0
	var bonus = 0
	var districts = []
	var shortfalls = 0
	for p in t.homes:
		var h = t.homes[p]
		var w = map[p]
		var a = account(t,p,roster[p],unmet[p],meals[p],w.garden)
		families[p] = a
		taxes += a.paid
		w.population += h.count
		w.employed += a.assigned
		w.cash += h.family.cash
		w.tax += a.paid
		if a.secure: w.secure += 1
		if a.paid<a.due or a.spent<a.bills: shortfalls += 1
		if h.family.stage>=1 and not unmet[p]: w.established += 1
		if h.family.stage==2 and not unmet[p]: w.prosperous += 1
		if w.anchor==p: districts.append(w)
	for w in districts:
		if w.prosperous>=3:
			w.level = 2
			w.bonus = cfg.neighbourhoods.borough_income
		elif w.established>=2:
			w.level = 1
			w.bonus = cfg.neighbourhoods.quarter_income
		w.name = t.homes[w.anchor].family.name+" "+WARDS[w.level]
		bonus += w.bonus
	return {"accounts":families,"wards":districts,"locations":map,"tax":taxes,"bonus":bonus,"shortfalls":shortfalls}

func settle(t,report):
	t.civic.tick += 1
	t.civic.last_tax = report.tax
	t.civic.last_bonus = report.bonus
	for p in t.homes:
		var f = t.homes[p].family
		var a = report.accounts[p]
		for key in ["cash","secure","distress","stage"]: f[key] = a[key]
		f.history.push_front({"season":t.civic.tick,"cash":f.cash,"change":a.delta,"tax":a.paid,
			"jobs":a.assigned,"renovation":a.invest,"wages":a.wages,"spent":a.spent})
		if f.history.size()>8: f.history.pop_back()

func mobility_error(t,p,target):
	var f = t.homes[p].family
	var dev = cfg.development
	if f.secure<dev.mobility_seasons: return "Need %d more secure seasons."%(dev.mobility_seasons-f.secure)
	var shortfall = book.groups[target].coins+dev.reserve-f.cash
	if shortfall>0: return "The family needs %d more coins."%shortfall
	return ""

func change_rate(sim,i,group,band):
	if not sim.controls(i) or not sim.s.towns[i].has("civic"): return "You cannot set duties here."
	if group not in Catalog.GROUPS or band not in cfg.RATES: return "Invalid tax band."
	var t = sim.s.towns[i]
	t.civic.bands[group] = band
	return "%s   •   %s taxes apply at the next settlement."%[Catalog.title(group),band]

func improve(sim,i,p,kind):
	if not sim.controls(i) or not sim.s.towns[i].has("civic"): return "This town manages its own households."
	var t = sim.s.towns[i]
	if not t.homes.has(p): return "Select a household."
	var f = t.homes[p].family
	if kind=="Garden":
		var spec = cfg.neighbourhoods
		if wards(t)[p].garden: return "This neighbourhood already has a public garden."
		if t.coins<spec.garden_cost or t.wood<spec.garden_timber: return "Insufficient coins or timber."
		t.coins -= spec.garden_cost
		t.wood -= spec.garden_timber
		f.garden = true
		return "A public garden opened beside the "+f.name+" home."
	if kind=="Relief":
		var grant = cfg.development.relief
		if f.aid==t.civic.tick: return "This household has received aid this season."
		if t.coins<grant: return "The town cannot fund this grant."
		t.coins -= grant
		f.cash += grant
		f.aid = t.civic.tick
		return "Paid %d coins to the %s household."%[grant,f.name]
	return "Unknown household order."

