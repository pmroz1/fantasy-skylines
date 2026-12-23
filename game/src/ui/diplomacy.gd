extends RefCounted

const Foreign = preload("../world/diplomacy.gd")
const Cases = Foreign.Claims
const TABS = ["Treaties","Claims","Chronicle"]
var selected = 2
var tab = "Treaties"
var rate = 2
var offset = 0

func open(g,i=-1,view="Treaties"):
	var alarm = Foreign.urgent(g.sim)
	if i<0:
		if alarm:
			i = alarm.town
			view = alarm.tab
		elif g.town>=2: i = g.town
		elif g.atlas.selected>=2: i = g.atlas.selected
		else: i = selected
	select(g,i,view)

func select(g,i,view="Treaties"):
	selected = i
	tab = view
	offset = 0
	rate = mini(2,g.rules.diplomacy.vassals.max_tribute)
	g.atlas.focus(g,i)
	g.change_page("Diplomacy")

func province(g):
	g.atlas.focus(g,selected)
	g.change_page("World")

func meet(g):
	g.atlas.focus(g,selected)
	g.atlas.meet(g)

func adjust(g,step):
	rate = clampi(rate+step,1,g.rules.diplomacy.vassals.max_tribute)
	g.refresh()

func handle(g,action):
	var sim = g.sim
	match action:
		"Sign","Feast": g.status = Foreign.ally(sim,selected,action=="Feast")
		"End": g.status = Foreign.dissolve(sim,selected)
		"Swear": g.status = Foreign.swear(sim,selected,rate)
		"Grant","Lower","Release": g.status = Foreign.order(sim,selected,action)
		"File": g.status = Cases.file(sim,selected)
		"Aid","Support","Defend": g.status = Cases.intervene(sim,action)
	g.refresh()

func gate(button,issue):
	if issue:
		button.modulate = Color("a99f99")
		button.tooltip_text = issue
	return button

func draw(g):
	var k = g.hud
	k.background(g.ui,"summit")
	houses(g,k.panel(g.ui,172,151,275,731))
	delegate(g,k.panel(g.ui,1042,151,388,731))
	var box = k.panel(g.ui,455,474,579,408)
	for j in TABS.size():
		var view = TABS[j]
		var name = view
		if view=="Claims" and g.sim.s.diplomacy.hearing: name = "Hearing"
		k.button(box,name,15+j*184,15,181,48,select.bind(g,selected,view),"gold" if view==tab else "button",["feather","Hall","save"][j],17)
	match tab:
		"Treaties": treaties(g,box)
		"Claims": claims(g,box)
		"Chronicle": chronicle(g,box)

func houses(g,box):
	var k = g.hud
	var d = g.sim.s.diplomacy
	k.text(box,"River houses",17,14,241,25,k.GOLD,40,true,true)
	k.rule(box,17,64,241)
	var count = 0
	for i in d.houses:
		var y = 79+101*(i-2)
		var status = Foreign.status(g.sim,i)
		if d.houses[i].alliance: count += 1
		var b = k.button(box,"",13,y,249,96,select.bind(g,i),"plum" if selected==i else "button")
		var heraldry = g.rules.dynasty.houses[g.sim.s.realm.lands[i].key]
		k.arms(b,heraldry,6,9,78)
		k.text(b,Foreign.title(g.sim,i),88,7,150,22,k.PALE,32,true)
		k.text(b,g.NAMES[i],88,36,149,16,k.MUTED,24)
		k.text(b,status,88,60,150,16,k.GREEN if Foreign.partner(g.sim,i) else k.GOLD,28)
		b.tooltip_text = "House influence   %d"%Cases.influence(g.sim,i,g.sim.report(i))
	k.rule(box,17,494,241)
	k.text(box,"House "+g.sim.s.clan,16,503,243,21,k.GOLD,39,true,true)
	k.ledger(box,22,549,231,"Alliances",count)
	k.ledger(box,22,582,231,"Vassals",Foreign.subjects(g.sim,0).size())
	k.ledger(box,22,615,231,"Last tribute","+%d coins"%d.received,k.GREEN)
	var alarm = Foreign.urgent(g.sim)
	if alarm:
		var text = "Hearing" if alarm.tab=="Claims" else "Secession"
		k.button(box,"%s   •   %d left"%[text,alarm.due-g.sim.s.season],15,664,245,49,open.bind(g),"plum","Hall",17)
	else: k.button(box,"Back to map",15,664,245,49,province.bind(g),"button","World",17)

func delegate(g,box):
	var k = g.hud
	var s = g.sim.s
	var i = selected
	var id = g.sim.realm.delegate(g.sim,i)
	var p = s.dynasty.people[id]
	var bond = g.sim.dynasty.bond(s,id)
	var r = g.sim.report(i)
	var standing = g.sim.realm.Trade.standing(g.sim,i)
	k.text(box,"House "+p.house,19,12,350,28,k.GOLD,47,true,true)
	k.rule(box,20,68,348)
	k.likeness(box,s,id,22,87,135,true)
	k.text(box,p.name,174,90,189,25,k.PALE,40,true)
	k.text(box,"Delegate   •   Age %d"%g.sim.dynasty.age(s,p),175,132,191,16,k.MUTED,26)
	k.prose(box,"  ·  ".join(p.traits),175,163,188,57,17,k.GOLD)
	k.ledger(box,23,236,342,"Trust",bond.trust,k.GREEN)
	k.ledger(box,23,268,342,"Affection",bond.affection,"efb2ab")
	k.ledger(box,23,300,342,"House standing","%d / 100"%standing.value,k.GOLD)
	k.bar(box,24,339,340,standing.value*.01)
	var parts = []
	for key in standing.parts: parts.append("%s %+d"%[key,standing.parts[key]])
	k.prose(box,"   •   ".join(parts),23,354,343,69,15,k.MUTED)
	k.button(box,"Meet "+p.name,20,431,347,48,meet.bind(g),"plum","people",17)
	k.rule(box,21,496,346)
	k.text(box,g.NAMES[i],23,503,338,22,k.GOLD,41,true)
	k.ledger(box,23,548,342,"Town treasury","%d coins"%s.towns[i].coins)
	k.ledger(box,23,581,342,"Needs met","%d / %d"%[r.happy,r.residents])
	k.ledger(box,23,614,342,"House influence",Cases.influence(g.sim,i,r))
	k.button(box,"View province",20,664,347,49,province.bind(g),"button","World",17)

func treaties(g,box):
	var k = g.hud
	var sim = g.sim
	var s = sim.s
	var i = selected
	var h = s.diplomacy.houses[i]
	var cfg = g.rules.diplomacy.alliances
	var name = Foreign.title(sim,i)
	if sim.controls(i):
		k.text(box,"Direct rule",23,81,535,25,k.GOLD,42,true)
		k.prose(box,"The charter gave House %s control of %s. Its treasury funds local projects. You may build here or entrust construction to the steward."%[s.clan,g.NAMES[i]],24,143,532,125,18,k.PALE)
		k.button(box,"Enter "+g.NAMES[i],20,325,537,57,g.visit.bind(i),"gold","Build")
		return
	if h.oath:
		if h.oath.liege==0: vassal(g,box,h.oath)
		else:
			var o = h.oath
			var liege = Foreign.title(sim,o.liege)
			k.text(box,"Vassal of House "+liege,23,76,535,24,k.GOLD,43,true)
			k.prose(box,"%s pays up to %d coins per season to %s. The ruling expires in %d seasons. A successful claim can replace their liege."%[g.NAMES[i],o.rate,g.NAMES[o.liege],o.until-s.season],24,127,529,117,18,k.PALE)
			k.ledger(box,24,249,530,"Tribute collected","%d coins"%o.total,k.GOLD)
			k.button(box,"View House "+liege,19,328,259,53,select.bind(g,o.liege),"button","Clan",16)
			k.button(box,"Review claim",282,328,277,53,select.bind(g,i,"Claims"),"gold","Hall",17)
		return
	if h.alliance:
		var remaining = h.alliance.until-s.season
		k.text(box,"Alliance   •   %d seasons left"%remaining,23,73,535,23,k.GOLD,42,true)
		var text = "Offer permanent protection. They keep local rule and pay from income above their reserve. Higher tribute drains loyalty."
		if Foreign.rival(sim,i): text = "A rivalry suspends your treaty benefits. Make peace before asking for fealty."
		k.prose(box,text,24,116,533,78,17,k.PALE)
		k.text(box,"Tribute per season",24,202,271,18,k.MUTED,44)
		k.button(box,"−",303,202,53,45,adjust.bind(g,-1),"button","",23)
		k.text(box,"%d coins"%rate,359,203,136,19,k.PALE,44,true,true)
		k.button(box,"+",500,202,53,45,adjust.bind(g,1),"button","",23)
		var issue = Foreign.oath_error(sim,i,rate)
		var ready = "Standing %d / %d   •   The delegate accepts."%[Foreign.standing(sim,i),Foreign.requirement(sim,rate)]
		k.prose(box,issue if issue else ready,24,254,530,61,17,k.RED if issue else k.GREEN)
		k.button(box,"End alliance",19,327,211,57,handle.bind(g,"End"),"button","",17).tooltip_text = "Lose 8 trust and 4 affection. Talks close for four seasons."
		gate(k.button(box,"Request fealty",233,327,327,57,handle.bind(g,"Swear"),"gold","Clan",19),issue)
		return
	k.text(box,"Alliance with House "+name,24,73,532,24,k.GOLD,44,true)
	k.prose(box,"For %d seasons, gain %d council support and %d support for claims. Trade prices improve by %d per unit. Allies can swear fealty."%[cfg.duration,cfg.council_support,g.rules.diplomacy.claims.ally_support,cfg.trade_discount],24,121,533,77,17,k.PALE)
	k.rule(box,22,206,535)
	k.ledger(box,24,215,529,"Standing required","%d / %d"%[Foreign.standing(sim,i),cfg.standing],k.GOLD)
	var basic = Foreign.alliance_error(sim,i,false)
	var feast = Foreign.alliance_error(sim,i,true)
	var advice = "The delegate accepts an alliance at no cost."
	if basic: advice = feast if feast else "A feast adds %d standing for this offer."%cfg.feast_support
	k.prose(box,advice,24,250,533,63,17,k.RED if feast and basic else k.GREEN)
	gate(k.button(box,"Sign alliance",19,326,251,57,handle.bind(g,"Sign"),"button" if basic else "gold","feather",17),basic)
	gate(k.button(box,"Feast & sign   •   %d coins"%cfg.feast_cost,273,326,287,57,handle.bind(g,"Feast"),"gold" if basic else "button","cash",16),feast)

func vassal(g,box,o):
	var k = g.hud
	var s = g.sim.s
	var cfg = g.rules.diplomacy.vassals
	var delta = Foreign.loyalty(g.sim,selected,g.sim.report(selected))
	var title = "Oath of fealty" if not o.due else "Secession in %d seasons"%(o.due-s.season)
	k.text(box,title,23,74,535,24,k.RED if o.due else k.GOLD,41,true)
	k.ledger(box,24,120,529,"Loyalty   •   %+d per season"%delta.value,"%d / 100"%o.loyalty)
	k.bar(box,24,157,529,o.loyalty*.01,k.RED if o.loyalty<=cfg.warning else k.GREEN)
	var list = []
	for key in delta.parts: list.append("%s %+d"%[key,delta.parts[key]])
	k.text(box,"   •   ".join(list),24,176,530,16,k.MUTED)
	k.ledger(box,24,210,529,"Last tribute / agreed rate","%d / %d coins"%[o.paid,o.rate],k.GOLD)
	var aid = "Send %d coins for +%d loyalty. Keep loyalty above %d."%[cfg.grant,mini(100-o.loyalty,cfg.grant_loyalty),cfg.warning]
	if o.loyalty==100: aid = "Loyalty is at its maximum. The vassal is secure."
	elif o.aid>s.season: aid = "Another grant is available in %d seasons."%(o.aid-s.season)
	k.prose(box,aid,24,249,530,57,17,k.RED if o.due else k.PALE)
	k.button(box,"Release",17,325,136,58,handle.bind(g,"Release"),"button","",17).tooltip_text = "End the oath and stop collecting tribute."
	k.button(box,"Lower rate",157,325,166,58,handle.bind(g,"Lower"),"plum","",17).tooltip_text = "Reduce tribute by one coin and restore six loyalty."
	var grant = k.button(box,"Grant   •   %d coins"%cfg.grant,327,325,235,58,handle.bind(g,"Grant"),"gold","cash",17)
	if o.aid>s.season or o.loyalty==100: grant.modulate = Color("a99f99")


func claims(g,box):
	var k = g.hud
	var sim = g.sim
	var s = sim.s
	var active = not s.diplomacy.hearing.is_empty()
	var c = s.diplomacy.hearing if active else Cases.draft(sim,selected)
	var cfg = c.terms
	var rating = Cases.score(sim,c)
	var name = Foreign.title(sim,c.claimant)
	var title = "%s claims %s"%[name,g.NAMES[c.target]]
	if not active: title = "Claim tribute from "+g.NAMES[selected]
	k.text(box,title,23,72,531,23,k.GOLD,40,true)
	var timing = "%d seasons left"%(c.due-s.season) if active else "%d-season hearing"%cfg.duration
	k.ledger(box,24,112,529,"Support   •   "+timing,"%d / %d"%[rating.value,cfg.threshold],k.GREEN if rating.passes else k.RED)
	k.bar(box,24,150,529,float(rating.value)/cfg.threshold,k.GREEN if rating.passes else k.GOLD)
	var factors = []
	for key in rating.parts: factors.append("%s %+d"%[key,rating.parts[key]])
	k.prose(box,"   •   ".join(factors),24,165,531,59,16,k.MUTED)
	var msg = ""
	if not active:
		var issue = Cases.error(sim,selected)
		msg = issue if issue else "Win a vassal at %d coins per season. Lose 8 trust. Defeat also starts a rivalry."%c.rate
		var b = gate(k.button(box,"File claim   •   %d coins"%cfg.fee,19,325,541,58,handle.bind(g,"File"),"gold","Hall"),issue)
		if not issue: b.tooltip_text = "Active wells, markets and watch posts in Reedbank add five support each."
	elif c.claimant==0:
		msg = "In Reedbank, a working well, market and watch post each add five support. Extra copies give no bonus."
		if not c.choice:
			k.button(box,"Local aid   •   %d coins for +%d support"%[cfg.aid_cost,cfg.aid_support],19,325,541,58,handle.bind(g,"Aid"),"gold","cash")
		else: k.button(box,"Inspect "+g.NAMES[c.target],19,325,541,58,g.visit.bind(c.target),"button","Inspect")
	else:
		var defender = Foreign.title(sim,c.target)
		msg = "Your word shifts support by %d. Gain 7 trust with one house and lose 6 with the other."%cfg.aid_support
		if not c.choice:
			k.button(box,"Back "+name,19,325,263,58,handle.bind(g,"Support"),"plum","feather",17)
			k.button(box,"Defend "+defender,287,325,273,58,handle.bind(g,"Defend"),"gold","Clan",17)
		else:
			msg = "You backed House %s. If %s wins, it collects tribute for %d seasons."%[name if c.choice=="Support" else defender,name,cfg.rival_term]
			k.button(box,"House "+defender,19,325,263,58,select.bind(g,c.target),"button","people",17)
			k.button(box,"House "+name,287,325,273,58,select.bind(g,c.claimant),"button","people",17)
	k.prose(box,msg,24,229,531,83,17,k.PALE)

func turn(g,step):
	offset += step
	g.refresh()

func chronicle(g,box):
	var k = g.hud
	var s = g.sim.s
	var rows = s.diplomacy.journal
	var total = maxi(1,ceili(rows.size()/4.0))
	var page = posmod(offset,total)
	if not rows:
		k.prose(box,"Treaties, tribute disputes and decisions of the river court will appear here. Independent houses can bring a claim in %d seasons."%(s.diplomacy.next-s.season),26,109,527,155,18,k.PALE)
	for n in mini(4,rows.size()-4*page):
		var item = rows[n+4*page]
		var y = 73+n*64
		k.rule(box,22,y,535)
		k.text(box,"S%d"%(item.season+1),23,y+11,67,16,k.GOLD,42,true,true)
		k.prose(box,item.text,94,y+1,455,61,16,k.PALE)
	k.button(box,"‹",21,338,62,47,turn.bind(g,-1),"button","",23)
	k.text(box,"Diplomatic record   •   %d / %d"%[page+1,total],86,339,405,18,k.GOLD,46,true,true)
	k.button(box,"›",495,338,62,47,turn.bind(g,1),"button","",23)
