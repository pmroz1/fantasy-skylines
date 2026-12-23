extends SceneTree

const Config = preload("../src/config.gd")
const Sim = preload("../src/campaign.gd")
var rules = Config.new()
var game = Sim.new(rules)
var lin = game.dynasty
var talks = lin.accords
var failures = 0
var checks = 0
var path = "user://family-test-%d.save"%Time.get_ticks_usec()

func check(ok,note):
	checks += 1
	if not ok:
		printerr("FAIL  ",note)
		failures += 1

func round_trip(label):
	var other = Sim.new(rules)
	game.save_game(path)
	check(other.restore(path)=="" and game.s==other.s,label)
	game = other
	lin = game.dynasty
	talks = lin.accords

func identity():
	var custom = {"age":37,"pronouns":"they/them","portrait":6,"traits":["Generous","Frugal"],"goal":"Patron"}
	game.start("Fin","Alder","Merchant",{},false,custom)
	var s = game.s
	var p = s.dynasty.people[0]
	check(lin.age(s,p)==37 and p.pronouns==custom.pronouns and p.portrait==6,"identity")
	check(p.traits==custom.traits and s.towns[0].coins==165,"traits and upbringing")
	var old = s.duplicate(true)
	var gift = lin.meeting(s,4,"Gift")
	check(gift.cost==6 and gift.affection==20,"trait synergy")
	check(talks.evaluate(game,4,talks.draft()).score==44 and old==s,"reading prospects has no side effects")
	lin.meet(game,4,"Gift")
	check(s.towns[0].coins==159 and lin.bond(s,4).affection==40,"gifts")
	lin.meet(game,4,"Visit")
	check(lin.bond(s,4).trust==25,"meeting cooldown")
	game.advance()
	lin.meet(game,4,"Court")
	check(lin.bond(s,4).last==0,"courtship requires trust")
	lin.meet(game,4,"Visit")
	check(lin.bond(s,4).trust==35,"visit")
	game.advance()
	lin.meet(game,4,"Court")
	check(lin.bond(s,4).affection==59,"courtship")
	check(lin.meeting(s,1,"Court").reason!="","no courtship with sibling")
	game.build(0,Vector2i(9,5),"House")
	var start = s.towns[0].coins
	game.build(0,Vector2i(10,5),"Market")
	check(s.towns[0].coins==start-game.price(0,"Market")+rules.dynasty.terms.ambition_reward,"Patron reward")
	check(lin.bond(s,4).trust==50 and s.trust.sister==47,"project raises trust")
	check(lin.bond(s,1).trust==47 and lin.bond(s,1).events.size()==2,"office and personal history")
	game.build(0,Vector2i(10,6),"Market")
	check(lin.bond(s,4).trust==50,"request pays once")
	game.advance()
	game.advance()
	check(lin.age(s,p)==38,"annual birthday")
	game.act("doctor",0)
	game.act("sister",0)
	check(lin.bond(s,2).trust==30 and s.trust.sister==52,"council appointment and removal")
	round_trip("identity, relationships and memories")

func negotiation():
	game.start("Mira","Vale","Surveyor")
	var offer = talks.draft()
	var d = game.s.dynasty
	var before = game.s.duplicate(true)
	for i in [0,1,2,3,8,9,99]:
		talks.propose(game,i,offer)
	check(game.s==before,"no invalid or family matches")
	talks.propose(game,4,{"seat":0,"steps":-5,"share":false})
	check(game.s==before,"invalid settlements cannot create money")
	talks.propose(game,7,offer)
	check(d.declined.has(7) and lin.bond(game.s,7).trust==21 and d.pacts.is_empty(),"refusal")
	check(talks.evaluate(game,7,offer).error!="","refusal cooldown")
	game.advance()
	check(talks.evaluate(game,7,offer).error=="","talks reopen")
	talks.propose(game,4,offer)
	check(d.counter.id==4 and d.counter.offer.share and not offer.share,"counter asks for profit share")
	talks.propose(game,5,offer,true)
	check(d.counter.id==4 and d.pacts.is_empty(),"cannot swap counterparty")
	talks.decline(game)
	check(d.counter.is_empty() and lin.bond(game.s,4).affection==17,"declined counter")
	talks.propose(game,4,offer)
	game.advance()
	game.advance()
	check(not d.counter and d.pacts.is_empty(),"automatic expiry")
	var coins = game.s.towns[0].coins
	game.s.towns[0].coins = 0
	var better = {"seat":1,"steps":5,"share":true}
	talks.propose(game,6,better)
	check(d.pacts.is_empty() and game.s.towns[0].coins==0,"settlement cannot overdraw")
	game.s.towns[0].coins = coins
	var income = game.report(1).income
	talks.propose(game,6,better)
	check(game.s.towns[0].coins==coins-50+30 and d.people[0].achieved,"settlement and Matchmaker reward once")
	check(game.report(1).income==income+10 and game.report(0).income==0,"selected town receives net charter")
	var hill = game.s.towns[1].coins
	game.advance()
	check(game.s.towns[1].coins==hill+income+10,"actual treasury settlement")
	talks.propose(game,5,better)
	check(d.pacts.size()==1 and d.people[0].spouse==6 and d.people[6].spouse==0,"exclusive pact")
	round_trip("signed charter and spouse links")

func succession():
	game.start("Mira","Vale","Surveyor")
	talks.propose(game,4,talks.draft())
	round_trip("pending counteroffer")
	var d = game.s.dynasty
	talks.propose(game,4,{},true)
	check(d.people[4].spouse==0 and d.pacts[0].income==6,"honor saved terms")
	lin.meet(game,4,"Visit")
	game.advance()
	lin.meet(game,4,"Court")
	check(game.report(0).income==8 and lin.partnership(game.s)==2,"consort helps a trusted partner")
	lin.welcome(game,"Too soon")
	check(d.people.size()==10,"one year until first child")
	game.act("adopt",0)
	check(d.heir==3 and d.people[3].adopted and d.people[3].parents==[0],"adoption")
	game.act("retire",0)
	check(d.head==0,"minimum reign")
	for i in 3: game.advance()
	var first_id = d.people.size()
	lin.welcome(game,"   ")
	check(d.people.size()==first_id,"empty name")
	lin.welcome(game,"Arin")
	var child = d.people[first_id]
	check(child.parents==[0,4] and lin.age(game.s,child)==0,"parents")
	check(child.traits==["Patient","Diplomatic"],"inherits different traits")
	lin.nominate(game,1)
	check(d.heir==3,"nomination restricted to children")
	lin.nominate(game,first_id)
	check(d.heir==first_id and game.s.trust.ward==50,"passed over")
	game.act("retire",0)
	check(d.head==0 and d.heir==first_id,"minor cannot rule")
	for i in 72: game.advance()
	check(lin.age(game.s,child)==18,"comes of age")
	game.act("retire",0)
	check(d.head==first_id and game.s.founder=="Arin" and d.generation==2 and d.heir==-1,"adult child inherits")
	check(d.people[0].name=="Mira" and d.people[4].spouse==0 and game.report(0).income==6,"ancestry and inherited charter")
	check(not talks.available(game.s,4) and talks.available(game.s,5),"previous partners excluded")
	talks.propose(game,5,{"seat":1,"steps":5,"share":true})
	check(d.pacts.size()==2 and d.people[5].spouse==first_id,"second generation wedding")
	for i in 4: game.advance()
	var second_id = d.people.size()
	lin.welcome(game,"Kai")
	check(lin.children(d,first_id)==[second_id] and lin.children(d,0)==[3,first_id],"branches remain distinct")
	round_trip("three generations")

func adjusted_terms():
	game.start("Mira","Vale","Surveyor")
	var offer = {"seat":1,"steps":2,"share":true}
	talks.propose(game,6,offer)
	check(game.s.dynasty.counter.offer.steps==3,"counter asks for larger settlement")
	var coins = game.s.towns[0].coins
	game.save_game(path)
	var old_max = rules.dynasty.terms.max_steps
	rules.dynasty.terms.max_steps = 1
	check(game.restore(path)=="" and game.s.dynasty.counter.is_empty(),"mod invalidated old counter")
	check(game.s.towns[0].coins==coins and lin.bond(game.s,6).affection==20,"lapsed terms have no penalty")
	rules.dynasty.terms.max_steps = old_max

func legacy():
	game.start("Fern","Rivers","Surveyor",{},true)
	game.act("adopt",0)
	game.s.erase("dynasty")
	game.save_game(path)
	check(game.restore(path)=="" and game.s.dynasty.heir==3 and game.s.dynasty.people[0].name=="Fern","migrate earlier adoption")
	for i in 4: game.advance()
	game.act("retire",0)
	game.s.erase("dynasty")
	game.save_game(path)
	check(game.restore(path)=="" and game.s.dynasty.head==3 and game.s.founder=="Tala","migrate retired legacy ruler")

func _initialize():
	check(rules.read()=="","configuration")
	identity()
	negotiation()
	succession()
	adjusted_terms()
	legacy()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Dynasty checks: ",checks,"   failures: ",failures)
	quit(failures)

