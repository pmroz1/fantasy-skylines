extends RefCounted

const ACTIONS = {"Visit":"Walk the city","Gift":"Send a gift","Court":"Courtship","Challenge":"Public rebuke"}

static func meet(g,action):
	g.status = g.sim.dynasty.meet(g.sim,g.family.focus,action)
	g.refresh()

static func peace(g,id):
	g.status = g.sim.politics.pursue(g.sim,id,"Peace")
	g.refresh()

static func draw(g):
	var k = g.hud
	var f = g.family
	var s = g.sim.s
	var d = s.dynasty
	var lin = g.sim.dynasty
	var id = f.focus
	var p = d.people[id]
	var b = lin.bond(s,id)
	var list = k.panel(g.ui,177,210,354,673)
	k.text(list,"Relationships",16,11,322,25,k.GOLD,43,true,true)
	k.rule(list,18,59,318)
	var ids = []
	for n in d.people.size():
		if n!=d.head: ids.append(n)
	var offset = floori(ids.find(id)/7.0)*7
	for i in mini(7,ids.size()-offset):
		var other = ids[offset+i]
		f.list_row(g,list,other,69+i*78,322,other==id,lin.role(s,other),f.open.bind(g,"Relationships",other))
	var pages = ceili(ids.size()/7.0)
	k.button(list,"‹",16,619,56,40,f.open.bind(g,"Relationships",ids[posmod(offset-7,pages*7)]),"button","",24)
	k.text(list,"%d / %d"%[offset/7+1,pages],78,619,197,17,k.GOLD,40,false,true)
	k.button(list,"›",282,619,56,40,f.open.bind(g,"Relationships",ids[(offset+7)%(pages*7)]),"button","",24)

	var box = k.panel(g.ui,545,210,509,673)
	k.text(box,lin.full(p),17,12,475,29,k.PALE,47,true,true)
	k.rule(box,24,65,461)
	k.likeness(box,s,id,22,82,190,true)
	k.text(box,lin.role(s,id),225,84,264,20,k.GOLD,34,true)
	k.text(box,"Age %d    •    %s"%[lin.age(s,p),p.pronouns],226,120,255,16,k.MUTED)
	for n in 2:
		var score = [b.trust,b.affection][n]
		var y = 161+n*56
		k.ledger(box,226,y,254,["Trust","Affection"][n],"%d / 100"%score,k.PALE)
		k.bar(box,226,y+35,254,score*.01,k.GREEN if n==0 else "ec998a")
	f.trait_row(g,box,p,22,286,464)
	var link = "Getting acquainted"
	if b.trust>=60 and b.affection>=60: link = "Close friends"
	elif b.trust<15 or b.affection<10: link = "Estranged"
	elif b.trust>=55: link = "Trusted ally"
	elif b.affection>=50: link = "Fond of you"
	if p.spouse==d.head: link = "Married"
	if g.sim.politics.rival(g.sim,id): link = "Rivals"
	if p.has("died"): link = "In memory"
	k.text(box,link+"   •   "+d.people[d.head].name+" & "+p.name,20,337,469,20,k.GOLD,40,true,true)
	k.rule(box,24,383,461)
	k.text(box,"Shared memories",23,396,262,23,k.PALE,36,true)
	if g.sim.politics.available(g.sim,id):
		k.button(box,"Court affairs",304,393,182,40,g.intrigue.inspect_person.bind(g,id),"button","Schemes",16)
	elif lin.alive(d,id) and g.sim.politics.rival(g.sim,id):
		var error = g.sim.politics.reason(g.sim,id,"Peace")
		var btn = k.button(box,"Make peace",304,393,182,40,peace.bind(g,id),"plum","people",16)
		btn.tooltip_text = error if error else "Reconcile with this family member."
	if b.events.is_empty() and not p.has("died"):
		k.prose(box,"Your first meeting will be recorded here. Shared traits help visits and courtship.",25,447,451,87)
	var notes = b.events
	if p.has("died"):
		notes = []
		for event in s.life.events:
			if id in event.ids: notes.append("Year %d   %s"%[1+floori(event.season/4.0),event.text])
			if notes.size()==4: break
	for j in mini(notes.size(),4):
		k.prose(box,notes[j],25,436+53*j,459,52,16,k.GOLD if j==0 else k.MUTED)

	var side = k.panel(g.ui,1067,210,359,673)
	if p.has("died"):
		k.text(side,"In remembrance",15,19,329,24,k.GOLD,44,true,true)
		k.rule(side,20,74,319)
		k.likeness(side,s,id,78,100,203)
		k.text(side,"Died aged %d   •   Year %d"%[lin.age(s,p),1+floori(p.died/4.0)],15,321,329,19,k.PALE,44,true,true)
		k.button(side,"House chronicle",19,534,320,49,f.open.bind(g,"Life"),"plum","feather")
		k.button(side,"See family tree",19,603,320,49,f.open.bind(g,"Family tree",id),"gold","Clan")
		return
	k.text(side,"Spend time together",12,12,335,23,k.GOLD,42,true,true)
	k.rule(side,20,62,319)
	k.text(side,"Reedbank    •    %d coins"%s.towns[0].coins,19,71,321,17,k.PALE,34,false,true)
	var actions = ACTIONS.keys()
	if not lin.accords.available(s,id) and d.people[d.head].spouse!=id: actions.erase("Court")
	for n in actions.size():
		var key = actions[n]
		var m = lin.meeting(s,id,key)
		var y = 115+100*n
		var title = ACTIONS[key]+("   ·   %d coins"%m.cost if m.cost else "")
		if key=="Challenge" and g.sim.politics.available(g.sim,id): title = "Rebuke  ·  Start rivalry"
		var btn = k.button(side,title,19,y,320,49,meet.bind(g,key),"button" if m.reason else "plum","",18)
		btn.disabled = not m.reason.is_empty()
		btn.modulate.a = .58 if m.reason else 1.0
		var fx = "Trust %+d    •    Affection %+d"%[m.trust,m.affection]
		k.text(side,m.reason if m.reason else fx,14,y+50,330,16,k.MUTED if m.reason else k.GOLD,34,false,true)
	k.rule(side,20,519,319)
	var request = lin.request(s,id)
	var text = "One meeting per person each season. Trust and affection both count in marriage talks."
	if p.spouse==d.head:
		text = "Reach 60 trust and 60 affection to earn 2 extra coins per season during this reign."
	if request and not b.get("project",false):
		text = "Build a "+g.Catalog.title(request)+" in Reedbank for 12 trust and 8 affection. One meeting per season."
	var friends = g.sim.life.friend_names(g.sim,id)
	if friends:
		k.text(side,"Friends   •   "+friends,20,524,319,15,k.GOLD,24)
		k.prose(side,text,22,549,313,48,15)
	else: k.prose(side,text,22,525,313,72,16)
	if lin.accords.available(s,id) or p.spouse==d.head:
		k.button(side,"Marriage terms",19,603,320,49,f.open.bind(g,"Marriage",id),"gold","feather")
	elif id!=2 and (id!=3 or s.adopted):
		k.button(side,"See family tree",19,603,320,49,f.open.bind(g,"Family tree",id),"gold","Clan")
	else:
		k.button(side,"View at court",19,603,320,49,g.open_person.bind(id),"gold","House")
