extends RefCounted

const Trade = preload("world/trade.gd")
const Desk = preload("ui/trade_desk.gd")
const Chart = preload("world/chart.gd")
const ICONS = {"wood":"Timber","stock":"grain","stone":"Quarry","tools":"Workshop"}
var chart = Chart.new()
var selected = 0
var tab = "Province"
var draft = {}
var offset = 0

func focus(g,i,next="Province"):
	selected = i
	tab = next
	offset = 0
	draft = Trade.draft(g.sim,i) if i>=2 else {}

func select(g,i,next="Province"):
	focus(g,i,next)
	g.refresh()

func records(g):
	focus(g,0,"Records")
	g.change_page("World")

func result(g,message):
	g.status = message
	g.refresh()

func visit_trade(g):
	var i = g.town
	g.return_home()
	g.page = "World"
	g.society_open = false
	select(g,i,"Trade")

func meet(g):
	var id = g.sim.realm.delegate(g.sim,selected)
	g.page = "Clan"
	g.family.open(g,"Relationships",id)

func visit_card(g):
	var k = g.hud
	var i = g.town
	var land = g.sim.s.realm.lands[i]
	var card = k.panel(g.ui,10,718,1421,168)
	k.arms(card,g.sim.realm.arms(g.sim,i),14,17,106)
	k.text(card,g.NAMES[i],124,22,279,28,k.GOLD,40,true)
	k.text(card,"House "+g.sim.realm.owner(g.sim,i),124,65,278,20,k.PALE)
	k.text(card,"Visiting   •   Inspection only",124,99,280,16,k.MUTED)
	k.likeness(card,g.sim.s,g.sim.realm.delegate(g.sim,i),432,19,88)
	k.text(card,"Latest work   •   "+g.sim.s.towns[i].orders.priority,539,17,451,18,k.GOLD,38,true)
	k.prose(card,land.recent,539,52,450,54,17,k.PALE)
	g.hint = k.text(card,g.controls(),423,111,599,16,k.MUTED,35)
	k.button(card,"Open trade",1041,25,353,54,visit_trade.bind(g),"gold","Cart")
	k.button(card,"Return to map",1041,85,353,54,g.change_page.bind("World"),"button","World")

func draw(g):
	var k = g.hud
	var s = g.sim.s
	chart.draw(g,selected)
	var order = "Import provisions" if s.towns[0].has("freight") else "Import grain"
	k.button(g.ui,"Stop imports" if s.trade else order,440,420,211,53,g.act.bind("trade"),"plum" if s.trade else "gold","grain").tooltip_text = "Emergency shipments from Highpine to Reedbank"
	var home = k.panel(g.ui,102,689,306,117)
	k.text(home,"Reedbank   •   House seat",12,9,282,19,k.GOLD,39,true,true)
	k.button(home,"Visit town",12,53,154,49,g.visit.bind(0),"gold","Build",17)
	k.button(home,"Govern",167,53,128,49,g.open_governors.bind(0),"plum","Clan",16)
	k.button(g.ui,"Caravans   %d"%s.realm.loads.size(),18,825,190,53,select.bind(g,selected,"Log"),"gold" if tab=="Log" else "button","Cart",17)
	k.button(g.ui,"House records",214,825,194,53,records.bind(g),"gold" if tab=="Records" else "button","feather",17)
	var panel = k.panel(g.ui,1043,93,386,794)
	if tab in ["Records","Log"]:
		Desk.history(g,panel,tab=="Records")
		return
	var i = selected
	k.arms(panel,g.sim.realm.arms(g.sim,i),12,13,85)
	k.text(panel,g.NAMES[i],101,15,262,29,k.PALE,41,true)
	k.text(panel,"House "+g.sim.realm.owner(g.sim,i),102,54,263,18,k.GOLD,32)
	if i<2:
		domestic(g,panel,i)
		return
	var land = s.realm.lands[i]
	for j in 3:
		var label = ["Province","Trade","Charter"][j]
		var title = "Counter" if j==1 and land.counter else label
		k.button(panel,title,17+j*118,107,117,43,select.bind(g,i,label),"gold" if label==tab else "button","",17)
	match tab:
		"Trade": Desk.draw(g,panel,i)
		"Charter": Desk.charter(g,panel,i)
		_: province(g,panel,i)

func domestic(g,box,i):
	var k = g.hud
	var s = g.sim.s
	var t = s.towns[i]
	var r = g.sim.report(i)
	k.rule(box,20,110,346)
	k.ledger(box,25,127,336,"Governor",k.governor(g,i),k.GOLD)
	k.ledger(box,25,164,336,"Residents fed" if t.has("settlement") else "Households fed","%d / %d"%[r.fed,r.need],k.GREEN if r.fed==r.need else k.RED)
	k.ledger(box,25,201,336,"Treasury","%d coins"%t.coins)
	k.button(box,"Visit town",20,252,174,51,g.visit.bind(i),"gold","Build")
	k.button(box,"Govern",196,252,170,51,g.open_governors.bind(i),"plum","Clan")
	k.rule(box,21,326,344)
	k.text(box,"The river provinces",23,339,340,24,k.GOLD,41,true)
	k.prose(box,"Select a territory to visit its town, meet its delegate or negotiate a trade route with Reedbank.",24,384,338,78,17,k.PALE)
	for n in s.realm.lands:
		var y = 472+(n-2)*51
		var b = k.button(box,"",20,y,346,48,select.bind(g,n))
		var good = Trade.cargo(g.sim,n,true)
		k.icon(b,ICONS[good],12,11,26)
		k.text(b,g.NAMES[n],49,4,150,18,k.PALE,39,true)
		var land = s.realm.lands[n]
		var state = "Counteroffer" if land.counter else "Trading" if land.contract else g.rules.provinces.GOODS[good]
		k.text(b,state,193,5,138,16,k.GREEN if land.contract else k.GOLD,38).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	k.rule(box,20,689,346)
	k.text(box,"Highpine relief  •  %d food due"%g.sim.shipments(),24,697,340,18,k.GOLD,32,true)
	k.text(box,"Up to %d food for 2 coins on arrival."%g.rules.balance.trade,24,732,337,16,k.MUTED)

func province(g,box,i):
	var k = g.hud
	var s = g.sim.s
	var id = g.sim.realm.delegate(g.sim,i)
	var p = s.dynasty.people[id]
	var land = s.realm.lands[i]
	var r = g.sim.report(i)
	var spec = g.rules.provinces.towns[i]
	var opinion = Trade.standing(g.sim,i)
	k.likeness(box,s,id,21,169,100,true)
	k.text(box,g.sim.dynasty.full(p),136,167,231,20,k.PALE,35,true)
	k.text(box,"Delegate   •   "+s.towns[i].orders.priority,136,203,231,16,k.MUTED,27)
	k.text(box,"Standing   %d / 100"%opinion.value,136,233,229,17,k.GREEN,29)
	k.bar(box,138,264,218,opinion.value*.01,k.GREEN)
	k.button(box,"Meet "+p.name,20,295,191,46,meet.bind(g),"plum","people",17)
	k.button(box,"Diplomacy",213,295,153,46,g.diplomacy.open.bind(g,i),"button","feather",16)
	k.rule(box,21,360,343)
	k.ledger(box,24,370,337,"Population","%d  (%+d)"%[r.residents,land.change])
	k.ledger(box,24,406,337,"Needs met","%d / %d"%[r.happy,r.residents],k.GREEN if r.happy==r.residents else k.GOLD)
	k.ledger(box,24,442,337,"Treasury","%d coins"%s.towns[i].coins)
	k.ledger(box,24,478,337,"Exports",g.rules.provinces.GOODS[Trade.cargo(g.sim,i,true)],k.GOLD)
	k.ledger(box,24,514,337,"Buys from you",g.rules.provinces.GOODS[Trade.cargo(g.sim,i,false)])
	k.rule(box,21,557,344)
	k.text(box,"Latest work   •   %d projects"%land.works,23,569,340,19,k.GOLD,32,true)
	k.prose(box,land.recent,24,605,339,51,17,k.PALE)
	var caption = "Review counteroffer" if land.counter else "Manage route" if land.contract else "Open trade" if land.owned else "Negotiate trade"
	k.button(box,caption,20,665,346,50,select.bind(g,i,"Trade"),"gold","Cart")
	k.button(box,"Build in "+spec.city if land.owned else "Visit "+spec.city,20,720,346,51,g.visit.bind(i),"button","Build")

