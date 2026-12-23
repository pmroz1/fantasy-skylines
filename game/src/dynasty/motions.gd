extends RefCounted

const TITLES = {"Grant":"Founding grant","Fair":"Market rights","Toll":"Buy back tolls"}
const ICONS = {"Grant":"cash","Fair":"Market","Toll":"Bridge"}
const MAJORITY = 3

# Rules, members and deadlines are fixed when the motion is filed. Relations
# and active offices are read at the time each individual vote is solicited.
static func draft(sim,kind,town,envoy):
	var s = sim.s
	if not TITLES.has(kind) or town not in [0,1] or envoy not in sim.dynasty.envoys(s.dynasty): return {}
	if kind=="Toll": town = 0
	var voters = sim.dynasty.council(s.dynasty).slice(1)
	voters.append(envoy)
	for id in sim.dynasty.envoys(s.dynasty):
		if voters.size()>=4: break
		if id not in voters: voters.append(id)
	var terms = sim.rules.intrigue.council.duplicate()
	return {"kind":kind,"town":town,"terms":terms,"voters":voters,"yes":{},"exposure":0,
		"due":s.season+terms.voting_seasons,"report":false}

static func description(v):
	match v.kind:
		"Grant": return "Bring %d coins to the town treasury. Each town can claim this grant once."%v.terms.grant
		"Fair": return "Earn %d extra coins per season for %d seasons. At least one market must be operating."%[v.terms.fair_income,v.terms.fair_seasons]
		"Toll": return "Pay %d coins at the vote to end Reedbank’s tolls. The governor cannot veto a buyback."%v.terms.buyback
	return ""

static func valid(sim,v):
	var s = sim.s
	var t = s.towns[v.town]
	match v.kind:
		"Grant":
			if v.town in s.politics.grants: return "This town already received its grant."
		"Fair":
			if v.town in s.politics.fairs: return "Market rights are still active."
			if "Market" not in t.cells.values(): return "Build a market here first."
			if not has_market(t,sim.report(v.town).working): return "Restore service to a market first."
		"Toll":
			if not t.charters: return "No active tolls in Reedbank."
			if t.coins<v.terms.buyback: return "Reedbank cannot afford the buyback."
	return ""

static func start(sim,kind,town,envoy):
	var s = sim.s
	if s.politics.motion: return "Finish your current motion first."
	if s.votes: return "Wait for the public audit to finish."
	var v = draft(sim,kind,town,envoy)
	if not v: return "Invalid proposal."
	var error = valid(sim,v)
	if error: return error
	s.politics.motion = v
	return sim.politics.record(sim,"%s proposed for %s. Council votes in %d seasons."%[TITLES[kind],sim.politics.TOWNS[v.town],v.terms.voting_seasons])

static func support(sim,v,id):
	var s = sim.s
	var b = sim.dynasty.bond(s,id)
	var head = s.dynasty.people[s.dynasty.head]
	var traits = s.dynasty.people[id].traits
	var ambition = sim.politics.goals(sim,id)
	var parts = {"Trust":b.trust,"Affection":floori(b.affection*.5)}
	var treaty = sim.foreign.council_bonus(sim,id)
	if treaty: parts["House treaty"] = treaty
	var education = sim.school.bonus(sim,"Diplomacy")
	if education: parts["Education"] = education
	var family = sim.branches.votes(sim)
	if family: parts["Cadet branches"] = family
	if "Diplomatic" in head.traits: parts.Diplomacy = 8
	if ambition.seat==v.town: parts["Preferred town"] = 5
	if ambition.met: parts["Fulfilled ambition"] = 10
	if b.get("project",false): parts["Building request"] = 5
	if v.kind=="Grant" and "Generous" in traits: parts.Generosity = 10
	if v.kind=="Fair" and "Ambitious" in traits: parts.Ambition = 10
	if v.kind=="Toll" and id==s.dynasty.slots[1]: parts["Guild interests"] = -65
	for friend in sim.life.friends(s,id):
		if friend in v.yes:
			parts["Friend pledged"] = 8
			break
	if v.report: parts["Public report"] = v.terms.report_bonus
	if sim.politics.rival(sim,id): parts.Rivalry = -40
	if s.life.claim: parts["Disputed title"] = -10
	var total = 0
	for points in parts.values(): total += points
	return {"total":total,"parts":parts}

static func plan(sim,id,method):
	var s = sim.s
	var m = s.politics.motion
	var r = {"error":"","cost":0,"risk":0}
	if not m or id not in m.voters:
		r.error = "Select an active voter."
		return r
	var c = m.terms
	match method:
		"Ask":
			if support(sim,m,id).total<c.support: r.error = "Gain trust or publish a report first."
		"Report":
			r.cost = c.report_cost
			if m.report: r.error = "Report already published."
		"Bribe":
			r.cost = c.bribe_cost
			r.risk = c.bribe_exposure
		"Secret":
			r.risk = c.secret_exposure
			if sim.politics.secret(sim,id)!="Known": r.error = "Investigate this voter in Court affairs first."
		_: r.error = "Unknown action."
	if r.cost>0 and s.towns[m.town].coins<r.cost: r.error = "Insufficient coins in the selected town."
	if method!="Report" and id in m.yes: r.error = "Vote already pledged."
	if s.politics.last_action==s.season: r.error = "Next political action next season."
	return r

static func act(sim,id,method):
	var s = sim.s
	var v = s.politics.motion
	var r = plan(sim,id,method)
	if r.error: return r.error
	s.politics.last_action = s.season
	s.towns[v.town].coins -= r.cost
	v.exposure = mini(100,v.exposure+r.risk)
	if method=="Report":
		v.report = true
		return sim.politics.record(sim,"Published the accounts. All voters gain %d support."%v.terms.report_bonus)
	v.yes[id] = method
	if method=="Secret":
		s.politics.secrets[id] = "Spent"
		sim.dynasty.change(sim,id,-20,-15,"You used a private letter to force a council vote.")
		sim.politics.set_rival(sim,id,true)
	var name = s.dynasty.people[id].name
	var way = {"Ask":"pledged support","Bribe":"accepted %d coins"%r.cost,"Secret":"yielded under pressure"}[method]
	return sim.politics.record(sim,"%s %s. Council support is %d of 5."%[name,way,1+v.yes.size()])

static func has_market(t,working):
	for pos in working:
		if t.cells[pos]=="Market": return true
	return false

static func income(s,town,working):
	var fair = s.politics.fairs.get(town)
	if fair and has_market(s.towns[town],working): return fair.income
	return 0

static func enact(sim,v):
	var s = sim.s
	var t = s.towns[v.town]
	match v.kind:
		"Grant":
			t.coins += v.terms.grant
			s.politics.grants.append(v.town)
			return "+%d coins."%v.terms.grant
		"Fair":
			s.politics.fairs[v.town] = {"income":v.terms.fair_income,"until":s.season+v.terms.fair_seasons}
			return "+%d per season for %d seasons."%[v.terms.fair_income,v.terms.fair_seasons]
		"Toll":
			t.coins -= v.terms.buyback
			t.charters.clear()
			sim.dynasty.change(sim,s.dynasty.slots[1],-10,-5,"Council bought back the toll charter.")
			return "Tolls ended for %d coins."%v.terms.buyback
	return ""

static func finish(sim,withdraw=false):
	var s = sim.s
	var v = s.politics.motion
	if not v: return "There is no active motion."
	var count = 1+v.yes.size()
	if not withdraw and count<MAJORITY and s.season<v.due: return "You still need %d votes."%(MAJORITY-count)
	var outcome = "Withdrawn."
	if not withdraw:
		outcome = valid(sim,v)
		if count<MAJORITY: outcome = "Defeated."
		elif not outcome: outcome = enact(sim,v)
	var scandal = v.exposure>=v.terms.inquiry
	for id in v.voters:
		if scandal:
			sim.dynasty.change(sim,id,-v.terms.trust_loss,0,"The inquiry revealed how the vote was sought.")
		if id in v.yes and v.yes[id]=="Ask" and not withdraw:
			sim.dynasty.change(sim,id,3,2,"Stood with you on "+TITLES[v.kind].to_lower()+".")
	var result = "%s • %s • %d/5. %s"%[TITLES[v.kind],sim.politics.TOWNS[v.town],count,outcome]
	if scandal: result += " Inquiry cost %d trust."%v.terms.trust_loss
	s.politics.motion = {}
	return sim.politics.record(sim,result)

