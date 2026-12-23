extends RefCounted

static func draw(g):
	var k = g.hud
	var s = g.sim.s
	var d = s.dynasty
	var f = g.family
	var lin = g.sim.dynasty
	var head = d.people[d.head]
	if head.spouse>=0:
		household(g)
		return
	var list = k.panel(g.ui,177,210,345,457)
	k.text(list,"Marriage prospects",11,12,323,24,k.GOLD,43,true,true)
	k.rule(list,17,59,311)
	var prospects = lin.envoys(d)
	if not lin.accords.available(s,f.candidate):
		f.candidate = -1
		f.offer = lin.accords.draft()
		for candidate in prospects:
			if lin.accords.available(s,candidate):
				f.candidate = candidate
				break
	for j in prospects.size():
		var id = prospects[j]
		var p = d.people[id]
		var detail = "%d   •   %s"%[lin.age(s,p)," / ".join(p.traits)]
		if p.spouse>=0: detail = "Married to "+d.people[p.spouse].name
		var b = f.list_row(g,list,id,69+79*j,313,id==f.candidate,detail,f.open.bind(g,"Marriage",id))
		b.tooltip_text = "Age %d   •   %s   •   %s"%[lin.age(s,p),p.pronouns,", ".join(p.traits)]
		if p.spouse>=0 or (d.counter and d.counter.id!=id):
			b.disabled = true
			b.modulate.a = .5
	if f.candidate<0:
		k.text(list,"No available prospects",12,394,321,17,k.GOLD,43,false,true)
		return
	k.button(list,"Build relationship",16,391,313,49,f.open.bind(g,"Relationships",f.candidate),"button","people")
	var partner = d.people[f.candidate]
	var house = g.rules.dynasty.houses[partner.envoy]
	var offer = d.counter.offer if d.counter else f.offer
	var result = lin.accords.evaluate(g.sim,f.candidate,offer)
	var charter = k.panel(g.ui,177,678,345,205)
	k.text(charter,house.charter,18,14,309,23,k.PALE,40,true,true)
	k.rule(charter,19,62,307)
	k.text(charter,"+%d coins per season"%result.income,22,72,301,23,k.GREEN,39,true,true)
	k.prose(charter,"Paid to "+g.NAMES[offer.seat]+". The charter remains in your family after succession.",23,112,298,72,16)
	var pair = k.panel(g.ui,535,210,511,309)
	k.likeness(pair,s,d.head,18,18,145,true)
	k.likeness(pair,s,f.candidate,348,18,145,true)
	k.arms(pair,s.arms,161,34,93)
	k.arms(pair,house,255,34,93)
	k.text(pair,"Marriage pact",154,122,203,21,k.GOLD,36,true,true)
	k.text(pair,lin.full(head),11,168,240,20,k.PALE,34,true,true)
	k.text(pair,lin.full(partner),257,168,243,20,k.PALE,34,true,true)
	k.rule(pair,20,211,471)
	k.prose(pair,"“"+house.wish+"”",23,220,465,73,18,k.GOLD)
	terms(g,offer,result)
	verdict(g,offer,result,house)

static func adjust(g,key,delta):
	var offer = g.family.offer
	if key=="steps": offer.steps = clampi(offer.steps+delta,0,g.rules.dynasty.terms.max_steps)
	elif key=="seat": offer.seat = 1-offer.seat
	else: offer.share = not offer.share
	g.refresh()

static func terms(g,offer,r):
	var k = g.hud
	var s = g.sim.s
	var cfg = g.rules.dynasty.terms
	var fixed = not s.dynasty.counter.is_empty()
	var box = k.panel(g.ui,535,529,511,354)
	k.text(box,"Counteroffer" if fixed else "Proposed terms",14,11,483,25,k.GOLD,40,true,true)
	k.rule(box,19,56,473)
	var rows = [
		["Settlement",str(r.cost)+" coins","steps","From Reedbank   •   %d coins available"%s.towns[0].coins],
		["Charter seat",g.NAMES[offer.seat],"seat","This town collects the charter income."],
		["Profit share","Shared" if offer.share else "Retained","share","Sharing pays your partner’s house 2 coins per season."]]
	for i in rows.size():
		var row = rows[i]
		var y = 69+91*i
		k.text(box,row[0],22,y,187,19,k.PALE,44,true)
		k.text(box,row[1],242,y,202,18,k.GOLD,44,true,true)
		if not fixed:
			for delta in [-1,1]:
				var btn = k.button(box,"‹" if delta<0 else "›",197 if delta<0 else 446,y,44,44,adjust.bind(g,row[2],delta),"button","",24)
				if i==0 and (offer.steps+delta<0 or offer.steps+delta>cfg.max_steps): btn.modulate.a = .4
		k.text(box,row[3],22,y+45,472,16,k.MUTED,32)

static func send(g,accept):
	g.status = g.sim.dynasty.accords.propose(g.sim,g.family.candidate,g.family.offer,accept)
	g.refresh()

static func decline(g):
	g.status = g.sim.dynasty.accords.decline(g.sim)
	g.refresh()

static func verdict(g,offer,r,h):
	var k = g.hud
	var d = g.sim.s.dynasty
	var fixed = not d.counter.is_empty()
	var box = k.panel(g.ui,1059,210,367,673)
	k.text(box,"House "+h.house,12,12,343,26,k.GOLD,43,true,true)
	k.rule(box,19,62,329)
	k.ledger(box,22,76,323,"Acceptance","%d / %d"%[r.score,h.target],k.GREEN if r.gap<=0 else k.GOLD)
	k.bar(box,22,117,323,float(r.score)/h.target,k.GREEN if r.gap<=0 else k.GOLD)
	var j = 0
	for key in r.parts:
		k.ledger(box,23,142+mini(36,297/r.parts.size())*j,319,key,"%+d"%r.parts[key],k.PALE if r.parts[key]>0 else k.MUTED)
		j += 1
	k.rule(box,20,443,327)
	var verdict_text = "Ready to sign"
	var reason = "The wedding and charter take effect on signing."
	if r.gap>0:
		verdict_text = "Likely refusal"
		reason = "Improve relations or revise the terms. A refusal closes talks this season."
		if g.sim.dynasty.accords.counter_terms(g.sim,g.family.candidate,offer,r):
			verdict_text = "Open to negotiation"
			reason = "Expect a counteroffer. No payment is due until both sides agree."
	if fixed:
		verdict_text = "Reply within %d seasons"%(d.counter.expires-g.sim.s.season)
		reason = "They ask for 2 coins each season." if d.counter.get("requested_share",false) else "They ask for a settlement of %d coins."%r.cost
		if r.gap>0: reason = "They lost confidence. Improve relations or decline to revise the terms."
	k.text(box,verdict_text,15,452,337,21,k.GREEN if r.gap<=0 else k.GOLD,39,true,true)
	k.prose(box,r.error if r.error else reason,22,492,323,72,16,k.RED if r.error else k.MUTED)
	var label = "Accept" if fixed else ("Sign marriage pact" if r.gap<=0 else "Send proposal")
	var btn = k.button(box,label,18,584,163 if fixed else 331,60,send.bind(g,fixed),"gold","feather",19)
	if r.error or (fixed and r.gap>0):
		btn.disabled = true
		btn.modulate.a = .55
	if fixed: k.button(box,"Decline",187,584,162,60,decline.bind(g),"button")

static func set_name(value,f):
	f.child_name = value

static func welcome(g):
	var before = g.sim.s.dynasty.people.size()
	g.status = g.sim.dynasty.welcome(g.sim,g.family.child_name)
	if g.sim.s.dynasty.people.size()>before:
		g.family.child_name = ""
		g.family.open(g,"Family tree")
	else: g.refresh()

static func household(g):
	var s = g.sim.s
	var d = s.dynasty
	var head = d.people[d.head]
	var k = g.hud
	var pact = {}
	for agreement in d.pacts:
		if agreement.head==d.head and agreement.partner==head.spouse: pact = agreement
	var widowed = not g.sim.dynasty.alive(d,head.spouse)
	var a = k.panel(g.ui,177,210,389,673)
	k.text(a,"The household",13,11,363,27,k.GOLD,51,true,true)
	k.rule(a,21,68,347)
	for j in 2:
		var id = [d.head,head.spouse][j]
		var p = d.people[id]
		var y = 85+j*246
		k.likeness(a,s,id,125,y,138,true)
		k.text(a,g.sim.dynasty.full(p),17,y+143,355,23,k.PALE,39,true,true)
		g.family.trait_row(g,a,p,22,y+187,345)
	k.button(a,"Remember spouse" if widowed else "Spend time together",23,594,343,54,g.family.open.bind(g,"Relationships",head.spouse),"plum","people")
	var b = k.panel(g.ui,1059,210,367,673)
	k.text(b,"Marriage charter" if pact else "Family union",16,13,335,25,k.GOLD,46,true,true)
	k.rule(b,19,63,329)
	if pact:
		k.ledger(b,22,72,322,"Signed","Season "+str(pact.signed+1))
		k.ledger(b,22,111,322,"Settlement",str(pact.cost)+" coins")
		k.ledger(b,22,150,322,"Charter seat",g.NAMES[pact.seat])
		k.ledger(b,22,189,322,"Profit share","Shared" if pact.share else "Retained")
		k.text(b,pact.charter,18,241,331,21,k.PALE,39,true,true)
		var bonus = g.sim.dynasty.partnership(s)
		k.text(b,"+%d coins per season"%(pact.income+bonus),18,270,331,19,k.GREEN,34,true,true)
		var text = "Includes +2 from your close bond" if bonus else "60 trust & affection unlock +2 this reign"
		k.text(b,"Your house keeps its charter" if widowed else text,15,303,337,15,k.MUTED,24,false,true)
	else:
		k.prose(b,"This couple married before taking office. Their marriage carries no town charter.",24,85,319,113,18,k.PALE)
		k.button(b,"House chronicle",22,216,323,56,g.family.open.bind(g,"Life"),"plum","feather")
	k.rule(b,19,336,329)
	k.text(b,"Grow the family",13,351,341,23,k.GOLD,38,true,true)
	var reason = g.sim.dynasty.child_reason(s)
	if reason:
		k.prose(b,reason,23,409,320,61,17,k.PALE)
		k.prose(b,"Each household can welcome two children, one year apart. Children can inherit at age 18.",23,465,321,100,16)
	else:
		var field = LineEdit.new()
		field.placeholder_text = "Child’s given name"
		field.max_length = 16
		field.text = g.family.child_name
		field.text_changed.connect(set_name.bind(g.family))
		field.add_theme_font_size_override("font_size",19)
		k.place(b,field,22,418,323,48)
		k.button(b,"Welcome child",22,478,323,53,welcome.bind(g),"gold","people")
	k.button(b,"See family tree",22,594,323,54,g.family.open.bind(g,"Family tree"),"button","Clan")
