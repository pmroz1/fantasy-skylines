extends RefCounted

const P = preload("../dynasty/intrigue.gd")

static func action(g,id,key):
	g.status = P.pursue(g.sim,id,key)
	g.refresh()

static func respond(g,key):
	g.status = P.respond(g.sim,key)
	g.refresh()

static func draw(g,view):
	var k = g.hud
	var s = g.sim.s
	if not P.available(g.sim,view.focus): view.focus = s.dynasty.slots[1]
	var box = k.panel(g.ui,177,210,340,673)
	k.text(box,"Ambitions & secrets",12,11,316,23,k.GOLD,37,true,true)
	k.rule(box,19,57,302)
	var row = 0
	for id in s.dynasty.slots.slice(1):
		if not P.available(g.sim,id): continue
		var label = "Secret "+P.secret(g.sim,id).to_lower()
		if P.rival(g.sim,id): label = "Rival   •   "+label
		elif P.goals(g.sim,id).met: label = "Fulfilled   •   "+label
		if s.politics.petition.get("id")==id: label = "Claim pending   •   "+("Rival" if P.rival(g.sim,id) else "Petition")
		g.family.list_row(g,box,id,66+78*row,308,id==view.focus,label,view.inspect_person.bind(g,id))
		row += 1
	k.button(box,"Council records",16,614,308,43,view.show_log.bind(g,0),"button","feather",17)
	dossier(g,view,view.focus)
	petitions(g,view)

static func dossier(g,view,id):
	var k = g.hud
	var s = g.sim.s
	var p = s.dynasty.people[id]
	var b = g.sim.dynasty.bond(s,id)
	var profile = g.rules.intrigue.profiles[g.sim.dynasty.seat(s.dynasty,id)]
	var goal = P.goals(g.sim,id)
	var box = k.panel(g.ui,531,433,506,450)
	k.likeness(box,s,id,20,19,112,true)
	k.text(box,g.sim.dynasty.full(p),147,14,338,24,k.PALE,41,true)
	k.text(box,"Trust %d   •   Affection %d"%[b.trust,b.affection],148,52,339,16,k.MUTED)
	k.text(box,"Ambition fulfilled" if goal.met else "Personal ambition",148,82,343,15,k.GREEN if goal.met else k.GOLD,25)
	k.text(box,goal.title,148,106,340,18,k.PALE,30,true)
	k.rule(box,22,148,462)
	var knowledge = P.secret(g.sim,id)
	var label = {"Hidden":"A rumour","Known":"Confidential","Spent":"Secret used","Protected":"Confidence kept"}[knowledge]
	k.text(box,label,24,155,455,21,k.GOLD,36,true)
	k.prose(box,profile.clue if knowledge=="Hidden" else profile.secret,24,192,457,66,17,k.PALE)
	var key = "Investigate" if knowledge=="Hidden" else "Protect"
	var title = "Investigate" if knowledge=="Hidden" else "Keep confidence"
	var hint = "Learn a secret to secure a vote or win a friend." if knowledge=="Hidden" else "Keep it for +15 trust and +12 affection, or use it to force a vote."
	if knowledge in ["Protected","Spent"]:
		hint = "This secret has already been resolved."
		title = "Resolved"
	var error = P.reason(g.sim,id,key)
	if error and knowledge in ["Hidden","Known"]: hint = error
	k.prose(box,hint,24,263,459,49,16,k.MUTED)
	view.gate(k.button(box,title,19,322,231,51,action.bind(g,id,key),"gold","feather",17),error)
	k.button(box,"Relationships",256,322,231,51,view.relationship.bind(g,id),"button","people",17)
	if P.rival(g.sim,id):
		var reason = P.reason(g.sim,id,"Peace")
		var btn = k.button(box,"Make peace",19,385,165,44,action.bind(g,id,"Peace"),"plum","",17)
		view.gate(btn,reason)
		k.prose(box,reason if reason else "End your rivalry and any challenge.",197,379,290,58,15,k.RED)
	else:
		k.text(box,"One political action per season, shared with votes.",15,386,476,16,k.GOLD,40,false,true)

static func petitions(g,view):
	var k = g.hud
	var s = g.sim.s
	var a = s.politics.petition
	var id = a.id if a else view.focus
	var p = s.dynasty.people[id]
	var box = k.panel(g.ui,1051,150,375,733)
	var heading = "Petitions"
	if a: heading = "Contested office" if a.challenge else "Petition for office"
	k.text(box,heading,15,12,345,24,k.GOLD,44,true,true)
	k.rule(box,20,63,335)
	k.likeness(box,s,id,116,82,143,true)
	k.text(box,g.sim.dynasty.full(p),14,227,347,22,k.PALE,39,true,true)
	var goal = P.goals(g.sim,id)
	k.prose(box,"“"+goal.voice+"”",24,269,326,98,17,k.GOLD)
	k.rule(box,20,382,335)
	if not a:
		k.text(box,"No outstanding claims",14,400,347,21,k.PALE,38,true,true)
		k.prose(box,"Officers can petition for a town they want to govern. Refusing can turn a courtier into a rival.",24,452,326,102,17)
		k.prose(box,"A rival may contest a seat. Settle the dispute or gather support before the deadline to keep your governor.",24,566,326,132,17)
		return
	var town = g.NAMES[a.seat]
	var name = k.governor(g,a.seat)
	var left = a.due-s.season
	k.text(box,"%s   •   %d season%s left"%[town,left,"s" if left!=1 else ""],10,389,355,20,k.RED if a.challenge else k.GOLD,45,true,true)
	var deadline = "If you wait, the petition lapses. Refusal starts a rivalry."
	if a.challenge: deadline = "If you wait, "+p.name+" takes over from "+name+". Oppose with another officer at 40 trust."
	if s.towns[1-a.seat].governor==g.sim.dynasty.ROLES[g.sim.dynasty.seat(s.dynasty,id)]:
		deadline += " Taking office vacates "+g.NAMES[1-a.seat]+"."
	k.prose(box,deadline,22,433,331,84,16,k.PALE)
	var fee = g.rules.intrigue.council.settlement
	var options = ["Appoint","Settle","Oppose" if a.challenge else "Decline"]
	var titles = ["Appoint "+p.name,"Settle   •   %d coins"%fee,"Oppose claim" if a.challenge else "Refuse petition"]
	var tips = ["Appoint "+p.name+" in "+town+". Any prior office is vacated.",
		"Pay from "+town+" to make peace and retain the current governor. +5 trust and affection.",
		"The claimant loses 5 trust and affection." if a.challenge else "Lose 12 trust and 8 affection. This courtier becomes a rival."]
	for j in 3:
		var btn = k.button(box,titles[j],18,523+j*61,339,54,respond.bind(g,options[j]),["gold","button","plum"][j],"",18)
		btn.tooltip_text = tips[j]
		view.gate(btn,P.response_error(g.sim,options[j]))

