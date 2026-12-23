extends SceneTree

const Config = preload("../src/config.gd")
const Sim = preload("../src/campaign.gd")
var rules = Config.new()
var game = Sim.new(rules)
var path = "user://life-test-%d.save"%Time.get_ticks_usec()
var failures = 0
var checks = 0

func check(ok,label):
	checks += 1
	if not ok:
		printerr("FAIL  ",label)
		failures += 1

func fresh():
	game.start("Mira","Vale","Surveyor")

func advance(count):
	for i in count: game.advance()

func wedding():
	game.dynasty.accords.propose(game,4,{"seat":0,"steps":2,"share":false})
	check(game.s.dynasty.people[0].spouse==4,"player wedding")

func reload_game(label):
	var old = game.s.duplicate(true)
	game.save_game(path)
	game = Sim.new(rules)
	check(game.restore(path)=="" and game.s==old,label)

func families():
	fresh()
	advance(2)
	var s = game.s
	var ids = s.life.events.filter(func(e): return e.kind=="Friendship")[0].ids
	var a = ids[0]
	var b = ids[1]
	check(a in game.life.friends(s,b) and b in game.life.friends(s,a),"reciprocal NPC friendship")
	var vote = game.politics.Votes.draft(game,"Grant",0,4)
	var before = game.politics.Votes.support(game,vote,b).total
	vote.yes[a] = "Ask"
	check(game.politics.Votes.support(game,vote,b).total==before+8,"friend endorsement")
	advance(2)
	check(s.life.match.a==1 and s.life.match.b>=10,"visiting adult courts a relative")
	check(s.dynasty.people[0].spouse<0 and game.dynasty.accords.available(s,4),"ruler and delegates reserved")
	var guest = s.life.match.b
	var copy = Sim.new(rules)
	copy.s = s.duplicate(true)
	reload_game("save mid-courtship")
	for i in 8:
		game.advance()
		copy.advance()
	check(game.s==copy.s,"deterministic weddings and births on reload")
	var d = game.s.dynasty
	check(d.people[1].spouse==guest and d.people[guest].spouse==1,"reciprocal NPC marriage")
	var child = game.dynasty.children(d,1)[0]
	var p = d.people[child]
	check(p.parents==[1,guest] and p.house=="Vale","side branch ancestry")
	check(p.traits[0] in d.people[1].traits and p.traits[1] in d.people[guest].traits and p.traits[0]!=p.traits[1],"inherited traits")
	check(game.dynasty.age(game.s,p)==0,"infant enters tree")
	check(not game.dynasty.accords.available(game.s,child) and not game.life.can_marry(game,child),"minor excluded from courtship")
	advance(72)
	check(game.dynasty.age(game.s,p)==18 and game.dynasty.children(d,1).size()==2,"adulthood and household size")
	check(game.s.life.events.any(func(e): return e.kind=="Adulthood" and child in e.ids),"adulthood recorded")

func losses():
	fresh()
	wedding()
	var s = game.s
	var d = s.dynasty
	game.dynasty.meet(game,4,"Visit")
	game.advance()
	game.dynasty.meet(game,4,"Court")
	check(game.dynasty.partnership(s)==2,"consort support")
	game.act("doctor",0)
	game.politics.Votes.start(game,"Grant",0,4)
	d.people[2].last_day = s.season+1
	d.people[4].last_day = s.season+1
	game.advance()
	check(not s.politics.motion and not s.towns[0].governor,"governor and motion vacated")
	check(d.slots[2]!=2 and d.slots[4]!=4,"new courtier and delegate")
	check(game.dynasty.income(s,0)==8 and game.dynasty.partnership(s)==0,"signed pact survives bereavement")
	check(game.dynasty.child_reason(s)!="" and d.people[0].spouse==4,"widowed family retains history")
	var age = game.dynasty.age(s,d.people[2])
	var old = s.duplicate(true)
	game.dynasty.meet(game,2,"Gift")
	game.politics.pursue(game,2,"Investigate")
	check(s==old,"no actions against deceased people")
	advance(8)
	check(game.dynasty.age(s,d.people[2])==age,"age freezes at death")
	game.act("doctor",1)
	check(s.towns[1].governor=="doctor" and game.dynasty.bond(s,d.slots[2]).trust==35,"successor can govern")
	fresh()
	game.dynasty.accords.propose(game,4,game.dynasty.accords.draft())
	game.s.dynasty.people[4].last_day = 1
	game.advance()
	check(not game.s.dynasty.counter and game.dynasty.accords.available(game.s,game.s.dynasty.slots[4]),"counteroffer lapses at death")
	advance(1)
	var claim = game.s.politics.petition.id
	game.s.dynasty.people[claim].last_day = 3
	game.advance()
	check(not game.s.politics.petition,"dead petitioner cannot take office")

func regencies():
	fresh()
	wedding()
	advance(4)
	game.dynasty.welcome(game,"Linn")
	var child = game.s.dynasty.people.size()-1
	game.dynasty.nominate(game,child)
	game.s.dynasty.people[0].last_day = 5
	game.advance()
	check(game.s.life.regency==child and game.s.dynasty.head==1,"adult relative governs for minor")
	check(game.s.dynasty.slots[1]!=1 and game.s.dynasty.heir==child,"regent leaves council seat")
	check(game.dynasty.retire_reason(game.s)!="","regency cannot be cut short")
	reload_game("save mid-regency")
	game.s.dynasty.people[1].last_day = 6
	game.advance()
	check(game.s.life.regency==child and game.s.dynasty.head!=child,"replacement regent preserves heir")
	advance(70)
	check(game.s.dynasty.head==child and game.s.life.regency==-1,"heir takes office on eighteenth birthday")
	check(game.s.dynasty.people[child].parents==[0,4],"guardian never overwrites parents")
	fresh()
	game.s.dynasty.people[0].last_day = 1
	game.s.dynasty.people[1].last_day = 1
	game.advance()
	check(game.dynasty.alive(game.s.dynasty,game.s.dynasty.head) and game.s.dynasty.head>=10,"council continuity without eligible adult")

func contested():
	fresh()
	wedding()
	game.act("adopt",0)
	advance(4)
	game.dynasty.welcome(game,"Iris")
	var child = game.s.dynasty.people.size()-1
	advance(72)
	game.dynasty.nominate(game,child)
	game.s.dynasty.people[0].last_day = game.s.season+1
	game.advance()
	check(game.s.dynasty.head==child and game.s.life.claim.id==3,"designated adult succeeds and sibling disputes")
	var proposal = game.politics.Votes.draft(game,"Grant",0,4)
	check(game.politics.Votes.support(game,proposal,1).parts["Disputed title"]==-10,"contested title affects votes")
	reload_game("save pending dispute")
	var original = game.s.duplicate(true)
	var cost = game.s.life.claim.cost
	var resolve = game.life.Succession
	game.s.towns[0].coins = cost-1
	resolve.resolve(game,"Settle")
	check(game.s.life.claim.id==3 and game.s.towns[0].coins==cost-1,"unaffordable settlement rejected")
	game.s.towns[0].coins = cost
	resolve.resolve(game,"Settle")
	check(not game.s.life.claim and game.s.towns[0].coins==0 and game.s.dynasty.head==child,"settlement paid by Reedbank")
	game.s = original.duplicate(true)
	resolve.resolve(game,"Yield")
	check(game.s.dynasty.head==3 and not game.s.life.claim and game.s.dynasty.pacts.size()==1,"yield title and keep house contracts")
	game.s = original.duplicate(true)
	advance(rules.life.succession.claim_seasons)
	check(not game.s.life.claim and game.politics.rival(game,3) and game.s.dynasty.head==child,"timeout upholds title and starts rivalry")
	game.dynasty.change(game,3,50,45,"Rebuilt a family bond.")
	game.politics.pursue(game,3,"Peace")
	check(not game.politics.rival(game,3),"reconciliation ends inheritance rivalry")

func longevity():
	fresh()
	var d = game.s.dynasty
	var old_day = d.people[0].last_day
	advance(old_day-rules.life.years.warning*4)
	check(d.people[0].frail and not d.people[0].has("died"),"advance warning")
	advance(rules.life.years.warning*4)
	check(d.people[0].died==old_day and d.head!=0,"natural death on saved date")
	var valid = true
	for j in 400:
		game.advance()
		if not game.dynasty.alive(d,d.head): valid = false
		if game.dynasty.age(game.s,d.people[d.head])<18: valid = false
		for member in d.slots.slice(1):
			if not game.dynasty.alive(d,member): valid = false
		var m = game.politics.Votes.draft(game,"Grant",0,d.slots[4])
		if m.voters.size()!=4 or d.head in m.voters: valid = false
		for voter in m.voters: game.politics.Votes.support(game,m,voter)
	check(valid,"a century of valid seats, voters and rulers")
	var symmetric = true
	for i in d.people.size():
		var p = d.people[i]
		if p.spouse>=0 and d.people[p.spouse].spouse!=i: symmetric = false
		for parent in p.parents:
			if d.people[parent].birth+72>p.birth and not p.adopted: symmetric = false
	check(symmetric and d.generation>2,"lineage remains linked across generations")
	print("Year ",1+floori(game.s.season/4.0),"  generation ",d.generation,"  people ",d.people.size(),"  events ",game.s.life.events.size())
	reload_game("large family archive")

func legacy():
	fresh()
	wedding()
	game.s.erase("life")
	game.s.dynasty.erase("slots")
	for p in game.s.dynasty.people:
		p.erase("last_day")
		p.erase("next_child")
	game.save_game(path)
	check(game.restore(path)=="" and game.s.dynasty.slots[1]==1,"migrate pre-life save")
	check(game.s.dynasty.people[0].next_child==4 and game.s.dynasty.people[0].spouse==4,"legacy marriage preserved")

func _initialize():
	check(rules.read()=="","life rules")
	families()
	losses()
	regencies()
	contested()
	longevity()
	legacy()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Life checks: ",checks,"   failures: ",failures)
	quit(failures)

