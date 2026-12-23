extends RefCounted

# A branch retains its founder's ID, even after its representative changes.
# Personal rivalries apply only to the current pair. The family's settlement
# and civic patronage carry through to future generations.
const COLOURS = ["175142","872938","21487a","512c65","80562d"]
const MOTIFS = ["oak","eagle","stag"]

static func found(sim,id,announce=true):
	var s = sim.s
	var d = s.dynasty
	var p = d.people[id]
	if p.house!=s.clan or p.parents.is_empty() or id==d.head or id in s.kin.branches: return
	if p.has("branch") and p.branch!=d.people[d.head].get("branch",-1): return
	var site = "Market" if "Ambitious" in p.traits else "Well" if "Generous" in p.traits else "Farm"
	var arms = {"field":COLOURS[id%COLOURS.size()],"motif":MOTIFS[id%MOTIFS.size()]}
	s.kin.branches[id] = {"leader":-1,"site":site,"patron":false,"settlement":0,"arms":arms}
	p.branch = id
	# Parents precede children in the archive, apart from the founding elders.
	for n in d.people.size():
		var other = d.people[n]
		if n==id or n in s.kin.branches or other.house!=s.clan: continue
		for parent in other.parents:
			if d.people[parent].get("branch",-1)==id:
				other.branch = id
				break
	refresh(sim)
	if announce: sim.life.record(sim,"Cadet branch",p.name+" founded a new branch of House "+s.clan+".",[id])

static func refresh(sim):
	var s = sim.s
	var d = s.dynasty
	for h in s.kin.branches.values():
		h.leader = -1
		h.count = 0
	for i in d.people.size():
		var p = d.people[i]
		if not p.has("branch") or p.has("died"): continue
		var h = s.kin.branches[p.branch]
		h.count += 1
		if sim.dynasty.age(s,p)<18: continue
		if h.leader<0 or p.birth<d.people[h.leader].birth: h.leader = i

static func handover(sim,old,successor,cause):
	var s = sim.s
	if s.kin.adviser==successor: s.kin.adviser = -1
	if cause in ["Regency","Abdication"] or s.life.regency>=0: return
	var d = s.dynasty
	for id in sim.dynasty.children(d,old):
		if id!=successor and sim.dynasty.alive(d,id) and sim.dynasty.age(s,d.people[id])>=18:
			found(sim,id)

static func settlement(sim,id,choice):
	var p = sim.s.dynasty.people[id]
	if not p.has("branch"): return
	var h = sim.s.kin.branches[p.branch]
	if choice=="Settle": h.settlement = 20
	elif choice=="Uphold": h.settlement = -15

static func profile(sim,root):
	var s = sim.s
	var d = s.dynasty
	var cfg = sim.rules.education.branches
	var h = s.kin.branches[root]
	var r = {"status":"Dormant","votes":0,"standing":0,"parts":{},"id":h.leader}
	if h.leader<0: return r
	if d.people[d.head].get("branch",-1)==root:
		r.status = "Ruling line"
		return r
	var bond = sim.dynasty.bond(s,h.leader)
	r.parts = {"Trust":bond.trust,"Affection":floori(.25*bond.affection)}
	if h.patron: r.parts.Patronage = cfg.patronage_support
	if h.settlement: r.parts.Inheritance = h.settlement
	if s.kin.adviser>=0 and d.people[s.kin.adviser].get("branch",-1)==root:
		r.parts.Adviser = 15
	for points in r.parts.values(): r.standing += points
	r.standing = clampi(r.standing,0,100)
	r.status = "Neutral"
	if sim.politics.rival(sim,h.leader) or r.standing<=cfg.feud_threshold:
		r.status = "Feuding"
		r.votes = -cfg.feud_votes
	elif r.standing>=cfg.ally_threshold:
		r.status = "Supportive"
		r.votes = cfg.ally_votes
	return r

static func votes(sim):
	var total = 0
	for root in sim.s.kin.branches:
		total += profile(sim,root).votes
	return clampi(total,-16,16)

static func patron_error(sim,root):
	var s = sim.s
	if root not in s.kin.branches: return "Unknown branch."
	var h = s.kin.branches[root]
	if profile(sim,root).status in ["Ruling line","Dormant"]: return "No independent adult representative."
	if h.patron: return "This branch already holds patronage."
	if not sim.school.facility(sim,h.site): return "Open a working "+sim.Catalog.title(h.site).to_lower()+" in Reedbank."
	if s.towns[0].coins<sim.rules.education.branches.patronage_cost: return "Reedbank cannot fund this patronage."
	return ""

static func patronise(sim,root):
	var issue = patron_error(sim,root)
	if issue: return issue
	var s = sim.s
	var h = s.kin.branches[root]
	s.towns[0].coins -= sim.rules.education.branches.patronage_cost
	h.patron = true
	var text = "%s became patron of the %s in Reedbank."%[s.dynasty.people[h.leader].name,sim.Catalog.title(h.site).to_lower()]
	sim.life.record(sim,"Patronage",text,[h.leader,s.dynasty.head])
	return text

static func adviser_changed(sim,old,id):
	var person = old if id<0 else id
	var name = sim.s.dynasty.people[person].name
	var text = name+(" left the advisory seat." if id<0 else " became adviser to the house.")
	sim.life.record(sim,"Adviser",text,[person,sim.s.dynasty.head])
	return text

