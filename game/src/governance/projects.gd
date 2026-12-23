extends RefCounted

const C = preload("../settlement/catalog.gd")
const Routes = preload("../settlement/haul_routes.gd")

static func title(job):
	match job.action:
		"Upgrade": return "Improve "+C.title(job.kind).to_lower()
		"Connect": return "Connect "+C.title(job.kind).to_lower()
		"Promote": return "Charter townspeople"
		_: return "Build "+C.title(job.kind).to_lower()

static func cost_text(cost):
	var parts = ["%d coins"%cost.coins]
	for key in ["wood","stone","tools"]:
		if cost.get(key,0): parts.append("%d %s"%[cost[key],"timber" if key=="wood" else key])
	return "   •   ".join(parts)

static func price(sim,i,action,kind,p,roads,spur):
	var t = sim.s.towns[i]
	var cost = {"coins":0}
	match action:
		"Build":
			if t.has("settlement"):
				var spec = sim.rules.settlement.sites[kind]
				for key in C.COST_KEYS: cost[key] = spec[key]
			else: cost.coins = sim.rules.cost[kind]
		"Upgrade": cost.coins = sim.upgrade_price(i,p)
		"Promote":
			var spec = sim.rules.settlement.groups.Townspeople
			for key in C.COST_KEYS: cost[key] = spec.get(key,0)
	cost.coins += sim.rules.cost.Road*roads.size()
	if spur: cost.coins += sim.Streets.plan(t,spur,sim.rules.cost.Road).cost
	return cost

static func funds(sim,i,cost):
	var t = sim.s.towns[i]
	if cost.coins>t.orders.ceiling: return "Raise the limit to %d coins."%cost.coins
	if t.coins-cost.coins<t.orders.reserve:
		return "Need %d more coins to keep the reserve."%(t.orders.reserve+cost.coins-t.coins)
	if t.has("settlement"): return sim.Economy.shortage(t,cost)
	return ""

# Preview against a private town. No clerk can spend part of a budget on
# roads and then discover that the main site is blocked or short of staff.
static func validate(sim,i,job,r):
	var t = sim.s.towns[i]
	var p = job.lot
	var kind = job.kind
	var fresh = t.has("settlement")
	if not sim.Town.inside(p,t) or p in t.orders.protected: return "Site reserved."
	if job.roads.size()>sim.rules.governors.defaults.road_limit: return "The link is too long."
	var copy = t.duplicate(true)
	for lot in job.roads:
		if lot in t.orders.protected or lot in copy.cells or lot==p: return "Road site is reserved or occupied."
		var road_error = sim.check(i,lot,"Road")
		if road_error: return road_error
		copy.cells[lot] = "Road"
	if job.action!="Build" and t.cells.get(p)!=kind: return "The original site has changed."
	if t.get("paused",{}).has(p): return "Work paused here."
	var cost = price(sim,i,job.action,kind,p,job.roads,job.spur)
	if cost!=job.cost: return "The price changed. Review the new estimate."
	var shortage = funds(sim,i,cost)
	if shortage: return shortage
	if job.spur:
		var link = sim.Streets.plan(copy,job.spur,sim.rules.cost.Road)
		if link.error: return link.error
		if link.cost!=sim.Streets.plan(t,job.spur,sim.rules.cost.Road).cost: return "Street cost changed."
		for lot in t.orders.protected.keys()+[p]:
			if sim.Streets.closest(link.path,Vector2(lot)).distance_to(Vector2(lot))<sim.Streets.CLEARANCE:
				return "Street would block a reserved site."
		copy.streets.append(link.path)
	match job.action:
		"Build":
			if kind=="Bridge" and i==0 and sim.s.pledged: return "The pledged crossing is yours to place."
			var issue = sim.check(i,p,kind)
			if issue: return issue
			if fresh: sim.economy.place(copy,p,kind,false)
			copy.cells[p] = kind
		"Upgrade":
			if not cost.coins or p not in r.working: return "Site cannot be upgraded."
			copy.levels[p] = t.levels.get(p,1)+1
		"Connect":
			if not job.roads or p in r.network.connected: return "Connection no longer needed."
		"Promote":
			if t.orders.priority!="Growth": return "Growth orders required."
			var issue = sim.economy.can_promote(t,p,"Townspeople",r)
			if issue: return issue
			sim.economy.promote(copy,p,"Townspeople")
		_: return "Unknown project."
	var imports = sim.shipments() if i==0 else 0
	var next = sim.economy.report(copy,imports) if fresh else sim.Town.report(copy,sim.rules.balance,imports)
	if p not in next.working: return next.get("idle",{}).get(p,"No working access.")
	if next.fed<r.fed: return "Would reduce food access."
	if fresh:
		for lot in r.working:
			if not next.working.has(lot): return "Would leave an existing site idle."
		if kind not in ["House","Well"] and p not in next.network.connected: return "No road to a home."
		if t.has("freight") and job.action in ["Build","Connect"] and p in copy.freight.stores:
			var routes = Routes.new(copy,next.network)
			for other in t.freight.stores:
				if other==p or other not in r.working or other not in r.network.connected: continue
				if routes.path(p,other).is_empty(): return "No cart route to the supply network."
		if job.action=="Promote" and next.fed<next.need: return "Supply more food before promotion."
	else:
		if kind=="House" and next.fed<next.need: return "More food or freight capacity needed."
		if i==1 and sim.s.trade and mini(next.capacity,next.supply)-next.need<sim.shipments():
			return "Keep enough food for Reedbank."
	return ""

static func execute(sim,i,job):
	var issue = validate(sim,i,job,sim.report(i))
	if issue: return issue
	for p in job.roads: sim.build(i,p,"Road")
	if job.spur: sim.lay_street(i,job.spur)
	match job.action:
		"Build": sim.build(i,job.lot,job.kind)
		"Upgrade": sim.upgrade(i,job.lot)
		"Promote": sim.promote(i,job.lot,"Townspeople")
	return ""

