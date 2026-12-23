extends RefCounted

const C = preload("../settlement/catalog.gd")
const D = preload("../districts.gd")
const Cargo = preload("freight_panel.gd")
const ICONS = ["House","Market","Watch","Chapel","Hall","Clan"]

static func draw(g):
	var k = g.hud
	var t = g.sim.s.towns[g.town]
	var r = g.sim.report(g.town)
	var panel = k.panel(g.ui,1139,88,293,250)
	k.icon(panel,"Build",20,18,33)
	k.text(panel,g.NAMES[g.town],57,11,117,21,k.PALE,40,true)
	k.button(panel,"Provinces" if g.town>=2 else "Govern",174,13,105,38,g.open_governors.bind(g.town),"plum","",16).tooltip_text = "Province map  (G)" if g.town>=2 else "Governor, spending and construction  (G)"
	k.rule(panel,18,62,256)
	k.ledger(panel,20,68,252,"Residents",r.residents)
	var meals = k.ledger(panel,20,98,252,"Meals",str(r.fed)+" / "+str(r.need),k.RED if r.fed<r.need else k.GREEN)
	var needs = k.ledger(panel,20,128,252,"Needs met","%d / %d"%[r.happy,r.residents],k.GOLD)
	if t.has("freight"):
		g.live.append(func():
			var updated = g.sim.report(0)
			meals.text = "%d / %d"%[updated.fed,updated.need]
			meals.add_theme_color_override("font_color",Color(k.RED if updated.fed<updated.need else k.GREEN))
			needs.text = "%d / %d"%[updated.happy,updated.residents])
	k.ledger(panel,20,158,252,"Idle sites",r.inactive,k.RED if r.inactive else k.GREEN)
	k.button(panel,"Society",17,196,131,40,g.toggle_society,"plum" if g.society_open else "button","people",16).tooltip_text = "Needs and population groups"
	k.button(panel,"Districts",151,196,124,40,g.toggle_districts,"plum" if g.districts_visible else "button","star",15).tooltip_text = "Show or hide districts (D)"
	k.button(g.ui,"Census",166,443,151,48,g.census.open.bind(g),"plum","people",17).tooltip_text = "Family budgets, commutes and taxes  (N)"
	if g.page=="Build" and (t.coins<10 or t.wood<5 or (t.stock<6 and (not t.has("freight") or r.fed<r.need))):
		var aid = k.button(g.ui,"Relief",166,386,151,45,g.request_relief,"button","grain")
		aid.tooltip_text = "Once per season during shortages. Receive 8 coins, 5 timber and 6 food."
	if g.town==0: Cargo.on_map(g,t)
	markers(g,t)
	var side = k.panel(g.ui,1139,346,293,354)
	if g.districts_visible and g.tool=="Inspect":
		for i in 3:
			var btn = k.button(g.ui,D.NAMES[i]+"   ·   Lv "+str(r.districts[i].level),0,0,193,44,g.select_district.bind(i),"gold" if g.district==i else "button",D.SYMBOLS[i],16)
			g.badges.append(btn)
		g.City.move_badges(g)
	if g.estate=="Freight" and not t.has("freight"):
		Cargo.legacy_card(g,side)
	elif g.district>=0:
		g.City.district_panel(g,r.districts[g.district],g.district,side)
	elif g.tool=="Inspect" and t.homes.has(g.selection):
		home(g,t,r,side)
	elif g.tool=="Inspect" and t.cells.has(g.selection) and t.cells[g.selection]!="Road":
		worksite(g,t,r,side)
	elif g.estate=="Freight" and g.tool=="Inspect":
		Cargo.card(g,t,side)
	else:
		build_card(g,t,r,side)
	if g.page=="Visit":
		g.atlas.visit_card(g)
		if g.society_open: society(g,t,r)
		return
	var task = k.panel(g.ui,10,516,314,178)
	task.visible = not g.society_open
	if t.has("freight") and g.estate=="Freight":
		Cargo.guide(g,t,task)
	else:
		k.icon(task,"star",17,17,26)
		k.text(task,"Settlement guide",56,12,249,21,k.GOLD,37,true)
		k.rule(task,20,56,272)
		k.prose(task,goal(g,t,r),20,60,277,104,17,k.PALE)
	var guide = k.panel(g.ui,337,639,792,55,false)
	guide.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.hint = k.text(guide,g.controls(),10,5,772,17,k.PALE,43,false,true)
	toolbar(g,t,r)
	if g.society_open: society(g,t,r)

static func markers(g,t):
	var points = []
	if g.district>=0:
		for p in t.cells:
			if D.group(t.cells[p])==g.district: points.append(p)
	elif g.tool in g.rules.settlement.land:
		for x in range(-4,17):
			for y in range(-3,12):
				var lot = Vector2i(x,y)
				if not t.cells.has(lot) and C.deposit(lot)==g.tool and g.Streets.nearest(t,Vector2(lot),g.Streets.CLEARANCE).index<0:
					points.append(lot)
	elif t.cells.has(g.selection):
		points.append(g.selection)
		var id = t.cells[g.selection]
		if id in g.rules.settlement.sites and g.rules.settlement.sites[id].radius>0:
			for p in t.homes:
				if g.sim.Economy.same_bank(g.selection,p) and p.distance_to(g.selection)<=g.sim.economy.radius(t,g.selection):
					points.append(p)
	g.board.mark_sites(points,g.hud.GOLD if g.district<0 else D.COLOURS[g.district])

static func goal(g,t,r):
	if g.town>=2 and g.sim.s.realm.lands[g.town].auto: return "The local steward is building here. Select Provinces to take over construction."
	if g.town==0 and g.sim.s.has("kept"): return "Royal capital founded. Your people look to the crown for their future."
	if not r.residents: return "Build your first house on either bank. %d peasants arrive ready to work."%g.rules.settlement.groups.Peasants.base
	if not r.harvest: return "Place a farm within 2½ lots of a home. It needs %d workers to grow grain."%g.rules.settlement.sites.Farm.jobs
	if t.has("freight"):
		if not "Warehouse" in t.cells.values(): return "Open Freight (F). Add a warehouse and connect it to your farm with a road."
		if t.homes.size()<2: return "Build another house for workers. Keep room for a road along the front of your worksites."
		if not "Mill" in t.cells.values(): return "Build a mill on your freight road. Grain must arrive by cart before milling can begin."
		if not "Bakery" in t.cells.values(): return "Add a roadside bakery. Flour becomes bread for your market."
		if not "Market" in t.cells.values(): return "Put a market near the homes on the same road. Advance the season to dispatch grain."
	if not "Timber" in t.cells.values(): return "Build a woodcutter near a home to gather construction timber."
	if not "Quarry" in t.cells.values(): return "Add a quarry for stone, then advance the season to collect your goods."
	if r.fed<r.need: return "Food is short. Check deliveries to the market or import provisions from Highpine."
	if t.homes.size()<2: return "A second house adds workers for a market. Keep the two families close together."
	if not "Well" in t.cells.values(): return "Place a well near your homes. Water and market access let families grow."
	if not "Market" in t.cells.values(): return "Build a market near your well. Inspect a house to see which needs it meets."
	if r.inactive>t.paused.size(): return "Inspect idle sites. Check access, build homes for workers or pause a lower priority site."
	if not r.groups.Townspeople: return "Inspect a supplied house and promote it to townspeople to unlock civic buildings."
	if not "Workshop" in t.cells.values(): return "Choose Townspeople and build a workshop. It turns timber into tools for promotions."
	if not "Watch" in t.cells.values(): return "Build a watch post near your town homes to provide law enforcement."
	if not r.groups.Knights: return "Build a martial school. Inspect a townspeople home to welcome knights."
	if not r.groups.Clergy: return "Build a chapel near a town home. Promote its residents to high clergy."
	if not r.groups.Nobility: return "Knights can build a garrison. Nearby townspeople can join the nobility."
	if not r.groups.Monarchs: return "Build a cathedral and great hall near noble homes, then promote one to the crown."
	return "Open the Monarchs tab. Build and staff a palace, then feed everyone for a season."

static func toolbar(g,t,r):
	var k = g.hud
	for j in C.GROUPS.size():
		var id = C.GROUPS[j]
		var count = r.groups[id]
		var label = C.title(id)+"  "+str(count)
		var btn = k.button(g.ui,label,72+j*216,707,213,50,g.select_estate.bind(id),"gold" if g.estate==id else "button",ICONS[j],17)
		btn.tooltip_text = C.line(C.REWARDS[id])
		if not count and g.estate!=id: btn.modulate = Color("a99f99")
	var sites = C.FREIGHT if g.estate=="Freight" else C.REWARDS[g.estate]
	if g.estate=="Peasants": sites = sites.slice(0,7)
	var items = ["Inspect","House","Road"]+sites+["Remove"]
	var w = minf(160.0,1370.0/items.size())
	var length = w*items.size()
	var bar = k.panel(g.ui,(1440-length)*.5-11,765,length+22,125)
	for j in items.size():
		var id = items[j]
		var selected = id==g.tool
		var cell = k.button(bar,"",11+j*w,12,w-3,101,g.choose.bind(id),"gold" if selected else "button")
		var locked = (id in sites and not r.groups[C.unlocked_by(id)]) or (id=="Road" and not r.residents)
		if g.estate=="Freight" and not t.has("freight"): locked = true
		var desc = "Select" if id=="Inspect" else "Salvage"
		if id not in ["Inspect","Remove"]: desc = "%d coins"%g.sim.price(g.town,id)
		if locked: desc = "Locked"
		k.icon(cell,id,(w-35)*.5,10,31,selected)
		k.text(cell,C.title(id),3,44,w-9,16,"241509" if selected else k.PALE,24,true,true)
		k.text(cell,desc,3,68,w-9,15,"482c15" if selected else k.GOLD,23,false,true)
		if locked and not selected: cell.modulate = Color("aca3a1")
		var tip = C.tip(t,id)
		if id in g.rules.settlement.sites:
			var spec = g.sim.economy.price(t,id,g.town==0 and g.sim.s.pledged)
			tip = C.cost_text(spec)+"   •   %d jobs"%spec.jobs+"\n"+tip
		cell.tooltip_text = tip

static func build_card(g,t,r,box):
	var k = g.hud
	var id = g.tool
	k.icon(box,id,20,17,34)
	k.text(box,C.title(id),65,12,211,22,k.GOLD,43,true)
	k.rule(box,18,62,256)
	if id=="Inspect":
		if g.selected_street>=0 or t.cells.get(g.selection)=="Road":
			var key = g.selected_street if g.selected_street>=0 else g.selection
			k.text(box,"Street",20,74,249,21,k.PALE,41,true)
			k.prose(box,"Linked to a home." if r.network.connected.has(key) else "Connect this route to a home to supply distant worksites.",20,125,245,80)
		else:
			k.ledger(box,20,74,249,"Governor",k.governor(g,g.town))
			k.ledger(box,20,108,249,"Jobs filled","%d / %d"%[r.workers-r.free,r.jobs])
			k.ledger(box,20,142,249,"Provisions" if t.has("freight") else "Grain stores","%d / %d"%[t.stock,r.storage])
			var tip = "Inspect a home to promote its residents. Select a worksite to pause or upgrade it."
			if g.page=="Visit": tip = "Select a home or worksite to inspect it. A town charter grants building rights."
			k.prose(box,tip,20,187,249,87,16,k.PALE)
		k.button(box,"Reset view",18,284,255,48,g.reset_camera)
		return
	k.prose(box,C.tip(t,id),20,68,250,101,17,k.PALE)
	if id=="Remove": return
	if id=="Road":
		k.ledger(box,20,179,249,"Per length",str(g.rules.cost.Road)+" coins")
		return
	var spec = g.sim.economy.price(t,id,g.town==0 and g.sim.s.pledged)
	k.prose(box,C.cost_text(spec),20,167,251,51,16,k.GOLD)
	if id=="House": k.ledger(box,20,221,249,"New workers","+%d"%g.rules.settlement.groups.Peasants.base)
	else: k.ledger(box,20,221,249,"Workers needed",spec.jobs)
	var err = g.sim.economy.check(t,id,g.town==0 and g.sim.s.pledged)
	var note = "Local reach   %d lots"%spec.radius if spec.radius else ""
	if spec.output: note = "+%d %s"%[spec.output,C.OUTPUTS[id]]
	if id in g.rules.settlement.land: note += "   •   Gold lots +%d"%g.rules.settlement.land[id]
	if id=="House": note = "Local needs   •   Well, market"
	if not err and spec.jobs>r.free: note += "   •   More workers needed"
	k.prose(box,err if err else note,20,262,253,66,17,k.RED if err else k.GREEN)

static func home(g,t,r,box):
	var p = g.selection
	var k = g.hud
	var h = t.homes[p]
	k.text(box,C.title(h.group),18,12,158,20,k.GOLD,42,true)
	k.button(box,"Family",174,13,102,40,g.census.open.bind(g),"plum","",16).tooltip_text = h.family.given+" "+h.family.name+"   •   %d coins saved"%h.family.cash
	k.ledger(box,19,58,252,"Residents",h.count)
	var missing = r.unmet[p]
	k.prose(box,"Needs met" if not missing else "Missing "+C.line(missing),19,88,250,53,16,k.GREEN if not missing else k.RED)
	k.rule(box,18,149,256)
	var choices = C.NEXT.get(h.group,[])
	if not choices or g.page=="Visit":
		var rewards = C.REWARDS[h.group]
		if not t.has("freight") and h.group=="Peasants": rewards = rewards.slice(0,7)
		k.prose(box,"This household unlocks "+C.line(rewards)+".",19,165,251,142,17,k.PALE)
		return
	k.text(box,"Promote household",19,151,257,17,k.PALE)
	for j in choices.size():
		var target = choices[j]
		var err = g.sim.economy.can_promote(t,p,target,r)
		var spec = g.rules.settlement.groups[target]
		var cost = C.cost_text(spec)
		var btn = k.button(box,C.title(target),18,186+51*j,257,47,g.promote.bind(target),"plum" if err else "gold","",18)
		var before = h.count if h.group in ["Peasants","Townspeople"] else 0
		var after = spec.base if target=="Townspeople" else 0
		var info = (err+"   " if err else "")+cost+"   •   %d residents   •   %+d workers"%[spec.base,after-before]
		btn.tooltip_text = info
		btn.mouse_entered.connect(func(): g.hint.text = info)
		btn.mouse_exited.connect(g.clear_hover)
		if choices.size()==1: k.prose(box,info,20,238,251,95,16,k.RED if err else k.GOLD)

static func worksite(g,t,r,box):
	var p = g.selection
	var id = t.cells[p]
	var k = g.hud
	var spec = g.rules.settlement.sites[id]
	k.text(box,C.title(id)+"   Lv "+str(t.levels.get(p,1)),19,11,260,21,k.GOLD,41,true)
	var state = r.idle.get(p,"Operating")
	k.text(box,state,20,53,250,17,k.GREEN if r.working.has(p) else k.RED)
	var summary = "%d / %d jobs"%[spec.jobs if r.working.has(p) else 0,spec.jobs]
	if id in C.OUTPUTS: summary += "   •   %d %s"%[g.sim.economy.amount(t,p) if r.working.has(p) else 0,C.OUTPUTS[id]]
	k.text(box,summary,20,86,254,16,k.PALE)
	if t.has("freight") and t.freight.stores.has(p):
		Cargo.site(g,t,p,box)
	else:
		if spec.radius: k.ledger(box,20,116,249,"Reach","%d lots"%g.sim.economy.radius(t,p))
		k.prose(box,C.tip(t,id),20,145,255,84,16,k.MUTED)
	if g.page=="Visit": return
	if spec.jobs: k.button(box,"Resume" if t.paused.has(p) else "Pause work",17,233,259,45,g.pause_site)
	var cost = g.sim.upgrade_price(g.town,p)
	if cost:
		var upgrade = k.button(box,"Upgrade   •   %d coins"%cost,17,286,259,47,g.upgrade_site,"gold")
		upgrade.tooltip_text = "+%d "%g.sim.Economy.UPGRADES[id]+C.OUTPUTS.get(id,"warehouse capacity" if id=="Warehouse" else "reach")
	elif id=="Bridge" and t.charters.has(p): k.text(box,"Tolls for %d seasons"%(t.charters[p]-g.sim.s.season),20,280,242)

static func society(g,t,r):
	var k = g.hud
	var box = k.panel(g.ui,181,146,940,481)
	k.text(box,"Society & public needs",27,16,600,26,k.GOLD,43,true)
	k.button(box,"Close",806,15,113,43,g.toggle_society)
	k.rule(box,23,70,890)
	var headers = ["Population","Residents","Local needs besides food","Unlocks"]
	var offsets = [26,194,287,600,916]
	for j in 4: k.text(box,headers[j],offsets[j],77,offsets[j+1]-offsets[j],16,k.GOLD)
	for i in C.GROUPS.size():
		var id = C.GROUPS[i]
		var y = 116+i*46
		k.icon(box,ICONS[i],26,y+9,25)
		k.text(box,C.title(id),60,y,138,17,k.PALE,43,true)
		k.text(box,str(r.groups[id]),211,y,70,18,k.GREEN if r.groups[id] else k.MUTED,43)
		k.prose(box,C.line(C.NEEDS[id]),287,y,300,45,15,k.MUTED)
		var rewards = C.REWARDS[id]
		if not t.has("freight") and id=="Peasants": rewards = rewards.slice(0,7)
		k.prose(box,C.line(rewards),600,y,306,45,15,k.PALE)
	k.rule(box,23,399,890)
	var list = []
	for kind in r.missing: list.append("%s × %d"%[C.title(kind),r.missing[kind]])
	var txt = "Homes missing   •   "+"    ".join(list) if list else "No unmet household needs."
	k.prose(box,txt,28,407,879,54,17,k.RED if list else k.GREEN)
