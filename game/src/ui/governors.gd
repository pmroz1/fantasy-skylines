extends RefCounted

const Orders = preload("../governance/orders.gd")
const Projects = preload("../governance/projects.gd")
const C = preload("../settlement/catalog.gd")
const JOBS = {"sister":"Guild leader","doctor":"Physician","ward":"Steward"}
var role = ""
var index = 0
var reserving = false
var log_offset = -1
var previous = {}
var job = {}
var marker
var recenter = true

func enter(g):
	previous = {"town":g.town,"focus":g.board.focus,"zoom":g.board.zoom,"yaw":g.board.yaw}

func leave(g):
	var board = g.board
	var origin = previous.get("town",-1)
	board.mark_sites([],g.hud.GOLD)
	board.reset()
	if previous and previous.town==g.town:
		board.focus = previous.focus
		board.orbit(previous.yaw-board.yaw,previous.zoom-board.zoom)
	previous = {}
	if g.town!=origin:
		g.estate = "Peasants"
		g.tool = "Inspect"
		g.selection = g.OUTSIDE
		g.selected_street = -1
		g.district = -1
		g.districts_visible = not g.frontier()

func select_town(g):
	var t = g.sim.s.towns[g.town]
	role = t.governor if t.governor else "sister"
	index = 0
	log_offset = -1
	reserving = false
	recenter = true

func candidate(g,key):
	role = key
	index = 0
	recenter = true
	g.refresh()

func appoint(g):
	var t = g.sim.s.towns[g.town]
	if t.governor==role: g.status = Orders.dismiss(g.sim,g.town)
	else: g.status = g.sim.act(role,g.town)
	index = 0
	g.refresh()

func policy(g,key,value):
	g.status = Orders.set_policy(g.sim,g.town,key,value)
	index = 0
	g.refresh()

func adjust(g,key,delta):
	var step = 25 if Input.is_key_pressed(KEY_SHIFT) else 5
	policy(g,key,clampi(g.sim.s.towns[g.town].orders[key]+delta*step,0,10000))

func browse(g,n):
	index = n
	g.refresh()

func confirm(g):
	var t = g.sim.s.towns[g.town]
	if t.orders.queued:
		t.orders.queued = {}
		g.status = "One-time approval cancelled."
	elif job: g.status = Orders.approve(g.sim,g.town,job)
	index = 0
	g.refresh()

func reservations(g):
	reserving = not reserving
	g.refresh()

func logbook(g,n):
	log_offset = n
	g.refresh()

func position_marker(g):
	if not is_instance_valid(marker): return
	var target = g.board.camera.unproject_position(g.Streets.world(job.lot,.08))
	marker.position = target-Vector2(103,112)
	marker.visible = not reserving and Rect2(616,282,312,417).has_point(target)

func map_input(event,g):
	if log_offset>=0: return
	if event is InputEventMouseMotion:
		if event.button_mask & MOUSE_BUTTON_MASK_MIDDLE:
			g.board.pan(event.relative)
			position_marker(g)
		elif reserving:
			var p = g.board.pick(event.position)
			g.board.highlight(p,p not in g.sim.s.towns[g.town].orders.protected)
	elif event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN:
				g.board.orbit(0,-1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1)
				position_marker(g)
			MOUSE_BUTTON_LEFT:
				if reserving:
					g.status = Orders.protect(g.sim,g.town,g.board.pick(event.position))
					index = 0
					g.refresh()
			MOUSE_BUTTON_RIGHT:
				if reserving: reservations(g)

func draw(g):
	var k = g.hud
	var s = g.sim.s
	var t = s.towns[g.town]
	var cfg = g.rules.governors
	var roster = g.sim.dynasty.council(s.dynasty).slice(1)
	if g.sim.dynasty.officer(s.dynasty,role) not in roster: role = "sister"
	var plan = Orders.plan(g.sim,g.town,role)
	var approved = t.governor==role and not t.orders.queued.is_empty()
	if index>=plan.options.size(): index = 0
	job = t.orders.queued if approved else plan.options[index] if plan.options else {}
	marker = null
	g.board.mark_sites(t.orders.protected.keys(),"74e4e6")
	if log_offset>=0:
		draw_history(g,t.orders.ledger)
		return
	if job:
		g.board.add_marks(job.roads,"ffb65f")
		if job.spur: g.board.show_path(job.spur,"ffb65fb0")
		g.board.add_marks([job.lot],"fff28c")
		if not reserving:
			var board = g.board
			board.orbit(0,14.2-board.zoom)
			board.focus += g.Streets.world(job.lot)-board.ground(Vector2(769,439))
			board.orbit(0,0)
			marker = k.panel(g.ui,0,0,206,64,false)
			marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
			k.icon(marker,job.kind,12,16,30)
			k.text(marker,C.title(job.kind),50,4,146,18,k.PALE,29,true)
			k.text(marker,"Row %d   •   Col %d"%[job.lot.y+1,job.lot.x+1],50,31,147,14,k.GOLD,25)
			position_marker(g)
	elif recenter: g.board.reset()
	recenter = false
	for i in 2:
		k.button(g.ui,g.NAMES[i],177+i*166,150,162,50,g.open_governors.bind(i),"gold" if g.town==i else "button","",18)
	draw_candidates(g,roster,cfg)
	draw_orders(g,plan,approved)
	draw_log(g,t.orders)
	k.button(g.ui,"To city",10,443,152,48,g.change_page.bind("Build"),"button","Build",17)

func draw_candidates(g,roster,cfg):
	var k = g.hud
	var s = g.sim.s
	var d = s.dynasty
	var t = s.towns[g.town]
	var box = k.panel(g.ui,177,210,328,456)
	k.text(box,"City governors",15,10,298,25,k.GOLD,43,true,true)
	k.text(box,"In office   •   "+k.governor(g,g.town),17,53,294,17,k.PALE,32,false,true)
	k.rule(box,17,93,294)
	for j in roster.size():
		var id = roster[j]
		var p = d.people[id]
		var key = g.sim.dynasty.ROLES[g.sim.dynasty.seat(d,id)]
		var selected = key==role
		var b = k.button(box,"",15,106+110*j,298,103,candidate.bind(g,key),"plum" if selected else "button")
		k.likeness(b,s,id,9,13,76,selected)
		k.text(b,p.name+("   •   In office" if t.governor==key else ""),94,6,193,18,k.PALE,30,true)
		k.text(b,JOBS[key]+"   •   "+cfg.speciality(key,p.traits),94,38,195,15,k.GOLD,26)
		k.text(b,"Trust %d    •    %s"%[s.trust[key],p.traits[0]],94,66,195,15,k.MUTED,25)
		b.tooltip_text = g.sim.dynasty.full(p)+"   •   "+", ".join(p.traits)+"\n"+g.Court.ABILITIES[g.sim.dynasty.seat(d,id)-1]
	var a = k.panel(g.ui,177,679,328,204)
	var holding = t.governor==role
	var other = g.NAMES[1-g.town]
	var person = d.people[g.sim.dynasty.officer(d,role)]
	k.text(a,"   /   ".join(person.traits),14,11,300,18,k.GOLD,35,true,true)
	var msg = g.Court.ABILITIES[g.rules.PEOPLE.find(role)]
	if holding: msg = "Taking control cancels approvals and costs 5 trust and 3 affection."
	elif s.towns[1-g.town].governor==role: msg = "Moving "+person.name+" here vacates "+other+"."
	elif t.governor: msg = "Replacing "+k.governor(g,g.town)+" costs 5 trust and 3 affection."
	k.prose(a,msg,20,50,290,73,16,k.PALE)
	var title = "Take control" if holding else "Appoint "+person.name
	k.button(a,title,16,132,296,53,appoint.bind(g),"button" if holding else "gold","Clan",19)

func stepper(g,box,y,title,key,value):
	var k = g.hud
	k.text(box,title,20,y,149,16,k.MUTED,44)
	for delta in [-1,1]:
		var fn
		if key=="priority":
			var choices = g.rules.governors.PRIORITIES
			var next = choices[wrapi(choices.find(value)+delta,0,choices.size())]
			fn = policy.bind(g,key,next)
		else: fn = adjust.bind(g,key,delta)
		var btn = k.button(box,"‹" if delta<0 else "›",159 if delta<0 else 313,y,43,43,fn,"button","",24)
		btn.tooltip_text = "Personal follows the governor’s preferences. Growth also permits promotion to townspeople." if key=="priority" else "Change by 5 coins. Hold Shift to change by 25."
	k.text(box,str(value),202,y,111,17,k.GOLD,43,true,true)

func draw_orders(g,plan,approved):
	var k = g.hud
	var t = g.sim.s.towns[g.town]
	var order = t.orders
	var box = k.panel(g.ui,1052,150,375,733)
	k.text(box,"Governor’s orders",15,11,345,24,k.GOLD,42,true,true)
	k.rule(box,20,59,335)
	for j in 2:
		var mode = ["Auto","Review"][j]
		var b = k.button(box,["Automatic","Review each"][j],17+172*j,72,168,45,policy.bind(g,"mode",mode),"gold" if mode==order.mode else "button","",17)
		b.tooltip_text = "Build the highest ranked affordable project each season." if j==0 else "Only undertake projects you approve."
	stepper(g,box,128,"Priority","priority",order.priority)
	stepper(g,box,180,"Seasonal limit","ceiling",order.ceiling)
	stepper(g,box,232,"Keep in reserve","reserve",order.reserve)
	var can_spend = maxi(0,mini(order.ceiling,t.coins-order.reserve))
	k.text(box,"%d coins available    •    %d in town"%[can_spend,t.coins],13,285,349,16,k.GREEN,31,false,true)
	k.rule(box,19,325,337)
	var amount = plan.options.size()
	var heading = "Approved" if approved else "Proposal %d / %d"%[index+1,amount] if amount else "Holding funds"
	if amount>1 and not approved:
		k.button(box,"‹",16,338,46,43,browse.bind(g,posmod(index-1,amount)),"button","",23)
		k.button(box,"›",313,338,46,43,browse.bind(g,(index+1)%amount),"button","",23)
	k.text(box,heading,64,337,247,20,k.GOLD,44,true,true)
	if job:
		k.text(box,Projects.title(job),15,389,345,22,k.PALE,38,true,true)
		k.text(box,Projects.cost_text(job.cost),12,430,351,16,k.GOLD,31,false,true)
		var access = "Includes %d road lots."%job.roads.size() if job.roads else "No new road needed."
		if job.roads.size()==1: access = "Includes one road lot."
		k.prose(box,job.why+" "+access,22,469,331,84,17,k.PALE)
		var note = "%s   •   Priority score %d"%[job.category,job.score]
		k.text(box,note,13,560,349,16,k.MUTED,32,false,true)
		var parts = []
		for key in job.parts: parts.append("%s  +%d"%[key,job.parts[key]])
		var detail = k.place(box,Control.new(),13,559,349,34)
		detail.tooltip_text = "\n".join(parts)
		if plan.blocked and plan.blocked[0].score>=job.score:
			k.prose(box,plan.hold,21,597,333,49,15,k.RED)
		elif amount>1 and not approved:
			var alt = plan.options[1 if index==0 else 0]
			k.text(box,"%s   •   %d points"%[Projects.title(alt),alt.score],14,601,347,16,k.GOLD,41,false,true)
		else: k.text(box,"One project per season",18,601,339,16,k.MUTED,41,false,true)
	else:
		k.prose(box,plan.hold,24,396,327,119,19,k.PALE)
		k.prose(box,"Try adjusting the budget or releasing reserved land. The governor will wait until a project fits.",24,519,327,112,17)
	k.rule(box,20,652,335)
	var title = "Cancel approval" if approved else "Approve next season"
	if not job: title = "No work planned"
	elif t.governor!=role: title = "Appoint to enable"
	elif order.mode=="Auto" and index==0 and not approved: title = "Automatic next season"
	var btn = k.button(box,title,18,666,339,49,confirm.bind(g),"plum" if approved else "gold","feather",17)
	btn.disabled = not job or t.governor!=role or (order.mode=="Auto" and index==0 and not approved)
	if btn.disabled: btn.modulate.a = .66

func draw_log(g,order):
	var k = g.hud
	var box = k.panel(g.ui,519,679,519,204)
	k.text(box,"Works ledger",18,8,282,21,k.GOLD,47,true)
	k.button(box,"History",361,12,141,42,logbook.bind(g,0),"button","feather",16)
	k.rule(box,20,63,479)
	var text = "No work commissioned yet. Compare the candidates or reserve lots on the map."
	if order.ledger:
		var entry = order.ledger[0]
		text = "S%d   •   %s   •   %s"%[entry.season+1,entry.name,entry.text]
	k.prose(box,text,21,69,482,58,16,k.PALE)
	k.button(box,"Done" if reserving else "Reserve lots",18,137,226,48,reservations.bind(g),"gold" if reserving else "plum","Inspect",17)
	k.text(box,"%d lots protected"%order.protected.size(),254,137,244,16,k.MUTED,48,false,true)
	if reserving:
		var hint = k.panel(g.ui,519,590,519,79,false)
		k.prose(hint,"Click a lot to protect or release it. Blue lots are reserved. Middle drag to pan and scroll to zoom.",16,7,489,64,16,k.GOLD)

func draw_history(g,entries):
	var k = g.hud
	var box = k.panel(g.ui,223,150,1116,734)
	k.text(box,g.NAMES[g.town]+"   •   Works ledger",30,18,739,28,k.PALE,44,true)
	k.button(box,"Return",914,17,174,48,logbook.bind(g,-1),"plum")
	k.rule(box,23,81,1070)
	if not entries: k.text(box,"No work commissioned yet.",33,104,873,20,k.MUTED)
	for n in mini(entries.size()-log_offset,6):
		var entry = entries[log_offset+n]
		var y = 93+90*n
		k.likeness(box,g.sim.s,entry.id,28,y,70)
		k.text(box,"S%d    •    %s    •    %s"%[entry.season+1,entry.name,entry.text],117,y+1,955,19,k.GOLD,32,true)
		if entry.job:
			var a = entry.job
			k.text(box,"%s   •   Row %d, col %d   •   %s"%[a.why,a.lot.y+1,a.lot.x+1,Projects.cost_text(a.cost)],118,y+36,957,16,k.MUTED)
		k.rule(box,23,y+79,1068)
	var pages = maxi(1,ceili(entries.size()/6.0))
	k.button(box,"‹",377,651,63,48,logbook.bind(g,posmod(log_offset-6,pages*6)),"button","",25)
	k.text(box,"%d / %d"%[1+floori(log_offset/6.0),pages],451,648,217,18,k.GOLD,53,false,true)
	k.button(box,"›",681,651,63,48,logbook.bind(g,(log_offset+6)%(pages*6)),"button","",25)

