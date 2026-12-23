extends RefCounted

const C = preload("../settlement/catalog.gd")
const Families = preload("../settlement/households.gd")

static func empty(g,side):
	var k = g.hud
	k.arms(side,g.sim.realm.arms(g.sim,g.town),111,68,152)
	k.text(side,"No households yet",16,245,342,23,k.GOLD,48,true,true)
	k.prose(side,"Place your first house, then open the census to see which jobs its residents take, how much they earn and what they need.",28,320,318,172,18,k.PALE)
	k.button(side,"Return to city",21,697,332,58,g.census.close.bind(g),"gold","Build")

static func family(g,box,t,r):
	var k = g.hud
	var v = g.census
	var p = v.home
	var h = t.homes[p]
	var f = h.family
	var a = r.households.accounts[p]
	var w = r.households.locations[p]
	k.button(box,"‹",16,14,47,45,v.step.bind(g,-1),"button","",23)
	k.text(box,"City census",67,14,240,23,k.GOLD,45,true,true)
	k.button(box,"›",310,14,47,45,v.step.bind(g,1),"button","",23)
	k.citizen(box,f,20,76,108,true)
	k.text(box,f.given+" "+f.name,143,77,211,21,k.PALE,34,true)
	k.text(box,C.title(h.group)+"   •   "+str(h.count),144,114,208,16,k.MUTED,28)
	k.text(box,w.name,144,146,211,17,k.GOLD,30,true)
	k.rule(box,21,202,331)
	k.ledger(box,24,211,325,"Employed / workers","%d / %d"%[a.assigned,a.workers] if a.workers else "Estate income")
	k.ledger(box,24,245,325,"Savings","%d coins"%f.cash,k.GOLD)
	k.ledger(box,24,279,325,"Home",Families.STAGES[f.stage],k.GREEN if f.stage else k.PALE)
	k.prose(box,"Needs met" if not r.unmet[p] else "Missing "+C.line(r.unmet[p]),24,314,325,51,16,k.GREEN if not r.unmet[p] else k.RED)
	k.rule(box,21,374,331)
	k.text(box,"Next season",23,384,324,20,k.GOLD,38,true)
	k.ledger(box,24,429,324,"Household income","+%d"%a.private_income)
	k.ledger(box,24,462,324,"Wages","+%d"%a.wages)
	k.ledger(box,24,495,324,"Living costs","−%d"%a.spent,k.RED if a.spent<a.bills else k.PALE)
	k.ledger(box,24,528,324,a.band+" tax","−%d"%a.paid,k.RED if a.paid<a.due else k.PALE)
	k.ledger(box,24,561,324,"Renovation","−%d"%a.invest)
	k.rule(box,21,603,331)
	k.ledger(box,24,615,324,"Change in savings","%+d coins"%a.delta,k.GREEN if a.delta>=0 else k.RED)
	var detail = "%d secure seasons   •   %d since arrival"%[f.secure,t.civic.tick-f.since]
	if a.stage>f.stage: detail = "Renovation due   •   "+Families.STAGES[a.stage]
	elif a.stage<f.stage: detail = "Hardship will lower the home’s condition."
	elif a.paid<a.due or a.spent<a.bills: detail = "Savings exhausted. Costs take priority over taxes."
	k.prose(box,detail,24,655,325,55,16,k.GOLD)
	if g.sim.controls(g.town):
		var grant = g.rules.households.development.relief
		var b = k.button(box,"Household aid   •   %d coins"%grant,18,719,338,53,v.improve.bind(g,"Relief"),"plum","cash",17)
		b.tooltip_text = "Transfer savings from the town treasury once per season."
		if t.coins<grant or f.aid==t.civic.tick: b.modulate = Color("a99f99")
	else: k.text(box,"Visiting   •   Inspection only",20,723,332,18,k.GOLD,42,true,true)

static func work(g,box,t,r):
	var k = g.hud
	var v = g.census
	var h = t.homes[v.home]
	var a = r.households.accounts[v.home]
	var sites = a.jobs.keys()
	k.text(box,"Workplaces   •   %d"%sites.size(),22,82,328,20,k.PALE,37,true)
	if not sites:
		var desc = "No local jobs. Place a worksite nearby or link this neighbourhood to one by road."
		if not a.workers: desc = "This estate earns income outside the local workforce."
		k.prose(box,desc,22,131,426,124,17,k.MUTED)
	else:
		var start = floori(sites.find(v.workplace)/3.0)*3
		if sites.size()>3:
			k.button(box,"‹",357,79,49,39,v.trace.bind(g,sites[maxi(0,start-3)] if start>0 else sites.back()),"button","",21)
			k.button(box,"›",408,79,49,39,v.trace.bind(g,sites[start+3] if start+3<sites.size() else sites.front()),"button","",21)
		for j in mini(3,sites.size()-start):
			var site = sites[start+j]
			var job = a.jobs[site]
			var b = k.button(box,"",18,125+j*51,443,48,v.trace.bind(g,site),"plum" if v.workplace==site else "button")
			k.icon(b,t.cells[site],12,11,26)
			k.text(b,C.title(t.cells[site]),49,3,179,17,k.PALE,42,true)
			k.text(b,"%d %s"%[job.count,"worker" if job.count==1 else "workers"],234,3,101,16,k.MUTED,42)
			k.text(b,"+%d coins"%(job.count*g.rules.households.families.wage),323,3,101,16,k.GOLD,42).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			b.tooltip_text = "Show commute to row %d, column %d"%[site.y+1,site.x+1]
	k.text(box,"Savings history",492,82,284,20,k.PALE,37,true)
	k.text(box,"Last 8 seasons",786,82,218,16,k.MUTED,37,false,true)
	var history = h.family.history
	if not history:
		k.prose(box,"Advance a season to record wages, taxes and the family’s closing balance.",493,126,487,126,17,k.MUTED)
		return
	var maximum = 1
	for item in history: maximum = maxi(maximum,item.cash)
	var chart = k.deco(box,492,126,514,142)
	chart.draw.connect(func():
		for n in 3:
			chart.draw_line(Vector2(0,104-n*38),Vector2(514,104-n*38),Color("594934"),1,true)
		for n in history.size():
			var item = history[history.size()-1-n]
			var height = maxf(2,67.0*item.cash/maximum)
			chart.draw_rect(Rect2(10+64*n,104-height,43,height),Color(k.GREEN if item.change>=0 else k.RED)))
	for n in history.size():
		var item = history[history.size()-1-n]
		var height = maxf(2,67.0*item.cash/maximum)
		var bar = k.place(chart,Control.new(),n*64,0,63,142)
		bar.tooltip_text = "Wages +%d   •   Living costs −%d   •   Tax −%d   •   Renovation −%d"%[item.wages,item.spent,item.tax,item.renovation]
		k.text(bar,str(item.cash),1,75-height,61,15,k.PALE,27,false,true)
		k.text(bar,"S%d"%item.season,0,107,63,14,k.MUTED,26,false,true)

static func ward(g,box,t,r):
	var k = g.hud
	var v = g.census
	var p = v.home
	var h = t.homes[p]
	var w = r.households.locations[p]
	var cfg = g.rules.households.neighbourhoods
	var control = g.sim.controls(g.town)
	k.text(box,w.name,22,82,265,21,k.GOLD,36,true)
	k.text(box,"+%d town income"%w.bonus,275,82,194,16,k.GREEN,36,false,true)
	k.text(box,"%d homes   •   %d residents   •   %d employed"%[w.homes.size(),w.population,w.employed],22,116,456,16,k.PALE,31)
	var desc = "%d / 2 established homes with needs met to form a quarter."%w.established
	if w.level==1: desc = "%d / 3 prosperous homes with needs met to form a borough."%w.prosperous
	if w.level==2: desc = "This borough is at its highest level."
	k.prose(box,desc,22,150,445,62,16,k.MUTED)
	if w.garden or not control:
		var text = "Public garden   •   Living costs −%d per home"%cfg.garden_saving if w.garden else "No public garden"
		k.text(box,text,22,219,450,17,k.GREEN if w.garden else k.MUTED,50,true)
	else:
		var label = "Public garden   •   %d coins + %d timber"%[cfg.garden_cost,cfg.garden_timber]
		k.button(box,label,18,218,450,54,v.improve.bind(g,"Garden"),"plum","Timber",17).tooltip_text = "Lowers living costs by %d across this neighbourhood. Clearing the host home removes the garden."%cfg.garden_saving
	k.text(box,"Family-funded promotion",495,82,509,21,k.GOLD,36,true)
	var choices = C.NEXT.get(h.group,[])
	if not choices or not control:
		k.prose(box,"Only the town’s ruler may approve promotions." if not control else "This household holds its final title.",495,130,490,101,17,k.MUTED)
		return
	var size = 515.0/choices.size()
	for j in choices.size():
		var estate = choices[j]
		k.button(box,C.title(estate),492+j*size,119,size-4,41,v.title.bind(g,estate),"plum" if estate==v.target else "button","",16)
	var err = g.sim.economy.can_promote(t,p,v.target,r,true)
	var spec = g.rules.settlement.groups[v.target]
	var price = "Family pays %d coins   •   Town supplies %d tools"%[spec.coins,spec.tools]
	k.prose(box,err if err else price,496,163,505,49,16,k.RED if err else k.GREEN)
	var btn = k.button(box,"Approve promotion",492,218,512,54,v.promote.bind(g),"gold","Clan",18)
	btn.tooltip_text = price+"\nNormal service, population and food requirements still apply."
	if err: btn.modulate = Color("aca3a1")

static func taxes(g,box,t,r):
	var k = g.hud
	var v = g.census
	var group = v.group
	var cfg = g.rules.households
	var model = g.sim.economy.census
	var control = g.sim.controls(g.town)
	for j in C.GROUPS.size():
		var estate = C.GROUPS[j]
		k.button(box,C.title(estate),16+167*j,85,165,44,v.set_group.bind(g,estate),"plum" if group==estate else "button","",16)
	var totals = {}
	var current = t.civic.bands[group]
	for band in cfg.RATES: totals[band] = 0
	for p in t.homes:
		if t.homes[p].group!=group: continue
		var a = r.households.accounts[p]
		for band in cfg.RATES:
			var due = model.tax_due(group,r.unmet[p],a.food,band)
			totals[band] += mini(due,t.homes[p].family.cash+a.private_income+a.wages-a.spent)
	for j in cfg.RATES.size():
		var band = cfg.RATES[j]
		var active = current==band
		var btn = k.button(box,"",17+208*j,148,205,119,v.rate.bind(g,band),"gold" if active else "button")
		var primary = "28191a" if active else k.PALE
		var accent = "654020" if active else k.GOLD
		k.text(btn,"%s   %d%%"%[band,cfg.taxes[band]],7,9,191,18,primary,32,true,true)
		k.text(btn,"%d coins"%totals[band],9,41,187,23,primary,38,true,true)
		var delta = totals[band]-totals[current]
		k.text(btn,"Current rate" if active else "%+d to treasury"%delta,6,81,193,15,accent,28,false,true)
		btn.tooltip_text = "Change the rate for all "+C.title(group).to_lower()+" from next season." if control else "Inspection only"
		btn.disabled = not control
	k.ledger(box,656,141,351,"Last tax receipts",t.civic.last_tax)
	k.ledger(box,656,173,351,"Forecast town tax",r.households.tax,k.GREEN)
	k.ledger(box,656,205,351,"Ward bonuses","+%d"%r.households.bonus,k.GOLD)
	k.ledger(box,656,237,351,"Households short",r.households.shortfalls,k.RED if r.households.shortfalls else k.GREEN)

