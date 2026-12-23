extends RefCounted

# People keep their array index for the entire campaign. Portraits and offices
# are separate from identity, including when a ward becomes the house head.
const ROLES = ["","sister","doctor","ward"]
const FACES = [0,4,5,6,7]
const DESCENDANTS = [14,15,20,21,23,22]
const PRONOUNS = ["she/her","he/him","they/them"]
var rules
var accords = preload("accords.gd").new()

func _init(config):
	rules = config

func person(first,house,age,pronouns,portrait,traits,parents=[]):
	return {"name":first,"house":house,"birth":-age*4,"pronouns":pronouns,"portrait":portrait,
		"traits":traits.duplicate(),"parents":parents.duplicate(),"spouse":-1,"adopted":false}

func bootstrap(s,profile={}):
	var clan = s.clan
	var founder = person("First founder" if s.retired else s.founder,clan,clampi(profile.get("age",28),18,50),
		profile.get("pronouns","she/her"),profile.get("portrait",0),profile.get("traits",["Patient","Ambitious"]),[8,9])
	founder.goal = profile.get("goal","Matchmaker")
	founder.achieved = false
	var people = [founder,
		person(rules.people.sister.name,clan,31,"she/her",1,["Ambitious","Frugal"],[8,9]),
		person(rules.people.doctor.name,"",42,"he/him",2,["Patient","Generous"]),
		person(rules.people.ward.name,"",19,"she/her",3,["Charming","Ambitious"])]
	for i in [1,2,3]: people[i].role = rules.people[ROLES[i]].role
	for key in rules.dynasty.HOUSES:
		var h = rules.dynasty.houses[key]
		var p = person(h.name,h.house,h.age,h.pronouns,people.size()+4,h.traits)
		p.envoy = key
		people.append(p)
	var parent_age = maxi(55,-int(founder.birth/4.0)+21)
	people.append(person("Ena",clan,parent_age,"she/her",12,["Diplomatic","Patient"]))
	people.append(person("Joran",clan,parent_age+6,"he/him",13,["Frugal","Charming"]))
	people[8].spouse = 9
	people[9].spouse = 8
	s.dynasty = {"people":people,"slots":[-1,1,2,3,4,5,6,7],"head":3 if s.retired else 0,"generation":2 if s.retired else 1,
		"heir":-1,"since":0,"bonds":{},"pacts":[],"counter":{},"declined":{}}
	if s.adopted:
		people[3].adopted = true
		people[3].parents = [0]
		people[3].house = clan
		if not s.retired: s.dynasty.heir = 3
		else: people[0].former = true
	var first_bond = bond(s,1,true)
	first_bond.affection = 65 if not s.retired else 35
	first_bond.events.append(people[1].name+" sold a workshop to pay for the founder’s studies.")
	bond(s,3 if not s.retired else 0,true).affection = 50

static func age(s,p):
	return floori((p.get("died",s.season)-p.birth)/4.0)

static func alive(d,id):
	return id>=0 and id<d.people.size() and not d.people[id].has("died")

# Offices can pass to another person. Family links always refer to people.
static func seat(d,id):
	return d.slots.find(id) if id>=0 else -1

static func officer(d,role_id):
	return d.slots[ROLES.find(role_id)]

static func envoys(d):
	return d.slots.slice(4)

static func full(p):
	return (p.name+" "+p.house).strip_edges()

static func children(d,id):
	var result = []
	for i in d.people.size():
		if id in d.people[i].parents: result.append(i)
	return result

static func council(d):
	var ids = [d.head]
	for id in d.slots.slice(1,4):
		if id!=d.head and alive(d,id) and not d.people[id].get("former",false): ids.append(id)
	return ids

static func role(s,id):
	var d = s.dynasty
	var p = d.people[id]
	if p.has("died"): return "Died at %d"%age(s,p)
	if id==d.head: return "Head of house"
	if id==d.heir: return "Adopted heir" if p.adopted else "Named heir"
	if id==d.people[d.head].spouse: return "Consort"
	if id==0: return "Founder"
	if p.get("former",false): return "Former ruler"
	if seat(d,id)==1: return p.role if id==1 and d.head==0 else "Guild leader"
	if seat(d,id)==2 or (seat(d,id)==3 and not p.adopted): return p.role
	if id in envoys(d): return "Married" if p.spouse>=0 else "Marriage prospect"
	if id in [8,9]: return "Founder's parent"
	if d.head in p.parents: return "Adopted child" if p.adopted else "Child"
	if p.get("visitor",false): return "Visiting noble" if p.spouse<0 else "Family by marriage"
	return "House member"

# Bonds are specific to two people. The established court offices also use
# s.trust for bridge sponsorship, appointments and audits.
func bond(s,id,create=false):
	var d = s.dynasty
	var key = Vector2i(d.head,id)
	var b = d.bonds.get(key)
	if b==null:
		var post = seat(d,id)
		b = {"trust":s.trust[ROLES[post]] if post in [1,2,3] else 25,"affection":20,"last":-1,"events":[]}
		if create: d.bonds[key] = b
	return b

func change(sim,id,trust,affection,event):
	var s = sim.s
	var b = bond(s,id,true)
	b.trust = clampi(b.trust+trust,0,100)
	b.affection = clampi(b.affection+affection,0,100)
	var post = seat(s.dynasty,id)
	if post in [1,2,3]: s.trust[ROLES[post]] = b.trust
	b.events.push_front("S%d   %s"%[s.season+1,event])
	sim.remember(s.dynasty.people[id].name+" • "+event)

func request(s,id):
	if not s.towns[0].has("settlement") or id==s.dynasty.head: return ""
	var post = seat(s.dynasty,id)
	if post in [1,2,3]: return rules.dynasty.requests[ROLES[post]]
	if post>=4: return rules.dynasty.requests[s.dynasty.people[id].envoy]
	return ""

func built(sim,kind):
	var s = sim.s
	if kind=="Market": ambition(sim)
	if kind not in rules.dynasty.requests.values(): return []
	var names = []
	for id in s.dynasty.slots.slice(1):
		if request(s,id)!=kind: continue
		var b = bond(s,id,true)
		if b.get("project",false): continue
		b.project = true
		change(sim,id,12,8,"Backed the new "+sim.Catalog.title(kind).to_lower()+" in Reedbank.")
		names.append(s.dynasty.people[id].name)
	return names

func meeting(s,id,action):
	var d = s.dynasty
	var head = d.people[d.head]
	var other = d.people[id]
	var b = bond(s,id)
	var common = 0
	for a in head.traits:
		if a in other.traits: common += 1
	var m = {"trust":0,"affection":0,"cost":0,"reason":"","event":""}
	match action:
		"Visit":
			m.trust = 10+common*2+(5 if "Patient" in head.traits else 0)
			m.affection = 4
			m.event = "Walked the streets of Reedbank together."
		"Gift":
			m.cost = rules.dynasty.terms.gift
			if "Frugal" in head.traits: m.cost = ceili(m.cost*.5)
			m.affection = 12+(8 if "Generous" in head.traits else 0)
			m.trust = 4 if "Generous" in other.traits else 0
			m.event = "Received a gift from "+head.name+"."
		"Court":
			if not accords.available(s,id) and head.spouse!=id: m.reason = "Only available to a partner or eligible match."
			elif b.trust<30: m.reason = "Earn 30 trust before courtship."
			m.affection = 15+common*3+(8 if "Charming" in head.traits else 0)
			m.trust = 3
			m.event = "Shared an evening in the river gardens."
		"Challenge":
			m.trust = -12
			m.affection = -8
			m.event = "Disputed the council’s decision in public."
		_: m.reason = "Unknown action."
	if id==d.head: m.reason = "Choose someone else."
	if s.towns[0].coins<m.cost and m.cost>0: m.reason = "Reedbank cannot afford this gift."
	if b.last==s.season: m.reason = "Meet again next season."
	if not alive(d,id): m.reason = "This person has passed away."
	m.trust = clampi(b.trust+m.trust,0,100)-b.trust
	m.affection = clampi(b.affection+m.affection,0,100)-b.affection
	return m

func meet(sim,id,action):
	var s = sim.s
	var m = meeting(s,id,action)
	if m.reason: return m.reason
	s.towns[0].coins -= m.cost
	bond(s,id,true).last = s.season
	change(sim,id,m.trust,m.affection,m.event)
	if action=="Challenge" and sim.politics.available(sim,id):
		sim.politics.set_rival(sim,id,true)
		return s.dynasty.people[id].name+" is now your rival."
	return "%s   •   Trust %+d    Affection %+d"%[s.dynasty.people[id].name,m.trust,m.affection]

func ambition(sim):
	var s = sim.s
	var d = s.dynasty
	var p = d.people[d.head]
	if not p.has("goal") or p.achieved: return
	var met = {"Matchmaker":p.spouse>=0,"Legacy":d.heir>=0,"Patron":"Market" in s.towns[0].cells.values()}
	if met.get(p.goal,false):
		p.achieved = true
		var reward = rules.dynasty.terms.ambition_reward
		s.towns[0].coins += reward
		sim.remember("%s fulfilled %s. Reedbank gained %d coins."%[p.name,p.goal,reward])

func adopt(sim):
	var s = sim.s
	var d = s.dynasty
	if s.adopted: return "Already family."
	if not alive(d,3): return "Your ward has passed away."
	if d.head!=0: return "Only the founder can adopt the original ward."
	s.adopted = true
	var ward = d.people[3]
	ward.house = s.clan
	ward.adopted = true
	ward.parents.append(d.head)
	change(sim,3,20,15,"Joined the family by adoption.")
	sim.life.record(sim,"Adoption",ward.name+" joined House "+s.clan+" by adoption.",[3,d.head])
	return nominate(sim,3)

func child_reason(s):
	var d = s.dynasty
	var p = d.people[d.head]
	if p.spouse<0: return "A marriage is required."
	if not alive(d,p.spouse): return "Your spouse has passed away."
	if s.season<p.next_child: return "Next child in %d seasons."%(p.next_child-s.season)
	var count = 0
	for i in children(d,d.head):
		if not d.people[i].adopted: count += 1
	return "This household has two children." if count>=2 else ""

func welcome(sim,first):
	var s = sim.s
	var reason = child_reason(s)
	if reason: return reason
	first = first.strip_edges().left(16)
	if first.is_empty(): return "Give the child a name."
	var d = s.dynasty
	var id = newborn(sim,d.head,first)
	change(sim,id,25,40,"Welcomed into House "+s.clan+".")
	return first+" joined the family."

func child_portrait(s,parent_id):
	var d = s.dynasty
	var next = d.people.size()
	var scores = {}
	for step in 3: scores[DESCENDANTS[(next+2*step)%6]] = 0
	for relative in d.people:
		if relative.portrait not in scores: continue
		if parent_id in relative.parents: scores[relative.portrait] += 100
		elif not relative.has("died") and age(s,relative)<18: scores[relative.portrait] += 1
	return scores.find_key(scores.values().min())

func newborn(sim,parent_id,first):
	var s = sim.s
	var d = s.dynasty
	var parent = d.people[parent_id]
	var partner = d.people[parent.spouse]
	var id = d.people.size()
	var traits = [parent.traits[children(d,parent_id).filter(func(i): return not d.people[i].adopted).size()%2]]
	for trait_name in partner.traits:
		if trait_name not in traits:
			traits.append(trait_name)
			break
	var family = s.clan if d.head==parent_id else (parent.house if parent.house else partner.house)
	var child = person(first,family,0,PRONOUNS[id%2],child_portrait(s,parent_id),traits,[parent_id,parent.spouse])
	child.birth = s.season
	if parent.has("branch"): child.branch = parent.branch
	d.people.append(child)
	sim.life.register(sim,id)
	sim.school.enrol(sim,id)
	if child.has("branch"): sim.branches.refresh(sim)
	var gap = 1 if d.head==parent_id else rules.life.years.child_interval
	parent.next_child = s.season+4*gap
	partner.next_child = parent.next_child
	sim.life.record(sim,"Birth","%s and %s welcomed %s."%[parent.name,partner.name,first],[id,parent_id,parent.spouse])
	return id

func nominate(sim,id):
	var d = sim.s.dynasty
	if sim.s.life.claim or sim.s.life.regency>=0: return "Resolve the succession first."
	if not alive(d,id): return "Choose a living child."
	if id not in children(d,d.head): return "Choose one of your children."
	if d.heir==id: return "Already the heir."
	if d.heir>=0: change(sim,d.heir,-10,-15,"Passed over in the succession.")
	d.heir = id
	sim.life.cancel_match(sim,id)
	change(sim,id,0,5,"Named heir to House "+sim.s.clan+".")
	ambition(sim)
	return d.people[id].name+" is the new heir."

func retire_reason(s):
	var d = s.dynasty
	if s.life.claim or s.life.regency>=0: return "Resolve the succession first."
	if d.heir<0: return "Name an heir first."
	if age(s,d.people[d.heir])<18: return "The heir must be 18 to rule."
	if s.season-d.since<4: return "Govern for four seasons before retiring."
	return ""

func retire(sim):
	var s = sim.s
	var reason = retire_reason(s)
	if reason: return reason
	return succeed(sim,s.dynasty.heir,"Retirement")

func succeed(sim,successor,cause):
	var s = sim.s
	sim.politics.handover(sim)
	var d = s.dynasty
	var old = d.head
	d.people[old].former = true
	d.head = successor
	sim.foreign.succession(sim)
	sim.branches.handover(sim,old,successor,cause)
	d.people[successor].erase("former")
	sim.life.cancel_match(sim,successor)
	d.heir = -1
	if cause not in ["Regency","Abdication"]: d.generation += 1
	d.since = s.season
	d.counter.clear()
	d.declined.clear()
	s.retired = true
	s.founder = d.people[d.head].name
	s.past = "Generation "+str(d.generation)
	s.trust = {"sister":25,"doctor":30,"ward":40}
	var post = seat(d,d.head)
	if post in [1,2]: sim.life.replace_officer(sim,post)
	for city in s.towns:
		if city.governor and officer(d,city.governor)==d.head: sim.governors.release(city)
	var msg = s.founder+" inherited the towns and all signed agreements."
	if cause=="Regency": msg = s.founder+" took temporary charge of the towns."
	if alive(d,old): change(sim,old,25,30,msg)
	sim.life.record(sim,cause,msg,[d.head,old])
	return msg

func partnership(s):
	var d = s.dynasty
	var spouse = d.people[d.head].spouse
	if not alive(d,spouse): return 0
	var b = bond(s,spouse)
	return 2 if b.trust>=60 and b.affection>=60 else 0

func income(s,town):
	var d = s.dynasty
	var total = 0
	for pact in d.pacts:
		if pact.seat!=town: continue
		total += pact.income
		if pact.head==d.head: total += partnership(s)
	return total

func advance(sim):
	var s = sim.s
	var d = s.dynasty
	if d.counter and s.season>=d.counter.expires:
		sim.remember("The counteroffer from House "+d.people[d.counter.id].house+" expired.")
		d.counter.clear()
	for i in d.people.size():
		var p = d.people[i]
		if not p.has("study") and s.season-p.birth==72: sim.life.record(sim,"Adulthood",p.name+" came of age.",[i])
	ambition(sim)
