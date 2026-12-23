extends RefCounted

# Everything in s.politics is plain save data. A record is also copied to
# the general chronicle so a city player can see the consequences.
const Votes = preload("motions.gd")
const TOWNS = ["Reedbank","Highpine"]

static func ensure(sim):
	var s = sim.s
	if s.has("politics"): return
	s.politics = {"motion":{},"petition":{},"secrets":{},"last_action":-1,
		"asked":[],"contested":[],"next_petition":s.season+sim.rules.intrigue.council.petition_wait,
		"grants":[],"fairs":{},"journal":[]}

static func record(sim,message):
	sim.remember(message)
	var logbook = sim.s.politics.journal
	logbook.push_front(sim.s.memories[0])
	if logbook.size()>60: logbook.pop_back()
	return message

static func available(sim,id):
	var d = sim.s.dynasty
	if sim.dynasty.seat(d,id)<1 or id==d.head or not sim.dynasty.alive(d,id): return false
	return not d.people[id].get("former",false)

static func rival(sim,id):
	return sim.dynasty.bond(sim.s,id).get("rival",false)

static func set_rival(sim,id,hostile):
	if not sim.dynasty.alive(sim.s.dynasty,id) or rival(sim,id)==hostile: return
	var s = sim.s
	var b = sim.dynasty.bond(s,id,true)
	b.rival = hostile
	var name = s.dynasty.people[id].name
	var msg = name+" became your rival." if hostile else name+" made peace with you."
	b.events.push_front("S%d   %s"%[s.season+1,msg])
	record(sim,msg)
	if not hostile and s.politics.petition.get("id")==id and s.politics.petition.challenge:
		close(sim)

static func goals(sim,id):
	var s = sim.s
	var p = s.dynasty.people[id]
	var post = sim.dynasty.seat(s.dynasty,id)
	var profile = sim.rules.intrigue.profiles[post]
	if p.has("envoy"):
		var h = sim.rules.dynasty.houses[p.envoy]
		var fulfilled = false
		for pact in s.dynasty.pacts:
			if pact.partner==id and pact.seat==h.seat: fulfilled = true
		return {"title":h.charter+" in "+TOWNS[h.seat],"voice":h.wish,"met":fulfilled,"seat":h.seat}
	return {"title":"Govern "+TOWNS[profile.seat],"voice":profile.voice,
		"met":s.towns[profile.seat].governor==sim.dynasty.ROLES[post],"seat":profile.seat}

static func secret(sim,id):
	return sim.s.politics.secrets.get(id,"Hidden")

static func reason(sim,id,action):
	if not available(sim,id) and not (action=="Peace" and sim.dynasty.alive(sim.s.dynasty,id) and rival(sim,id)):
		return "Choose an active courtier."
	var s = sim.s
	if s.politics.last_action==s.season: return "Next political action next season."
	match action:
		"Investigate":
			if secret(sim,id)!="Hidden": return "Already investigated."
		"Protect":
			if secret(sim,id)!="Known": return "Learn the secret first."
		"Peace":
			if not rival(sim,id): return "No rivalry to settle."
			var b = sim.dynasty.bond(s,id)
			if b.trust<45 or b.affection<30: return "Requires 45 trust and 30 affection."
		_: return "Unknown political action."
	return ""

static func pursue(sim,id,action):
	var error = reason(sim,id,action)
	if error: return error
	var s = sim.s
	var name = s.dynasty.people[id].name
	s.politics.last_action = s.season
	match action:
		"Investigate":
			s.politics.secrets[id] = "Known"
			return record(sim,"You uncovered "+name+"’s secret.")
		"Protect":
			s.politics.secrets[id] = "Protected"
			sim.dynasty.change(sim,id,15,12,"You kept a confidence at court.")
			return record(sim,"You protected "+name+"’s secret. +15 trust and +12 affection.")
		"Peace":
			set_rival(sim,id,false)
			return "Your rivalry with "+name+" ended."
	return ""

# Each officer has one ordinary request and, if provoked, one bid against
# the current ruler. Unanswered ordinary requests never replace a governor.
static func invite(sim):
	var s = sim.s
	var state = s.politics
	var best = -1
	var priority = -1
	for id in s.dynasty.slots.slice(1,4):
		if not available(sim,id) or goals(sim,id).met: continue
		var hostile = rival(sim,id)
		if id in state.contested or (id in state.asked and not hostile): continue
		var b = sim.dynasty.bond(s,id)
		var traits = s.dynasty.people[id].traits
		var score = (200 if hostile else 0)+(30 if "Ambitious" in traits else 0)
		score += (15 if b.get("project",false) else 0)+b.trust
		if score>priority:
			priority = score
			best = id
	if best<0: return
	var seat = goals(sim,best).seat
	var challenge = rival(sim,best)
	var term = sim.rules.intrigue.council.petition_term
	state.petition = {"id":best,"seat":seat,"challenge":challenge,"due":s.season+term}
	if challenge: state.contested.append(best)
	if best not in state.asked: state.asked.append(best)
	var claim = " challenges you for " if challenge else " requests "
	record(sim,"%s%s%s. Reply in Schemes within %d seasons."%[s.dynasty.people[best].name,claim,TOWNS[seat],term])

static func close(sim):
	var state = sim.s.politics
	state.petition.clear()
	state.next_petition = sim.s.season+sim.rules.intrigue.council.petition_wait

static func response_error(sim,action):
	var s = sim.s
	var petition = s.politics.petition
	if not petition: return "No petition remains."
	match action:
		"Appoint": pass
		"Settle":
			if s.towns[petition.seat].coins<sim.rules.intrigue.council.settlement: return "The town cannot afford a settlement."
		"Decline":
			if petition.challenge: return "Contest a rival’s claim at council."
		"Oppose":
			if not petition.challenge: return "There is no contested seat."
			for id in sim.dynasty.council(s.dynasty):
				if id==s.dynasty.head or id==petition.id or rival(sim,id): continue
				if sim.dynasty.bond(s,id).trust>=40: return ""
			return "Another officer must trust you at 40 or more."
		_: return "Unknown response."
	return ""

static func respond(sim,action):
	var error = response_error(sim,action)
	if error: return error
	var s = sim.s
	var id = s.politics.petition.id
	var seat = s.politics.petition.seat
	var name = s.dynasty.people[id].name
	var town = TOWNS[seat]
	close(sim)
	match action:
		"Appoint":
			sim.act(sim.dynasty.ROLES[sim.dynasty.seat(s.dynasty,id)],seat)
			set_rival(sim,id,false)
			return record(sim,name+" won the governorship of "+town+".")
		"Settle":
			var cost = sim.rules.intrigue.council.settlement
			s.towns[seat].coins -= cost
			sim.dynasty.change(sim,id,5,5,"Accepted a grant in place of office.")
			set_rival(sim,id,false)
			return record(sim,"%s paid %d coins to settle %s’s petition."%[town,cost,name])
		"Decline":
			sim.dynasty.change(sim,id,-12,-8,"You refused a petition for "+town+".")
			set_rival(sim,id,true)
			return record(sim,name+" resents your refusal and may contest the seat.")
		"Oppose":
			sim.dynasty.change(sim,id,-5,-5,"The council opposed a claim to "+town+".")
			return record(sim,"Your allies defeated "+name+"’s bid for "+town+".")
	return ""

static func appointed(sim,id,seat):
	var petition = sim.s.politics.petition
	if petition and petition.id==id and petition.seat==seat:
		close(sim)
		set_rival(sim,id,false)
		record(sim,"The appointment settled the petition for "+TOWNS[seat]+".")

static func handover(sim):
	var state = sim.s.politics
	if state.motion: Votes.finish(sim,true)
	if state.petition: record(sim,"The outstanding petition lapsed at succession.")
	close(sim)
	state.asked.clear()
	state.contested.clear()

static func advance(sim):
	var s = sim.s
	var state = s.politics
	for town in state.fairs.keys():
		if s.season>=state.fairs[town].until:
			state.fairs.erase(town)
			record(sim,"Market rights expired in "+TOWNS[town]+".")
	if state.motion and s.season>=state.motion.due: Votes.finish(sim)
	if state.petition:
		if s.season>=state.petition.due:
			if state.petition.challenge:
				var id = state.petition.id
				var town = state.petition.seat
				close(sim)
				sim.act(sim.dynasty.ROLES[sim.dynasty.seat(s.dynasty,id)],town)
				sim.governors.set_policy(sim,town,"mode","Review")
				record(sim,s.dynasty.people[id].name+" took office in "+TOWNS[town]+" unopposed. The rivalry continues.")
			else:
				record(sim,s.dynasty.people[state.petition.id].name+" withdrew an unanswered petition.")
				close(sim)
	elif s.season>=state.next_petition:
		invite(sim)

