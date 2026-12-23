extends SceneTree

const Config = preload("../src/config.gd")
const Sim = preload("../src/campaign.gd")
const Streets = preload("../src/streets.gd")
var failures = 0
var rules = Config.new()
var game = Sim.new(rules)

func check(test,what):
	if not test:
		printerr("FAIL  ",what)
		failures += 1

func fresh():
	game.start("Mira","Vale","Surveyor",{},true)
	return game.s.towns[0]

func test_routes():
	var t = fresh()
	var old = t.duplicate(true)
	var lane = [Vector2(3,6),Vector2(3.64,6.57),Vector2(4.55,6.37),Vector2(5.12,5.91)]
	var plan = Streets.plan(t,lane,rules.cost.Road)
	check(plan.error=="" and plan.path.size()>lane.size(),"smooth bend")
	check(old==t,"planning does not commit")
	var index = t.streets.size()
	game.lay_street(0,lane)
	check(t.streets.size()==index+1 and t.coins==old.coins-plan.cost,"charge one stroke")
	check(game.report(0).network.connected.has(index),"snapped endpoint")
	var farm = Vector2i(5,7)
	game.build(0,farm,"Farm")
	check(game.report(0).harvest==200,"roadside farm")
	check(game.check(0,Vector2i(5,6),"Farm")!="","street clearance")
	game.lay_street(0,[Vector2(4,7.88),Vector2(4.32,5.33)])
	check(game.report(0).network.connected.has(index+1),"intersection transfers access")
	game.remove_street(0,index)
	check(game.report(0).harvest==100 and not game.report(0).network.connected.has(index),"disconnected branch")
	var blocked = t.duplicate(true)
	for path in [[Vector2(1,3),Vector2(3,3)],[Vector2(5,1),Vector2(8,1)],[Vector2(2,0),Vector2(-1,0)],[Vector2(2,1),Vector2(2,1)]]:
		game.lay_street(0,path)
		check(t==blocked,"invalid route rejected atomically")
	t.coins = 0
	game.lay_street(0,lane)
	check(t.streets==blocked.streets and t.coins==0,"insufficient funds")

func test_bridges():
	var t = fresh()
	game.build(0,Vector2i(6,3),"Bridge")
	game.lay_street(0,[Vector2(5,4),Vector2(5.21,3)])
	check(game.report(0).bridges==1,"one ramp")
	game.lay_street(0,[Vector2(6,3),Vector2(6.22,3),Vector2(6.79,3),Vector2(7,4)])
	check(game.report(0).bridges==2 and game.report(0).fed==80,"drawn approaches")
	game.remove_street(0,t.streets.size()-1)
	check(game.report(0).bridges==1,"removing approach closes crossing")

func test_development():
	var t = fresh()
	var bridge = Vector2i(6,4)
	var farm = Vector2i(2,3)
	var home = Vector2i(8,3)
	var forecast = game.forecast(0,func(copy): copy.levels[bridge] = 2)
	check(forecast.capacity==90 and game.report(0).capacity==60,"preview isolated from live network")
	game.upgrade(0,bridge)
	var r = game.report(0)
	check(t.coins==84 and r.capacity==90 and r.fed==80,"bridge and riverfront gains")
	check(r.districts[1].level==2 and game.s.memories[0].contains("Riverfront"),"milestone")
	game.upgrade(0,home)
	r = game.report(0)
	check(r.need==90 and r.fed==90 and r.districts[2].bonus==2 and r.income==17,"extra households and rent")
	game.upgrade(0,farm)
	check(game.report(0).harvest==160,"district harvest")
	game.upgrade(0,farm)
	check(game.report(0).harvest==200 and t.levels[farm]==3,"level 3")
	var coins = t.coins
	game.upgrade(0,farm)
	game.upgrade(0,bridge)
	check(t.coins==coins and t.levels[bridge]==2,"price and level cap")
	t.coins = 500
	game.upgrade(0,Vector2i(2,5))
	check(game.report(0).income==20,"timber income at level two")
	game.upgrade(0,Vector2i(4,3))
	check(game.report(0).districts[0].level==3 and game.report(0).harvest==220,"max district")
	game.build(0,Vector2i(2,5),"Remove")
	check(game.report(0).districts[0].level==2,"district downgrade")
	game.build(0,farm,"Remove")
	game.build(0,farm,"Farm")
	check(not t.levels.has(farm),"no inherited upgrades")
	game.build(0,Vector2i(9,1),"Remove")
	game.upgrade(0,home)
	check(t.levels[home]==2,"no upgrade without water")
	for p in t.cells:
		if t.cells[p] in ["Well","Market","Granary"]:
			game.upgrade(0,p)
			check(t.levels.has(p),"upgrade "+t.cells[p])

func test_restore():
	var t = fresh()
	t.streets.clear()
	game.lay_street(0,[Vector2(3,6),Vector2(4,6.75),Vector2(5,6.2)])
	game.upgrade(0,Vector2i(6,4))
	var path = "user://development-%d.save"%Time.get_ticks_usec()
	var other = Sim.new(rules)
	if game.save_game(path)!="Campaign saved.":
		check(false,"test save unavailable")
		return
	check(other.restore(path)=="" and game.s==other.s,"curves and levels round trip")
	t.erase("streets")
	t.erase("levels")
	game.save_game(path)
	check(other.restore(path)=="" and other.s.towns[0].streets==[] and other.report(0).fed==60,"legacy roads retained")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func _initialize():
	check(rules.read()=="","read development data")
	test_routes()
	test_bridges()
	test_development()
	test_restore()
	print("Development failures: ",failures)
	quit(failures)
