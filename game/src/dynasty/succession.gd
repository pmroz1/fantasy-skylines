extends RefCounted

static func living_children(sim,id):
	var d = sim.s.dynasty
	var ids = []
	for child in sim.dynasty.children(d,id):
		if sim.dynasty.alive(d,child): ids.append(child)
	ids.sort_custom(func(a,b): return d.people[a].birth<d.people[b].birth)
	return ids

static func caretaker(sim):
	var s = sim.s
	var d = s.dynasty
	var best = -1
	var priority = -1
	for id in d.people.size():
		var p = d.people[id]
		if not sim.dynasty.alive(d,id) or sim.dynasty.age(s,p)<18: continue
		if p.house!=s.clan or p.get("former",false) or p.has("envoy"): continue
		if id in [8,9] or p.get("visitor",false): continue
		var score = sim.dynasty.bond(s,id).trust
		if score>priority:
			best = id
			priority = score
	if best>=0: return best
	# Keep the towns playable even if the last adult in this branch dies.
	var id = sim.life.adult(sim,s.clan,16,30,sim.rules.life.visitors[0])
	sim.life.record(sim,"Admission",d.people[id].name+" joined the house by council election.",[id])
	return id

static func inherit(sim):
	var s = sim.s
	var d = s.dynasty
	var state = s.life
	state.claim = {}
	var children = living_children(sim,d.head)
	var chosen = state.regency if state.regency>=0 else d.heir
	if chosen<0 and children: chosen = children[0]
	if chosen>=0 and sim.dynasty.age(s,d.people[chosen])<18:
		state.regency = chosen
		sim.dynasty.succeed(sim,caretaker(sim),"Regency")
		d.heir = chosen
		sim.life.record(sim,"Regency",s.founder+" governs until "+d.people[chosen].name+" turns 18.",[d.head,chosen])
		return
	if chosen<0: chosen = caretaker(sim)
	state.regency = -1
	sim.dynasty.succeed(sim,chosen,"Succession")
	for child in children:
		if child==chosen or sim.dynasty.age(s,d.people[child])<18: continue
		var terms = sim.rules.life.succession
		state.claim = {"id":child,"due":s.season+terms.claim_seasons,"cost":terms.settlement}
		sim.life.record(sim,"Dispute",d.people[child].name+" challenges "+s.founder+" for the succession.",[child,chosen])
		break

static func resolve(sim,choice):
	var s = sim.s
	var d = s.dynasty
	var claim = s.life.claim
	if not claim: return "No disputed inheritance."
	var id = claim.id
	var other = d.head
	var name = d.people[id].name
	var result = ""
	match choice:
		"Settle":
			if s.towns[0].coins<claim.cost: return "Insufficient coins in Reedbank."
			s.towns[0].coins -= claim.cost
			sim.dynasty.change(sim,id,10,5,"Accepted a share of the family estate.")
			result = "%s accepted %d coins and recognised %s."%[name,claim.cost,s.founder]
		"Uphold":
			sim.dynasty.change(sim,id,-20,-15,"The house rejected a claim to the estate.")
			sim.politics.set_rival(sim,id,true)
			result = "%s kept the title. %s became a rival."%[s.founder,name]
		"Yield":
			sim.dynasty.succeed(sim,id,"Abdication")
			result = name+" took the title by family agreement."
		_: return "Unknown succession decision."
	sim.branches.settlement(sim,id,choice)
	s.life.claim = {}
	sim.life.record(sim,"Inheritance",result,[id,other])
	return result

static func advance(sim):
	var s = sim.s
	var d = s.dynasty
	if not sim.dynasty.alive(d,d.head):
		inherit(sim)
		s.life.notice = s.season
		return
	if s.life.claim and s.season>=s.life.claim.due:
		resolve(sim,"Uphold")
		s.life.notice = s.season
	if s.life.regency>=0 and sim.dynasty.age(s,d.people[s.life.regency])>=18:
		var id = s.life.regency
		s.life.regency = -1
		sim.dynasty.succeed(sim,id,"Succession")
		s.life.notice = s.season

