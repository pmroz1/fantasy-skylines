extends RefCounted

const Kin = preload("../dynasty/branches.gd")

static func grant(g,root):
	g.status = Kin.patronise(g.sim,root)
	g.refresh()

static func peace(g,id):
	g.status = g.sim.politics.pursue(g.sim,id,"Peace")
	g.refresh()

static func members(g,list,root,y):
	var k = g.hud
	var s = g.sim.s
	var d = s.dynasty
	k.rule(list,20,y,280)
	k.text(list,"Living relatives",21,y+9,277,19,k.GOLD,37,true)
	var count = 0
	for n in d.people.size():
		var p = d.people[n]
		if p.get("branch",-1)!=root or p.has("died"): continue
		var x = 16+(count%3)*96
		var top = y+51+floori(count/3.0)*116
		if top+112>580: break
		var b = k.button(list,"",x,top,95,111,g.family.open.bind(g,"Family tree",n))
		k.likeness(b,s,n,11,7,73,n==s.kin.branches[root].leader)
		k.text(b,p.name,4,80,87,15,k.PALE,25,true,true)
		b.tooltip_text = g.sim.dynasty.full(p)+"   •   Age %d"%g.sim.dynasty.age(s,p)
		count += 1

static func draw(g,a):
	var k = g.hud
	var s = g.sim.s
	var d = s.dynasty
	var roots = s.kin.branches.keys()
	var list = k.panel(g.ui,177,210,320,673)
	var box = k.panel(g.ui,508,510,539,373)
	var side = k.panel(g.ui,1058,210,368,673)
	k.text(list,"Cadet branches",15,13,290,24,k.GOLD,43,true,true)
	k.rule(list,18,65,283)
	if not roots:
		k.likeness(list,s,d.head,85,110,150,true)
		k.text(list,"House "+s.clan,16,273,288,23,k.GOLD,45,true,true)
		k.prose(list,"Your dynasty has one ruling line. When relatives set up their own households or siblings inherit separate lines, their branches appear here.",22,336,277,198,17,k.PALE)
		k.button(list,"Family tree",17,594,286,56,g.family.open.bind(g,"Family tree"),"gold","Clan")
		k.text(box,"A place in the family",21,15,495,23,k.GOLD,43,true)
		k.prose(box,"An adult relative can lead a branch of your house. Their children inherit membership and can become its next representative. The oldest living adult speaks for the line.",23,70,491,143,18,k.PALE)
		k.button(box,"House chronicle",20,224,498,55,g.family.open.bind(g,"Life"),"plum","feather")
		k.button(box,"Advance one year",20,290,498,55,g.advance_year,"gold","next")
		guide(g,side)
		return
	if a.person not in roots: a.person = roots[0]
	var root = a.person
	var page = floori(roots.find(root)/5.0)
	var pages = ceili(roots.size()/5.0)
	for j in mini(5,roots.size()-page*5):
		var id = roots[5*page+j]
		var faction = s.kin.branches[id]
		var power = Kin.profile(g.sim,id)
		var row = k.button(list,"",13,80+88*j,294,84,a.choose.bind(g,id),"plum" if root==id else "button")
		k.arms(row,faction.arms,4,4,75)
		k.text(row,d.people[id].name+" branch",84,9,203,19,k.PALE,32,true)
		k.text(row,power.status+"   •   %+d"%power.votes,84,42,197,16,k.RED if power.votes<0 else k.GREEN if power.votes else k.GOLD,30)
	if pages>1:
		k.button(list,"‹",16,525,55,43,a.choose.bind(g,roots[5*posmod(page-1,pages)]),"button","",23)
		k.text(list,"%d / %d"%[page+1,pages],78,525,162,17,k.PALE,43,false,true)
		k.button(list,"›",249,525,55,43,a.choose.bind(g,roots[5*posmod(page+1,pages)]),"button","",23)
	elif roots.size()<=3: members(g,list,root,103+88*roots.size())
	k.rule(list,19,583,281)
	k.ledger(list,21,602,276,"Council support","%+d"%Kin.votes(g.sim),k.GOLD)
	k.text(list,"Across all branches",21,633,278,15,k.MUTED,24)
	var h = s.kin.branches[root]
	var r = Kin.profile(g.sim,root)
	var title = d.people[root].name+" branch"
	k.text(box,title,19,12,322,25,k.GOLD,45,true)
	k.text(box,r.status,351,13,165,18,k.RED if r.votes<0 else k.GREEN if r.votes else k.GOLD,45,true,true)
	k.rule(box,20,66,499)
	if r.status in ["Dormant","Ruling line"]:
		var text = "This branch has no living adult to represent it." if r.id<0 else "This is the ruling branch. Its members have a direct voice at court."
		k.prose(box,text,24,80,487,124,18,k.PALE)
		k.button(box,"Follow the founder",19,293,502,55,g.family.open.bind(g,"Family tree",root),"gold","Clan")
		guide(g,side)
		return
	var cfg = g.rules.education.branches
	k.ledger(box,24,75,490,"Standing","%d / 100"%r.standing,k.GOLD)
	k.bar(box,24,115,490,r.standing*.01,k.RED if r.votes<0 else k.GREEN)
	var parts = []
	for key in r.parts: parts.append("%s %+d"%[key,r.parts[key]])
	k.prose(box,"   •   ".join(parts),24,131,492,56,16,k.PALE)
	var err = Kin.patron_error(g.sim,root)
	var site = g.Catalog.title(h.site)
	var msg = "Patronage of the "+site.to_lower()+" adds %d standing for this branch and its descendants."%cfg.patronage_support
	if err and not h.patron: msg = err+" Patronage adds %d standing."%cfg.patronage_support
	var rivalry = g.sim.politics.rival(g.sim,r.id)
	if rivalry: msg = "A personal rivalry keeps the feud alive. Restore 45 trust and 30 affection, then make peace."
	k.prose(box,msg,24,192,488,90,17,k.MUTED)
	if rivalry:
		var b = k.button(box,"Make peace with "+d.people[r.id].name,18,296,503,56,peace.bind(g,r.id),"gold","people",17)
		a.gate(b,g.sim.politics.reason(g.sim,r.id,"Peace"))
	else:
		var b = k.button(box,"Patron of the "+site if h.patron else "Grant patronage   •   %d coins"%cfg.patronage_cost,18,296,503,56,grant.bind(g,root),"button" if err else "gold","Hall",17)
		if err: b.tooltip_text = err
	var p = d.people[r.id]
	k.likeness(side,s,r.id,103,23,162,true)
	k.text(side,g.sim.dynasty.full(p),16,192,334,23,k.PALE,40,true,true)
	k.text(side,"Representative   •   Age %d"%g.sim.dynasty.age(s,p),16,235,336,16,k.GOLD,34,false,true)
	k.rule(side,20,282,328)
	k.ledger(side,22,295,322,"Living members",h.count)
	k.ledger(side,22,332,322,"Council support","%+d"%r.votes,k.GREEN if r.votes>=0 else k.RED)
	k.prose(side,"At %d standing the branch backs your motions. A rivalry or standing of %d or less turns it against you. An adviser from this branch adds 15 standing."%[cfg.ally_threshold,cfg.feud_threshold],23,376,322,135,17,k.MUTED)
	k.button(side,"Meet "+p.name,18,528,332,54,g.family.open.bind(g,"Relationships",r.id),"plum","people")
	k.button(side,"Follow the branch",18,593,332,54,g.family.open.bind(g,"Family tree",r.id),"button","Clan")

static func guide(g,side):
	var k = g.hud
	k.arms(side,g.sim.s.arms,107,39,154)
	k.text(side,"Branch loyalties",20,218,328,24,k.GOLD,42,true,true)
	k.rule(side,22,279,324)
	k.prose(side,"A branch can support your council motions or organise a feud. Build trust with its representative, appoint an educated relative as adviser, or offer patronage of a public building in Reedbank.",25,297,318,234,18,k.PALE)
	k.button(side,"Education",17,584,334,61,g.family.open.bind(g,"Education"),"plum","School")

