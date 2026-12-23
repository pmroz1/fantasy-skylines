extends RefCounted

const Districts = preload("../districts.gd")
const GUIDE = {
	"Inspect":"Select a structure to see its purpose. Drag with the middle mouse button to pan.",
	"Road":"Drag to curve a street. Ends snap to roads or bridge ramps. Click for one short link.",
	"Bridge":"Span a river tile. Connect roads on both banks before carts can cross.",
	"House":"East bank. Homes need a connected road and a well within three tiles.",
	"Farm":"West bank. Attach to a road to deliver grain to the crossing.",
	"Well":"East bank. Supplies homes within three tiles, including diagonals in range.",
	"Market":"East bank. Connect at least one market to the road network to deliver grain.",
	"Granary":"West bank. Connect it to store surplus grain between seasons.",
	"Timber":"West bank. Connected timber yards earn 2 coins and use freight capacity.",
	"Remove":"Clear a building or a whole drawn street. Hubs and charter bridges are protected."}

static func draw(g):
	var k = g.hud
	var t = g.sim.s.towns[g.town]
	var r = g.sim.report(g.town)
	var panel = k.panel(g.ui,1151,89,281,334)
	k.icon(panel,"Build",20,21,39)
	k.text(panel,g.NAMES[g.town],63,14,114,21,k.PALE,36,true)
	k.button(panel,"Govern",175,19,92,42,g.open_governors.bind(g.town),"plum","",16).tooltip_text = "Governor, spending and construction  (G)"
	k.text(panel,"Capital" if g.town==0 else "Hill town",72,48,184,16,k.GOLD,24)
	k.rule(panel,18,85,245)
	k.ledger(panel,20,94,241,"Governor",k.governor(g,g.town),k.GOLD)
	k.ledger(panel,20,127,241,"Linked bridges",r.bridges)
	k.ledger(panel,20,160,241,"Dry or cut off",r.inactive,k.RED if r.inactive else k.GREEN)
	k.ledger(panel,20,193,241,"Grain "+("imports" if g.town==0 else "exports"),g.sim.shipments())
	k.rule(panel,18,237,245)
	var ratio = float(r.fed)/maxi(1,r.need)
	k.ledger(panel,20,247,241,"Food access","%d%%"%roundi(ratio*100),k.GREEN if ratio==1 else k.GOLD)
	k.bar(panel,20,290,241,ratio,k.GREEN if ratio==1 else k.GOLD)
	draw_selection(g,t,r)
	var quest = k.panel(g.ui,10,627,322,129)
	k.icon(quest,"grain",17,17,28)
	k.text(quest,"Founding pledge",57,13,242,21,k.GOLD,35,true)
	var goal = "Feed Reedbank for a season."
	if g.sim.s.has("kept"): goal = "Kept. Reedbank ate well."
	var capital = g.sim.report(0)
	var b = g.rules.balance
	k.text(quest,goal,20,50,290,17,k.PALE)
	k.bar(quest,20,95,193,1.0 if g.sim.s.has("kept") else float(capital.fed)/maxi(capital.need,4*b.households))
	var count = "Kept" if g.sim.s.has("kept") else "%d / %d"%[capital.fed,maxi(capital.need,b.households*4)]
	k.text(quest,count,218,82,91,16,k.GOLD,32,false,true)
	var guide = k.panel(g.ui,344,702,795,54,false)
	guide.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.hint = k.text(guide,g.controls(),12,6,771,17,k.PALE,41,false,true)
	var toolbar = k.panel(g.ui,141,771,1158,119)
	for j in GUIDE.size():
		var id = GUIDE.keys()[j]
		var active = g.tool==id
		var cell = k.button(toolbar,"",15+j*113,12,111,95,g.choose.bind(id),"gold" if active else "button")
		var tint = "241509" if active else k.PALE
		k.icon(cell,id,39,10,33,active)
		k.text(cell,id,3,44,105,18,tint,23,true,true)
		var price = str(g.sim.price(g.town,id))+" coins" if id in g.rules.BUILDINGS else ("No refund" if id=="Remove" else "Select")
		k.text(cell,price,3,66,105,14,"482c15" if active else k.GOLD,20,false,true)
		cell.tooltip_text = GUIDE[id]


static func draw_selection(g,t,r):
	var k = g.hud
	var group = g.district
	var points = []
	var tint = k.GOLD
	if group>=0:
		tint = Districts.COLOURS[group]
		for p in t.cells:
			if Districts.group(t.cells[p])==group: points.append(p)
	elif g.tool=="Inspect" and t.cells.has(g.selection):
		points.append(g.selection)
	g.board.mark_sites(points,tint)
	var show = g.tool=="Inspect" and g.districts_visible
	k.button(g.ui,"Districts",10,446,152,47,g.toggle_districts,"plum" if show else "button","star",17).tooltip_text = "Toggle district labels  (D)"
	if show:
		for i in 3:
			var title = Districts.NAMES[i]+"   ·   Lv "+str(r.districts[i].level)
			var btn = k.button(g.ui,title,0,0,193,44,g.select_district.bind(i),"gold" if group==i else "button",Districts.SYMBOLS[i],16)
			btn.tooltip_text = ", ".join(Districts.MEMBERS[i])
			g.badges.append(btn)
		move_badges(g)
	if group>=0:
		district_panel(g,r.districts[group],group)
		return
	if g.tool=="Inspect" and g.selected_street>=0:
		var card = k.panel(g.ui,1151,435,281,210)
		k.text(card,"Street",20,14,240,23,k.GOLD,40,true)
		var linked = r.network.connected.has(g.selected_street)
		k.text(card,"Linked to hub" if linked else "Disconnected",20,66,235,18,k.GREEN if linked else k.RED)
		k.prose(card,"Drag another road to this one to join them. Remove clears a whole stroke.",20,101,239,90)
		return
	if g.tool=="Inspect" and t.cells.has(g.selection) and t.cells[g.selection]!="Road":
		site_panel(g,t,r)
		return
	var side = k.panel(g.ui,1151,435,281,250)
	var name = g.tool
	var site = g.tool=="Inspect" and t.cells.has(g.selection)
	if site: name = t.cells[g.selection]
	k.icon(side,name,19,17,34)
	k.text(side,name,64,15,193,23,k.GOLD,38,true)
	k.rule(side,18,64,245)
	var message = GUIDE[name]
	var b = g.rules.balance
	match name:
		"Farm": message += " Harvest  +%d."%b.food
		"House": message += " Adds %d households."%b.households
		"Granary": message += " Capacity  %d."%b.food
		"Bridge": message += " Capacity  %d."%b.crossing
		"Timber": message += " Freight  %d."%b.freight
	k.prose(side,message,20,70,242,104,17,k.PALE)
	if site:
		var caption = "Row %d   •   Column %d" % [g.selection.y+1,g.selection.x+1]
		if t.charters.has(g.selection): caption = "Toll ends in %d seasons"%(t.charters[g.selection]-g.sim.s.season)
		k.text(side,caption,20,185,239,16,k.GOLD,38)
	elif name in ["Inspect","Remove"]:
		k.button(side,"Reset view",20,184,241,44,g.reset_camera,"button","Inspect")
	else:
		k.ledger(side,20,184,241,"Per length" if name=="Road" else "Build cost",str(g.sim.price(g.town,name))+" coins",k.GOLD)

static func move_badges(g):
	var anchors = [Vector3(-3.52,1.48,-2.85),Vector3(0,.88,-2.52),Vector3(3.1,1.47,-2.76)]
	for i in g.badges.size():
		var pos = g.board.camera.unproject_position(anchors[i])-Vector2(96,22)
		var btn = g.badges[i]
		btn.position = pos
		btn.visible = pos.x>165 and pos.x<952 and pos.y>141 and pos.y<650

static func district_panel(g,d,i,box=null):
	var k = g.hud
	var panel = box if box else k.panel(g.ui,1151,435,281,323)
	k.text(panel,Districts.NAMES[i],20,13,170,22,k.GOLD,40,true)
	k.text(panel,"Lv "+str(d.level),202,14,64,18,Districts.COLOURS[i],38,true)
	k.rule(panel,19,59,245)
	k.ledger(panel,20,68,239,"Active sites","%d / %d"%[d.working,d.total])
	k.ledger(panel,20,100,239,"Upgrades",d.steps)
	var benefit = Districts.reward(i,d.bonus) if d.bonus else "Lv 2   "+Districts.reward(i,g.rules.balance.district[Districts.KEYS[i]])
	if box and i==1:
		benefit = "+%d grain storage"%d.bonus if d.bonus else "Lv 2   +%d grain storage"%g.rules.balance.district.Freight
	k.text(panel,benefit,20,138,245,15,k.GREEN if d.bonus else k.GOLD)
	k.prose(panel,Districts.goal(d.level),20,175,241,65,17,k.PALE)
	k.prose(panel,"Sites   •   "+", ".join(Districts.MEMBERS[i]),20,241,242,65,16,k.GOLD)

static func site_panel(g,t,r):
	var p = g.selection
	var k = g.hud
	var kind = t.cells[p]
	var level = t.levels.get(p,1)
	var b = g.rules.balance
	var i = Districts.group(kind)
	var panel = k.panel(g.ui,1151,435,281,323)
	k.icon(panel,kind,20,17,32)
	k.text(panel,kind,63,14,145,22,k.GOLD,39,true)
	k.text(panel,"Lv "+str(level),205,14,61,19,k.GOLD,39,true)
	k.rule(panel,20,61,241)
	var working = r.working.has(p)
	var state = "Operating"
	if not working:
		state = "No water" if r.dry.has(p) else "No road"
		if kind=="Bridge": state = "No access"
	k.ledger(panel,20,65,239,Districts.NAMES[i],state,k.GREEN if working else k.RED)
	var amount = g.sim.Town.output(t,p,b)
	var unit = Districts.UNITS[kind]
	k.text(panel,"%d %s"%[amount,unit],20,105,243,19,k.PALE)
	var caption = GUIDE[kind]
	if kind=="Timber": caption = "Uses %d freight per season. Disconnecting it frees capacity but costs income."%b.freight
	if kind=="Market": caption = "Markets enable deliveries. Sales income requires at least one fed household."
	if kind=="Well": caption = "Supplies all homes within this radius, even without a road."
	if t.charters.has(p): caption = "Family tolls end in %d seasons. The bridge cannot be removed until then."%(t.charters[p]-g.sim.s.season)
	k.prose(panel,caption,20,137,242,85,16,k.MUTED)
	var cost = g.sim.upgrade_price(g.town,p)
	if cost:
		k.text(panel,"Next   +%d %s"%[b.gain[kind],unit],20,220,241,16,k.GOLD)
		var enabled = working and t.coins>=cost
		var title = "Upgrade   •   %d coins"%cost
		if not working: title = "Restore service first"
		elif t.coins<cost: title = "Need %d coins"%cost
		var btn = k.button(panel,title,18,259,245,47,g.upgrade_site,"gold" if enabled else "button","",17)
		btn.disabled = not enabled
		if enabled:
			var after = g.sim.forecast(g.town,func(copy): copy.levels[p] = level+1)
			var forecast = "After upgrade     •     %d / %d fed     •     %d freight     •     %s Lv %d"%[after.fed,after.need,after.capacity,Districts.NAMES[i],after.districts[i].level]
			btn.mouse_entered.connect(func(): g.hint.text = forecast)
			btn.mouse_exited.connect(g.clear_hover)
	else:
		k.text(panel,"Fully upgraded",20,237,240,20,k.GREEN,48,true,true)

