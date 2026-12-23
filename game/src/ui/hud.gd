extends "kit.gd"

const SEASONS = ["Spring","Summer","Autumn","Winter"]
const TABS = {"Build":"City","Clan":"Dynasty","World":"Provinces"}

func chrome(g):
	var s = g.sim.s
	var t = s.towns[g.town]
	var r = g.sim.report(g.town)
	var title = panel(g.ui,8,7,315,74)
	arms(title,s.arms,0,-1,88)
	text(title,"House "+s.clan,91,9,210,23,PALE,33,true)
	text(title,"Generation %d"%s.dynasty.generation,92,40,209,16,GOLD,24)
	var line = g.sim.dynasty.council(s.dynasty)
	var px = 81
	for i in line:
		var head = i==line[0]
		var side = 66 if head else 54
		var b = button(g.ui,"",px,76 if head else 81,side,side,g.open_person.bind(i))
		likeness(b,s,i,0,0,side,head or (g.page=="Clan" and g.person==i))
		b.tooltip_text = g.sim.dynasty.full(s.dynasty.people[i])
		px += side+3
	var stats = panel(g.ui,331,7,820,67,false)
	var profit = r.income+{"sister":4,"ward":2}.get(t.governor,0)
	var items = [
		["cash",str(t.coins),"%+d per season" % profit,GREEN if profit>=0 else RED,"Treasury in "+g.NAMES[g.town]+" before optional governor spending"],
		["grain",str(r.supply),"Grain supply",GOLD,"This harvest and carryover stock"],
		["Granary",str(t.stock),"Stored",GOLD,"Grain carried over from last season"],
		["Bridge",str(r.capacity),"Freight space",GOLD,"Capacity after timber deliveries"],
		["people","%d / %d" % [r.fed,r.need],"Households fed",GREEN if r.fed==r.need else RED,"Actual deliveries this season in "+g.NAMES[g.town]]]
	if t.has("settlement"):
		items = [
			items[0],
			["grain",str(t.stock),"%+d grain"%(r.stock-t.stock),RED if r.fed<r.need else GOLD,"Harvest %d   •   Imports %d   •   Demand %d   •   Storage %d"%[r.harvest,r.supply-r.harvest-t.stock,r.need,r.storage]],
			["Timber",str(t.wood),"%+d timber"%r.wood,GOLD,"Net timber after workshops"],
			["Quarry",str(t.stone),"%+d stone"%r.stone,GOLD,"Stone available and forecast production"],
			["Workshop",str(t.tools),"%+d tools"%r.tools,GOLD,"Tools for promotions and construction"],
			["people","%d/%d"%[r.free,r.workers],"Free workers",GREEN if r.free else RED,"Available workers out of peasants and townspeople"]]
		items[0][2] = "%+d coins"%profit
		if t.has("freight"):
			items[1] = ["Bakery",str(t.stock),"Provisions",GOLD,"Emergency food. Markets supply bread first."]
			for j in [2,3,4]:
				items[j][2] = ["Timber","Stone","Tools"][j-2]
				items[j][4] = "Available for construction after delivery to a warehouse."
	var width = 798.0/items.size()
	for j in items.size():
		var entry = items[j]
		var block = place(stats,Control.new(),10+j*width,6,width,55)
		icon(block,entry[0],8,10,31)
		var value = text(block,entry[1],45,0,width-46,21,PALE,29,true)
		if t.has("freight") and j in [2,3,4]:
			var key = ["wood","stone","tools"][j-2]
			g.live.append(func(): value.text = str(t[key]))
		var detail = text(block,entry[2],45,26,width-46,14,entry[3],26)
		if t.has("freight") and j==0:
			g.live.append(func():
				var forecast = g.sim.report(0).income+{"sister":4,"ward":2}.get(t.governor,0)
				detail.text = "%+d coins"%forecast)
		block.tooltip_text = entry[4]
		if j==0:
			if r.get("stewardship",0): block.tooltip_text += "\nStewardship   •   +%d from the market"%r.stewardship
			if g.town in s.politics.fairs:
				block.tooltip_text += "\nMarket rights  •  +%d for %d more seasons"%[r.market_rights,s.politics.fairs[g.town].until-s.season]
				if not r.market_rights: block.tooltip_text += "  •  Restore a market"
			for pact in s.dynasty.pacts:
				if pact.seat==g.town:
					block.tooltip_text += "\n%s  •  +%d from House %s"%[pact.charter,pact.income,s.dynasty.people[pact.partner].house]
					if pact.head==s.dynasty.head and g.sim.dynasty.partnership(s):
						block.tooltip_text += "\nClose bond with consort  •  +2"
		if j>0: block.draw.connect(func(): block.draw_line(Vector2(0,4),Vector2(0,48),Color("785732")))
	var date = panel(g.ui,1159,7,273,67,false)
	text(date,SEASONS[s.season%4]+", Year "+str(1+floori(s.season/4.0)),16,7,177,19,PALE,28,true)
	text(date,"Advance season",16,33,168,16,GOLD,25)
	button(date,"",197,10,63,47,g.advance,"gold","next").tooltip_text = "Advance one season"
	for i in TABS.size():
		var tab = TABS.keys()[i]
		var dispute = tab=="Clan" and not s.life.claim.is_empty()
		var nav = button(g.ui,"Dispute" if dispute else TABS[tab],10,157+55*i,152,52,g.change_page.bind(tab),"gold" if tab==g.page else "plum" if dispute else "button",tab,17)
		if tab=="World":
			nav.tooltip_text = "Territories, trade and diplomacy (P)"
			var urgent = g.sim.foreign.urgent(g.sim)
			if urgent:
				var timer = button(nav,str(urgent.due-s.season),126,-6,32,31,g.diplomacy.open.bind(g),"plum","",16)
				timer.tooltip_text = g.NAMES[urgent.town]+"   •   "+("Territorial hearing" if urgent.tab=="Claims" else "Risk of secession")
	var petition = s.politics.petition
	var pending = petition if petition else s.politics.motion
	var design = "plum" if pending else "button"
	var schemes = button(g.ui,"Schemes",10,322,152,52,g.change_page.bind("Schemes"),"gold" if g.page=="Schemes" else design,"Schemes",17)
	schemes.tooltip_text = "Council votes, personal ambitions and secrets"
	if pending:
		var badge = deco(schemes,136,-5,24,24)
		badge.draw.connect(func():
			badge.draw_circle(Vector2(12,12),11,Color("912f32") if petition else Color("624159"),true,-1,true)
			badge.draw_circle(Vector2(12,12),11,EDGE,false,1.3,true))
		text(badge,str(pending.due-s.season),0,0,24,14,PALE,23,true,true)
		var matter = s.dynasty.people[petition.id].name+"’s petition" if petition else "Council vote"
		schemes.tooltip_text = "%s  •  %d seasons left"%[matter,pending.due-s.season]
	button(g.ui,"Save",10,383,74,47,g.save,"button","",16)
	button(g.ui,"Load",88,383,74,47,g.load_game,"button","",16)
	if g.page in ["World","Diplomacy"]:
		button(g.ui,"Diplomacy",10,443,152,48,g.diplomacy.open.bind(g),"gold" if g.page=="Diplomacy" else "plum","feather",16).tooltip_text = "Treaties and territorial claims  (P)"
	if g.status:
		var w = 688 if g.page=="World" else 758
		var notice = panel(g.ui,341,143 if g.estate=="Freight" and g.page=="Build" else 83,w,47,false)
		text(notice,g.status,12,4,w-24,16,GOLD,38,false,true)
		notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
		notice.get_tree().create_timer(4.0).timeout.connect(notice.queue_free)

func governor(g,i):
	if i>=2:
		if not g.sim.s.realm.lands[i].auto: return g.sim.s.dynasty.people[g.sim.s.dynasty.head].name
		return g.sim.s.dynasty.people[g.sim.realm.delegate(g.sim,i)].name
	var id = g.sim.s.towns[i].governor
	var d = g.sim.s.dynasty
	return d.people[g.sim.dynasty.officer(d,id)].name if id else g.sim.s.founder

func ledger(parent,x,y,w,title,amount,color=PALE):
	text(parent,title,x,y,w*.61,17,MUTED)
	var right = text(parent,str(amount),x+w*.59,y,w*.41,17,color)
	right.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return right
