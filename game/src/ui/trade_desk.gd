extends RefCounted

const Trade = preload("../world/trade.gd")

static func direction(g,i,buy):
	g.atlas.draft.buy = buy
	g.atlas.draft.price = Trade.draft(g.sim,i,buy).price
	g.refresh()

static func adjust(g,key,step):
	var offer = g.atlas.draft
	match key:
		"price": offer.price = clampi(offer.price+step,1,12)
		"units": offer.units = clampi(offer.units+step,1,g.rules.provinces.caravans.capacity)
		"term":
			var index = Trade.TERMS.find(offer.term)
			offer.term = Trade.TERMS[clampi(index+step,0,Trade.TERMS.size()-1)]
	g.refresh()

static func stepper(g,box,y,title,key,locked):
	var k = g.hud
	var offer = g.sim.s.realm.lands[g.atlas.selected].counter.terms if locked else g.atlas.draft
	k.text(box,title,24,y,175,17,k.MUTED,43)
	k.text(box,str(offer[key]),242,y,67,22,k.PALE,43,true,true)
	if locked: return
	k.button(box,"−",193,y,47,43,adjust.bind(g,key,-1),"button","",23)
	k.button(box,"+",312,y,47,43,adjust.bind(g,key,1),"button","",23)

static func deal(g,i,action):
	var message = ""
	match action:
		"sign": message = Trade.propose(g.sim,i,g.atlas.draft)
		"accept": message = Trade.propose(g.sim,i,{},true)
		"decline": message = Trade.decline(g.sim,i)
		"cancel": message = Trade.cancel(g.sim,i)
		"charter": message = g.sim.realm.charter(g.sim,i)
		"steward": message = g.sim.realm.toggle(g.sim,i)
	if action in ["decline","cancel"]: g.atlas.draft = Trade.draft(g.sim,i)
	g.atlas.result(g,message)

static func draw(g,box,i):
	var k = g.hud
	var s = g.sim.s
	var land = s.realm.lands[i]
	var spec = g.rules.provinces.towns[i]
	if land.contract:
		active_route(g,box,i)
		return
	var locked = not land.counter.is_empty()
	var offer = land.counter.terms if locked else g.atlas.draft
	var quote = Trade.quote(g.sim,i,offer)
	var good = g.rules.provinces.GOODS[quote.good].to_lower()
	var town = s.towns[i]
	var home = s.towns[0]
	var buy = offer.buy
	if locked:
		k.text(box,"Counteroffer   •   %d seasons left"%(land.counter.until-s.season),22,165,341,20,k.GOLD,46,true,true)
	else:
		for j in 2:
			var item = Trade.cargo(g.sim,i,j==0)
			var title = ("Buy " if j==0 else "Sell ")+g.rules.provinces.GOODS[item].to_lower()
			k.button(box,title,19+j*175,168,173,46,direction.bind(g,i,j==0),"plum" if buy==(j==0) else "button",g.atlas.ICONS[item],16)
	var path = g.NAMES[i]+"  →  Reedbank" if buy else "Reedbank  →  "+g.NAMES[i]
	k.text(box,path,21,221,345,21,k.PALE,39,true,true)
	k.text(box,"%s   •   Travel time   %d %s"%[good.capitalize(),spec.travel,"season" if spec.travel==1 else "seasons"],22,257,342,16,k.MUTED,30,false,true)
	k.rule(box,21,298,343)
	stepper(g,box,312,"Units per season","units",locked)
	if land.owned: k.ledger(box,24,366,337,"Coins per unit","Free",k.GREEN)
	else: stepper(g,box,362,"Coins per unit","price",locked)
	stepper(g,box,412,"Seasons","term",locked)
	k.rule(box,21,471,343)
	k.ledger(box,24,478,337,"Caravan space free","%d / %d"%[Trade.free_capacity(g.sim),g.rules.provinces.caravans.capacity])
	k.ledger(box,24,511,337,"In seller’s stores","%d %s"%[(town if buy else home)[quote.good],good])
	k.ledger(box,24,544,337,"Buyer’s treasury","%d coins"%(home if buy else town).coins)
	k.ledger(box,24,577,337,"Per departure","Free" if land.owned else "%d coins"%(offer.units*offer.price),k.GOLD)
	var response = "Your steward will send supplies without payment."
	if not land.owned:
		var verdict = "Agrees" if quote.gap<=0 else "Will counter" if quote.gap==1 else "Will refuse"
		var id = g.sim.realm.delegate(g.sim,i)
		var person = s.dynasty.people[id].name
		response = "%s %s. Standing %d. Six seasons or more improve the price."%[person,verdict.to_lower(),Trade.standing(g.sim,i).value]
	if locked: response = "Accept the delegate’s terms or decline to make a new offer."
	var hold = Trade.obstruction(g.sim,i,{"buy":buy,"price":quote.price,"units":offer.units,"good":quote.good})
	if hold: response = hold+" The term still runs if a departure is missed."
	if locked and (land.counter.good!=quote.good or land.counter.travel!=spec.travel or quote.gap>0):
		quote.error = "Conditions changed. Decline to reopen terms."
	k.prose(box,quote.error if quote.error else response,24,613,338,85,16,k.RED if quote.error else k.PALE)
	if locked:
		k.button(box,"Decline",20,710,153,58,deal.bind(g,i,"decline"))
		k.button(box,"Accept terms",176,710,189,58,deal.bind(g,i,"accept"),"gold","feather")
	else:
		var btn = k.button(box,"Open supply route" if land.owned else "Send offer",20,710,346,58,deal.bind(g,i,"sign"),"gold","feather")
		if quote.error: btn.modulate = Color("aca3a1")
		btn.tooltip_text = "Supplies and coins leave at departure. The seller is paid on arrival."

static func eta(s,trip):
	var remaining = trip.due-s.season
	if remaining<=0: return "Stores full"
	return "Next season" if remaining==1 else "In %d seasons"%remaining

static func active_route(g,box,i):
	var k = g.hud
	var s = g.sim.s
	var land = s.realm.lands[i]
	var route = land.contract
	var good = g.rules.provinces.GOODS[route.good].to_lower()
	k.text(box,"Trade route",25,171,336,23,k.GOLD,36,true)
	var path = g.NAMES[i]+"  →  Reedbank" if route.buy else "Reedbank  →  "+g.NAMES[i]
	k.text(box,path,24,211,338,19,k.PALE,35,true)
	k.ledger(box,24,258,337,"Seasonal load","%d %s"%[route.units,good])
	k.ledger(box,24,296,337,"Per departure","%d coins"%(route.units*route.price),k.GOLD)
	k.ledger(box,24,334,337,"Seasons left",route.end-s.season)
	k.prose(box,land.last,24,377,338,55,17,k.GREEN if land.last.begins_with("Dispatched") else k.GOLD)
	k.rule(box,21,449,344)
	var trips = Trade.shipments(s,i)
	k.text(box,"On the road   •   %d"%trips.size(),24,462,338,21,k.GOLD,43,true)
	for j in mini(3,trips.size()):
		var trip = trips[j]
		k.ledger(box,24,515+j*35,337,"%d %s"%[trip.amount,g.rules.provinces.GOODS[trip.good].to_lower()],eta(s,trip))
	var help = "Closing this route stops future departures. Caravans already on the road continue to their destination."
	if trips.size()>3: help = "Open Caravans for the full list. Closing this route stops future departures."
	k.prose(box,help,23,625,339,79,16,k.MUTED)
	k.button(box,"Close route",20,715,346,53,deal.bind(g,i,"cancel"),"plum","Cart")

static func charter(g,box,i):
	var k = g.hud
	var s = g.sim.s
	var land = s.realm.lands[i]
	var cfg = g.rules.provinces.caravans
	if land.owned:
		k.text(box,"House territory",24,174,340,24,k.GOLD,40,true)
		k.prose(box,"House "+s.clan+" owns "+g.NAMES[i]+". Trade routes with Reedbank now move supplies for free.",24,227,336,98,18,k.PALE)
		k.ledger(box,24,341,337,"Construction","Steward" if land.auto else "Manual",k.GREEN)
		k.prose(box,"The local steward uses this town’s treasury and chooses projects for its "+s.towns[i].orders.priority.to_lower()+" priority.",24,393,337,93,17)
		k.button(box,"Stop steward" if land.auto else "Delegate construction",20,505,346,55,deal.bind(g,i,"steward"),"plum","Clan")
		k.button(box,"Build in "+g.NAMES[i],20,713,346,55,g.visit.bind(i),"gold","Build")
		return
	var opinion = Trade.standing(g.sim,i)
	k.text(box,"Town charter",23,165,338,24,k.GOLD,43,true)
	k.prose(box,"Transfer this territory to House "+s.clan+". Gain building rights and free transfers with Reedbank.",24,209,337,83,17,k.PALE)
	k.rule(box,21,306,344)
	k.ledger(box,24,319,337,"Deliveries","%d / %d"%[land.delivered,cfg.charter_deliveries],k.GREEN if land.delivered>=cfg.charter_deliveries else k.GOLD)
	k.ledger(box,24,357,337,"Standing","%d / %d"%[opinion.value,cfg.charter_standing],k.GREEN if opinion.value>=cfg.charter_standing else k.GOLD)
	k.ledger(box,24,395,337,"Reedbank treasury","%d coins"%s.towns[0].coins)
	k.rule(box,21,445,343)
	k.text(box,"Standing with the delegate",24,460,340,20,k.GOLD,37,true)
	for j in opinion.parts.size():
		var key = opinion.parts.keys()[j]
		k.ledger(box,24,503+j*29,337,key,"%+d"%opinion.parts[key])
	var issue = g.sim.realm.charter_error(g.sim,i)
	k.prose(box,issue if issue else "Ready for your seal. The transfer is permanent.",23,649,340,52,16,k.RED if issue else k.GREEN)
	var btn = k.button(box,"Sign charter   •   %d coins"%cfg.charter_price,20,713,346,55,deal.bind(g,i,"charter"),"gold","feather")
	if issue: btn.modulate = Color("aca3a1")

static func page(g,delta):
	g.atlas.offset += delta
	g.refresh()

static func history(g,box,house):
	var k = g.hud
	var s = g.sim.s
	k.text(box,"House records" if house else "Caravans & dispatches",20,18,346,24,k.GOLD,50,true,true)
	var rows = []
	if house:
		for line in s.memories: rows.append(["House "+s.clan,line,-1])
	else:
		for trip in s.realm.loads:
			var route = g.NAMES[trip.from]+" → "+g.NAMES[trip.to]
			var label = "%d %s   •   %d coins   •   %s"%[trip.amount,g.rules.provinces.GOODS[trip.good].to_lower(),trip.paid,eta(s,trip)]
			rows.append([route,label,trip.land])
		for item in s.realm.history:
			var when = "%s   •   %s, Y%d"%[g.NAMES[item.city],k.SEASONS[item.season%4],1+floori(item.season/4.0)]
			rows.append([when,item.text,item.city])
	if not rows: k.prose(box,"Select a neighbouring town and negotiate a route. Caravans depart at the next change of season.",27,104,332,125,18,k.PALE)
	var pages = maxi(1,ceili(rows.size()/6.0))
	var index = posmod(g.atlas.offset,pages)
	for j in mini(6,rows.size()-index*6):
		var row = rows[index*6+j]
		var y = 81+j*100
		k.rule(box,22,y,342)
		k.text(box,row[0],23,y+5,291,17,k.GREEN if not house and index*6+j<s.realm.loads.size() else k.GOLD,28,true)
		k.prose(box,row[1],23,y+31,337,64,16,k.PALE)
		if row[2]>=0: k.button(box,"›",313,y+2,46,34,g.atlas.select.bind(g,row[2],"Trade"),"button","",20)
	k.button(box,"‹",21,694,64,40,page.bind(g,-1),"button","",24)
	k.text(box,"%d / %d"%[index+1,pages],92,694,202,18,k.GOLD,40,false,true)
	k.button(box,"›",302,694,64,40,page.bind(g,1),"button","",24)
	k.button(box,"Return to province",21,737,345,43,g.atlas.select.bind(g,g.atlas.selected),"gold","World",17)

