extends RefCounted

const F = preload("../settlement/freight.gd")
const C = preload("../settlement/catalog.gd")

static func on_map(g,t):
	var k = g.hud
	var enabled = t.has("freight")
	var active = g.estate=="Freight"
	k.button(g.ui,"Freight",10,443,152,48,g.toggle_freight,"gold" if active else "button","Cart",17).tooltip_text = "Freight buildings and deliveries  (F)"
	if not enabled or not active: return
	var f = t.freight
	var panel = k.panel(g.ui,338,84,790,56,false)
	var goods = k.text(panel,"",18,8,395,17,k.PALE,40,true)
	k.button(panel,"Via storage" if f.via_store else "Direct",413,7,145,42,g.toggle_routing,"plum","Warehouse",16).tooltip_text = "Change food routing priority. Existing carts finish their trips."
	k.button(panel,["Paused","1×","2×","3×"][f.speed],561,7,93,42,g.cycle_speed,"button","",17).tooltip_text = "Cart and workshop speed. Click to switch between 1×, 3× and pause."
	var auto = k.button(panel,"",657,7,121,42,g.toggle_clock,"gold" if g.auto_seasons else "button")
	auto.tooltip_text = "Auto seasons every 45 seconds of freight time while viewing this town in Freight mode."
	g.timer_label = k.text(auto,"Manual",3,1,115,16,"301e17" if g.auto_seasons else k.PALE,40,true,true)
	g.live.append(func():
		var totals = {"grain":0,"flour":0,"bread":0}
		for stock in f.stores.values():
			for good in totals: totals[good] += stock.get(good,0)
		goods.text = "Grain %d    Flour %d    Bread %d    Carts %d"%[totals.grain,totals.flour,totals.bread,f.trips.size()])
	panel.tooltip_text = "Stocks at buildings exclude cargo in transit. Click a cart to see its route."

static func guide(g,t,task):
	var k = g.hud
	var f = t.freight
	k.icon(task,"Cart",17,17,28)
	k.text(task,"Haulage",57,12,230,21,k.GOLD,39,true)
	k.rule(task,20,56,272)
	var routes = k.text(task,"",19,62,281,15,k.PALE,99)
	g.live.append(func():
		var entries = []
		for job in f.trips:
			if entries.size()==4: break
			entries.append("%d %s   →   %s"%[job.amount,job.good,C.title(t.cells[job.to])])
		if not entries:
			entries = ["Farm → mill → bakery → market","Join loading bays with roads.","Advance to harvest new crops."]
		routes.text = "\n".join(entries))

static func site(g,t,p,box):
	var k = g.hud
	var kind = t.cells[p]
	var f = t.freight
	var stock = k.prose(box,"",20,112,251,58,16,k.GOLD)
	var status = k.prose(box,"",20,170,253,59,15,k.MUTED)
	g.live.append(func():
		var items = []
		for good in F.GOODS:
			var count = F.qty(t,p,good)
			if count: items.append("%d %s"%[count,good])
		stock.text = "Stock   "+(" · ".join(items) if items else "Empty")
		var incoming = []
		for good in F.GOODS:
			var n = F.inbound(t,p,good)
			if n: incoming.append("%d %s"%[n,good])
		var text = ""
		var haul = g.sim.logistics
		if not haul.network.stops.has(p): text = "Needs a road beside this building."
		elif incoming: text = "Arriving   "+" · ".join(incoming)
		elif kind in F.PRODUCT and F.qty(t,p,F.PRODUCT[kind])>0:
			if haul.destination(t,p,F.PRODUCT[kind]).is_empty(): text = "Waiting for a reachable buyer or free storage."
			else: text = "Loading the next cart."
		elif kind in F.INPUT:
			var made = f.processed.get(p,0)
			var quota = g.sim.economy.amount(t,p)
			text = "%d / %d made. "%[made,quota]+("Season complete." if made>=quota else "Uses "+F.INPUT[kind]+".")
		elif kind=="Warehouse": text = "Food capacity %d per type. Materials go to town stock."%haul.limit(t,p,"grain")
		elif kind=="Granary": text = "Grain reserve for connected mills."
		elif kind=="Market": text = "Feeds homes within %d lots."%g.sim.economy.radius(t,p)
		else: text = "Produces once per season."
		status.text = text)

static func card(g,t,box):
	var k = g.hud
	k.icon(box,"Cart",19,15,37)
	k.text(box,"Freight routes",67,14,205,21,k.GOLD,42,true)
	k.rule(box,20,61,250)
	k.prose(box,"Send grain to a mill, flour to a bakery and bread to a market. All four sites must face connected roads.",20,72,252,116,17,k.PALE)
	k.prose(box,"A warehouse buffers food and receives construction goods. Advance a season to harvest.",20,192,252,101,16,k.MUTED)
	k.button(box,"Hide freight",18,291,257,43,g.toggle_freight,"button","Cart",17)

static func legacy_card(g,box):
	var k = g.hud
	k.text(box,"Enable freight?",19,18,249,22,k.GOLD,45,true)
	k.prose(box,"This save uses the earlier shared economy. Enabling carts turns stored grain into provisions. Future harvests and materials will need roads and processors.",19,75,254,178,17,k.PALE)
	k.button(box,"Enable for this town",18,282,257,49,g.enable_freight,"gold","Cart",17)
