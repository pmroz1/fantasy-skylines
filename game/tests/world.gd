extends SceneTree

const Config = preload("../src/config.gd")
const Sim = preload("../src/campaign.gd")
const World = Sim.realm
const Trade = World.Trade
var rules = Config.new()
var game = Sim.new(rules)
var tests = 0
var failures = 0
var path = "user://provinces-%d.save"%Time.get_ticks_usec()

func check(ok,label):
	tests += 1
	if not ok:
		printerr("FAIL  ",label)
		failures += 1

func fresh(challenge=false):
	game.start("Mira","Vale","Merchant",{},challenge)

func roundtrip():
	var next = Sim.new(rules)
	check(game.save_game(path)=="Campaign saved.","save")
	check(next.restore(path)=="" and next.s==game.s,"restore all world data")
	return next

func growth():
	fresh()
	var s = game.s
	var home = s.towns[0].duplicate(true)
	var layouts = []
	for i in range(2,6):
		var town = s.towns[i]
		var copy = town.duplicate(true)
		check(World.delegate(game,i)==i+2 and World.owner(game,i)==s.dynasty.people[i+2].house,"house delegate")
		check(town.cells not in layouts,"distinct layout")
		layouts.append(town.cells.duplicate())
		check(game.build(i,Vector2i(1,1),"House")==Sim.FOREIGN,"no foreign building")
		check(game.build(i,town.homes.keys()[0],"Remove")==Sim.FOREIGN,"no foreign demolition")
		check(game.pause_site(i,town.cells.keys()[0])==Sim.FOREIGN,"no foreign pause")
		check(game.upgrade(i,town.cells.keys()[0])==Sim.FOREIGN,"no foreign upgrades")
		check(game.relief(i)==Sim.FOREIGN and game.remove_street(i,0)==Sim.FOREIGN,"no relief or road changes")
		game.act("ward",i)
		World.charter(game,i)
		World.toggle(game,i)
		check(town==copy and not game.controls(i),"no remote authority")
	for season in 26: game.advance()
	for i in range(2,6):
		var t = s.towns[i]
		var land = s.realm.lands[i]
		var r = game.report(i)
		print(World.name(game,i),"   ",r.fed,"/",r.need," fed   ",land.works," projects   ",t.homes.size()," homes   ",t[rules.provinces.towns[i].exports]," local goods")
		check(land.works>=2 and t.homes.size()>2 and r.fed==r.need,"self-sustaining "+World.name(game,i))
		check(t.coins>=0 and t.wood>=0 and t.stone>=0 and t.tools>=0,"within budget")
	check(home.coins==s.towns[0].coins and not s.towns[0].cells,"no costs leaked into Reedbank")
	check(s.realm.history.size()<=48 and s.realm.history.size()>0,"bounded records")
	var old = World.delegate(game,2)
	s.dynasty.people[old].last_day = s.season+1
	game.advance()
	check(World.delegate(game,2)!=old and World.owner(game,2)=="Veyre","next delegate inherits the house")
	check(Trade.standing(game,2).value>=0,"successor can negotiate")

func negotiations():
	fresh()
	var land = game.s.realm.lands[2]
	var offer = Trade.draft(game,2)
	check(Trade.standing(game,2).value==30 and Trade.quote(game,2,offer).limit==2,"ordinary terms")
	offer.term = 6
	check(Trade.quote(game,2,offer).limit==1,"longer contract improves the price")
	offer.term = 3
	offer.price = 1
	Trade.propose(game,2,offer)
	offer.units = 900
	check(land.counter.terms.units==3 and land.counter.terms.price==2 and not land.contract,"counter freezes terms")
	var after = roundtrip()
	rules.provinces.towns[2].travel += 1
	Trade.propose(after,2,{},true)
	check(not after.s.realm.lands[2].contract,"changed route requires fresh consent")
	rules.provinces.towns[2].travel -= 1
	Trade.propose(after,2,{},true)
	check(after.s.realm.lands[2].contract.price==2,"accept after reloading")
	game.advance()
	game.advance()
	Trade.propose(game,2,{},true)
	check(not land.contract and not land.counter,"expired counter")
	for invalid in [{},{"price":1,"buy":true,"units":-2,"term":3},offer]:
		Trade.propose(game,2,invalid)
		check(not land.contract,"invalid terms ignored")
	var other = Trade.draft(game,5)
	other.price = 1
	Trade.propose(game,5,other)
	Trade.propose(game,5,Trade.draft(game,5))
	check(not game.s.realm.lands[5].contract,"refusal cooldown")
	game.advance()
	Trade.propose(game,5,Trade.draft(game,5))
	check(not game.s.realm.lands[5].contract.is_empty(),"talks reopen")
	Trade.propose(game,2,Trade.draft(game,2))
	check(Trade.free_capacity(game)==2 and Trade.draft(game,4).units==2,"shared route capacity")
	var excess = Trade.draft(game,4)
	excess.units = 3
	Trade.propose(game,4,excess)
	check(not game.s.realm.lands[4].contract,"reject excess capacity")
	game.dynasty.change(game,4,42,45,"Friendship")
	game.dynasty.accords.propose(game,4,{"seat":0,"share":true,"steps":2})
	check(Trade.standing(game,2).parts.get("Marriage pact")==15 and not game.controls(2),"marriage helps trade and preserves ownership")
	game.politics.set_rival(game,4,true)
	check(Trade.standing(game,2).parts.get("Rivalry")==-20,"rivalry hurts trade")

func trading():
	fresh()
	var s = game.s
	var home = s.towns[0]
	var other = s.towns[2]
	var land = s.realm.lands[2]
	var offer = Trade.draft(game,2)
	var baseline = home.wood
	var coins = home.coins
	var exports = other.wood+game.report(2).wood
	var bank = other.coins+game.report(2).income
	Trade.propose(game,2,offer)
	check(home.coins==coins and not s.realm.loads,"signature does not move goods")
	game.advance()
	check(s.realm.loads.size()==1 and home.coins==coins-6 and other.coins==bank,"buyer prepays only")
	check(home.wood==baseline and other.wood==exports-3,"goods leave the seller")
	var next = roundtrip()
	var price = rules.provinces.towns[2].ask
	rules.provinces.towns[2].ask = 5
	game.advance()
	next.advance()
	check(next.s==s and s.realm.loads[1].paid==6,"deterministic continuation with frozen prices")
	rules.provinces.towns[2].ask = price
	Trade.cancel(game,2)
	check(Trade.free_capacity(game)==8 and s.realm.loads.size()==2,"cancel releases capacity and keeps shipments")
	game.advance()
	check(home.wood==baseline+3 and land.delivered==1,"one arrival after two seasons")
	check(game.dynasty.bond(s,4).trust==27,"first delivery remembered by delegate")
	World.charter(game,2)
	check(not game.controls(2),"cannot charter early")
	var seller_coins = other.coins
	land.next = s.season+5
	var income = game.report(2).income
	game.advance()
	Trade.receive(game)
	check(home.wood==baseline+6 and land.delivered==2 and not s.realm.loads,"exactly two deliveries")
	check(other.coins==seller_coins+income+6 and home.coins==coins-12,"payment received exactly once")
	check(game.dynasty.bond(s,4).trust==27,"no duplicate first delivery reward")
	var left = home.coins
	World.charter(game,2)
	World.charter(game,2)
	check(home.coins==left-60 and game.controls(2) and not land.auto and World.owner(game,2)==s.clan,"one permanent transfer")
	check(World.arms(game,2)==s.arms and game.build(2,Vector2i(-2,-2),"House")=="House built.","chartered building rights")
	Trade.propose(game,2,Trade.draft(game,2))
	game.advance()
	check(s.realm.loads[0].paid==0 and not land.auto,"domestic supply without payment")
	World.toggle(game,2)
	var reloaded = roundtrip()
	check(reloaded.controls(2) and reloaded.s.realm.lands[2].auto,"steward and ownership saved")

func interrupted():
	fresh()
	var s = game.s
	var home = s.towns[0]
	var wood = home.wood
	var coins = home.coins
	var partner = s.towns[3]
	var offer = Trade.draft(game,3,false)
	Trade.propose(game,3,offer)
	partner.coins = 0
	Trade.dispatch(game,3)
	check(home.wood==wood and not s.realm.loads,"insolvent buyer")
	partner.coins = 100
	home.wood = 0
	Trade.dispatch(game,3)
	check(partner.coins==100 and not s.realm.loads,"empty seller")
	home.wood = wood
	Trade.dispatch(game,3)
	Trade.cancel(game,3)
	check(partner.coins==94 and home.wood==wood-3,"exports prepay from partner")
	game.advance()
	check(home.coins==coins+6 and not s.realm.loads,"exports bring revenue to Reedbank")
	offer = Trade.draft(game,3)
	Trade.propose(game,3,offer)
	partner.stock = game.report(3).need
	home.stock = 0
	Trade.dispatch(game,3)
	check(not s.realm.loads,"preserve the seller's meals")
	partner.stock += 4
	home.stock = game.report(0).storage
	Trade.dispatch(game,3)
	check(not s.realm.loads,"no debit for a full destination")
	home.stock -= 3
	Trade.dispatch(game,3)
	check(s.realm.loads.size()==1 and Trade.available_space(game,0)==0,"reserve inbound space")
	Trade.cancel(game,3)
	home.stock += 3
	s.season += 1
	Trade.receive(game)
	check(s.realm.loads.size()==1 and home.coins==coins,"short delay holds payment")
	s.season += 2
	Trade.receive(game)
	check(not s.realm.loads and home.coins==coins+6 and partner.stock==game.report(3).need+4,"refund and return after delay")

func migration():
	fresh(true)
	game.s.erase("realm")
	game.s.towns.resize(2)
	game.s.season = 15
	var old = game.s.towns.duplicate(true)
	game.save_game(path)
	check(game.restore(path)=="" and game.s.towns.size()==6 and game.s.towns.slice(0,2)==old,"two-town save migration")
	check(Trade.cargo(game,2,true)=="stock","grain-only bridge campaign")
	var after = roundtrip()
	check(after.s.towns.size()==6,"migration only once")

func expiration():
	fresh()
	var s = game.s
	var other = s.realm.lands[4]
	var offer = Trade.draft(game,4)
	Trade.propose(game,4,offer)
	for step in offer.term: game.advance()
	check(not other.contract and Trade.free_capacity(game)==rules.provinces.caravans.capacity,"expiry releases capacity")
	check(s.realm.loads.size()==3 and other.delivered==0,"final season still dispatches")
	game.advance()
	game.advance()
	check(World.charter_error(game,4)=="Wait for the final caravan.","charter waits for delivery")
	game.advance()
	check(not s.realm.loads and other.delivered==3 and other.volume==9,"complete all shipments after expiry")
	game.politics.set_rival(game,6,true)
	check(World.charter_error(game,4)=="Improve relations with the delegate.","rival can block charter")
	game.politics.set_rival(game,6,false)
	s.towns[0].coins = 0
	World.charter(game,4)
	check(not other.owned and s.towns[0].coins==0,"cannot take unpaid charter")

func _initialize():
	check(rules.read()=="","configuration")
	growth()
	negotiations()
	trading()
	interrupted()
	expiration()
	migration()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Province checks: ",tests,"   failures: ",failures)
	quit(failures)

