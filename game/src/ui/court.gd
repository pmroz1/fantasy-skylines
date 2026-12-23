extends RefCounted

const ABILITIES = ["Earn 4 extra coins per season.","Build wells for dry homes when the budget allows.","Earn 2 extra coins per season."]

static func draw(g):
	var k = g.hud
	var s = g.sim.s
	var d = s.dynasty
	var lin = g.sim.dynasty
	if g.family.tab=="Education":
		k.background(g.ui,"library")
	else: k.background(g.ui,"gathering" if g.family.tab in ["Life","Branches"] else "court")
	k.button(g.ui,"Governors",10,443,152,48,g.open_governors.bind(g.town),"plum","Build",16)
	var pending = 0
	for id in g.sim.school.pupils(g.sim): pending += g.sim.school.pending(g.sim,id).size()
	var school = k.button(g.ui,"Education",10,496,152,48,g.family.open.bind(g,"Education"),"gold" if g.family.tab=="Education" else "plum" if pending else "button","School",16)
	if pending:
		var badge = k.deco(school,133,-5,25,25)
		badge.draw.connect(func():
			badge.draw_circle(Vector2(12,12),11,Color("912f32"),true,-1,true)
			badge.draw_circle(Vector2(12,12),11,k.EDGE,false,1.3,true))
		k.text(badge,str(pending),0,0,24,14,k.PALE,23,true,true)
		school.tooltip_text = "Childhood decisions waiting   •   %d"%pending
	k.button(g.ui,"Branches",10,549,152,48,g.family.open.bind(g,"Branches"),"gold" if g.family.tab=="Branches" else "button","oak",16)
	g.family.draw(g)
	if g.family.tab!="Court": return
	var head = d.head
	var roster = lin.council(d)
	var box = k.panel(g.ui,177,210,356,65+roster.size()*72)
	k.text(box,"Dynasty & court",19,9,320,24,k.GOLD,40,true,true)
	k.rule(box,20,50,317)
	for j in roster.size():
		var i = roster[j]
		var item = k.button(box,"",17,56+72*j,322,69,g.open_person.bind(i),"plum" if i==g.person else "button")
		k.likeness(item,s,i,8,6,57,i==g.person)
		k.text(item,lin.full(d.people[i]),77,5,230,20,k.PALE,31,true)
		k.text(item,lin.role(s,i),77,34,235,16,k.GOLD,28)
	var detail = k.panel(g.ui,177,575,871,308)
	var p = g.person
	var lead = p==head
	var post = lin.seat(d,p)
	var id = "" if lead else lin.ROLES[post]
	var who = d.people[p]
	k.likeness(detail,s,p,21,29,212,true)
	k.text(detail,lin.role(s,p),17,249,220,16,k.GOLD,39,false,true)
	k.text(detail,lin.full(who),260,10,570,27,k.PALE,39,true)
	k.text(detail,"Age %d    •    %s    •    %s"%[lin.age(s,who),who.pronouns,"   /   ".join(who.traits)],260,45,573,16,k.MUTED,25)
	k.rule(detail,260,76,584)
	if lead:
		k.text(detail,s.past+"   •   House "+s.clan,260,81,569,21,k.GOLD,36,true)
		var pledge = "Our house promised to turn the river valley into a royal capital." if s.towns[0].has("settlement") else "Our house promised to feed the people of Reedbank. We still have a promise to keep."
		k.prose(detail,"The founding pledge was kept." if s.has("kept") else pledge,260,120,565,59,17,k.PALE)
		if who.has("goal"):
			k.text(detail,who.goal+"   •   "+("Fulfilled" if who.achieved else g.rules.dynasty.GOALS[who.goal]),260,181,570,17,k.GREEN)
		elif who.has("study") and who.study.degree:
			var degree = who.study.degree
			k.text(detail,degree.field+"   •   "+g.sim.school.benefit(g.sim,degree.field,degree.rank),260,181,570,16,k.GREEN)
		else:
			k.text(detail,"%d inherited charters"%d.pacts.size(),260,181,566,17,k.GREEN)
		k.button(detail,"Return to "+g.NAMES[g.town],260,227,280,54,g.change_page.bind("Build"),"gold","Build")
		k.button(detail,"House records",552,227,287,54,g.atlas.records.bind(g),"button","feather")
	else:
		var wish = g.rules.people[id].wish
		if id=="ward" and p==3:
			if d.heir==3: wish = "Let me carry our house forward. You may retire after four seasons in office."
			elif s.adopted: wish = "I hoped to lead our house. There is still a place for me on the council."
			elif d.head!=0: wish = "Your predecessor gave me a home. I would like to serve on the council."
		if id=="ward" and p!=3: wish = "My ledgers are in order. Let me look after one of our towns."
		if id=="sister" and (s.retired or p!=1): wish = "Earn the guild’s trust and I’ll finance your crossing."
		k.text(detail,"Trust   %d"%s.trust[id],260,83,140,19,k.GOLD)
		k.bar(detail,380,95,225,s.trust[id]/100.0,k.GREEN)
		k.prose(detail,"“"+wish+"”",260,121,577,67,19,k.PALE)
		k.text(detail,ABILITIES[post-1],260,185,579,16,k.MUTED)
		var gov = s.towns[g.town].governor==id
		var btn = k.button(detail,("Manage " if gov else "Delegate ")+g.NAMES[g.town],260,227,284,54,g.open_governors.bind(g.town) if gov else g.act.bind(id),"plum" if gov else "button","Build")
		var orders = s.towns[g.town].orders
		btn.tooltip_text = "Review spending and projects." if gov else "%s mode   •   %d coins per season   •   %d in reserve"%[orders.mode,orders.ceiling,orders.reserve]
		if id=="sister":
			k.button(detail,"Sponsor bridge",559,227,280,54,g.act.bind("sponsor"),"gold","Bridge")
		elif id=="ward" and p==3:
			if not s.adopted and d.head!=0:
				k.button(detail,"Relationships",559,227,280,54,g.family.open.bind(g,"Relationships",p),"gold","people")
			elif s.adopted and d.heir!=3:
				k.button(detail,"Review succession",559,227,280,54,g.family.open.bind(g,"Family tree",3),"gold","Clan")
			else:
				k.button(detail,"Retire" if s.adopted else "Adopt as heir",559,227,280,54,g.act.bind("retire" if s.adopted else "adopt"),"gold","Clan")
		else:
			k.button(detail,"Relationships",559,227,280,54,g.family.open.bind(g,"Relationships",p),"gold","people")
	var right = k.panel(g.ui,1062,210,364,267)
	k.text(right,"Council seats",19,7,326,22,k.GOLD,39,true,true)
	k.rule(right,20,51,321)
	for i in 2:
		var button = k.button(right,"",18,60+i*99,328,94,g.visit.bind(i))
		var governor = s.towns[i].governor
		k.likeness(button,s,head if not governor else lin.officer(d,governor),13,12,70)
		k.text(button,g.NAMES[i],98,14,216,21,k.PALE,34,true)
		k.text(button,k.governor(g,i),98,48,209,17,k.GOLD)
	var pact = k.panel(g.ui,1062,493,364,390)
	k.icon(pact,"Bridge",24,23,33)
	k.text(pact,"River charter",70,16,260,25,k.GOLD,47,true)
	k.rule(pact,19,74,326)
	var b = g.rules.balance
	var contracts = s.towns[0].charters.values()
	var term = "No active tolls"
	if s.pledged: term = "Place your bridge in Reedbank"
	if contracts: term = "%d seasons remaining"%(contracts[0]-s.season)
	k.text(pact,term,22,87,321,19,k.PALE)
	k.prose(pact,"%s offers to fund a bridge in Reedbank for %d coins per season over %d seasons. Requires 30 trust."%[d.people[d.slots[1]].name,b.toll,b.term],22,123,319,105)
	k.rule(pact,19,241,326)
	k.prose(pact,"A two-season audit can face a veto. Open Schemes to buy back the tolls by vote.",22,248,316,68,16)
	k.button(pact,"Audit in progress" if s.votes else "Challenge tolls",20,321,324,49,g.act.bind("scheme"),"plum","feather")
