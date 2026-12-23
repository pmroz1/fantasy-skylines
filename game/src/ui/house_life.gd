extends RefCounted

const PER_PAGE = 5

static func select(g,index):
	g.family.event_page = floori(index/float(PER_PAGE))
	g.family.event_index = index
	g.refresh()

static func decide(g,key):
	g.status = g.sim.life.Succession.resolve(g.sim,key)
	g.person = g.sim.s.dynasty.head
	g.family.open(g,"Life")

static func draw(g):
	var k = g.hud
	var f = g.family
	var s = g.sim.s
	var logbook = s.life.events
	var box = k.panel(g.ui,177,210,387,674)
	k.text(box,"House chronicle",16,12,355,26,k.GOLD,43,true,true)
	k.rule(box,17,62,353)
	var pages = ceili(logbook.size()/float(PER_PAGE))
	var start = f.event_page*PER_PAGE
	for i in mini(PER_PAGE,logbook.size()-start):
		var idx = start+i
		var event = logbook[idx]
		var row = k.button(box,"",15,72+i*105,357,99,select.bind(g,idx),"plum" if idx==f.event_index else "button")
		k.likeness(row,s,event.ids[0],10,16,66,idx==f.event_index)
		var date = "Year %d   •   %s"%[1+floori(event.season/4.0),event.kind]
		k.text(row,date,88,9,258,17,k.GOLD,28,true)
		k.prose(row,event.text,88,36,255,54,16,k.PALE)
	k.button(box,"‹",16,610,61,45,select.bind(g,posmod(f.event_page-1,pages)*PER_PAGE),"button","",26)
	k.text(box,"%d of %d"%[f.event_page+1,pages],81,610,225,17,k.GOLD,45,false,true)
	k.button(box,"›",310,610,61,45,select.bind(g,((f.event_page+1)%pages)*PER_PAGE),"button","",26)
	event_panel(g,logbook[f.event_index])
	if s.life.claim: dispute(g)
	else: succession(g)

static func event_panel(g,event):
	var k = g.hud
	var s = g.sim.s
	var d = s.dynasty
	var box = k.panel(g.ui,578,540,466,344)
	var date = "%s, Year %d"%[k.SEASONS[event.season%4],1+floori(event.season/4.0)]
	k.text(box,event.kind,20,12,228,23,k.GOLD,42,true)
	k.text(box,date,242,14,205,17,k.MUTED,39,false,true)
	k.rule(box,19,59,428)
	k.prose(box,event.text,23,66,420,65,18,k.PALE)
	var w = 137
	for j in event.ids.size():
		var id = event.ids[j]
		var p = d.people[id]
		var left = 233.0-(event.ids.size()*w)*.5+j*w
		var btn = k.button(box,"",left+3,138,w-6,137,g.family.open.bind(g,"Family tree",id))
		k.likeness(btn,s,id,22,10,87)
		k.text(btn,p.name,4,99,w-14,17,k.GOLD,33,true,true)
		btn.tooltip_text = "Follow "+g.sim.dynasty.full(p)+" in the family tree"
	var names = g.sim.life.friend_names(g.sim,event.ids[0])
	var tip = "Select a portrait to follow this branch."
	if event.kind=="Friendship": tip = "A friend’s pledged vote adds 8 council support."
	elif names: tip = "Friends of "+d.people[event.ids[0]].name+"   •   "+names
	k.text(box,tip,13,284,440,16,k.MUTED,40,false,true)

static func succession(g):
	var k = g.hud
	var s = g.sim.s
	var d = s.dynasty
	var head = d.people[d.head]
	var box = k.panel(g.ui,1058,428,368,456)
	var regency = s.life.regency>=0
	k.text(box,"Regency" if regency else "Line of succession",13,10,342,23,k.GOLD,45,true,true)
	k.rule(box,19,63,330)
	k.likeness(box,s,d.head,18,77,82,true)
	k.text(box,g.sim.dynasty.full(head),113,81,238,20,k.PALE,34,true)
	var line = "Age %d   •   "%g.sim.dynasty.age(s,head)
	line += "Frail" if head.get("frail",false) else "Regent" if regency else "Ruling"
	k.text(box,line,113,119,237,17,k.RED if head.get("frail",false) else k.GOLD)
	var heir = d.people[d.heir].name if d.heir>=0 else "Unsettled"
	k.ledger(box,21,172,327,"Named heir",heir,k.GOLD)
	var note = "Without a named heir, the eldest living child inherits. A minor rules through a regent."
	if regency: note = heir+" will take office at age 18. Both towns remain under your control."
	elif d.heir>=0: note = "Another adult child may contest the inheritance when the ruler dies."
	if s.life.match:
		var pair = s.life.match
		note = "%s and %s plan to marry in %d seasons."%[d.people[pair.a].name,d.people[pair.b].name,pair.due-s.season]
	k.prose(box,note,22,210,324,74,16,k.PALE)
	k.button(box,"Review family tree",18,298,332,50,g.family.open.bind(g,"Family tree"),"button","Clan")
	var btn = k.button(box,"Advance one year",18,358,332,54,g.advance_year,"gold","next")
	btn.tooltip_text = "Run up to four seasons, including harvests and transport. Stops for deadlines and succession."
	k.text(box,"Stops for pending decisions",17,416,334,14,k.MUTED,24,false,true)

static func dispute(g):
	var k = g.hud
	var s = g.sim.s
	var d = s.dynasty
	var claim = s.life.claim
	var other = d.people[claim.id]
	var box = k.panel(g.ui,1058,210,368,674)
	k.text(box,"A disputed title",13,12,342,25,k.GOLD,46,true,true)
	k.rule(box,20,68,328)
	for j in 2:
		var id = [d.head,claim.id][j]
		k.likeness(box,s,id,34+168*j,89,132,true)
		k.text(box,d.people[id].name,16+168*j,226,168,19,k.PALE,34,true,true)
	k.prose(box,other.name+" disputes the title. All voters lose 10 support until you decide. If you wait, the title stands.",21,273,326,80,17,k.PALE)
	k.text(box,"%d seasons left   •   %d coins"%[claim.due-s.season,s.towns[0].coins],15,357,338,18,k.GOLD,38,true,true)
	var choices = ["Settle","Uphold","Yield"]
	var labels = ["Pay %d coins"%claim.cost,"Uphold the title","Yield to "+other.name]
	var details = ["Pay from Reedbank. Gain 10 trust.","Keep office. The claimant becomes a rival.","Hand over both towns now."]
	for i in 3:
		var y = 410+82*i
		var btn = k.button(box,labels[i],17,y,334,48,decide.bind(g,choices[i]),["gold","plum","button"][i],"",18)
		if i==0 and s.towns[0].coins<claim.cost:
			btn.disabled = true
			btn.modulate.a = .5
		k.text(box,details[i],10,y+47,348,15,k.MUTED,29,false,true)

