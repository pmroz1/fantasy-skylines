extends RefCounted

# People are never removed. Dead relatives remain valid endpoints for
# marriages, the family tree, old charters and the house chronicle.
const Succession = preload("succession.gd")
const VISITOR_PRONOUNS = ["he/him","she/her","he/him","she/her"]
const NUMERALS = {1000:"M",900:"CM",500:"D",400:"CD",100:"C",90:"XC",50:"L",40:"XL",10:"X",9:"IX",5:"V",4:"IV",1:"I"}

static func ensure(sim):
	var s = sim.s
	var d = s.dynasty
	if s.has("life") and d.people[0].has("last_day"): return
	d.slots = [-1,1,2,3,4,5,6,7]
	s.life = {"friends":{},"events":[],"match":{},"next_match":s.season+4,
		"claim":{},"regency":-1,"serial":0,"notice":-1}
	for i in d.people.size(): register(sim,i)
	for pact in d.pacts:
		d.people[pact.head].next_child = pact.next_child
		d.people[pact.partner].next_child = pact.next_child
	# Archive an earlier campaign without altering the existing town chronicle.
	s.life.events.append({"kind":"House","season":s.season,"ids":[d.head],
		"text":sim.dynasty.full(d.people[d.head])+" leads House "+s.clan+"."})

static func register(sim,id):
	var s = sim.s
	var p = s.dynasty.people[id]
	var years = sim.rules.life.years
	var spread = years.maximum_lifespan-years.minimum_lifespan+1
	var age = years.minimum_lifespan+posmod(hash(p.name+str(id)+s.clan),spread)
	# Legacy saves may already be past the intended lifespan. Give the
	# household a full warning period before its first possible death.
	p.last_day = maxi(s.season+4*years.warning+4,p.birth+age*4)

static func record(sim,kind,message,ids):
	var s = sim.s
	s.life.events.push_front({"kind":kind,"season":s.season,"ids":ids,"text":message})
	sim.remember(message)

static func friends(s,id):
	return s.life.friends.get(id,[])

static func friend_names(sim,id):
	var names = []
	for n in friends(sim.s,id):
		if sim.dynasty.alive(sim.s.dynasty,n): names.append(sim.s.dynasty.people[n].name)
	return ", ".join(names)

static func shared(a,b):
	var total = 0
	for key in a.traits:
		if key in b.traits: total += 1
	return total

static func friendship(sim):
	var s = sim.s
	var d = s.dynasty
	var pool = []
	for id in d.people.size():
		if id==d.head or not sim.dynasty.alive(d,id) or sim.dynasty.age(s,d.people[id])<18: continue
		var live = 0
		for n in friends(s,id):
			if sim.dynasty.alive(d,n): live += 1
		if live<2: pool.append(id)
	var best = -1000
	var pair = []
	for i in pool.size():
		var a = pool[i]
		var p = d.people[a]
		for j in range(i+1,pool.size()):
			var b = pool[j]
			var other = d.people[b]
			if b in friends(s,a) or p.spouse==b or a in other.parents or b in p.parents: continue
			var score = 20*shared(p,other)-absi(p.birth-other.birth)/4.0
			if a in d.slots and b in d.slots: score += 12
			if score>best:
				best = score
				pair = [a,b]
	if not pair: return
	for id in pair:
		if id not in s.life.friends: s.life.friends[id] = []
		s.life.friends[id].append(pair[1] if id==pair[0] else pair[0])
	var first = d.people[pair[0]]
	var second = d.people[pair[1]]
	var text = "%s and %s became friends."%[first.name,second.name]
	if shared(first,second):
		for trait_name in first.traits:
			if trait_name in second.traits:
				text = "%s and %s became friends. Both are %s."%[first.name,second.name,trait_name.to_lower()]
				break
	record(sim,"Friendship",text,pair)

static func next_name(sim):
	var cfg = sim.rules.life
	var index = sim.s.life.serial
	sim.s.life.serial += 1
	var given = cfg.given[index%cfg.given.size()]
	var ordinal = 1+floori(float(index)/cfg.given.size())
	if ordinal>1:
		var number = ""
		for unit in NUMERALS:
			while ordinal>=unit:
				number += NUMERALS[unit]
				ordinal -= unit
		given += " "+number
	return given

static func adult(sim,house,face,age,traits):
	var s = sim.s
	var p = sim.dynasty.person(next_name(sim),house,age,VISITOR_PRONOUNS[face%4],face,traits)
	p.birth += s.season
	s.dynasty.people.append(p)
	var id = s.dynasty.people.size()-1
	register(sim,id)
	return id

static func cancel_match(sim,id):
	var state = sim.s.life
	if state.match and id in [state.match.a,state.match.b]:
		var pair = [state.match.a,state.match.b]
		state.match = {}
		record(sim,"Courtship","The proposed wedding was called off.",pair)

static func can_marry(sim,id):
	var s = sim.s
	var d = s.dynasty
	if not sim.dynasty.alive(d,id) or id in [d.head,d.heir,s.life.regency] or id in sim.dynasty.envoys(d): return false
	var p = d.people[id]
	var age = sim.dynasty.age(s,p)
	return p.spouse<0 and age>=18 and age<=sim.rules.life.years.last_match and not p.get("former",false)

static func begin_match(sim):
	var s = sim.s
	var d = s.dynasty
	var cfg = sim.rules.life
	var choice = -1
	var priority = -1
	for id in d.people.size():
		var p = d.people[id]
		if not can_marry(sim,id) or p.get("visitor",false) or id==3: continue
		var score = 10 if p.house==s.clan else 0
		score += 4 if "Ambitious" in p.traits else 0
		score += 3 if "Charming" in p.traits else 0
		if score>priority:
			choice = id
			priority = score
	if choice<0: return
	var target = d.people[choice]
	var face = 0
	var best = -1
	for n in cfg.visitors.size():
		var score = 4*shared(target,{"traits":cfg.visitors[n]})+posmod(n+choice,4)
		if score>best:
			best = score
			face = n
	var house = cfg.houses[s.life.serial%cfg.houses.size()]
	var age = clampi(sim.dynasty.age(s,target)-1,18,cfg.years.last_match)
	# New visitors have no parents in the family graph. They can never
	# already be a relative or a candidate in the ruler's negotiations.
	var guest = adult(sim,house,16+face,age,cfg.visitors[face])
	d.people[guest].visitor = true
	s.life.match = {"a":choice,"b":guest,"due":s.season+4}
	s.life.next_match = s.season+cfg.years.match_interval*4
	record(sim,"Courtship",target.name+" is courting "+sim.dynasty.full(d.people[guest])+".",[choice,guest])

static func households(sim):
	var s = sim.s
	var d = s.dynasty
	var pending = s.life.match
	if pending and s.season>=pending.due:
		if not can_marry(sim,pending.a) or not can_marry(sim,pending.b):
			cancel_match(sim,pending.a)
		else:
			var a = d.people[pending.a]
			var b = d.people[pending.b]
			a.spouse = pending.b
			b.spouse = pending.a
			a.next_child = s.season+4
			b.next_child = a.next_child
			a.npc_family = true
			sim.branches.found(sim,pending.a)
			s.life.match = {}
			record(sim,"Wedding",sim.dynasty.full(a)+" married "+sim.dynasty.full(b)+".",[pending.a,pending.b])
	if not s.life.match and s.season>=s.life.next_match:
		s.life.next_match = s.season+4
		begin_match(sim)
	for id in d.people.size():
		var p = d.people[id]
		if not p.get("npc_family",false) or s.season<p.next_child: continue
		if not sim.dynasty.alive(d,id) or not sim.dynasty.alive(d,p.spouse): continue
		if d.head in [id,p.spouse]: continue
		if maxi(sim.dynasty.age(s,p),sim.dynasty.age(s,d.people[p.spouse]))>sim.rules.life.years.last_child: continue
		if sim.dynasty.children(d,id).size()>=2: continue
		sim.dynasty.newborn(sim,id,next_name(sim))

static func replace_officer(sim,post):
	var s = sim.s
	var d = s.dynasty
	var old = d.slots[post]
	var previous = d.people[old]
	var cfg = sim.rules.life
	var face = (s.life.serial+post)%4
	var house = previous.house if post>=4 else cfg.houses[s.life.serial%cfg.houses.size()]
	var id = adult(sim,house,16+face,26+face,cfg.visitors[face])
	var p = d.people[id]
	d.slots[post] = id
	if post>=4:
		p.envoy = previous.envoy
		p.traits = sim.rules.dynasty.houses[p.envoy].traits.duplicate()
		p.role = "Delegate"
	else:
		var role_id = sim.dynasty.ROLES[post]
		s.trust[role_id] = 30
		p.role = ["","Guild leader","Town physician","Steward"][post]
		for town in s.towns:
			if town.governor==role_id: sim.governors.release(town)
	record(sim,"Appointment",p.name+" succeeded "+previous.name+" as "+p.role.to_lower()+".",[id,old])

static func death(sim,id):
	var s = sim.s
	var d = s.dynasty
	var p = d.people[id]
	var post = sim.dynasty.seat(d,id)
	if s.politics.motion and id in s.politics.motion.voters:
		sim.politics.Votes.finish(sim,true)
	if s.politics.petition.get("id")==id: sim.politics.close(sim)
	if d.counter.get("id")==id: d.counter.clear()
	if d.heir==id: d.heir = -1
	if s.life.regency==id: s.life.regency = -1
	if s.life.claim.get("id")==id: s.life.claim = {}
	cancel_match(sim,id)
	p.died = s.season
	if post>0: replace_officer(sim,post)
	record(sim,"Death","%s died aged %d."%[sim.dynasty.full(p),sim.dynasty.age(s,p)],[id])
	if id in [d.head,d.people[d.head].spouse] or d.head in p.parents:
		s.life.notice = s.season

static func advance(sim):
	var s = sim.s
	var d = s.dynasty
	for i in d.people.size():
		var p = d.people[i]
		if p.has("died"): continue
		if p.last_day<=s.season:
			death(sim,i)
		elif p.last_day-s.season==sim.rules.life.years.warning*4:
			p.frail = true
			record(sim,"Old age",p.name+" is growing frail. The family has gathered.",[i])
			if i==d.head: s.life.notice = s.season
	sim.school.advance(sim)
	sim.branches.refresh(sim)
	if s.season%4==2: friendship(sim)
	households(sim)
	# Keep succession at the top of the chronicle on a busy season.
	Succession.advance(sim)

