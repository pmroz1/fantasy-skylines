extends RefCounted

# A town index identifies a house for the lifetime of a campaign. Personal
# memories go to the current delegate. Treaties stay with the office.
const Claims = preload("claims.gd")
const CROWN = 0

static func ensure(sim):
	var s = sim.s
	if s.has("diplomacy"): return
	s.diplomacy = {"houses":{},"hearing":{},"next":s.season+sim.rules.diplomacy.claims.interval,
		"journal":[],"received":0,"notice":""}
	for i in s.realm.lands:
		s.diplomacy.houses[i] = {"alliance":{},"oath":{},"reopen":0,"cooldown":0}

static func record(sim,i,message):
	var d = sim.s.diplomacy
	d.journal.push_front({"season":sim.s.season,"town":i,"text":message})
	if d.journal.size()>60: d.journal.pop_back()
	d.notice = message
	sim.realm.record(sim,i,message)
	return message

static func title(sim,i):
	if i==CROWN: return sim.s.clan
	return sim.s.dynasty.people[sim.realm.delegate(sim,i)].house

static func standing(sim,i):
	return sim.realm.Trade.standing(sim,i).value

static func rival(sim,i):
	return sim.politics.rival(sim,sim.realm.delegate(sim,i))

static func change(sim,i,trust,affection,text):
	sim.dynasty.change(sim,sim.realm.delegate(sim,i),trust,affection,text)
	return record(sim,i,text)

static func bound(sim,i):
	var h = sim.s.diplomacy.houses[i]
	return not h.alliance.is_empty() or h.oath.get("liege",-1)==CROWN

static func partner(sim,i):
	return bound(sim,i) and not rival(sim,i)

static func council_bonus(sim,id):
	for i in sim.s.diplomacy.houses:
		if sim.realm.delegate(sim,i)==id and partner(sim,i):
			return sim.rules.diplomacy.alliances.council_support
	return 0

static func subjects(sim,liege):
	var list = []
	for i in sim.s.diplomacy.houses:
		if sim.s.diplomacy.houses[i].oath.get("liege",-1)==liege: list.append(i)
	return list

static func status(sim,i):
	var h = sim.s.diplomacy.houses[i]
	if sim.s.realm.lands[i].owned: return "Your territory"
	if h.oath:
		if h.oath.liege!=CROWN: return "Owes "+title(sim,h.oath.liege)
		return "Seceding" if h.oath.due else "Your vassal"
	if h.alliance: return "Suspended" if rival(sim,i) else "Ally"
	if rival(sim,i): return "Rival"
	return "Independent"

static func locked(sim,i):
	var c = sim.s.diplomacy.hearing
	return c and i in [c.target,c.claimant,c.defender]

static func charter_error(sim,i):
	if locked(sim,i): return "Wait for the territorial hearing."
	var oath = sim.s.diplomacy.houses[i].oath
	if oath and oath.liege!=CROWN: return "Challenge the liege or wait for its claim to expire."
	return ""

static func incorporated(sim,i):
	var h = sim.s.diplomacy.houses[i]
	h.alliance = {}
	h.oath = {}
	for subject in subjects(sim,i): release(sim,subject,"The liege joined your territory.")
	record(sim,i,sim.realm.name(sim,i)+" joined House "+sim.s.clan+" directly.")

static func alliance_error(sim,i,feast):
	if i not in sim.s.diplomacy.houses or sim.controls(i): return "Choose an independent house."
	var h = sim.s.diplomacy.houses[i]
	var cfg = sim.rules.diplomacy.alliances
	if h.oath or h.alliance: return "A treaty already binds this house."
	if locked(sim,i): return "Wait for the hearing to end."
	if rival(sim,i): return "Resolve the rivalry in Relationships first."
	if h.reopen>sim.s.season: return "Talks reopen in %d seasons."%(h.reopen-sim.s.season)
	if feast and sim.s.towns[0].coins<cfg.feast_cost: return "Reedbank cannot fund this feast."
	var gap = cfg.standing-standing(sim,i)-(cfg.feast_support if feast else 0)
	return "Gain %d more standing."%gap if gap>0 else ""

static func ally(sim,i,feast=false):
	var error = alliance_error(sim,i,feast)
	if error: return error
	var cfg = sim.rules.diplomacy.alliances
	if feast: sim.s.towns[0].coins -= cfg.feast_cost
	sim.s.diplomacy.houses[i].alliance = {"until":sim.s.season+cfg.duration}
	return change(sim,i,4,3,"House %s signed a %d-season alliance."%[title(sim,i),cfg.duration])

static func dissolve(sim,i):
	if i not in sim.s.diplomacy.houses: return "Unknown house."
	var h = sim.s.diplomacy.houses[i]
	if not h.alliance: return "No alliance to dissolve."
	if locked(sim,i): return "Wait for the hearing to end."
	h.alliance = {}
	h.reopen = sim.s.season+4
	return change(sim,i,-8,-4,"The alliance with House "+title(sim,i)+" was broken.")

static func requirement(sim,rate):
	var cfg = sim.rules.diplomacy.vassals
	return cfg.standing+(rate-1)*cfg.per_coin

static func oath_error(sim,i,rate):
	if i not in sim.s.diplomacy.houses or sim.controls(i): return "Choose an allied house."
	if not rate is int or rate<1 or rate>sim.rules.diplomacy.vassals.max_tribute: return "Invalid tribute."
	if not sim.s.diplomacy.houses[i].alliance: return "Form an alliance first."
	if locked(sim,i): return "Wait for the hearing to end."
	if subjects(sim,i): return "The house must release its vassal first."
	if rival(sim,i): return "Reconcile with the delegate first."
	var current = standing(sim,i)
	var needed = requirement(sim,rate)
	if current<needed: return "Standing %d / %d   •   Ask for less or improve relations."%[current,needed]
	return ""

static func bind_house(sim,i,liege,rate,loyalty,until=0):
	var h = sim.s.diplomacy.houses[i]
	h.alliance = {}
	h.oath = {"liege":liege,"rate":rate,"loyalty":loyalty,"due":0,"until":until,
		"paid":0,"total":0,"aid":0,"signed":sim.s.season}

static func swear(sim,i,rate):
	var issue = oath_error(sim,i,rate)
	if issue: return issue
	bind_house(sim,i,CROWN,rate,clampi(50+standing(sim,i)-rate*5,45,95))
	return change(sim,i,5,4,"House %s swore fealty for %d coins per season."%[title(sim,i),rate])

static func release(sim,i,reason):
	var h = sim.s.diplomacy.houses[i]
	h.oath = {}
	h.reopen = sim.s.season+2
	return record(sim,i,title(sim,i)+" gained independence. "+reason)

static func order(sim,i,action):
	if i not in sim.s.diplomacy.houses: return "Unknown house."
	var o = sim.s.diplomacy.houses[i].oath
	var cfg = sim.rules.diplomacy.vassals
	if not o or o.liege!=CROWN: return "Choose your own vassal."
	match action:
		"Grant":
			if o.aid>sim.s.season: return "Wait %d seasons before another grant."%(o.aid-sim.s.season)
			if sim.s.towns[0].coins<cfg.grant: return "Reedbank cannot afford this grant."
			if o.loyalty>=100: return "Already at full loyalty."
			sim.s.towns[0].coins -= cfg.grant
			sim.s.towns[i].coins += cfg.grant
			o.aid = sim.s.season+cfg.grant_wait
			o.loyalty = mini(100,o.loyalty+cfg.grant_loyalty)
			if o.loyalty>cfg.warning: o.due = 0
			return change(sim,i,2,1,"Reedbank granted %d coins to %s."%[cfg.grant,sim.realm.name(sim,i)])
		"Lower":
			if o.rate<=1: return "Tribute is already at its minimum."
			o.rate -= 1
			o.loyalty = mini(100,o.loyalty+6)
			if o.loyalty>cfg.warning: o.due = 0
			return record(sim,i,"Reduced %s tribute to %d coins."%[title(sim,i),o.rate])
		"Release": return release(sim,i,"You released the oath.")
	return "Unknown vassal order."

static func loyalty(sim,i,r):
	var o = sim.s.diplomacy.houses[i].oath
	var parts = {"Town needs":2 if r.residents>0 and r.happy==r.residents else -2,
		"Tribute":1-o.rate,"Standing":clampi(floori((standing(sim,i)-40)/15.0),-2,3)}
	if rival(sim,i): parts.Rivalry = -6
	if r.fed<r.need: parts.Hunger = -5
	var total = 0
	for value in parts.values(): total += value
	return {"value":total,"parts":parts}

static func succession(sim):
	var loss = sim.rules.diplomacy.vassals.inheritance_loss
	for i in subjects(sim,CROWN):
		var o = sim.s.diplomacy.houses[i].oath
		o.loyalty = maxi(0,o.loyalty-loss)
		record(sim,i,"%s reconsidered its oath at succession. Loyalty fell by %d."%[title(sim,i),loss])
		warning(sim,i)

static func warning(sim,i):
	var cfg = sim.rules.diplomacy.vassals
	var o = sim.s.diplomacy.houses[i].oath
	if o.loyalty>cfg.warning:
		o.due = 0
	elif not o.due:
		o.due = sim.s.season+cfg.grace
		record(sim,i,"%s may leave in %d seasons. Restore loyalty."%[title(sim,i),cfg.grace])
	elif sim.s.season>=o.due:
		release(sim,i,"Loyalty collapsed.")

static func urgent(sim):
	var next = -1
	for i in subjects(sim,CROWN):
		var houses = sim.s.diplomacy.houses
		var due = houses[i].oath.due
		if due and (next<0 or due<houses[next].oath.due): next = i
	if next>=0: return {"town":next,"tab":"Treaties","due":sim.s.diplomacy.houses[next].oath.due}
	var c = sim.s.diplomacy.hearing
	if c: return {"town":c.target,"tab":"Claims","due":c.due}
	return {}

static func advance(sim,reports):
	var s = sim.s
	var d = s.diplomacy
	d.received = 0
	for i in d.houses:
		var h = d.houses[i]
		if h.alliance and s.season>=h.alliance.until:
			h.alliance = {}
			record(sim,i,"The alliance with House "+title(sim,i)+" expired.")
		var o = h.oath
		if not o: continue
		var t = s.towns[i]
		var r = reports[i]
		if o.liege==CROWN:
			o.loyalty = clampi(o.loyalty+loyalty(sim,i,r).value,0,100)
			warning(sim,i)
			if not h.oath: continue
		# Protect the construction reserve and never borrow to pay tribute.
		o.paid = maxi(0,mini(o.rate,mini(r.income,t.coins-t.orders.reserve)))
		t.coins -= o.paid
		s.towns[o.liege].coins += o.paid
		o.total += o.paid
		if o.liege==CROWN: d.received += o.paid
		elif s.season>=o.until: release(sim,i,"The river court’s term ended.")
	Claims.advance(sim,reports)

