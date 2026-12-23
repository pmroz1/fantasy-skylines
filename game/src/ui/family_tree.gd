extends RefCounted

# A moving three-generation window keeps every branch legible. Parents
# and children are followed by person ID, even after a change of ruler.
static func draw(g):
	var k = g.hud
	var f = g.family
	var lin = g.sim.dynasty
	var s = g.sim.s
	var d = s.dynasty
	var id = f.focus
	var p = d.people[id]
	var panel = k.panel(g.ui,177,210,867,673)
	k.arms(panel,s.arms,18,6,66)
	k.text(panel,"House "+s.clan,96,10,470,27,k.PALE,51,true)
	if p.has("branch"):
		k.button(panel,d.people[p.branch].name+" branch",407,15,228,43,f.open.bind(g,"Branches",p.branch),"plum","oak",16)
	k.button(panel,"Reigning family",641,15,206,43,f.open.bind(g,"Family tree",d.head),"button","Clan",17)
	k.rule(panel,18,72,830)
	var siblings = []
	for parent in p.parents:
		for sib in lin.children(d,parent):
			if sib!=id and sib not in siblings: siblings.append(sib)
	var branch = siblings+[id]
	if p.spouse>=0: branch.append(p.spouse)
	var x = center(branch,branch.find(id))
	var lines = k.deco(panel,0,0,867,673)
	var joins = []
	if p.parents:
		if p.parents.size()==2: joins.append([Vector2(333,157),Vector2(533,157)])
		for j in p.parents.size():
			node(g,panel,p.parents[j],center(p.parents,j),88)
		for j in siblings.size()+1:
			var parents = d.people[branch[j]].parents
			var anchor = 433
			if p.parents.size()==2 and parents.size()==1:
				anchor = center(p.parents,p.parents.find(parents[0]))
			connect_branch(joins,anchor,157,center(branch,j),271)
	else:
		k.text(panel,"Earliest recorded ancestor",22,121,823,19,k.MUTED,61,true,true)
	for j in branch.size(): node(g,panel,branch[j],center(branch,j),271)
	if p.spouse>=0: joins.append([Vector2(x,340),Vector2(x+200,340)])
	var descendants = lin.children(d,id)
	for j in descendants.size():
		var child = descendants[j]
		var cx = center(descendants,j)
		var both = p.spouse in d.people[child].parents
		connect_branch(joins,x+100 if both else x,340,cx,458)
		node(g,panel,child,cx,458)
	if not descendants:
		k.text(panel,"No children recorded",26,480,815,20,k.MUTED,50,true,true)
		if id==d.head:
			k.button(panel,"Household & marriage",294,536,278,47,f.open.bind(g,"Marriage"),"plum","people",17)
	lines.draw.connect(func():
		for points in joins: lines.draw_polyline(PackedVector2Array(points),k.EDGE,2.0,true))
	k.rule(panel,23,609,821)
	k.text(panel,"Select a portrait to follow that branch of the family.",20,616,827,17,k.GOLD,40,false,true)
	details(g,id)

static func center(row,j):
	return 433+200*j-100*(row.size()-1)

static func connect_branch(joins,start,top,finish,bottom):
	var y = bottom-23
	joins.append([Vector2(start,top),Vector2(start,y),Vector2(finish,y),Vector2(finish,bottom)])

static func node(g,panel,id,x,y):
	var k = g.hud
	var s = g.sim.s
	var p = s.dynasty.people[id]
	var selected = id==g.family.focus
	var card = k.button(panel,"",x-81,y,162,140,g.family.open.bind(g,"Family tree",id),"plum" if selected else "button")
	k.likeness(card,s,id,43,7,76,selected)
	k.text(card,p.name,5,84,152,18,k.PALE,26,true,true)
	var line = g.sim.dynasty.role(s,id)
	if id==1: line = "Guild leader"
	if id==0 and id!=s.dynasty.head: line = "Founder"
	if p.has("died"): line = "Died aged %d"%g.sim.dynasty.age(s,p)
	k.text(card,line,5,108,152,14,k.GOLD,25,false,true)
	card.tooltip_text = g.sim.dynasty.full(p)+"   •   Age "+str(g.sim.dynasty.age(s,p))

static func nominate(g,id):
	g.status = g.sim.dynasty.nominate(g.sim,id)
	g.refresh()

static func handover(g):
	g.status = g.sim.dynasty.retire(g.sim)
	g.person = g.sim.s.dynasty.head
	g.family.open(g,"Family tree")

static func details(g,id):
	var k = g.hud
	var s = g.sim.s
	var d = s.dynasty
	var lin = g.sim.dynasty
	var p = d.people[id]
	var box = k.panel(g.ui,1058,210,368,673)
	k.likeness(box,s,id,114,20,140,true)
	k.text(box,lin.full(p),14,166,340,23,k.PALE,35,true,true)
	var details = "%s    •    Age %d"%[lin.role(s,id),lin.age(s,p)]
	if p.has("died"): details = "Died in Year %d    •    Age %d"%[1+floori(p.died/4.0),lin.age(s,p)]
	k.text(box,details,14,200,340,16,k.GOLD,29,false,true)
	g.family.trait_row(g,box,p,17,238,334)
	var partner = d.people[p.spouse].name if p.spouse>=0 else "None"
	k.ledger(box,22,288,324,"Spouse",partner)
	k.ledger(box,22,321,324,"Children",lin.children(d,id).size())
	if p.has("study") and lin.alive(d,id):
		var other = id!=d.head
		k.button(box,"Bond" if other else "Household",18,363,146,45,g.family.open.bind(g,"Relationships" if other else "Marriage",id if other else -1),"button","people",15)
		k.button(box,"Education",167,363,183,45,g.family.open.bind(g,"Education",id),"plum","School",17)
	elif id!=d.head:
		k.button(box,"View relationship",18,363,332,45,g.family.open.bind(g,"Relationships",id),"button","people")
	else:
		k.button(box,"Marriage & household",18,363,332,45,g.family.open.bind(g,"Marriage"),"button","feather")
	k.rule(box,19,424,330)
	k.text(box,"Succession",20,433,328,23,k.GOLD,35,true,true)
	var heir = d.people[d.heir].name if d.heir>=0 else "Unsettled"
	k.ledger(box,22,474,324,"Named heir",heir,k.GOLD)
	if s.life.claim or s.life.regency>=0:
		k.button(box,"Review succession",18,536,332,58,g.family.open.bind(g,"Life"),"gold","Clan")
	elif d.head in p.parents and id!=d.heir and lin.alive(d,id):
		k.button(box,"Name "+p.name+" heir",18,516,332,50,nominate.bind(g,id),"gold","Clan")
		k.prose(box,"A displaced heir loses 10 trust and 15 affection.",22,576,324,67,16)
	elif d.heir<0:
		var advice = "Select a living child of the ruler to name an heir. Otherwise the eldest living child inherits."
		if not lin.children(d,d.head): advice = "Welcome a child after marriage. If you have no children, the council chooses a successor."
		k.prose(box,advice,22,512,323,83,16)
		if not s.adopted and d.head==0 and lin.alive(d,3):
			k.button(box,"Meet "+d.people[3].name,18,602,332,46,g.open_person.bind(3),"plum","people")
	else:
		var reason = lin.retire_reason(s)
		k.prose(box,reason if reason else "Your heir inherits both towns and every signed charter.",22,516,322,76,17)
		var btn = k.button(box,"Retire in favour of "+heir,18,598,332,50,handover.bind(g),"button" if reason else "gold","Clan",17)
		btn.disabled = not reason.is_empty()
		if reason: btn.modulate.a = .56
