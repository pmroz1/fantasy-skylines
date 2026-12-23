extends SceneTree

const Config = preload("../src/config.gd")
const Sim = preload("../src/campaign.gd")
const Gov = Sim.governors
var rules = Config.new()
var game = Sim.new(rules)
var tests = 0
var failures = 0
var path = "user://governors-%d.save"%Time.get_ticks_usec()

func check(ok,label):
	tests += 1
	if not ok:
		printerr("FAIL  ",label)
		failures += 1

func fresh(challenge=false):
	game.start("Mira","Vale","Surveyor",{},challenge)

func growth():
	for role in rules.PEOPLE:
		fresh()
		game.act(role,0)
		var t = game.s.towns[0]
		for i in 22:
			game.move_goods(45)
			game.advance()
		var report = game.report(0)
		print(role," Reedbank   ",report.fed,"/",report.need,"   ",t.homes.size()," homes   ",t.freight.counter," trips")
		check(report.fed==report.need and report.fed>=18,"feed a town from bare land "+role)
		check(t.freight.counter>0 and report.spent.size()>0,"real bread deliveries "+role)
		for p in t.freight.stores: check(p in report.working and p in report.network.connected,"staffed freight site "+role)
	for role in rules.PEOPLE:
		fresh()
		game.act(role,1)
		for i in 12: game.advance()
		var t = game.s.towns[1]
		var r = game.report(1)
		print(role," Highpine   ",r.fed,"/",r.need)
		check(r.fed==r.need and r.need>40,"expand neighbouring town "+role)

func preferences():
	fresh()
	game.build(0,Vector2i(9,5),"House")
	var old = game.s.duplicate(true)
	var first = {}
	for role in rules.PEOPLE:
		var plan = Gov.plan(game,0,role)
		first[role] = plan.options[0].kind
		check(plan.options.size()>1 and plan.options[0].why!="","ranked explanations")
	check(first=={"sister":"Warehouse","doctor":"Well","ward":"Farm"},"distinct opening choices")
	check(game.s==old,"previews cannot spend or grant trust")
	Gov.set_policy(game,0,"priority","Services")
	check(Gov.plan(game,0,"sister").options[0].kind=="Well","mandate changes ranking")
	Gov.set_policy(game,0,"priority","Personal")
	game.s.dynasty.people[1].traits = ["Patient","Generous"]
	check(Gov.plan(game,0,"sister").options[0].kind!="Warehouse","actual traits affect priorities")
	Gov.set_policy(game,0,"ceiling",-1)
	Gov.set_policy(game,0,"mode","Bogus")
	check(game.s.towns[0].orders.ceiling==30 and game.s.towns[0].orders.mode=="Auto","reject invalid controls")

func budgets():
	fresh()
	var t = game.s.towns[0]
	game.act("ward",0)
	Gov.set_policy(game,0,"ceiling",5)
	for n in 3: game.advance()
	check(not t.cells and t.orders.ledger.size()==1,"stop on low ceiling without duplicate notices")
	Gov.set_policy(game,0,"ceiling",30)
	Gov.set_policy(game,0,"reserve",t.coins+1)
	game.advance()
	check(not t.cells,"reserve after seasonal revenue")
	Gov.set_policy(game,0,"reserve",t.coins-4)
	game.advance()
	check(t.homes.size()==1 and t.coins==t.orders.reserve,"exact reserve permitted")
	Gov.set_policy(game,0,"reserve",0)
	var current = t.cells.size()
	Gov.advance(game,0)
	check(current==t.cells.size(),"one project per season")
	t.wood = 0
	game.advance()
	check(current==t.cells.size() and t.orders.hold.contains("timber"),"material shortage holds spending")
	t.wood = 40
	Gov.set_policy(game,0,"mode","Review")
	game.advance()
	check(current==t.cells.size(),"approval required")
	var job = Gov.plan(game,0,"ward").options[0]
	var funds = t.coins+game.report(0).income+2
	var timber = t.wood
	Gov.approve(game,0,job)
	game.advance()
	check(t.coins==funds-job.cost.coins and t.wood==timber-job.cost.wood,"charge real cost including roads")
	check(job.roads.size()>0 and t.cells[job.lot]==job.kind and not t.orders.queued,"one-shot project executes")
	for lot in job.roads: check(t.cells[lot]=="Road","bundled roads built")
	var saved = t.cells.duplicate()
	game.advance()
	check(saved==t.cells,"review pauses after approved work")

func interruptions():
	fresh()
	game.act("sister",0)
	game.advance()
	var t = game.s.towns[0]
	var job = Gov.plan(game,0,"sister").options[0]
	Gov.set_policy(game,0,"mode","Review")
	Gov.approve(game,0,job)
	Gov.protect(game,0,job.roads[0])
	check(not t.orders.queued,"protect road cancels linked order")
	for alt in Gov.plan(game,0,"sister").options:
		check(alt.lot!=job.roads[0] and job.roads[0] not in alt.roads,"protected land excluded")
	Gov.protect(game,0,job.roads[0])
	Gov.approve(game,0,job)
	game.build(0,job.lot,"House")
	var before = t.cells.duplicate()
	var funds = t.coins+game.report(0).income+4
	game.advance()
	check(t.cells==before and t.coins==funds and not t.orders.queued,"manual building wins without partial charges")
	check(t.orders.ledger[0].text.contains("held"),"explain interrupted job")
	var next = Gov.plan(game,0,"sister").options[0]
	Gov.approve(game,0,next)
	Gov.set_policy(game,0,"reserve",150)
	check(not t.orders.queued,"revised instructions cancel stale approval")
	Gov.set_policy(game,0,"reserve",0)
	Gov.approve(game,0,next)
	t.coins = 0
	t.wood = 0
	game.advance()
	check(t.cells==before and not t.orders.queued,"revalidate funds before starting any roads")

func continuity():
	fresh()
	var t = game.s.towns[0]
	game.act("sister",0)
	game.advance()
	Gov.set_policy(game,0,"mode","Review")
	Gov.protect(game,0,Vector2i(10,6))
	Gov.approve(game,0,Gov.plan(game,0,"sister").options[0])
	game.save_game(path)
	var restored = Sim.new(rules)
	check(restored.restore(path)=="" and game.s==restored.s,"save queued job and protected lots")
	restored.advance()
	game.advance()
	check(game.s==restored.s,"same orders after restore")
	Gov.approve(game,0,Gov.plan(game,0,"sister").options[0])
	game.act("sister",1)
	check(not t.governor and not t.orders.queued and t.orders.ledger.size()==2,"transfer keeps town ledger")
	game.act("doctor",0)
	check(t.orders.mode=="Review" and Vector2i(10,6) in t.orders.protected,"incoming governor inherits restrictions")
	Gov.dismiss(game,0)
	var cells = t.cells.duplicate()
	game.advance()
	check(not t.governor and t.cells==cells,"direct control stops construction")
	t.orders.protected.clear()
	for town in game.s.towns: town.erase("orders")
	game.save_game(path)
	check(restored.restore(path)=="" and restored.s.towns[1].orders.mode=="Review","legacy appointees need fresh approval")
	check(restored.s.towns[0].cells==cells,"migration leaves every building in place")

func development():
	fresh()
	game.act("sister",0)
	game.act("ward",1)
	Gov.set_policy(game,0,"priority","Growth")
	Gov.set_policy(game,1,"ceiling",65)
	for n in 26:
		game.move_goods(45)
		game.advance()
	var r = game.report(0)
	print("Growth mandate   ",r.groups,"    ",r.happy," happy   ",r.fed," / ",r.need)
	check(r.groups.Townspeople>0 and r.groups.Peasants>0,"growth promotes a household")
	check(r.fed==r.need and r.happy==r.residents,"provide services after promotion")
	check(game.report(1).need>=100 and game.report(1).fed==game.report(1).need,"simultaneous high-cap expansion")
	fresh(true)
	game.act("sponsor",0)
	game.act("sister",0)
	Gov.set_policy(game,0,"ceiling",100)
	for j in 4: game.advance()
	check(game.s.pledged and not game.s.towns[0].charters,"no permanent rights created")
	check(game.report(0).fed==game.report(0).need,"bridge challenge capacity repaired")

func custom_starts():
	for x in [-4,0,4,5,7,9,16]:
		fresh()
		var t = game.s.towns[0]
		game.build(0,Vector2i(x,4),"House")
		if x==9:
			game.lay_street(0,[Vector2(8,3),Vector2(10,3)])
			check(t.streets.size()==1,"player street placed")
		game.act("sister",0)
		for i in 21:
			game.move_goods(45)
			game.advance()
		var r = game.report(0)
		if x==9:
			check(t.streets.size()>1 and r.spent.size()>0 and t.freight.counter>0,"cart deliveries across a hand-drawn street and a governor spur")
		if r.fed<r.need or t.homes.size()<3:
			print("Layout ",x," ",t.cells," ",r.fed,"/",r.need,"  ",t.orders.hold)
		check(r.fed==r.need and t.homes.size()>=3,"player start at "+str(x))

func special_cases():
	fresh()
	game.act("ward",0)
	game.advance()
	var t = game.s.towns[0]
	Gov.set_policy(game,0,"mode","Review")
	Gov.approve(game,0,Gov.plan(game,0,"ward").options[0])
	game.act("adopt",0)
	for j in 3: game.advance()
	Gov.approve(game,0,Gov.plan(game,0,"ward").options[0])
	game.act("retire",0)
	check(not t.governor and not t.orders.queued and t.orders.ledger.size()==2,"successor vacates office and leaves ledger")
	fresh()
	game.act("doctor",0)
	t = game.s.towns[0]
	Gov.set_policy(game,0,"mode","Review")
	Gov.approve(game,0,Gov.plan(game,0,"doctor").options[0])
	game.s.dynasty.people[2].last_day = game.s.season+1
	game.advance()
	check(not t.governor and not t.orders.queued and t.orders.ledger[0].name=="Ivo","ledger keeps former governor after death")
	fresh()
	game.s.towns[0] = game.economy.create()
	game.act("sister",0)
	for j in 10: game.advance()
	var r = game.report(0)
	check(r.fed==r.need and r.fed>0 and not game.s.towns[0].has("freight"),"pre-freight settlement remains playable")

func _initialize():
	check(rules.read()=="","configuration")
	preferences()
	budgets()
	interruptions()
	continuity()
	growth()
	development()
	custom_starts()
	special_cases()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Governor checks: ",tests,"   failures: ",failures)
	quit(failures)

