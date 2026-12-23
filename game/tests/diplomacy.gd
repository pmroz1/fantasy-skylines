extends SceneTree

const Config = preload("../src/config.gd")
const Sim = preload("../src/campaign.gd")
const D = Sim.foreign
const Cases = D.Claims
const Trade = Sim.realm.Trade
var rules = Config.new()
var sim = Sim.new(rules)
var tests = 0
var failures = 0
var path = "user://summit-%d.save"%Time.get_ticks_usec()

func check(ok,label):
	tests += 1
	if not ok:
		printerr("FAIL  ",label)
		failures += 1

func fresh():
	sim.start("Mira","Vale","Merchant")

func restore():
	var next = Sim.new(rules)
	check(sim.save_game(path)=="Campaign saved.","save")
	check(next.restore(path)=="" and sim.s==next.s,"restore")
	return next

func alliance():
	fresh()
	var s = sim.s
	var home = s.towns[0]
	var h = s.diplomacy.houses[2]
	var start = home.coins
	var v = sim.politics.Votes.draft(sim,"Grant",0,4)
	check(not sim.politics.Votes.support(sim,v,4).parts.has("House treaty"),"neutral vote")
	D.ally(sim,2)
	check(not h.alliance and home.coins==start,"rejected treaty costs nothing")
	home.coins = 0
	D.ally(sim,2,true)
	check(not h.alliance and home.coins==0,"cannot borrow to feast")
	home.coins = start
	var original = Trade.draft(sim,2)
	Trade.propose(sim,2,original)
	D.ally(sim,2,true)
	D.ally(sim,2,true)
	check(home.coins==start-15 and h.alliance.until==12,"one funded feast")
	check(s.realm.lands[2].contract.price==2,"signed route unchanged")
	Trade.cancel(sim,2)
	check(Trade.quote(sim,2,original).limit==1,"better purchase price")
	check(Trade.quote(sim,2,Trade.draft(sim,2,false)).limit==3,"better selling price")
	check(sim.politics.Votes.support(sim,v,4).parts.get("House treaty")==12,"delegate support")
	check(not sim.politics.Votes.support(sim,v,1).parts.has("House treaty"),"bonus stays with envoy")
	var other = restore()
	other.politics.set_rival(other,4,true)
	check(not D.partner(other,2) and D.council_bonus(other,4)==0,"rivalry suspends bonus")
	D.swear(other,2,1)
	check(not other.s.diplomacy.houses[2].oath,"cannot swear as rival")
	D.dissolve(other,2)
	other.politics.set_rival(other,4,false)
	check(not other.s.diplomacy.houses[2].alliance and other.s.diplomacy.houses[2].reopen==4,"dissolution closes talks")
	s.dynasty.people[4].last_day = 1
	sim.advance()
	check(sim.realm.delegate(sim,2)!=4 and D.partner(sim,2),"new envoy keeps treaty")
	check(D.council_bonus(sim,4)==0 and D.council_bonus(sim,sim.realm.delegate(sim,2))==12,"support passes to replacement")
	for step in 11: sim.advance()
	check(not h.alliance and not D.partner(sim,2),"treaty expires")

func voluntary():
	fresh()
	var s = sim.s
	D.ally(sim,2,true)
	sim.dynasty.meet(sim,4,"Visit")
	var h = s.diplomacy.houses[2]
	for rate in [-1,0,6,2.1,5]:
		D.swear(sim,2,rate)
		check(not h.oath and h.alliance,"bad or excessive tribute rejected")
	D.swear(sim,2,2)
	check(h.oath.liege==0 and not h.alliance,"voluntary oath replaces alliance")
	check(not sim.controls(2) and sim.realm.owner(sim,2)=="Veyre" and s.realm.lands[2].auto,"vassal retains self-government")
	check(not Cases.error(sim,2).is_empty(),"cannot sue your vassal")
	var home = s.towns[0]
	var town = s.towns[2]
	var bank = home.coins
	var cost = town.coins+sim.report(2).income
	sim.advance()
	check(home.coins==bank+2 and town.coins==cost-2 and h.oath.total==2,"cash moves once")
	town.orders.reserve = town.coins+sim.report(2).income-1
	sim.advance()
	check(town.coins==town.orders.reserve and h.oath.paid==1 and h.oath.total==3,"preserve the local reserve")
	town.orders.reserve = 9999
	sim.advance()
	check(h.oath.paid==0 and s.diplomacy.received==0,"no tribute from protected funds")
	var old = h.oath.loyalty
	var id = sim.dynasty.officer(s.dynasty,"ward")
	sim.act("adopt",0)
	sim.dynasty.succeed(sim,id,"Succession")
	check(D.bound(sim,2) and h.oath.loyalty==old-12,"succession lowers loyalty and preserves fealty")
	h.oath.loyalty = 10
	sim.advance()
	check(D.urgent(sim).town==2 and h.oath.due==s.season+2,"warning before secession")
	var copy = restore()
	copy.advance()
	copy.advance()
	check(not copy.s.diplomacy.houses[2].oath and not copy.controls(2),"secession after grace")
	bank = home.coins
	cost = town.coins
	D.order(sim,2,"Grant")
	D.order(sim,2,"Grant")
	check(home.coins==bank-12 and town.coins==cost+12 and not h.oath.due,"one grant saves the oath")
	D.order(sim,2,"Lower")
	D.order(sim,2,"Lower")
	check(h.oath.rate==1,"minimum tribute protected")
	D.order(sim,2,"Release")
	check(not D.bound(sim,2) and not sim.controls(2),"release")
	bank = home.coins
	D.order(sim,2,"Grant")
	check(bank==home.coins,"no grants without an oath")

func claim():
	fresh()
	var s = sim.s
	var d = s.diplomacy
	var cash = s.towns[0].coins
	Cases.file(sim,2)
	check(not d.hearing and s.towns[0].coins==cash,"requires a legal connection")
	s.realm.lands[2].delivered = 2
	D.ally(sim,3,true)
	cash = s.towns[0].coins
	Cases.file(sim,2)
	Cases.file(sim,2)
	check(d.hearing.target==2 and s.towns[0].coins==cash-15,"single hearing fee")
	check(Cases.score(sim,d.hearing).value==52,"trade and ally evidence")
	check(not sim.realm.charter_error(sim,2).is_empty(),"cannot bypass pending claim with charter")
	check(not D.alliance_error(sim,2,true).is_empty(),"no treaty with defendant during claim")
	var losing = restore()
	for step in 3: losing.advance()
	check(not losing.s.diplomacy.hearing and not D.bound(losing,2) and losing.politics.rival(losing,4),"defeat leads to rivalry")
	check(not Cases.error(losing,2).is_empty(),"claim cooldown")
	var before = s.towns[2].coins
	Cases.intervene(sim,"Aid")
	Cases.intervene(sim,"Aid")
	check(s.towns[0].coins==cash-27 and s.towns[2].coins==before+12,"aid transferred exactly once")
	var winning = restore()
	var old = rules.diplomacy.claims.threshold
	rules.diplomacy.claims.threshold = 100
	for step in 3:
		sim.advance()
		winning.advance()
	rules.diplomacy.claims.threshold = old
	check(winning.s==sim.s and d.houses[2].oath.liege==0,"pending terms saved across mod changes")
	check(not sim.controls(2) and d.houses[2].oath.loyalty==45,"court awards tribute without ownership")
	check(d.houses[2].oath.total==0,"no retroactive tribute")
	sim.advance()
	check(d.houses[2].oath.total==2,"first tribute next season")
	sim.dynasty.change(sim,4,30,10,"Reconciled")
	sim.realm.charter(sim,2)
	check(sim.controls(2) and not d.houses[2].oath,"charter absorbs vassal")
	check(not D.partner(sim,2) and D.council_bonus(sim,4)==0,"no stale treaty benefit")

func local_works():
	fresh()
	var s = sim.s
	s.realm.lands[2].delivered = 1
	Cases.file(sim,2)
	var c = s.diplomacy.hearing
	check(Cases.score(sim,c).value==35,"baseline claim")
	sim.build(0,Vector2i(3,5),"House")
	sim.build(0,Vector2i(3,4),"Well")
	sim.build(0,Vector2i(2,5),"Well")
	check(Cases.score(sim,c).value==40,"new working service counts once")
	sim.build(0,Vector2i(4,5),"Market")
	check(Cases.score(sim,c).parts["Public works"]==10,"working market helps")
	sim.pause_site(0,Vector2i(4,5))
	check(Cases.score(sim,c).value==40,"paused service loses its vote")
	fresh()
	sim.dynasty.change(sim,4,50,45,"Courtship")
	sim.dynasty.accords.propose(sim,4,{"seat":0,"share":true,"steps":2})
	Cases.file(sim,2)
	check(Cases.score(sim,sim.s.diplomacy.hearing).parts.get("Marriage")==15,"marriage supports a claim")

func competition():
	fresh()
	var s = sim.s
	var d = s.diplomacy
	for step in 8: sim.advance()
	var c = d.hearing
	check(c.claimant>=2 and c.target!=c.claimant,"competing dynasties file")
	var id = sim.realm.delegate(sim,c.claimant)
	var other = sim.realm.delegate(sim,c.target)
	var defended = restore()
	Cases.intervene(defended,"Defend")
	var prior = sim.dynasty.bond(s,id).trust
	Cases.intervene(sim,"Support")
	Cases.intervene(sim,"Defend")
	check(c.choice=="Support" and sim.dynasty.bond(s,id).trust==prior+7,"one diplomatic intervention")
	check(sim.dynasty.bond(s,other).trust==19,"other side remembers opposition")
	for step in 3:
		sim.advance()
		defended.advance()
	check(not defended.s.diplomacy.houses[c.target].oath,"defence keeps independence")
	var oath = d.houses[c.target].oath
	check(oath.liege==c.claimant and not sim.controls(c.target),"rival becomes liege")
	check(not D.charter_error(sim,c.target).is_empty(),"respect foreign claim")
	for i in [c.claimant,c.target]: d.houses[i].cooldown = 0
	var rival = s.towns[c.claimant]
	var cash = rival.coins
	var income = sim.report(c.claimant).income
	s.realm.lands[c.claimant].next += 5
	sim.advance()
	check(oath.paid==2 and rival.coins==cash+income+2 and d.received==0,"tribute goes to rival")
	var copy = restore()
	for step in 11: copy.advance()
	check(not copy.s.diplomacy.houses[c.target].oath,"rival term ends")
	s.realm.lands[c.claimant].delivered = 3
	sim.realm.charter(sim,c.claimant)
	check(sim.controls(c.claimant) and not d.houses[c.target].oath,"incorporating liege releases foreign subjects")

func migration():
	fresh()
	var s = sim.s
	Trade.propose(sim,2,Trade.draft(sim,2))
	sim.advance()
	s.erase("diplomacy")
	var old = s.realm.duplicate(true)
	sim.save_game(path)
	check(not sim.restore(path) and sim.s.realm==old,"existing shipments and agreements migrate unchanged")
	check(sim.s.diplomacy.next==9 and sim.s.diplomacy.houses.size()==4,"migration starts the claim clock at current date")
	for n in 80: sim.advance()
	check(sim.s.diplomacy.journal.size()<=60,"bounded treaty record")
	for i in sim.s.diplomacy.houses:
		var h = sim.s.diplomacy.houses[i]
		check(not h.oath or not sim.s.diplomacy.houses[h.oath.liege].oath,"no cycles in liege chain")

func _initialize():
	check(rules.read()=="","configuration")
	alliance()
	voluntary()
	claim()
	local_works()
	competition()
	migration()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Diplomacy checks: ",tests,"   failures: ",failures)
	quit(failures)

