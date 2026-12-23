extends RefCounted

# A draft is disposable. Only a counteroffer or a signed pact belongs to
# the campaign. Every acceptance rechecks the match and the treasury.
static func draft():
	return {"steps":0,"seat":0,"share":false}

static func validate_pending(sim):
	var d = sim.s.dynasty
	if not d.counter: return
	# Configuration may have changed since the proposal was saved. Never
	# silently change the amount the player was asked to pay.
	var r = evaluate(sim,d.counter.id,d.counter.offer)
	if not r.has("cost") or r.cost!=d.counter.get("cost",r.cost):
		d.counter.clear()
		sim.remember("The marriage terms changed. Talks can reopen without penalty.")

static func available(s,id):
	var d = s.dynasty
	if id<0 or id>=d.people.size(): return false
	var a = d.people[d.head]
	var b = d.people[id]
	return id in d.slots.slice(4) and not b.has("died") and b.spouse<0 and a.spouse<0 and id!=d.head and s.season-maxi(a.birth,b.birth)>=72

static func evaluate(sim,id,offer):
	var s = sim.s
	var d = s.dynasty
	var cfg = sim.rules.dynasty
	if not available(s,id): return {"error":"Choose an available adult match."}
	if not offer.get("steps") is int or offer.steps<0 or offer.steps>cfg.terms.max_steps or offer.get("seat") not in [0,1] or not offer.get("share") is bool:
		return {"error":"Revise the proposed terms."}
	var head = d.people[d.head]
	var partner = d.people[id]
	var house = cfg.houses[partner.envoy]
	var bond = sim.dynasty.bond(s,id)
	var common = 0
	for trait_name in head.traits:
		if trait_name in partner.traits: common += 1
	var parts = {"Family standing":10,"Trust":floori(bond.trust*.5),"Affection":floori(bond.affection*.5),
		"Shared traits":common*6,"Diplomacy":8 if "Diplomatic" in head.traits else 0,
		"Preferred seat":12 if offer.seat==house.seat else 0,"Settlement":offer.steps*5,"Profit share":12 if offer.share else 0}
	if sim.politics.rival(sim,id):
		parts.erase("Family standing")
		parts["House rivalry"] = -10
	var education = sim.school.bonus(sim,"Diplomacy")
	if education: parts["Education"] = education
	var score = 0
	for n in parts.values(): score += n
	var cost = cfg.terms.settlement_step*offer.steps
	var income = house.income+(2 if "Ambitious" in head.traits else 0)-(2 if offer.share else 0)
	var error = ""
	if d.declined.get(id,-1)==s.season: error = "Reopen talks next season."
	elif s.towns[0].coins<cost and cost>0: error = "Not enough coins in Reedbank."
	return {"error":error,"parts":parts,"score":score,"gap":house.target-score,"income":income,"cost":cost}

static func counter_terms(sim,id,offer,r):
	var terms = sim.rules.dynasty.terms
	if r.gap<=0 or r.gap>terms.counter_range: return {}
	var counter = offer.duplicate()
	if not offer.share and r.gap<=12: counter.share = true
	else: counter.steps += ceili(r.gap/5.0)
	if counter.steps>terms.max_steps: return {}
	return counter

static func propose(sim,id,offer,accept=false):
	var s = sim.s
	var d = s.dynasty
	if accept:
		if not d.counter or d.counter.id!=id or s.season>=d.counter.expires: return "This counteroffer is unavailable."
		offer = d.counter.offer
	elif d.counter: return "Answer the open counteroffer first."
	var r = evaluate(sim,id,offer)
	if r.error: return r.error
	var other = d.people[id]
	if r.gap>0:
		if accept: return "Terms have changed. Decline and reopen talks."
		var counter = counter_terms(sim,id,offer,r)
		if counter:
			d.counter = {"id":id,"offer":counter,"requested_share":offer.share!=counter.share,
				"cost":counter.steps*sim.rules.dynasty.terms.settlement_step,
				"expires":s.season+sim.rules.dynasty.terms.counter_seasons}
			var message = other.name+" asks for "+("a share of the profits." if offer.share!=counter.share else "a larger settlement.")
			sim.remember(message)
			return message
		d.declined[id] = s.season
		sim.dynasty.change(sim,id,-4,-3,"Refused a marriage proposal.")
		return other.name+" declined. Improve relations or offer better terms next season."
	s.towns[0].coins -= r.cost
	var head = d.people[d.head]
	head.spouse = id
	other.spouse = d.head
	head.next_child = s.season+4
	other.next_child = head.next_child
	sim.life.record(sim,"Wedding",sim.dynasty.full(head)+" married "+sim.dynasty.full(other)+".",[d.head,id])
	d.counter.clear()
	d.pacts.append({"head":d.head,"partner":id,"signed":s.season,"cost":r.cost,"income":r.income,
		"seat":offer.seat,"share":offer.share,"next_child":s.season+4,"charter":sim.rules.dynasty.houses[other.envoy].charter})
	var note = "%s married %s. %s earns %d coins per season."%[head.name,other.name,"Reedbank" if offer.seat==0 else "Highpine",r.income]
	sim.dynasty.change(sim,id,15,20,note)
	sim.dynasty.ambition(sim)
	return note

static func decline(sim):
	var d = sim.s.dynasty
	if not d.counter: return "No counteroffer to decline."
	var id = d.counter.id
	d.counter.clear()
	sim.dynasty.change(sim,id,0,-3,"Our house declined the counteroffer.")
	return "Counteroffer declined. You can revise the terms."

