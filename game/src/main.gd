extends Node3D

const Rules = preload("config.gd")
const Sim = preload("campaign.gd")
const Board = preload("board.gd")
const Hud = preload("ui/hud.gd")
const Founder = preload("ui/founder.gd")
const City = preload("ui/city.gd")
const Court = preload("ui/court.gd")
const Atlas = preload("atlas.gd")
const Streets = preload("streets.gd")
const Districts = preload("districts.gd")
const Frontier = preload("ui/frontier.gd")
const Catalog = preload("settlement/catalog.gd")
var NAMES = ["Reedbank","Highpine"]
var atlas = Atlas.new()
var home_town = 0
const OUTSIDE = Vector2i(-100,-100)

var rules = Rules.new()
var sim = Sim.new(rules)
var ui = CanvasLayer.new()
var hud = Hud.new()
var board = Board.new()
var vp = SubViewport.new()
var town = 0
var page = "Founder"
var tool = "Inspect"
var person = 0
var family = preload("ui/dynasty.gd").new()
var intrigue = preload("ui/intrigue.gd").new()
var governance = preload("ui/governors.gd").new()
var diplomacy = preload("ui/diplomacy.gd").new()
var census = preload("ui/census.gd").new()
var status = ""
var hint
var holder
var current = OUTSIDE
var selection = OUTSIDE
var brush = preload("road_brush.gd").new()
var district = -1
var districts_visible = true
var badges = []
var selected_street = -1
var estate = "Peasants"
var society_open = false
var live = []
var readout_dirty = false
var timer_label
var auto_seasons = false
var remaining = 45.0
var tracked = -1

func _process(delta):
	if sim.s.is_empty(): return
	var t = sim.s.towns[0]
	if not t.has("freight"): return
	if sim.move_goods(delta): readout_dirty = true
	if page in ["Build","Governors","Census"] and town==0 and board.haulers:
		var offset = sim.logistics.accumulator*rules.settlement.haul.speed*.01
		board.haulers.update(t.freight,board.camera,offset,estate=="Freight" and page=="Build")
		if tracked>=0: follow_cart(t)
		if page=="Build" and estate=="Freight" and auto_seasons:
			remaining -= delta*t.freight.speed
			timer_label.text = "Auto  %ds"%maxi(0,ceili(remaining))
			if remaining<=0 and not brush.active() and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
				advance()
				return
	if readout_dirty:
		if page=="Census" and census.changed(self) and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			readout_dirty = false
			refresh()
			return
		for callback in live: callback.call()
		readout_dirty = false

func follow_cart(t):
	for job in t.freight.trips:
		if job.id!=tracked: continue
		hint.text = "%d %s   •   %s → %s   •   %.1f lots left"%[job.amount,job.good,Catalog.title(t.cells[job.from]),Catalog.title(t.cells[job.to]),job.length-job.distance]
		return
	tracked = -1
	board.clear_path()
	hint.text = "Cargo unloaded."

func frontier():
	return sim.s.towns[town].has("settlement")

func _ready():
	add_child(ui)
	var error = rules.read()
	if error:
		hud.prose(ui,error,70,100,1300,150,26,hud.GOLD)
		return
	for spec in rules.provinces.towns.values(): NAMES.append(spec.city)
	vp.size = Vector2i(1440,900)
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	vp.msaa_3d = Viewport.MSAA_2X
	add_child(vp)
	vp.add_child(board)
	var founder = hud.place(ui,Founder.new(),0,0,1440,900)
	founder.compose(self)

func refresh():
	live.clear()
	tracked = -1
	timer_label = null
	if sim.s.towns[0].has("freight"):
		var f = sim.s.towns[0].freight
		var previous = f.returns
		sim.move_goods(0)
		if previous!=f.returns: status = "%d interrupted loads returned to their origin."%(f.returns-previous)
	brush.cancel()
	badges.clear()
	board.clear_path()
	for c in ui.get_children():
		ui.remove_child(c)
		c.queue_free()
	holder = null
	hint = null
	current = OUTSIDE
	board.cursor.hide()
	match page:
		"Build","Governors","Visit","Census":
			var report = sim.report(town) if frontier() else {}
			board.display(sim.s.towns[town],town,sim.s.season%4,sim.realm.arms(sim,town),report)
			holder = TextureRect.new()
			holder.texture = vp.get_texture()
			hud.place(ui,holder,0,0,1440,900)
			if page=="Census":
				holder.gui_input.connect(census.map_input.bind(self))
				census.draw(self,report)
			elif page=="Governors":
				holder.gui_input.connect(governance.map_input.bind(self))
				holder.mouse_exited.connect(board.cursor.hide)
				governance.draw(self)
			else:
				holder.gui_input.connect(map_input)
				holder.mouse_exited.connect(clear_hover)
				if frontier(): Frontier.draw(self)
				else: City.draw(self)
		"Clan": Court.draw(self)
		"World": atlas.draw(self)
		"Diplomacy": diplomacy.draw(self)
		"Schemes": intrigue.draw(self)
	hud.chrome(self)
	for callback in live: callback.call()
	status = ""

func controls():
	if tool=="Road": return "Drag to draw a street    •    Click for a short link    •    Right-click to cancel"
	if frontier() and tool=="House": return "Click open land on either bank to settle a peasant family."
	return "Wheel to zoom     •     Middle drag to pan     •     Q / E to orbit     •     R to reset"

func clear_hover():
	current = OUTSIDE
	board.cursor.hide()
	if not brush.active() and tracked<0: board.clear_path()
	if page=="Build" and frontier() and tool in rules.settlement.sites and rules.settlement.sites[tool].radius:
		board.mark_sites([],hud.GOLD)
	City.move_badges(self)
	if is_instance_valid(hint): hint.text = controls()

func inspect(p):
	var cells = sim.s.towns[town].cells
	var here = cells.get(p,"River" if p.x==6 else "Open land")
	if frontier() and tool=="Inspect": here = Catalog.title(here)
	if tool=="Road" and here in ["Road","Bridge"]:
		hint.text = "Drag from this "+here.to_lower()+" to start a connected street."
		board.highlight(p,true)
		return
	if tool=="Inspect":
		hint.text = "%s     •     Row %d     •     Column %d" % [here,p.y+1,p.x+1]
		board.highlight(p,true)
		return
	var error = sim.check(town,p,tool)
	board.highlight(p,error=="")
	var reach = []
	if frontier() and tool in rules.settlement.sites and rules.settlement.sites[tool].radius:
		for home in cells:
			if cells[home]=="House" and sim.Economy.same_bank(p,home) and p.distance_to(home)<=rules.settlement.sites[tool].radius:
				reach.append(home)
		board.mark_sites(reach,hud.GREEN)
	if error:
		hint.text = "%s    •    %s" % [here,error]
		return
	var preview = Sim.new(rules)
	preview.s = sim.s.duplicate(true)
	preview.build(town,p,tool)
	var r = preview.report(town)
	if frontier():
		var title = Catalog.title(tool)
		var result = r.idle.get(p,"%d residents  •  %d workers free  •  %d / %d fed"%[r.residents,r.free,r.fed,r.need])
		if r.working.has(p) and tool in rules.settlement.land:
			result = "+%d %s per season   •   %d workers free"%[sim.economy.amount(preview.s.towns[town],p),Catalog.OUTPUTS[tool],r.free]
		if r.working.has(p) and tool in rules.settlement.sites and rules.settlement.sites[tool].radius:
			result = "Homes in reach  %d   •   %d workers free"%[reach.size(),r.free]
		hint.text = title+"   •   "+result
		return
	hint.text = "%s   /   %s here    •    Forecast %d of %d fed    •    %d linked crossings" % [here,tool,r.fed,r.need,r.bridges]

func street_at(pos):
	return Streets.nearest(sim.s.towns[town],board.map_point(pos),.217).index

func site_click(pos):
	if tool=="Inspect" and estate=="Freight" and board.haulers:
		var cart = board.haulers.hit(board.camera,pos)
		for job in sim.s.towns[0].freight.trips:
			if job.id!=cart: continue
			tracked = cart
			board.cursor.hide()
			board.show_path(job.line,"ffd686ac")
			follow_cart(sim.s.towns[0])
			return
	var p = board.pick(pos,tool in ["Inspect","Remove"])
	var street = street_at(pos) if tool in ["Inspect","Remove"] else -1
	if tool=="Inspect":
		selection = p if street<0 else OUTSIDE
		selected_street = street
		district = -1
	elif tool=="Remove" and street>=0:
		status = sim.remove_street(town,street)
	else:
		status = sim.build(town,p,tool)
		if frontier() and tool=="House" and sim.s.towns[town].homes.has(p):
			tool = "Inspect"
			selection = p
			status = "Peasants have arrived. Work crews are assigned automatically."
		elif frontier() and status==tool+" built.": status = Catalog.title(tool)+" built."
	refresh()

func map_input(event):
	if page not in ["Build","Visit"]: return
	if brush.active():
		if event is InputEventMouseMotion:
			brush.preview(self,board.map_point(event.position))
		elif event is InputEventMouseButton:
			if event.button_index==MOUSE_BUTTON_RIGHT and event.pressed:
				brush.cancel()
				clear_hover()
			elif event.button_index==MOUSE_BUTTON_LEFT and not event.pressed:
				if holder.get_rect().has_point(event.position) and event.position.y<771 and event.position.x<1151:
					status = brush.commit(self,board.map_point(event.position))
				else: status = "Street cancelled."
				refresh()
		return
	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				if tool=="Road": brush.begin(board.map_point(event.position))
				else: site_click(event.position)
			MOUSE_BUTTON_RIGHT: choose("Inspect")
			MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN:
				board.orbit(0,-1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1)
				clear_hover()
	elif event is InputEventMouseMotion:
		if event.button_mask & MOUSE_BUTTON_MASK_MIDDLE:
			board.pan(event.relative)
			clear_hover()
			return
		if tracked>=0: return
		if tool in ["Remove","Inspect"]:
			var index = street_at(event.position)
			if index>=0:
				current = OUTSIDE
				board.show_path(sim.s.towns[town].streets[index],"ff7653aa" if tool=="Remove" else "ffda76ab")
				hint.text = "Remove this entire street  •  No refund" if tool=="Remove" else "Street   •   Select to see connections"
				return
			board.clear_path()
		var p = board.pick(event.position,tool in ["Inspect","Remove"])
		if current==p: return
		current = p
		if Sim.Town.inside(p,sim.s.towns[town]):
			inspect(p)
		else:
			board.cursor.hide()
			if frontier() and tool in rules.settlement.sites and rules.settlement.sites[tool].radius: board.mark_sites([],hud.GOLD)
			hint.text = "Outside the town boundary"

func reset_camera():
	board.reset()
	clear_hover()

func _unhandled_key_input(e):
	if e.pressed and not e.echo and page=="Census" and e.keycode in [KEY_N,KEY_ESCAPE,KEY_Q,KEY_E,KEY_R]:
		census.keyboard(self,e.keycode)
		return
	if e.pressed and not e.echo and page in ["Build","Visit"] and e.keycode==KEY_N and frontier() and not brush.active():
		census.open(self)
		return
	if page!="Founder" and e.pressed and not e.echo and e.keycode==KEY_P and not brush.active():
		diplomacy.open(self)
		return
	if page=="Diplomacy" and e.pressed and e.keycode==KEY_ESCAPE:
		diplomacy.province(self)
		return
	if page=="Visit" and e.pressed and e.keycode==KEY_ESCAPE:
		change_page("World")
		return
	if e.pressed and not e.echo and page=="Governors" and e.keycode in [KEY_G,KEY_ESCAPE]:
		change_page("Build")
		return
	if e.pressed and not e.echo and page in ["Build","Visit"]:
		if brush.active() and e.keycode!=KEY_ESCAPE: return
		match e.keycode:
			KEY_G:
				open_governors(town)
				return
			KEY_Q: board.orbit(-.32,0)
			KEY_E: board.orbit(.32,0)
			KEY_R: reset_camera()
			KEY_ESCAPE: choose("Inspect")
			KEY_D: toggle_districts()
			KEY_F:
				if frontier() and town==0: toggle_freight()
		clear_hover()

func return_home():
	if town<2: return
	town = home_town
	estate = "Peasants"
	tool = "Inspect"
	selection = OUTSIDE
	selected_street = -1
	district = -1
	districts_visible = not frontier()

func change_page(tab):
	if page=="Governors" and tab!="Governors": governance.leave(self)
	if page=="Census": census.leave(self)
	if tab=="World" and page in ["Build","Governors","Visit"]:
		atlas.focus(self,town)
	return_home()
	page = tab
	society_open = false
	if page=="Schemes": intrigue.enter(self)
	if page=="Clan" and sim.s.life.claim: family.tab = "Life"
	if page=="Clan" and person not in sim.dynasty.council(sim.s.dynasty): person = sim.s.dynasty.head
	refresh()

func open_governors(i):
	if i>=2:
		change_page("World")
		return
	if page!="Governors": governance.enter(self)
	town = i
	page = "Governors"
	society_open = false
	governance.select_town(self)
	refresh()

func open_person(index):
	person = index
	family.tab = "Court"
	change_page("Clan")

func visit(i):
	if town<2: home_town = town
	if town!=i: board.reset()
	town = i
	districts_visible = not frontier()
	estate = "Peasants"
	page = "Build" if sim.controls(i) else "Visit"
	choose("Inspect")

func choose(k):
	society_open = false
	tool = k
	selection = OUTSIDE
	selected_street = -1
	district = -1
	refresh()

func toggle_society():
	society_open = not society_open
	refresh()

func toggle_districts():
	districts_visible = not districts_visible if tool=="Inspect" else true
	choose("Inspect")

func select_district(i):
	selection = OUTSIDE
	selected_street = -1
	district = i if district!=i else -1
	refresh()

func upgrade_site():
	status = sim.upgrade(town,selection)
	refresh()

func select_estate(id):
	estate = id
	choose("Inspect")

func toggle_freight():
	select_estate("Peasants" if estate=="Freight" else "Freight")

func toggle_clock():
	auto_seasons = not auto_seasons
	remaining = 45.0
	refresh()

func enable_freight():
	sim.Freight.enable(sim.s.towns[0],rules.settlement,false)
	sim.logistics.signature = null
	refresh()

func toggle_routing():
	var f = sim.s.towns[0].freight
	f.via_store = not f.via_store
	refresh()

func cycle_speed():
	var f = sim.s.towns[0].freight
	f.speed = {0:1,1:3,3:0}[f.speed]
	refresh()

func promote(target):
	status = sim.promote(town,selection,target)
	if sim.s.towns[town].homes[selection].group==target: estate = target
	refresh()

func pause_site():
	status = sim.pause_site(town,selection)
	refresh()

func request_relief():
	status = sim.relief(town)
	refresh()

func act(action):
	status = sim.act(action,town)
	if action=="retire" and sim.s.dynasty.heir<0:
		person = sim.s.dynasty.head
	if action=="sponsor" and sim.s.pledged:
		town = 0
		page = "Build"
		choose("Bridge")
		return
	refresh()

func advance_year():
	var s = sim.s
	if s.politics.petition or s.politics.motion or s.dynasty.counter or s.votes or sim.foreign.urgent(sim):
		status = "Resolve pending decisions or use the season arrow to advance one step."
		refresh()
		return
	for i in 4:
		var t = s.towns[0]
		if t.has("freight") and t.freight.speed>0: sim.move_goods(45.0/t.freight.speed)
		season_step()
		if s.politics.petition or s.life.notice==s.season or s.life.claim or sim.foreign.urgent(sim) or s.kin.notice==s.season: break
	refresh()

func advance():
	season_step()
	refresh()

func season_step():
	remaining = 45.0
	var head = sim.s.dynasty.head
	var pending = sim.s.diplomacy.hearing
	status = sim.advance()
	var petition = sim.s.politics.petition
	if (petition and petition.challenge) or sim.foreign.urgent(sim): auto_seasons = false
	if page=="Diplomacy" and pending and not sim.s.diplomacy.hearing and diplomacy.tab=="Claims":
		diplomacy.tab = "Chronicle"
		diplomacy.offset = 0
	if person not in sim.dynasty.council(sim.s.dynasty): person = sim.s.dynasty.head
	if head!=sim.s.dynasty.head or sim.s.life.notice==sim.s.season:
		if page=="Governors": governance.leave(self)
		if page=="Census": census.leave(self)
		return_home()
		auto_seasons = false
		person = sim.s.dynasty.head
		family = preload("ui/dynasty.gd").new()
		family.tab = "Life"
		page = "Clan"
	if family.tab=="Life":
		family.event_index = 0
		family.event_page = 0

func save():
	status = sim.save_game()
	refresh()

func load_game():
	status = sim.restore()
	if not status:
		status = "Campaign loaded."
		if page=="Census": census.leave(self)
		census = preload("ui/census.gd").new()
		if town>=2:
			return_home()
			page = "World"
		atlas = Atlas.new()
		diplomacy = preload("ui/diplomacy.gd").new()
		auto_seasons = false
		person = sim.s.dynasty.head
		family = preload("ui/dynasty.gd").new()
		intrigue = preload("ui/intrigue.gd").new()
		if page=="Schemes": intrigue.enter(self)
		if page=="Governors": governance.select_town(self)
		selection = OUTSIDE
		selected_street = -1
		district = -1
		estate = "Peasants"
		society_open = false
		districts_visible = not frontier()
		tool = "Inspect"
	refresh()
