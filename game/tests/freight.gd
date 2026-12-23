extends SceneTree

const Config = preload("../src/config.gd")
const Sim = preload("../src/campaign.gd")
const F = preload("../src/settlement/freight.gd")
var rules = Config.new()
var game = Sim.new(rules)
var failed = 0

func check(ok,msg):
	if not ok:
		failed += 1
		printerr("FAIL  ",msg)

func count(t,id):
	var total = 0
	for stock in t.freight.stores.values(): total += stock.get(id,0)
	for job in t.freight.trips:
		if job.good==id: total += job.amount
	return total

func conservation(t,total):
	check((count(t,"grain")+count(t,"flour"))*2+count(t,"bread")==total,"grain equivalents")

func village():
	game.start("Mira","Vale","Surveyor")
	game.freight_village()
	var t = game.s.towns[0]
	var r = game.report(0)
	var f = t.freight
	print("First departures ",f.trips.size()," in service ",r.working.size()," idle ",r.idle)
	check(f.trips.size()>=4,"start deliveries")
	check(F.qty(t,Vector2i(4,3),"grain")==0 and F.qty(t,Vector2i(7,3),"grain")==0,"no teleport")
	var before = t.wood
	var stone = t.stone
	var total = r.harvest*2
	conservation(t,total)
	var snapshot = f.duplicate(true)
	game.report(0)
	game.forecast(0,func(copy): copy.streets.clear())
	check(f==snapshot,"forecasts cannot change shipments")
	f.speed = 0
	game.move_goods(7)
	f.speed = 1
	check(f==snapshot,"paused trips")
	game.move_goods(.55)
	check(f.trips[0].distance>0 and t.wood==before and t.stone==stone,"cargo advances before credit")
	var path = "user://cart-test-%d.save"%Time.get_ticks_usec()
	var other = Sim.new(rules)
	if game.save_game(path)=="Campaign saved.":
		check(other.restore(path)=="" and other.s==game.s,"restore in flight")
		game.move_goods(2.45)
		other.move_goods(2.45)
		check(other.s==game.s,"same deliveries after load")
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	else: check(false,"temp save")
	check(t.stone>stone and f.received.has("grain"),"first arrivals")
	for j in 35:
		game.move_goods(1)
		conservation(t,total)
	print("Food in system ",count(t,"grain")," / ",count(t,"flour")," / ",count(t,"bread"),"   transfers ",f.received)
	check(t.wood==before+r.wood and t.stone==stone+r.stone,"credit at warehouse")
	check(f.processed.get(Vector2i(7,3))==24 and f.processed.get(Vector2i(9,5))==48,"mill and oven quotas")
	var meals = game.report(0)
	check(meals.spent.values().reduce(func(a,b): return a+b,0)==r.need,"consume delivered loaves")
	var loaves = count(t,"bread")
	var pantry = t.stock
	game.advance()
	check(t.stock==pantry and count(t,"bread")==loaves-r.need,"meals spent once")
	game.move_goods(4)
	game.build(0,Vector2i(6,4),"Remove")
	game.move_goods(0)
	check(game.logistics.network.path(Vector2i(4,3),Vector2i(7,3)).is_empty(),"no route over water")
	for trip in f.trips: check((trip.from.x-6)*(trip.to.x-6)>0,"no carts on destroyed crossing")
	game.build(0,Vector2i(6,4),"Bridge")
	game.move_goods(1)
	check(not game.logistics.network.path(Vector2i(4,3),Vector2i(7,3)).is_empty(),"restored crossing")

func direct():
	game.start("Mira","Vale","Surveyor")
	var t = game.s.towns[0]
	var orders = {Vector2i(1,5):"House",Vector2i(4,5):"House",Vector2i(1,3):"Farm",Vector2i(2,3):"Mill",Vector2i(3,3):"Bakery",Vector2i(4,3):"Market"}
	for p in orders: game.build(0,p,orders[p])
	game.advance()
	game.move_goods(12)
	check(floori(count(t,"grain"))==18 and not t.freight.trips,"walking access is not a cart route")
	game.lay_street(0,[Vector2(1,4),Vector2(1.7,4.2),Vector2(3.2,3.8),Vector2(4,4)])
	game.move_goods(.5)
	check(not t.freight.trips.is_empty(),"drawn road dispatch")
	game.remove_street(0,0)
	game.move_goods(.1)
	check(t.freight.returns==1 and F.qty(t,Vector2i(1,3),"grain")==18,"road removal returns cargo")
	game.lay_street(0,[Vector2(1,4),Vector2(1.7,4.2),Vector2(3.2,3.8),Vector2(4,4)])
	game.move_goods(30)
	check(F.qty(t,Vector2i(4,3),"bread")==36,"direct food chain on a curve")
	conservation(t,36)

func blocked_and_full():
	game.start("Mira","Vale","Merchant")
	var t = game.s.towns[0]
	var f = t.freight
	game.build(0,Vector2i(1,5),"House")
	var a = Vector2i(1,3)
	var b = Vector2i(4,3)
	var store = Vector2i(2,5)
	game.build(0,a,"Farm")
	game.build(0,b,"Farm")
	game.build(0,store,"Granary")
	game.lay_street(0,[Vector2(1,4),Vector2(4,4)])
	for j in 3:
		game.advance()
		game.move_goods(10)
	check(F.qty(t,store,"grain")==45 and count(t,"grain")==108,"two farms respect granary capacity")
	check(f.trips.is_empty(),"do not dispatch to a full depot")
	game.build(0,Vector2i(3,3),"Mill")
	game.move_goods(.3)
	check(f.trips.size()>0,"stored grain sent to new mill")
	game.pause_site(0,Vector2i(3,3))
	game.move_goods(.1)
	check(count(t,"grain")==108 and f.trips.is_empty(),"pausing a mill returns reserved goods")
	game.pause_site(0,Vector2i(3,3))
	game.move_goods(9)
	check(count(t,"flour")>0,"resume milling")
	conservation(t,216)

func _initialize():
	check(rules.read()=="","configuration")
	village()
	direct()
	blocked_and_full()
	print("Freight failures: ",failed)
	quit(failed)
