extends RefCounted

# A hearing decides who receives tribute. A charter is still the only
# way to acquire the land and issue construction orders in person.
static func traits(sim,i):
	return sim.s.dynasty.people[sim.realm.delegate(sim,i)].traits

static func influence(sim,i,report):
	var t = sim.s.towns[i]
	var score = report.residents+mini(20,floori(t.coins/10.0))+sim.s.realm.lands[i].works*3
	if "Ambitious" in traits(sim,i): score += 15
	return score+sim.foreign.subjects(sim,i).size()*16

static func draft(sim,target,claimant=0):
	var s = sim.s
	var terms = sim.rules.diplomacy.claims.duplicate()
	return {"claimant":claimant,"target":target,"terms":terms,"due":s.season+terms.duration,
		"defender":s.diplomacy.houses[target].oath.get("liege",-1),"choice":"",
		"rate":mini(2,sim.rules.diplomacy.vassals.max_tribute)}

static func error(sim,i):
	if i not in sim.s.diplomacy.houses or sim.controls(i): return "Choose a neighbouring town."
	var s = sim.s
	if s.diplomacy.hearing: return "Finish the open hearing first."
	var h = s.diplomacy.houses[i]
	if sim.foreign.bound(sim,i): return "Your treaty protects this house."
	if sim.foreign.subjects(sim,i): return "This house already holds a vassal."
	if h.cooldown>s.season: return "Petition again in %d seasons."%(h.cooldown-s.season)
	if not s.realm.lands[i].delivered and not sim.realm.Trade.standing(sim,i).parts.has("Marriage pact"):
		return "Complete a delivery or marry into this house first."
	if s.towns[0].coins<sim.rules.diplomacy.claims.fee: return "Reedbank cannot pay the filing fee."
	return ""

static func file(sim,i):
	var issue = error(sim,i)
	if issue: return issue
	var c = draft(sim,i)
	sim.s.towns[0].coins -= c.terms.fee
	sim.s.diplomacy.hearing = c
	return sim.foreign.record(sim,i,"You claimed the tribute of "+sim.realm.name(sim,i)+".")

static func backed(sim,i,town):
	return i!=town and sim.foreign.partner(sim,i)

static func services(sim):
	var working = sim.report(0).working
	var types = []
	for p in working:
		var site = sim.s.towns[0].cells[p]
		if site in ["Market","Well","Watch"] and site not in types: types.append(site)
	return types.size()*5

static func score(sim,c):
	var s = sim.s
	var i = c.target
	var cfg = c.terms
	var parts = {}
	if c.claimant==0:
		parts["Petition"] = 30
		parts["Deliveries"] = mini(15,s.realm.lands[i].delivered*5)
		parts["Public works"] = services(sim)
		if sim.realm.Trade.standing(sim,i).parts.has("Marriage pact"): parts["Marriage"] = 15
		if "Diplomatic" in s.dynasty.people[s.dynasty.head].traits: parts.Diplomacy = 6
		var leadership = sim.school.bonus(sim,"Leadership")
		if leadership: parts.Leadership = leadership
		var signatures = 0
		for n in s.diplomacy.houses:
			if n!=c.defender and backed(sim,n,i): signatures += 1
		parts["Allies"] = signatures*cfg.ally_support
		if c.defender>0 and s.diplomacy.houses[i].oath: parts.Liege = -8
		if s.life.claim: parts["Disputed title"] = -10
		if c.choice=="Aid": parts["Local aid"] = cfg.aid_support
	else:
		var rank = influence(sim,c.claimant,sim.report(c.claimant))
		parts["Petition"] = 42
		parts["Influence"] = mini(16,floori(rank/6.0))
		if "Ambitious" in traits(sim,c.claimant): parts.Ambition = 7
		if sim.foreign.partner(sim,i): parts["Your alliance"] = -cfg.ally_support
		if c.choice=="Support": parts["Your backing"] = cfg.aid_support
		elif c.choice=="Defend": parts["Your objection"] = -cfg.aid_support
	if "Ambitious" in traits(sim,i): parts.Resistance = -6
	var total = 0
	for points in parts.values(): total += points
	return {"value":total,"parts":parts,"passes":total>=cfg.threshold}

static func intervene(sim,choice):
	var s = sim.s
	var c = s.diplomacy.hearing
	if not c or s.season>=c.due: return "There is no open hearing."
	if c.choice: return "Your intervention is on record."
	var message = ""
	if c.claimant==0:
		if choice!="Aid": return "Choose aid for the local town."
		if s.towns[0].coins<c.terms.aid_cost: return "Reedbank cannot fund this aid."
		s.towns[0].coins -= c.terms.aid_cost
		s.towns[c.target].coins += c.terms.aid_cost
		message = "Sent %d coins to %s for local works."%[c.terms.aid_cost,sim.realm.name(sim,c.target)]
	else:
		if choice not in ["Support","Defend"]: return "Choose a side in the hearing."
		var friend = c.claimant if choice=="Support" else c.target
		var other = c.target if choice=="Support" else c.claimant
		message = "Spoke for House "+sim.foreign.title(sim,friend)+" at the hearing."
		sim.dynasty.change(sim,sim.realm.delegate(sim,friend),7,3,message)
		sim.dynasty.change(sim,sim.realm.delegate(sim,other),-6,-3,"Opposed our petition at the hearing.")
	c.choice = choice
	return sim.foreign.record(sim,c.target,message)

static func finish(sim):
	var s = sim.s
	var c = s.diplomacy.hearing
	if not c or s.season<c.due: return
	var target = c.target
	var result = score(sim,c)
	var cfg = c.terms
	var h = s.diplomacy.houses[target]
	var name = sim.realm.name(sim,target)
	var winner = sim.foreign.title(sim,c.claimant)
	var message = ""
	if result.passes:
		var until = s.season+cfg.rival_term if c.claimant>0 else 0
		sim.foreign.bind_house(sim,target,c.claimant,c.rate,45,until)
		message = "%s owes tribute to House %s."%[name,winner]
	else:
		message = "House %s lost its claim on %s."%[winner,name]
	if c.claimant==0:
		var id = sim.realm.delegate(sim,target)
		sim.dynasty.change(sim,id,-8,-4,"Pressed a territorial claim on "+name+".")
		if not result.passes: sim.politics.set_rival(sim,id,true)
	h.cooldown = s.season+cfg.cooldown
	s.diplomacy.hearing = {}
	s.diplomacy.next = s.season+cfg.interval
	sim.foreign.record(sim,target,"%s  %d / %d"%[message,result.value,cfg.threshold])

static func advance(sim,reports):
	var s = sim.s
	var d = s.diplomacy
	if d.hearing:
		finish(sim)
		return
	if s.season<d.next: return
	d.next = s.season+sim.rules.diplomacy.claims.interval
	# Strong independent houses seek the weakest unbound neighbour.
	# Every liege has at most one foreign subject and no sub-vassals.
	var claimant = -1
	var target = -1
	var ranks = {}
	for i in d.houses:
		if sim.controls(i) or d.houses[i].oath or sim.foreign.subjects(sim,i): continue
		ranks[i] = influence(sim,i,reports[i])
		if d.houses[i].alliance: continue
		if claimant<0 or ranks[i]>ranks[claimant]: claimant = i
	if claimant<0: return
	for i in ranks:
		if i==claimant or d.houses[i].cooldown>s.season: continue
		if target<0 or ranks[i]<ranks[target]: target = i
	if target<0: return
	d.hearing = draft(sim,target,claimant)
	var message = "House %s claims tribute from %s."%[sim.foreign.title(sim,claimant),sim.realm.name(sim,target)]
	sim.foreign.record(sim,target,message)

