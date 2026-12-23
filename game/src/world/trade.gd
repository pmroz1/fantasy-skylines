extends RefCounted

const Settings = preload("settings.gd")
const TERMS = [3,6,9]

static func free_capacity(sim):
	var room = sim.rules.provinces.caravans.capacity
	for region in sim.s.realm.lands.values():
		if region.contract: room -= region.contract.units
	return maxi(0,room)

static func cargo(sim,i,buy):
	var spec = sim.rules.provinces.towns[i]
	var good = spec.exports if buy else spec.imports
	# Original bridge campaigns store grain only.
	return good if sim.s.towns[0].has(good) else "stock"

static func draft(sim,i,buy=true):
	var spec = sim.rules.provinces.towns[i]
	return {"buy":buy,"price":spec.ask if buy else spec.bid,"units":clampi(free_capacity(sim),1,3),"term":3}

static func standing(sim,i):
	var delegate = sim.realm.delegate(sim,i)
	var s = sim.s
	var b = sim.dynasty.bond(s,delegate)
	var land = s.realm.lands[i]
	var parts = {"Trust":b.trust,"Affection":floori(.25*b.affection),"Deliveries":mini(30,land.delivered*5)}
	if sim.politics.rival(sim,delegate): parts.Rivalry = -20
	for pact in s.dynasty.pacts:
		if s.dynasty.people[pact.partner].envoy==land.key:
			parts["Marriage pact"] = 15
			break
	var total = 0
	for points in parts.values(): total += points
	return {"value":clampi(total,0,100),"parts":parts}

static func quote(sim,i,offer):
	var r = {"error":"","gap":0,"limit":0,"good":"","price":0}
	if i not in sim.s.realm.lands:
		r.error = "Unknown province."
		return r
	var spec = sim.rules.provinces.towns[i]
	var land = sim.s.realm.lands[i]
	if not offer is Dictionary or not offer.get("buy") is bool or not offer.get("price") is int or offer.price<1 or offer.price>12:
		r.error = "Choose a price from 1 to 12 coins."
		return r
	if not offer.get("units") is int or offer.units<1 or not offer.get("term") is int or offer.term not in TERMS:
		r.error = "Check the quantity and duration."
		return r
	r.good = cargo(sim,i,offer.buy)
	if not land.owned:
		var opinion = standing(sim,i).value
		var favour = (1 if opinion>=50 else -1 if opinion<20 else 0)+(1 if offer.term>=6 else 0)
		if sim.foreign.partner(sim,i): favour += sim.rules.diplomacy.alliances.trade_discount
		r.limit = clampi(spec.ask-favour if offer.buy else spec.bid+favour,1,12)
		r.gap = r.limit-offer.price if offer.buy else offer.price-r.limit
		r.price = offer.price
	if land.contract: r.error = "A route already serves this town."
	elif offer.units>free_capacity(sim): r.error = "Not enough caravan capacity."
	elif sim.s.season<land.reopen: r.error = "Talks reopen next season."
	return r

static func propose(sim,i,offer,accept=false):
	if i not in sim.s.realm.lands: return "Unknown town."
	var s = sim.s
	var land = s.realm.lands[i]
	var cfg = sim.rules.provinces
	if accept:
		if not land.counter or s.season>=land.counter.until: return "The counteroffer expired."
		offer = land.counter.terms
		if land.counter.good!=cargo(sim,i,offer.buy) or land.counter.travel!=cfg.towns[i].travel:
			return "The route changed. Decline to reopen terms."
	elif land.counter: return "Answer the open counteroffer."
	var r = quote(sim,i,offer)
	if r.error: return r.error
	var name = cfg.towns[i].city
	if r.gap>0:
		if accept: return "Relations changed. Decline to reopen terms."
		if r.gap==1:
			var counter = offer.duplicate()
			counter.price = r.limit
			land.counter = {"terms":counter,"until":s.season+cfg.caravans.counter_seasons,
				"good":r.good,"travel":cfg.towns[i].travel}
			return sim.realm.record(sim,i,"%s counters at %d coins per unit."%[name,r.limit])
		land.reopen = s.season+1
		return sim.realm.record(sim,i,name+" refused the price. Talks reopen next season.")
	land.counter = {}
	land.contract = {"buy":offer.buy,"units":offer.units,"good":r.good,"price":r.price,
		"travel":cfg.towns[i].travel,"end":s.season+offer.term,"signed":s.season}
	land.last = "First departure next season."
	return sim.realm.record(sim,i,"%s agreed to %d %s per season."%[name,offer.units,Settings.GOODS[r.good].to_lower()])

static func decline(sim,i):
	var land = sim.s.realm.lands[i]
	if not land.counter: return "No outstanding counteroffer."
	land.counter = {}
	return sim.realm.record(sim,i,"Talks ended without an agreement.")

static func cancel(sim,i):
	var land = sim.s.realm.lands[i]
	if not land.contract: return "No active route."
	land.contract = {}
	land.last = "Route closed."
	return sim.realm.record(sim,i,"Future departures stopped. Cargo on the road will still arrive.")

static func shipments(s,i):
	var result = []
	for load in s.realm.loads:
		if load.land==i: result.append(load)
	return result

static func space(sim,i):
	var t = sim.s.towns[i]
	var capacity = sim.report(i).storage if t.has("settlement") else sim.rules.balance.food
	return capacity-t.stock

static func available_space(sim,i):
	var room = space(sim,i)
	for trip in sim.s.realm.loads:
		if trip.to==i and trip.good=="stock": room -= trip.amount
	return room

static func obstruction(sim,i,route):
	var source = i if route.buy else 0
	var destination = 0 if route.buy else i
	var seller = sim.s.towns[source]
	var buyer = sim.s.towns[destination]
	var cost = route.price*route.units
	var reserve = sim.report(source).need if route.good=="stock" else 0
	if seller[route.good]-reserve<route.units:
		return "Waiting for surplus "+Settings.GOODS[route.good].to_lower()+"."
	if buyer.coins<cost: return "Buyer needs %d more coins."%(cost-buyer.coins)
	if route.good=="stock" and available_space(sim,destination)<route.units:
		return "Waiting for space in the buyer’s stores."
	return ""

static func dispatch(sim,i):
	var s = sim.s
	var land = s.realm.lands[i]
	var route = land.contract
	if not route: return
	var hold = obstruction(sim,i,route)
	if hold:
		if hold!=land.last: sim.realm.record(sim,i,hold)
		land.last = hold
		return
	var source = i if route.buy else 0
	var destination = 0 if route.buy else i
	var cost = route.price*route.units
	s.towns[source][route.good] -= route.units
	s.towns[destination].coins -= cost
	s.realm.serial += 1
	s.realm.loads.append({"id":s.realm.serial,"land":i,"from":source,"to":destination,
		"good":route.good,"amount":route.units,"paid":cost,"depart":s.season,"due":s.season+route.travel})
	land.last = "Dispatched %d %s."%[route.units,Settings.GOODS[route.good].to_lower()]

static func receive(sim):
	var s = sim.s
	# The buyer prepays on dispatch. The seller is credited only once, on
	# delivery. If storage fills up during travel, wait two seasons,
	# then return the load and payment to their original owners.
	for load in s.realm.loads.duplicate():
		if s.season<load.due: continue
		var target = s.towns[load.to]
		if load.good=="stock" and space(sim,load.to)<load.amount:
			if s.season==load.due:
				sim.realm.record(sim,load.land,"Food waiting outside full stores for up to two seasons.")
			if s.season<load.due+2: continue
			target.coins += load.paid
			s.towns[load.from].stock += load.amount
			s.realm.loads.erase(load)
			sim.realm.record(sim,load.land,"Stores full. Cargo returned and %d coins refunded."%load.paid)
			continue
		target[load.good] += load.amount
		s.towns[load.from].coins += load.paid
		var land = s.realm.lands[load.land]
		land.delivered += 1
		land.volume += load.amount
		s.realm.loads.erase(load)
		var message = "%s received %d %s."%[sim.realm.name(sim,load.to),load.amount,Settings.GOODS[load.good].to_lower()]
		sim.realm.record(sim,load.land,message)
		if land.delivered==1 and not land.owned:
			var town = sim.realm.name(sim,load.land)
			sim.dynasty.change(sim,sim.realm.delegate(sim,load.land),2,0,"Opened the first trade route between "+town+" and Reedbank.")

static func advance(sim):
	var s = sim.s
	receive(sim)
	for i in s.realm.lands:
		var land = s.realm.lands[i]
		if land.counter and s.season>=land.counter.until:
			land.counter = {}
			sim.realm.record(sim,i,"The counteroffer expired.")
		if not land.contract: continue
		dispatch(sim,i)
		if s.season>=land.contract.end:
			land.contract = {}
			sim.realm.record(sim,i,"Route term ended. Deliveries already sent will continue.")

