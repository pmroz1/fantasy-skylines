extends RefCounted

const P = preload("../dynasty/intrigue.gd")
const V = preload("../dynasty/motions.gd")
const Affairs = preload("court_affairs.gd")
var tab = "Vote"
var focus = 1
var voter = 1
var motion = "Grant"
var town = 0
var delegate = 4
var offset = -1

func enter(g):
	var state = g.sim.s.politics
	offset = -1
	town = g.town
	tab = "Affairs" if state.petition and (state.petition.challenge or not state.motion) else "Vote"
	if state.petition: focus = state.petition.id
	elif not P.available(g.sim,focus): focus = g.sim.s.dynasty.slots[1]

func inspect_person(g,id):
	focus = id
	tab = "Affairs"
	offset = -1
	g.page = "Schemes"
	g.refresh()

func relationship(g,id):
	g.page = "Clan"
	g.family.open(g,"Relationships",id)

func switch(g,key):
	tab = key
	if tab=="Affairs" and g.sim.s.politics.petition:
		focus = g.sim.s.politics.petition.id
	g.refresh()

func draw(g):
	var k = g.hud
	var state = g.sim.s.politics
	k.background(g.ui,"council")
	if offset>=0:
		records(g)
		return
	k.button(g.ui,"Council vote",177,150,167,50,switch.bind(g,"Vote"),"gold" if tab=="Vote" else "button","",18)
	k.button(g.ui,"Petition" if state.petition else "Court affairs",350,150,167,50,switch.bind(g,"Affairs"),"gold" if tab=="Affairs" else "plum" if state.petition else "button","feather" if state.petition else "",18)
	if tab=="Affairs":
		Affairs.draw(g,self)
		return
	var v = state.motion
	if delegate not in g.sim.dynasty.envoys(g.sim.s.dynasty): delegate = g.sim.s.dynasty.slots[4]
	if not v: v = V.draft(g.sim,motion,town,delegate)
	if voter not in v.voters: voter = v.voters[0]
	proposal(g,v)
	bench(g,v)
	if state.motion: lobbying(g,v)
	else: preview(g,v)

func show_log(g,index):
	offset = index
	g.refresh()

func records(g):
	var k = g.hud
	var logbook = g.sim.s.politics.journal
	var box = k.panel(g.ui,238,151,1088,729)
	k.text(box,"Council records",35,16,700,30,k.PALE,49,true)
	k.button(box,"Return",880,22,179,45,show_log.bind(g,-1),"plum")
	k.rule(box,25,81,1038)
	if not logbook: k.text(box,"No decisions recorded yet.",36,118,900,20,k.MUTED)
	for j in mini(logbook.size()-offset,9):
		k.icon(box,"feather",35,105+j*61,26)
		k.prose(box,logbook[j+offset],79,89+j*61,962,56,17,k.GOLD if j==0 else k.PALE)
		k.rule(box,33,146+j*61,1024)
	var pages = maxi(1,ceili(logbook.size()/9.0))
	k.button(box,"‹",356,654,63,45,show_log.bind(g,posmod(offset-9,pages*9)),"button","",24)
	k.text(box,"%d of %d"%[floori(offset/9.0)+1,pages],421,654,241,16,k.GOLD,45,false,true)
	k.button(box,"›",664,654,63,45,show_log.bind(g,(offset+9)%(pages*9)),"button","",24)

func select(g,field,value):
	set(field,value)
	g.refresh()

func file(g):
	g.status = V.start(g.sim,motion,town,delegate)
	g.refresh()

func lobby(g,action):
	g.status = V.act(g.sim,voter,action)
	g.refresh()

func finish(g,withdraw):
	g.status = V.finish(g.sim,withdraw)
	g.refresh()

static func gate(btn,error):
	if error:
		btn.disabled = true
		btn.modulate.a = .5
		btn.tooltip_text = error
	return btn

func proposal(g,v):
	var k = g.hud
	var s = g.sim.s
	var state = s.politics
	var box = k.panel(g.ui,177,210,340,468)
	if state.motion:
		k.text(box,V.TITLES[v.kind],12,14,316,25,k.GOLD,44,true,true)
		k.text(box,g.NAMES[v.town]+"    •    %d coins"%s.towns[v.town].coins,15,58,310,17,k.PALE,32,false,true)
		k.rule(box,19,100,302)
		k.prose(box,V.description(v),23,113,296,103,17,k.PALE)
		var remaining = v.due-s.season
		k.text(box,"Vote in %d season%s"%[remaining,"s" if remaining!=1 else ""],10,218,320,21,k.GOLD,38,true,true)
		k.bar(box,23,265,294,1.0-float(remaining)/v.terms.voting_seasons,k.GOLD)
		var issue = V.valid(g.sim,v)
		k.prose(box,issue if issue else "Three votes carry the motion. Spent coins and exposure remain after withdrawal.",23,282,296,84,16,k.RED if issue else k.MUTED)
		var btn = k.button(box,"Call vote",17,387,151,56,finish.bind(g,false),"gold","",18)
		gate(btn,issue if issue else ("Secure three votes first." if v.yes.size()+1<V.MAJORITY else ""))
		k.button(box,"Withdraw",172,387,151,56,finish.bind(g,true),"button","",18)
	else:
		k.text(box,"Choose a motion",15,10,310,24,k.GOLD,44,true,true)
		k.rule(box,19,60,302)
		for j in V.TITLES.size():
			var key = V.TITLES.keys()[j]
			k.button(box,V.TITLES[key],17,73+54*j,306,49,select.bind(g,"motion",key),"plum" if motion==key else "button",V.ICONS[key],18)
		k.text(box,"Town treasury",20,241,300,17,k.MUTED)
		for i in 2:
			var btn = k.button(box,g.NAMES[i],17+i*155,277,151,45,select.bind(g,"town",i),"gold" if v.town==i else "button","",17)
			if motion=="Toll" and i==1: gate(btn,"Only Reedbank can buy back its tolls.")
		k.text(box,"Invite a delegate",20,337,300,17,k.MUTED)
		var index = g.sim.dynasty.seat(s.dynasty,delegate)
		k.button(box,"‹",17,378,46,57,select.bind(g,"delegate",s.dynasty.slots[wrapi(index-1,4,8)]),"button","",26)
		k.likeness(box,s,delegate,74,379,55)
		k.text(box,s.dynasty.people[delegate].name,135,380,136,18,k.GOLD,55,true,true)
		k.button(box,"›",277,378,46,57,select.bind(g,"delegate",s.dynasty.slots[wrapi(index+1,4,8)]),"button","",26)
	var logbox = k.panel(g.ui,177,690,340,193)
	k.text(logbox,"Last dispatch",19,12,302,21,k.GOLD,35,true)
	var line = state.journal.front() if state.journal else "Your council’s decisions will appear here."
	k.prose(logbox,line,20,47,302,75,16,k.PALE)
	k.button(logbox,"Council records",17,129,306,46,show_log.bind(g,0),"button","feather",17)

func preview(g,v):
	var k = g.hud
	var s = g.sim.s
	var box = k.panel(g.ui,531,470,506,413)
	k.icon(box,V.ICONS[v.kind],24,20,41)
	k.text(box,V.TITLES[v.kind],82,14,402,26,k.PALE,52,true)
	k.rule(box,21,76,463)
	k.prose(box,V.description(v),24,86,458,80,18,k.GOLD)
	k.ledger(box,25,177,455,g.NAMES[v.town]+" treasury","%d coins"%s.towns[v.town].coins)
	k.ledger(box,25,216,455,"Voting period","%d seasons"%v.terms.voting_seasons)
	k.rule(box,21,263,463)
	var error = V.valid(g.sim,v)
	if s.votes: error = "Public audit underway. Wait %d seasons."%s.votes
	var info = "You hold one vote. Win two more by asking for support or using influence. One political action per season."
	if v.kind=="Toll" and not error: info = "A free two-season audit is also available at court. The guild leader can block that audit as governor."
	k.prose(box,error if error else info,24,269,458,66,16,k.RED if error else k.MUTED)
	gate(k.button(box,"Propose motion",21,343,463,51,file.bind(g),"gold","feather",20),error)

func bench(g,v):
	var k = g.hud
	var s = g.sim.s
	var box = k.panel(g.ui,1051,150,375,733)
	k.text(box,"Council support",13,11,349,25,k.GOLD,43,true,true)
	k.rule(box,19,61,337)
	k.ledger(box,22,73,331,"Votes pledged","%d / 5"%(v.yes.size()+1),k.GREEN)
	for j in 5:
		k.bar(box,22+j*67,114,61,1 if j<=v.yes.size() else 0,k.GREEN)
	k.text(box,"Your vote counts toward a majority of 3.",18,131,339,15,k.MUTED,32,false,true)
	for j in v.voters.size():
		var id = v.voters[j]
		var favour = V.support(g.sim,v,id)
		var detail = "Support   %d / %d"%[favour.total,v.terms.support]
		if id in v.yes: detail = "Pledged   •   "+{"Ask":"Loyalty","Bribe":"Paid","Secret":"Secret"}[v.yes[id]]
		elif P.rival(g.sim,id): detail = "Rival   •   "+detail
		var b = g.family.list_row(g,box,id,175+j*81,343,id==voter,detail,select.bind(g,"voter",id))
		var list = []
		for part in favour.parts: list.append("%s  %+d"%[part,favour.parts[part]])
		b.tooltip_text = "\n".join(list)
		var ready = id in v.yes or favour.total>=v.terms.support
		k.icon(b,"star" if ready else "Inspect",300,24,24)
	k.button(box,"Investigate "+s.dynasty.people[voter].name,17,508,341,45,inspect_person.bind(g,voter),"plum","Schemes",17)
	k.rule(box,19,570,337)
	k.ledger(box,22,582,331,"Exposure","%d / %d"%[v.exposure,v.terms.inquiry],k.RED)
	k.bar(box,22,622,331,float(v.exposure)/v.terms.inquiry,k.RED)
	k.prose(box,"At %d exposure an inquiry costs %d trust with each voter, even if you withdraw or win."%[v.terms.inquiry,v.terms.trust_loss],23,641,328,72,16,k.MUTED)

func lobbying(g,v):
	var k = g.hud
	var s = g.sim.s
	var box = k.panel(g.ui,531,454,506,429)
	var p = s.dynasty.people[voter]
	var total = V.support(g.sim,v,voter)
	k.likeness(box,s,voter,19,17,79,true)
	k.text(box,g.sim.dynasty.full(p),112,16,373,23,k.PALE,38,true)
	k.text(box,"Support %d / %d"%[total.total,v.terms.support],113,56,351,18,k.GOLD,32)
	var factors = []
	for key in total.parts: factors.append("%s %+d"%[key,total.parts[key]])
	k.prose(box,"   •   ".join(factors),23,103,460,56,16,k.MUTED)
	k.rule(box,22,166,462)
	var info = "One political action available this season."
	if s.politics.last_action==s.season: info = "Advance a season for your next action."
	elif voter in v.yes: info = "Vote pledged. Select another councillor."
	elif total.total<v.terms.support: info = "Short by %d. Improve relations or publish a report."%(v.terms.support-total.total)
	k.text(box,info,15,177,476,16,k.GOLD,32,false,true)
	var methods = ["Ask","Report","Bribe","Secret"]
	var names = ["Ask for support","Publish accounts","Buy this vote","Use secret"]
	var labels = ["Free   •   No exposure","%d coins   •   All gain %d support"%[v.terms.report_cost,v.terms.report_bonus],
		"%d coins   •   +%d exposure"%[v.terms.bribe_cost,v.terms.bribe_exposure],"Rivalry   •   +%d exposure"%v.terms.secret_exposure]
	for j in 4:
		var action = methods[j]
		var r = V.plan(g.sim,voter,action)
		var x = 17+239*(j%2)
		var y = 222+97*floori(j/2.0)
		var btn = k.button(box,names[j],x,y,233,50,lobby.bind(g,action),"gold" if j==0 else "plum" if j>=2 else "button","",17)
		gate(btn,r.error)
		k.text(box,labels[j],x-1,y+51,235,15,k.RED if j>=2 else k.MUTED,32,false,true)

