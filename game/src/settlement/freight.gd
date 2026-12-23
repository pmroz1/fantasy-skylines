extends RefCounted

# Serializable state lives with the settlement. The road graph and workforce
# snapshot are derived, so a save needs only inventories, clocks and journeys.
const Routes = preload("haul_routes.gd")
const GOODS = ["grain","flour","bread","wood","stone","tools"]
const PRODUCT = {"Farm":"grain","Mill":"flour","Bakery":"bread","Timber":"wood","Quarry":"stone","Workshop":"tools"}
const INPUT = {"Mill":"grain","Bakery":"flour","Workshop":"wood"}
const BUYER = {"grain":"Mill","flour":"Bakery","bread":"Market","wood":"Workshop"}
const STORES = ["Warehouse","Granary"]
const COLOUR = {"grain":"f1bf53","flour":"f6efdb","bread":"e28745","wood":"ae754a","stone":"aebcd1","tools":"97cdd5"}
const TICK = .1
var economy
var cfg
var network
var working = {}
var signature = null
var accumulator = 0.0

func _init(model):
	economy = model
	cfg = model.book.haul

static func enable(t,book,fresh):
	if t.has("freight"): return
	if fresh:
		t.stock = book.start.provisions
		for key in ["coins","wood","stone"]: t[key] = book.start[key]
	t.freight = {"stores":{},"trips":[],"counter":0,"cooldown":{},"processed":{},
		"received":{},"speed":1,"via_store":true,"returns":0,"elapsed":0.0}
	for p in t.cells: register(t,p)

static func register(t,p):
	if t.cells[p] in PRODUCT or t.cells[p] in STORES or t.cells[p]=="Market":
		t.freight.stores[p] = {}

static func qty(t,p,good):
	return t.freight.stores.get(p,{}).get(good,0)

static func adjust(f,p,good,n):
	var bin = f.stores[p]
	bin[good] = bin.get(good,0)+n

static func inbound(t,p,good):
	var count = 0
	for trip in t.freight.trips:
		if trip.to==p and trip.good==good: count += trip.amount
	return count

# Reserve space for both an expected delivery and a load that might be
# returned here if its road disappears. Neither reservation counts as stock.
func room(t,p,good):
	var free = limit(t,p,good)-qty(t,p,good)
	for job in t.freight.trips:
		if job.good==good and (job.to==p or job.from==p): free -= job.amount
	return maxi(0,free)

static func cancel(f,trip):
	adjust(f,trip.from,trip.good,trip.amount)
	f.trips.erase(trip)
	f.returns += 1

static func demolish(t,p):
	var f = t.freight
	for trip in f.trips.duplicate():
		if trip.to==p: cancel(f,trip)
	f.stores.erase(p)
	f.cooldown.erase(p)
	f.processed.erase(p)

func sync(t):
	# Private household histories and taxes cannot change a freight path.
	var population = []
	for p in t.homes: population.append([p,t.homes[p].group,t.homes[p].count])
	var key = hash([t.cells,t.streets,t.paused,population,t.levels])
	if signature==key: return
	signature = key
	var report = economy.report(t)
	working = report.working
	network = Routes.new(t,report.network)
	for trip in t.freight.trips.duplicate():
		var route = network.path(trip.from,trip.to)
		if route.is_empty() or not working.has(trip.to) or not working.has(trip.from):
			cancel(t.freight,trip)
		elif route.line!=trip.line:
			# Send cancelled loads back to the loading bay. A fresh dispatch
			# will take the new shortest road instead of jumping to it mid-trip.
			cancel(t.freight,trip)

func limit(t,p,good):
	var kind = t.cells[p]
	if kind=="Warehouse": return cfg.warehouse_limit*t.levels.get(p,1)
	if kind=="Granary": return economy.amount(t,p)
	if kind=="Market": return cfg.site_limit*t.levels.get(p,1)
	if kind=="Workshop" and good=="wood": return cfg.timber_per_batch
	return cfg.site_limit

func harvest(t,r):
	var f = t.freight
	f.processed.clear()
	var bonus = r.districts[0].bonus
	for p in f.stores:
		if not r.working.has(p): continue
		var kind = t.cells[p]
		if kind not in ["Farm","Timber","Quarry"]: continue
		var amount = economy.amount(t,p)
		if kind=="Farm":
			amount += bonus
			bonus = 0
		var good = PRODUCT[kind]
		adjust(f,p,good,mini(amount,room(t,p,good)))

func process_batch(t,p):
	var f = t.freight
	var kind = t.cells[p]
	var input = INPUT[kind]
	var product = PRODUCT[kind]
	var available = qty(t,p,input)
	var quota = economy.amount(t,p)-f.processed.get(p,0)
	var space = mini(quota,room(t,p,product))
	var used = mini(cfg.batch,mini(available,space))
	var made = used
	if kind=="Bakery":
		used = mini(used,floori(float(space)/cfg.bread_per_flour))
		made = used*cfg.bread_per_flour
	if kind=="Workshop":
		used = cfg.timber_per_batch
		made = quota if space>=quota else 0
	if available<used or made<=0: return false
	adjust(f,p,input,-used)
	adjust(f,p,product,made)
	f.processed[p] = f.processed.get(p,0)+made
	return true

func destination(t,p,good):
	var source_store = t.cells[p] in STORES
	var best = {}
	var score = INF
	for q in t.freight.stores:
		if q==p or not working.has(q): continue
		var kind = t.cells[q]
		var store = kind in STORES
		if store:
			if source_store or (kind=="Granary" and good!="grain"): continue
		elif kind!=BUYER.get(good,""): continue
		var left = room(t,q,good)
		if left<=0: continue
		var route = network.path(p,q)
		if route.is_empty(): continue
		# Food may pass through one depot. Construction materials are
		# unloaded there permanently, with workshop inputs taking priority.
		var prefer_store = t.freight.via_store and good in ["grain","flour","bread"]
		var cost = route.length+(0 if store==prefer_store else 1000)
		if not store: cost += (qty(t,q,good)+inbound(t,q,good))*.5
		if cost<score:
			score = cost
			best = {"to":q,"space":left,"route":route}
	return best

func dispatch(t,p):
	var f = t.freight
	var kind = t.cells[p]
	var products = ["bread","flour","grain"] if kind in STORES else [PRODUCT[kind]]
	for good in products:
		var available = qty(t,p,good)
		if available<=0: continue
		var target = destination(t,p,good)
		if target.is_empty(): continue
		var load_size = mini(available,mini(target.space,cfg.capacity))
		adjust(f,p,good,-load_size)
		f.counter += 1
		f.trips.append({"id":f.counter,"from":p,"to":target.to,"good":good,"amount":load_size,
			"line":target.route.line,"length":target.route.length,"distance":0.0})
		return true
	return false

func tick(t):
	var f = t.freight
	var changed = false
	for job in f.trips.duplicate():
		job.distance += cfg.speed*.01*TICK
		if job.distance<job.length: continue
		f.trips.erase(job)
		if t.cells[job.to]=="Warehouse" and job.good in ["wood","stone","tools"]:
			t[job.good] += job.amount
		else:
			adjust(f,job.to,job.good,job.amount)
		f.received[job.good] = f.received.get(job.good,0)+job.amount
		changed = true
	for p in f.stores:
		var kind = t.cells[p]
		if not working.has(p) or kind=="Market": continue
		var clock = f.cooldown.get(p,{"craft":0,"cart":0})
		if clock.craft>0: clock.craft -= 1
		if not clock.craft and kind in INPUT and process_batch(t,p):
			clock.craft = cfg.process_ticks
			changed = true
		if clock.cart>0: clock.cart -= 1
		if not clock.cart and dispatch(t,p):
			clock.cart = cfg.dispatch_ticks
			changed = true
		f.cooldown[p] = clock
	return changed

func run(t,delta):
	sync(t)
	accumulator = t.freight.get("elapsed",0.0)+delta*t.freight.speed
	var dirty = false
	while accumulator+.000001>=TICK:
		accumulator = maxf(0,accumulator-TICK)
		dirty = tick(t) or dirty
	t.freight.elapsed = accumulator
	return dirty
