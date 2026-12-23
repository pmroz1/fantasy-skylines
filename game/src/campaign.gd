extends RefCounted

const Town = preload("town.gd")
const Streets = preload("streets.gd")
const Districts = preload("districts.gd")
const Economy = preload("settlement/economy.gd")
const Catalog = preload("settlement/catalog.gd")
const Freight = preload("settlement/freight.gd")
const politics = preload("dynasty/intrigue.gd")
const life = preload("dynasty/life.gd")
const school = preload("dynasty/education.gd")
const branches = preload("dynasty/branches.gd")
const governors = preload("governance/orders.gd")
const realm = preload("world/provinces.gd")
const foreign = preload("world/diplomacy.gd")
const FOREIGN = "This house governs its own territory. Secure a town charter first."
var local_town = -1
const SAVE = "user://reedbank.save"
var rules
var s: Dictionary
var economy
var logistics
var dynasty

func _init(config):
	rules = config
	dynasty = preload("dynasty/lineage.gd").new(config)
	economy = Economy.new(config)
	logistics = Freight.new(economy)

func default_arms():
	return {"field":rules.fields.values()[0], "motif":rules.motifs.keys()[0]}

func start(founder, clan, background, arms = {}, challenge=false,profile={}):
	s = {"version":1,"founder":founder,"clan":clan,"past":background,"season":0,
		"towns":[Town.create(false,rules.balance.coins),Town.create(true,rules.balance.coins)],
		"trust":{"sister":35,"doctor":30,"ward":40},"pledged":false,"adopted":false,
		"retired":false,"trade":false,"votes":0,"memories":[]}
	s.arms = default_arms() if arms.is_empty() else arms.duplicate()
	if not challenge:
		s.towns[0] = economy.create()
		Freight.enable(s.towns[0],rules.settlement,true)
		remember("House %s pledged to found a royal capital." % clan)
	else:
		remember("House %s pledged to feed Reedbank." % clan)
	if background == "Merchant":
		s.towns[0].coins += 25
	else:
		s.trust.sister += 15
	dynasty.bootstrap(s,profile)
	governors.ensure(self)
	life.ensure(self)
	politics.ensure(self)
	realm.ensure(self)
	foreign.ensure(self)
	school.ensure(self)

func remember(event):
	s.memories.push_front("S%d   %s" % [s.season+1,event])

func move_goods(delta):
	var t = s.towns[0]
	if not t.has("freight"): return false
	return logistics.run(t,delta)

func freight_village():
	# This scenario buys its starter layout and runs one real harvest.
	var t = s.towns[0]
	t.coins += 140
	t.wood += 55
	t.stone += 20
	for p in [Vector2i(3,5),Vector2i(8,5),Vector2i(10,5)]: build(0,p,"House")
	for x in range(1,12): build(0,Vector2i(x,4),"Bridge" if x==6 else "Road")
	var sites = {Vector2i(1,3):"Farm",Vector2i(2,3):"Farm",Vector2i(1,5):"Timber",
		Vector2i(5,3):"Quarry",Vector2i(4,3):"Warehouse",Vector2i(7,3):"Mill",
		Vector2i(9,5):"Bakery",Vector2i(11,3):"Market",Vector2i(2,5):"Market",
		Vector2i(9,3):"Well",Vector2i(4,5):"Well"}
	for p in sites: build(0,p,sites[p])
	advance()
	move_goods(.1)

func shipments():
	if not s.trade: return 0
	var hill = Town.report(s.towns[1],rules.balance)
	var amount = mini(rules.balance.trade, maxi(0,mini(hill.capacity,hill.supply)-hill.need))
	if s.towns[0].has("settlement"):
		var r = economy.report(s.towns[0])
		amount = mini(amount,r.need-r.fed)
	return amount

func report(i):
	if i>=2:
		var local = economy.report(s.towns[i])
		local.market_rights = 0
		return local
	var shipment = shipments()
	var t = s.towns[i]
	var r = economy.report(t,shipment) if t.has("settlement") else Town.report(t,rules.balance,shipment if i == 0 else 0)
	if i == 1: r.stock = maxi(0,r.stock-shipment)
	if shipment > 0: r.income += -2 if i == 0 else 2
	r.market_rights = politics.Votes.income(s,i,r.working)
	r.stewardship = school.bonus(self,"Stewardship") if i==0 and politics.Votes.has_market(t,r.working) else 0
	r.income += dynasty.income(s,i)+r.market_rights+r.stewardship
	return r

func forecast(i,change):
	# Only duplicate the modified town. Trade still sees the other town.
	var next = get_script().new(rules)
	next.s = s.duplicate()
	next.s.towns = s.towns.duplicate()
	next.s.towns[i] = s.towns[i].duplicate(true)
	change.call(next.s.towns[i])
	return next.report(i)

func controls(i):
	if i<0 or i>=s.towns.size(): return false
	if local_town>=0: return i==local_town
	return i<2 or s.realm.lands[i].owned

func check(i,p,kind):
	if not controls(i): return FOREIGN
	var t = s.towns[i]
	if not Town.inside(p,t): return "Choose a tile inside town."
	if kind == "Remove":
		if not t.cells.has(p): return "Nothing here."
		if t.has("freight"):
			for job in t.freight.trips:
				if job.from==p: return "Let outgoing carts arrive or pause this site first."
		if (not t.has("settlement") and p in Streets.HUBS) or t.charters.has(p): return "Protected site."
		return ""
	if t.cells.has(p): return "Occupied. Clear the site first."
	if kind!="Bridge" and Streets.nearest(t,Vector2(p),.21 if kind=="Road" else Streets.CLEARANCE).index>=0:
		return "A street passes through this site."
	if (p.x == 6) != (kind == "Bridge"): return "Only bridges span the river."
	if t.has("settlement"):
		var issue = economy.check(t,kind,i==0 and s.pledged)
		if issue or kind!="Road": return issue
		return "Insufficient coins." if t.coins<rules.cost.Road else ""
	if p.x < 6 and kind in ["House","Market","Well"]: return "Build residential services on the east bank."
	if p.x > 6 and kind in ["Timber","Farm","Granary"]: return "Build production on the west bank."
	if t.coins < price(i,kind): return "Insufficient coins."
	return ""

func price(i,kind):
	if kind == "Remove" or (kind == "Bridge" and i == 0 and s.pledged): return 0
	if s.towns[i].has("settlement") and kind!="Road": return rules.settlement.sites[kind].coins
	return rules.cost[kind]

func build(i,p,kind):
	var error = check(i,p,kind)
	if error: return error
	var t = s.towns[i]
	if t.has("settlement") and kind!="Road":
		if kind=="Remove": economy.remove(t,p)
		else: economy.place(t,p,kind,i==0 and s.pledged)
	else: t.coins -= price(i,kind)
	if kind == "Remove":
		t.cells.erase(p)
		t.levels.erase(p)
		return "Site cleared."
	t.cells[p] = kind
	if kind == "Bridge" and i == 0 and s.pledged:
		s.pledged = false
		t.charters[p] = s.season+rules.balance.term
		dynasty.change(self,s.dynasty.slots[1],15,5,"Funded the crossing at row %d." % (p.y+1))
	if i==0:
		var names = dynasty.built(self,kind)
		if names: return "%s built. %s gained 12 trust and 8 affection."%[Catalog.title(kind),", ".join(names)]
	return kind+" built."

func promote(i,p,target,family_pays=false):
	if not controls(i): return FOREIGN
	var t = s.towns[i]
	if not t.has("settlement"): return "Select a settlement household."
	var reason = economy.can_promote(t,p,target,report(i),family_pays)
	if reason: return reason
	var first = Economy.population(t)[target]==0
	economy.promote(t,p,target,family_pays)
	var note = "The %s family joined the %s in %s."%[t.homes[p].family.name,Catalog.title(target).to_lower(),realm.name(self,i)]
	if local_town==i: return note
	remember(note)
	if first: note += " Unlocked "+Catalog.line(Catalog.REWARDS[target])+"."
	return note

func pause_site(i,p):
	if not controls(i): return FOREIGN
	var t = s.towns[i]
	if t.paused.has(p):
		t.paused.erase(p)
		return "Work resumed."
	t.paused[p] = true
	return "Work paused. Crew available elsewhere."

func relief(i):
	if not controls(i): return FOREIGN
	var t = s.towns[i]
	if t.relief==s.season: return "Supplies already claimed this season."
	if t.coins>=10 and t.wood>=5 and (t.stock>=6 or (t.has("freight") and report(i).fed==report(i).need)): return "Reserve aid for a shortage."
	t.relief = s.season
	t.wood += 5
	t.coins += 8
	t.stock += 6
	return "Relief caravan delivered 5 timber, 8 coins and 6 meals."

func lay_street(i,points):
	if not controls(i): return FOREIGN
	var t = s.towns[i]
	if t.has("settlement") and t.homes.is_empty(): return "Build a house before laying roads."
	var plan = Streets.plan(t,points,rules.cost.Road)
	if plan.error: return plan.error
	t.streets.append(plan.path)
	t.coins -= plan.cost
	return "Street laid for %d coins."%plan.cost

func remove_street(i,index):
	if not controls(i): return FOREIGN
	var streets = s.towns[i].streets
	if index<0 or index>=streets.size(): return "No street selected."
	streets.remove_at(index)
	return "Street removed."

func upgrade_price(i,p):
	var t = s.towns[i]
	var level = t.levels.get(p,1)
	var kind = t.cells.get(p,"")
	if t.has("settlement"):
		if level>=3 or kind not in Economy.UPGRADES: return 0
		return level*rules.upgrade.get(kind,rules.settlement.sites[kind].coins)
	if level>=3 or not rules.upgrade.has(kind): return 0
	return level*rules.upgrade[kind]

func upgrade(i,p):
	if not controls(i): return FOREIGN
	var t = s.towns[i]
	var cost = upgrade_price(i,p)
	if not cost: return "No further upgrade available."
	if cost>t.coins: return "Insufficient coins."
	var before = report(i)
	if not before.working.has(p): return "Restore service to this site first."
	var kind = t.cells[p]
	t.levels[p] = t.levels.get(p,1)+1
	t.coins -= cost
	var index = Districts.group(kind)
	if index<0: return Catalog.title(kind)+" upgraded to level "+str(t.levels[p])+"."
	var level = report(i).districts[index].level
	if level>before.districts[index].level and i!=local_town:
		var title = Districts.NAMES[index]
		var officer = dynasty.officer(s.dynasty,t.governor) if t.governor else s.dynasty.head
		var official = s.dynasty.people[officer].name
		var note = "%s raised %s to level %d in %s."%[official,title,level,realm.name(self,i)]
		remember(note)
		return note
	return "%s upgraded to level %d."%[kind,t.levels[p]]

func act(action,i):
	if i>=2: return "Appoint officers in Reedbank or Highpine."
	governors.ensure(self)
	var t = s.towns[i]
	var msg = ""
	match action:
		"sponsor":
			if s.trust.sister < 30: return "The guild leader needs 30 trust. Appoint her to improve relations."
			if s.pledged or not s.towns[0].charters.is_empty(): return "One charter at a time."
			s.pledged = true
			msg = "Place a free bridge in Reedbank. Tolls start on placement."
		"sister","doctor","ward":
			var id = dynasty.officer(s.dynasty,action)
			if id not in dynasty.council(s.dynasty) or id==s.dynasty.head: return "Unavailable for this office."
			if t.governor==action: return "Already serving here."
			for city in s.towns:
				if city.governor == action: governors.release(city)
			if t.governor: dynasty.change(self,dynasty.officer(s.dynasty,t.governor),-5,-3,"Lost a council seat.")
			governors.release(t)
			t.governor = action
			dynasty.change(self,id,5,3,"Appointed governor of "+("Reedbank." if i==0 else "Highpine."))
			politics.appointed(self,id,i)
			return s.dynasty.people[id].name+" took office."
		"adopt": return dynasty.adopt(self)
		"retire": return dynasty.retire(self)
		"trade":
			s.trade = not s.trade
			msg = "Food shipments agreed." if s.trade else "Food shipments suspended."
		"scheme":
			if s.towns[0].charters.is_empty(): return "No active toll to challenge."
			if s.votes: return "Audit already underway."
			if s.politics.motion: return "Finish your motion under Schemes before a public audit."
			s.votes = 2
			msg = "Audit requested. Council votes in two seasons."
	remember(msg)
	return msg

func advance():
	s.diplomacy.notice = ""
	governors.ensure(self)
	var reports = [report(0),report(1)]
	var b = rules.balance
	s.season += 1
	dynasty.advance(self)
	for i in 2:
		var t = s.towns[i]
		var r = reports[i]
		t.stock = r.stock
		t.coins += r.income
		if t.has("settlement"):
			var change = economy.settle(t,r)
			if t.has("freight"): logistics.harvest(t,r)
			if change: remember("Reedbank population changed by %+d."%change)
			if not s.has("kept") and r.fed==r.need and r.groups.Monarchs>0:
				for site in r.working:
					if t.cells[site]=="Palace":
						s.kept = true
						remember("The palace opened in Reedbank. Founding pledge kept.")
		for p in t.charters.keys():
			if t.charters[p] <= s.season:
				t.charters.erase(p)
				remember("The crossing became public.")
		match t.governor:
			"sister": t.coins += 4
			"ward": t.coins += 2
	if s.votes > 0:
		s.votes -= 1
		if not s.votes and not s.towns[0].charters.is_empty():
			if s.towns[0].governor == "sister":
				remember("The guild leader blocked the audit as governor.")
			else:
				s.towns[0].charters.clear()
				dynasty.change(self,s.dynasty.slots[1],-20,-10,"Council abolished the tolls.")
	if not s.towns[0].has("settlement") and reports[0].fed >= reports[0].need and reports[0].need >= b.households*4 and not s.has("kept"):
		s.kept = true
		remember("Founding pledge kept. Reedbank ate well.")
	# Both towns must finish the same season's accounts before either starts construction.
	realm.advance(self)
	for i in 2: governors.advance(self,i)
	politics.advance(self)
	life.advance(self)
	if s.diplomacy.notice: return s.diplomacy.notice
	return s.memories[0] if s.memories[0].begins_with("S%d " % (s.season+1)) else "Accounts settled."

func save_game(path = SAVE):
	var f = FileAccess.open(path,FileAccess.WRITE)
	if not f: return "Cannot write save."
	f.store_var(s)
	f.close()
	return "Campaign saved."

func restore(path = SAVE):
	var f = FileAccess.open(path,FileAccess.READ)
	if not f: return "No saved campaign."
	var data = f.get_var(false)
	if not data is Dictionary or data.get("version") != 1 or not data.has_all(["towns","founder","season","trust","memories"]):
		return "Invalid campaign."
	# Legacy version 1 saves predate heraldry. Preserve the chosen colour even
	# when a player later installs a different palette.
	var arms = data.get("arms",{})
	if not arms is Dictionary or not rules.motifs.has(arms.get("motif")) or not arms.get("field") is String or not Color.html_is_valid(arms.field):
		data.arms = default_arms()
	# Don't insert new starter streets through old players' buildings.
	for t in data.towns:
		economy.census.ensure(t)
		if not t.has("streets"): t.streets = []
		if not t.has("levels"): t.levels = {}
	s = data
	governors.ensure(self)
	if not s.has("dynasty"): dynasty.bootstrap(s)
	life.ensure(self)
	politics.ensure(self)
	realm.ensure(self)
	foreign.ensure(self)
	school.ensure(self)
	dynasty.accords.validate_pending(self)
	logistics = Freight.new(economy)
	return ""
