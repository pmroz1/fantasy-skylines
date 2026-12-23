extends RefCounted

const Panels = preload("census_panels.gd")
const C = preload("../settlement/catalog.gd")
const Streets = preload("../streets.gd")
const TABS = ["Household","Neighbourhood","Taxes"]
const ICONS = ["House","Build","cash"]
const AREA = Rect2(171,132,875,445)

var home = null
var workplace = null
var tab = "Household"
var group = "Peasants"
var target = ""
var prior = {}
var pins = []
var leaders
var lines = []
var stamp
var center_view = false

func open(g):
	if g.page not in ["Build","Visit"] or not g.frontier(): return
	prior = {"page":g.page,"zoom":g.board.zoom,"yaw":g.board.yaw,"focus":g.board.focus}
	var t = g.sim.s.towns[g.town]
	tab = "Household" if t.homes else "Taxes"
	g.page = "Census"
	g.society_open = false
	g.district = -1
	g.selected_street = -1
	g.tool = "Inspect"
	var p = g.selection
	if p not in t.homes:
		var crew = g.sim.report(g.town).crews.get(p,{})
		if crew:
			select(g,crew.keys().front(),p)
			return
		p = t.homes.keys().front() if t.homes else null
	select(g,p)

func leave(g):
	g.page = prior.page
	g.board.focus = prior.focus
	g.board.yaw = prior.yaw
	g.board.orbit(0,prior.zoom-g.board.zoom)
	g.selection = home if home!=null else g.OUTSIDE
	pins.clear()
	lines.clear()
	leaders = null
	g.board.clear_path()
	g.board.mark_sites([],g.hud.GOLD)

func close(g):
	leave(g)
	g.refresh()

func select(g,p,site=null):
	home = p
	workplace = site
	target = ""
	if p!=null: group = g.sim.s.towns[g.town].homes[p].group
	center_view = true
	g.refresh()

func switch(g,name):
	tab = name
	center_view = true
	g.refresh()

func step(g,n):
	var ids = g.sim.s.towns[g.town].homes.keys()
	if ids: select(g,ids[posmod(ids.find(home)+n,ids.size())])

func trace(g,p):
	workplace = p
	center_view = true
	g.refresh()

func set_group(g,estate):
	group = estate
	g.refresh()

func rate(g,band):
	g.status = g.sim.economy.census.change_rate(g.sim,g.town,group,band)
	g.refresh()

func improve(g,kind):
	g.status = g.sim.economy.census.improve(g.sim,g.town,home,kind)
	g.refresh()

func title(g,estate):
	target = estate
	g.refresh()

func promote(g):
	g.status = g.sim.promote(g.town,home,target,true)
	group = g.sim.s.towns[g.town].homes[home].group
	g.estate = group
	g.refresh()

func changed(g):
	# A cart can supply bread while the census is open. Rebuild only
	# when those deliveries actually change the household accounts.
	var r = g.sim.report(g.town)
	return stamp!=hash(r.unmet)

func keyboard(g,key):
	match key:
		KEY_N,KEY_ESCAPE:
			close(g)
			return
		KEY_Q: g.board.orbit(-.32,0)
		KEY_E: g.board.orbit(.32,0)
		KEY_R: recenter(g)
	position_pins(g)

func map_input(event,g):
	if not event is InputEventMouseButton and not event is InputEventMouseMotion: return
	if event is InputEventMouseMotion:
		if event.button_mask & MOUSE_BUTTON_MASK_MIDDLE:
			g.board.pan(event.relative)
			position_pins(g)
		return
	if not event.pressed: return
	match event.button_index:
		MOUSE_BUTTON_RIGHT: close(g)
		MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN:
			g.board.orbit(0,-1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1)
			position_pins(g)
		MOUSE_BUTTON_LEFT:
			var p = g.board.pick(event.position,true)
			var t = g.sim.s.towns[g.town]
			if p in t.homes:
				select(g,p)
				return
			var crew = g.sim.report(g.town).crews.get(p,{})
			if crew:
				var members = crew.keys()
				var index = members.find(home)
				if workplace==p or index<0: index = (index+1)%members.size()
				select(g,members[index],p)
			elif p in t.cells:
				g.status = "No residents assigned to this site."
				g.refresh()

func recenter(g):
	if home==null:
		g.board.reset()
		return
	var end = workplace if workplace!=null and tab=="Household" else home
	var mid = (Vector2(home)+Vector2(end))*.5
	var size = clampf(home.distance_to(end)*1.95+5,10.8,26.0)
	g.board.yaw = .22
	g.board.orbit(0,size-g.board.zoom)
	g.board.focus += Streets.world(mid)-g.board.ground(AREA.get_center()+Vector2(0,40))
	g.board.orbit(0,0)

func pin(g,p,label,symbol,design,fn):
	var k = g.hud
	var b = k.button(g.ui,label,0,0,147,42,fn,design,symbol,16)
	pins.append({"p":p,"button":b})
	return b

func position_pins(g):
	if not is_instance_valid(leaders): return
	lines.clear()
	var boxes = []
	for item in pins:
		var b = item.button
		var point = g.board.camera.unproject_position(Streets.world(item.p,.59))
		b.visible = false
		if not AREA.has_point(point): continue
		for offset in [Vector2(0,-56),Vector2(0,-105),Vector2(0,73),Vector2(0,-154),Vector2(0,121)]:
			var rect = Rect2(point+offset-b.size*.5,b.size)
			if not AREA.encloses(rect): continue
			var overlap = false
			for occupied in boxes:
				if rect.grow(3).intersects(occupied):
					overlap = true
					break
			if overlap: continue
			boxes.append(rect)
			b.visible = true
			b.position = rect.position
			lines.append([point,rect.get_center()])
			break
	leaders.queue_redraw()

func paint_leaders():
	for ends in lines:
		leaders.draw_line(ends[0],ends[1],Color("271910ce"),3.5,true)
		leaders.draw_line(ends[0],ends[1],Color("ffe1a3"),1.45,true)
		leaders.draw_circle(ends[0],3.7,Color("271910"),true,-1,true)
		leaders.draw_circle(ends[0],2.2,Color("ffdf91"),true,-1,true)

func map(g,t,r):
	var k = g.hud
	pins.clear()
	leaders = k.deco(g.ui,0,0,1440,900)
	leaders.draw.connect(paint_leaders)
	if center_view:
		recenter(g)
		center_view = false
	g.board.mark_sites([],k.GOLD)
	if home==null: return
	var accounts = r.households.accounts
	var ward = r.households.locations[home]
	if tab=="Neighbourhood": g.board.add_marks(ward.homes,k.GREEN)
	else:
		var poor = []
		var well = []
		for p in t.homes:
			if p==home: continue
			if accounts[p].delta<0: poor.append(p)
			else: well.append(p)
		g.board.add_marks(poor,k.RED)
		g.board.add_marks(well,k.GREEN)
	g.board.add_marks([home],k.GOLD)
	var f = t.homes[home].family
	pin(g,home,f.name,"House","gold",select.bind(g,home)).tooltip_text = f.given+" "+f.name
	if tab=="Household" and workplace!=null:
		var path = g.board.commuters.paths.get(home,{}).get(workplace)
		if path:
			g.board.show_path(path,"ffe073b6")
			g.board.add_marks([workplace],"88e1ea")
		pin(g,workplace,C.title(t.cells[workplace]),t.cells[workplace],"plum",trace.bind(g,workplace))
	for p in t.homes:
		if p==home: continue
		var bill = accounts[p]
		var family = t.homes[p].family
		var b = pin(g,p,"%s  %+d"%[family.name,bill.delta],"","button",select.bind(g,p))
		b.tooltip_text = "%s %s   •   %d coins saved   •   %d jobs"%[family.given,family.name,family.cash,bill.assigned]
	position_pins(g)

func draw(g,r):
	var k = g.hud
	var t = g.sim.s.towns[g.town]
	stamp = hash(r.unmet)
	var accounts = r.households.accounts
	if home not in t.homes: home = t.homes.keys().front() if t.homes else null
	if home!=null:
		var jobs = accounts[home].jobs
		if workplace not in jobs: workplace = jobs.keys().front() if jobs else null
		var choices = C.NEXT.get(t.homes[home].group,[])
		if target not in choices: target = choices.front() if choices else ""
	map(g,t,r)
	k.button(g.ui,"To city" if g.sim.controls(g.town) else "To visit",10,443,152,48,close.bind(g),"gold","Build",17).tooltip_text = "Return to the city  (N or Escape)"
	k.button(g.ui,"Find home",10,496,152,48,keyboard.bind(g,KEY_R),"button","Inspect",16)
	var side = k.panel(g.ui,1055,94,374,792)
	var bottom = k.panel(g.ui,10,589,1036,297)
	for n in TABS.size():
		var label = TABS[n]
		k.button(bottom,label,17+n*208,15,204,46,switch.bind(g,label),"gold" if tab==label else "button",ICONS[n],17)
	k.text(bottom,g.NAMES[g.town]+"   •   "+str(t.homes.size())+" homes",648,15,362,19,k.GOLD,46,true,true)
	k.rule(bottom,20,73,996)
	if home!=null: Panels.family(g,side,t,r)
	else: Panels.empty(g,side)
	if tab=="Taxes": Panels.taxes(g,bottom,t,r)
	elif home==null: k.prose(bottom,"Build a house to welcome your first family. Set the town’s tax bands under Taxes.",28,112,958,111,20,k.PALE)
	elif tab=="Household": Panels.work(g,bottom,t,r)
	else: Panels.ward(g,bottom,t,r)

