extends SceneTree

const Config = preload("../src/config.gd")
const Sim = preload("../src/campaign.gd")
const School = Sim.school
const Kin = Sim.branches
var rules = Config.new()
var sim = Sim.new(rules)
var tests = 0
var failures = 0
var path = "user://school-%d.save"%Time.get_ticks_usec()

func check(ok,label):
	tests += 1
	if not ok:
		printerr("FAIL  ",label)
		failures += 1

func advance(n):
	for i in n: sim.advance()

func fresh():
	sim.start("Mira","Vale","Merchant")

func birth():
	fresh()
	sim.dynasty.accords.propose(sim,4,{"seat":0,"steps":2,"share":false})
	advance(4)
	sim.dynasty.welcome(sim,"Jun")
	var id = sim.s.dynasty.people.size()-1
	sim.dynasty.nominate(sim,id)
	return id

func village():
	sim.build(0,Vector2i(3,5),"House")
	sim.build(0,Vector2i(3,4),"Well")
	sim.build(0,Vector2i(4,5),"Market")

func restore():
	var copy = Sim.new(rules)
	check(sim.save_game(path)=="Campaign saved.","save")
	check(copy.restore(path)=="" and copy.s==sim.s,"identical restore")
	return copy

func lessons():
	var id = birth()
	var s = sim.s
	var d = s.dynasty
	var p = d.people[id]
	var st = p.study
	check(st.born==["Patient","Diplomatic"] and p.traits==st.born,"inherited traits")
	check(p.parents==[0,4] and st.tutor==0 and id in School.pupils(sim),"pupil from birth")
	var old = s.duplicate(true)
	School.assign(sim,id,id)
	School.assign(sim,id,80)
	School.assign(sim,0,1)
	School.focus(sim,id,"Unknown")
	School.focus(sim,0,"Leadership")
	School.decide(sim,id,6,0)
	School.decide(sim,id,12,1)
	School.appoint(sim,id)
	check(old==s,"invalid orders have no effect")
	School.assign(sim,id,1)
	School.focus(sim,id,"Stewardship")
	check(st.tutor==1 and p.parents==[0,4],"guardian never overwrites parents")
	check(School.forecast(sim,id).value==5,"skilled tutor")
	village()
	check(School.forecast(sim,id).value==7,"market practice")
	sim.pause_site(0,Vector2i(4,5))
	check(School.forecast(sim,id).value==5,"paused market gives no practice")
	sim.pause_site(0,Vector2i(4,5))
	advance(23)
	check(st.points.Stewardship==0 and not School.pending(sim,id),"no early awards")
	sim.advance()
	check(st.points.Stewardship==7 and st.years[1]==1 and School.pending(sim,id)==[6],"sixth birthday")
	School.advance(sim)
	check(st.points.Stewardship==7,"no duplicate lesson")
	var trust = sim.dynasty.bond(s,id).trust
	School.decide(sim,id,6,0)
	check(st.points.Stewardship==15 and sim.dynasty.bond(s,id).trust==trust+3,"story reward and trust")
	old = s.duplicate(true)
	School.decide(sim,id,6,1)
	School.decide(sim,id,16,0)
	check(s==old,"no replay or future decisions")
	School.focus(sim,id,"Diplomacy")
	advance(4)
	check(st.points.Stewardship==15 and st.points.Diplomacy==6,"switch field and retain previous score")
	School.focus(sim,id,"Stewardship")
	var copy = restore()
	for n in 20:
		sim.advance()
		copy.advance()
	check(s==copy.s and School.pending(sim,id)==[12],"save between lessons")
	check(School.result(sim,id).trait=="Ambitious" and p.traits.size()==2,"mentor preview")
	School.decide(sim,id,12,1)
	advance(16)
	School.decide(sim,id,16,0)
	check(st.decisions.size()==3 and not School.pending(sim,id),"all three dilemmas")
	advance(8)
	check(p.traits==["Patient","Diplomatic","Ambitious"],"one extra learned trait")
	check(st.degree.rank==3 and st.degree.years==13 and st.degree.field=="Stewardship","graduation")
	check(st.born==["Patient","Diplomatic"],"provenance retained")
	check(School.pupils(sim,true).has(id) and not School.pupils(sim).has(id),"graduate archive")
	check(s.life.events.filter(func(e): return e.kind=="Adulthood" and id in e.ids).size()==1,"one adulthood event")
	old = s.duplicate(true)
	School.assign(sim,id,3)
	School.focus(sim,id,"Leadership")
	School.decide(sim,id,6,0)
	check(old==s,"graduate record locked")
	var income = sim.report(0).income
	School.appoint(sim,id)
	check(s.kin.adviser==id and sim.report(0).income==income+6,"adviser benefit")
	sim.pause_site(0,Vector2i(4,5))
	check(sim.report(0).stewardship==0,"bonus requires a working market")
	sim.pause_site(0,Vector2i(4,5))
	sim.dynasty.retire(sim)
	check(d.head==id and s.kin.adviser==-1 and sim.report(0).stewardship==6,"graduate inherits and vacates advisory seat")
	restore()

func teachers():
	var id = birth()
	var d = sim.s.dynasty
	var p = d.people[id]
	School.assign(sim,id,2)
	advance(36)
	d.people[2].last_day = sim.s.season+1
	sim.advance()
	check(p.study.tutor==-1 and p.study.years[2]==4,"late tutor history preserved")
	School.assign(sim,id,2)
	check(p.study.tutor==-1,"dead tutor ineligible")
	School.assign(sim,id,3)
	check(p.study.tutor==3,"replacement tutor")
	advance(35)
	check(p.study.degree.mentor==3 and p.study.degree.years==9 and p.traits[2]=="Charming","longest serving tutor")
	check(not School.pending(sim,id) and not p.study.decisions,"unanswered choices expire")
	School.appoint(sim,id)
	var level = p.study.degree.rank
	var c = sim.foreign.Claims.draft(sim,2)
	check(sim.foreign.Claims.score(sim,c).parts.get("Leadership")==4*level,"leadership supports claims")
	p.last_day = sim.s.season+1
	sim.advance()
	check(sim.s.kin.adviser==-1 and School.bonus(sim,"Leadership")==0,"adviser death")
	check(id not in School.pupils(sim,true),"deceased graduate excluded")
	id = birth()
	p = sim.s.dynasty.people[id]
	School.assign(sim,id,4)
	School.focus(sim,id,"Diplomacy")
	advance(72)
	check(p.traits==["Patient","Diplomatic"],"no duplicate taught trait")
	School.appoint(sim,id)
	var bonus = p.study.degree.rank*3
	var proposal = sim.politics.Votes.draft(sim,"Grant",0,4)
	check(sim.politics.Votes.support(sim,proposal,1).parts.get("Education")==bonus,"adviser helps votes")
	sim.dynasty.retire(sim)
	var target = sim.s.dynasty.slots[5]
	var score = sim.dynasty.accords.evaluate(sim,target,sim.dynasty.accords.draft())
	check(score.parts.get("Education")==bonus,"trained ruler negotiates marriages")

func branches():
	fresh()
	advance(12)
	var s = sim.s
	var d = s.dynasty
	var h = s.kin.branches[1]
	var child = sim.dynasty.children(d,1)[0]
	check(d.people[child].branch==1 and h.leader==1 and h.count==2,"side line and membership")
	check(h.site=="Market" and Kin.profile(sim,1).status=="Neutral","neutral before patronage")
	var money = s.towns[0].coins
	Kin.patronise(sim,1)
	check(not h.patron and money==s.towns[0].coins,"requires operating facility")
	village()
	money = s.towns[0].coins
	s.towns[0].coins = 0
	Kin.patronise(sim,1)
	check(not h.patron,"short funds")
	s.towns[0].coins = money
	Kin.patronise(sim,1)
	Kin.patronise(sim,1)
	check(h.patron and money-s.towns[0].coins==10,"patronage purchased once")
	var proposal = sim.politics.Votes.draft(sim,"Grant",0,4)
	check(Kin.votes(sim)==5 and sim.politics.Votes.support(sim,proposal,2).parts.get("Cadet branches")==5,"patron backs vote")
	sim.dynasty.meet(sim,1,"Challenge")
	check(Kin.profile(sim,1).status=="Feuding" and Kin.votes(sim)==-8,"rivalry overrides rank")
	sim.dynasty.change(sim,1,55,50,"Mended relations")
	sim.politics.pursue(sim,1,"Peace")
	check(Kin.votes(sim)==5,"feud settled")
	d.people[1].last_day = s.season+1
	sim.advance()
	check(h.leader==-1 and h.patron and Kin.votes(sim)==0,"dormant while minor")
	advance(71)
	check(h.leader==child and h.patron and h.count==1,"patronage inherited at majority")
	School.appoint(sim,child)
	check(Kin.profile(sim,1).parts.get("Adviser")==15,"branch appointment")
	School.appoint(sim,child)
	check(not Kin.profile(sim,1).parts.has("Adviser"),"dismiss adviser")
	restore()

func dispute():
	var id = birth()
	var s = sim.s
	var d = s.dynasty
	advance(4)
	sim.dynasty.welcome(sim,"Linn")
	var sibling = d.people.size()-1
	advance(72)
	d.people[0].last_day = s.season+1
	sim.advance()
	check(d.head==id and s.life.claim.id==sibling,"sibling challenges")
	var root = d.people[sibling].branch
	var copy = restore()
	sim.life.Succession.resolve(sim,"Uphold")
	copy.life.Succession.resolve(copy,"Settle")
	check(Kin.profile(sim,root).status=="Feuding" and s.kin.branches[root].settlement==-15,"upheld claim fuels feud")
	check(Kin.profile(copy,root).status=="Supportive" and copy.s.kin.branches[root].settlement==20,"settlement wins kin support")
	check(d.people[sibling].parents==[0,4],"same family links")

func migration():
	var id = birth()
	advance(32)
	var s = sim.s
	var old = s.towns.duplicate(true)
	s.erase("kin")
	for p in s.dynasty.people:
		p.erase("branch")
		p.erase("study")
	sim.save_game(path)
	check(not sim.restore(path),"pre-education campaign")
	check(sim.s.towns==old and sim.s.kin.branches.has(1),"reconstruct branches without changing towns")
	var p = sim.s.dynasty.people[id]
	check(p.study.points[p.study.focus]==6 and School.pending(sim,id)==[6],"base progress for existing minor")
	restore()

func _initialize():
	check(rules.read()=="","configuration")
	lessons()
	teachers()
	branches()
	dispute()
	migration()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Education checks: ",tests,"   failures: ",failures)
	quit(failures)

