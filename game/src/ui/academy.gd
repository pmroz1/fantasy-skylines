extends RefCounted

const School = preload("../dynasty/education.gd")
const Kin = preload("../dynasty/branches.gd")
const BranchView = preload("branch_view.gd")
const SYMBOLS = ["Market","feather","Watch"]
var person = -1
var graduates = false
var view = "Studies"
var tutor_page = 0

func enter(g,id):
	var s = g.sim.s
	person = id
	view = "Studies"
	tutor_page = 0
	if g.family.tab=="Branches": return
	graduates = id in School.pupils(g.sim,true)
	if id<0:
		var list = School.pupils(g.sim)
		if not list: graduates = not School.pupils(g.sim,true).is_empty()
		for n in list:
			if School.pending(g.sim,n):
				person = n
				break
		if person<0 and s.dynasty.heir in list: person = s.dynasty.heir

func choose(g,id):
	person = id
	view = "Studies"
	tutor_page = 0
	g.refresh()

func mode(g,adults):
	graduates = adults
	choose(g,-1)

func screen(g,next):
	view = next
	tutor_page = 0
	g.refresh()

func set_tutor(g,id):
	g.status = School.assign(g.sim,person,id)
	screen(g,"Studies")

func cycle(g,step):
	tutor_page += step
	g.refresh()

func set_focus(g,key):
	g.status = School.focus(g.sim,person,key)
	g.refresh()

func decision(g,age,option):
	g.status = School.decide(g.sim,person,age,option)
	screen(g,"Studies")

func appoint(g):
	g.status = School.appoint(g.sim,person)
	g.refresh()

static func gate(b,why):
	if why:
		b.modulate = Color("a99f99")
		b.tooltip_text = why
	return b

func draw(g):
	if g.family.tab=="Branches":
		BranchView.draw(g,self)
		return
	var k = g.hud
	var d = g.sim.s.dynasty
	if g.sim.dynasty.alive(d,person) and d.people[person].has("study") and d.people[person].study.degree and not graduates:
		graduates = true
		view = "Studies"
	var ids = School.pupils(g.sim,graduates)
	if person not in ids:
		person = ids.front() if ids else -1
		view = "Studies"
	roster(g,ids)
	var box = k.panel(g.ui,508,510,539,373)
	var side = k.panel(g.ui,1058,210,368,673)
	if person<0:
		empty(g,box,side)
		return
	identity(g,side)
	if view=="Notes": notes(g,box)
	elif graduates: graduate(g,box)
	elif view=="Tutors": tutors(g,box)
	elif view=="Lesson" and School.pending(g.sim,person): lesson(g,box)
	else: studies(g,box)

func roster(g,ids):
	var k = g.hud
	var box = k.panel(g.ui,177,210,320,673)
	k.text(box,"House education",14,9,292,24,k.GOLD,43,true,true)
	k.button(box,"Pupils",13,60,137,44,mode.bind(g,false),"button" if graduates else "gold","",17)
	k.button(box,"Graduates",152,60,155,44,mode.bind(g,true),"gold" if graduates else "button","",17)
	var s = g.sim.s
	var pages = maxi(1,ceili(ids.size()/5.0))
	var page = maxi(0,floori(ids.find(person)/5.0))
	for j in mini(5,ids.size()-5*page):
		var id = ids[page*5+j]
		var p = s.dynasty.people[id]
		var detail = "Age %d   •   %s"%[g.sim.dynasty.age(s,p),p.study.focus]
		if graduates: detail = p.study.degree.field+"   •   "+School.RANKS[p.study.degree.rank]
		elif School.pending(g.sim,id): detail = "Age %d   •   Advice needed"%g.sim.dynasty.age(s,p)
		elif p.study.tutor<0: detail = "Choose a new tutor"
		g.family.list_row(g,box,id,115+78*j,288,id==person,detail,choose.bind(g,id))
	if not ids:
		var id = s.dynasty.head
		k.likeness(box,s,id,87,164,146,true)
		k.text(box,g.sim.dynasty.full(s.dynasty.people[id]),19,318,282,20,k.PALE,40,true,true)
		var message = "A child can start lessons on their sixth birthday. You can choose a tutor from birth."
		if graduates: message = "When a pupil turns 18, their studies become a lifelong qualification."
		k.prose(box,message,25,368,271,102,17,k.MUTED)
	if pages>1:
		k.button(box,"‹",16,508,52,40,choose.bind(g,ids[posmod(page-1,pages)*5]),"button","",22)
		k.text(box,"%d of %d"%[page+1,pages],73,508,171,17,k.GOLD,40,false,true)
		k.button(box,"›",250,508,52,40,choose.bind(g,ids[posmod(page+1,pages)*5]),"button","",22)
	var adviser = s.kin.adviser
	k.rule(box,19,558,282)
	k.text(box,"Adviser   •   "+(s.dynasty.people[adviser].name if adviser>=0 else "Vacant"),19,561,282,16,k.GOLD,35,false,true)
	k.button(box,"Advance one year",16,604,288,49,g.advance_year,"plum","next",17).tooltip_text = "Stops for lessons, adulthood and pending decisions."

func empty(g,box,side):
	var k = g.hud
	k.text(box,"Raising the next generation",20,19,499,24,k.GOLD,42,true,true)
	k.rule(box,22,76,495)
	var msg = "Marriage opens your household. Welcome a child one year after the wedding. Your relatives can also bring their children to study."
	if graduates: msg = "A graduate can serve as adviser. The ruler and adviser share their strongest rank in each field."
	k.prose(box,msg,27,83,486,114,18,k.PALE)
	k.button(box,"Marriage & household",22,216,495,56,g.family.open.bind(g,"Marriage"),"gold","feather")
	k.button(box,"View family tree",22,282,495,56,g.family.open.bind(g,"Family tree"),"button","Clan")
	k.text(side,"Fields of study",20,15,328,24,k.GOLD,42,true,true)
	for j in 3:
		var y = 81+j*163
		var field = School.FIELDS[j]
		k.rule(side,20,y-8,328)
		k.icon(side,SYMBOLS[j],22,y+9,29)
		k.text(side,field,64,y,280,21,k.PALE,44,true)
		k.text(side,"Practice   •   "+g.Catalog.title(g.rules.education.fields[field].site),23,y+46,321,17,k.GOLD)
		k.prose(side,"Per rank   •   "+School.benefit(g.sim,field,1),23,y+81,322,66,16)
	k.prose(side,"Working buildings in Reedbank give extra points on each school birthday.",23,571,323,78,17,k.PALE)

func identity(g,box):
	var k = g.hud
	var s = g.sim.s
	var d = s.dynasty
	var p = d.people[person]
	var st = p.study
	k.likeness(box,s,person,103,16,162,true)
	k.text(box,g.sim.dynasty.full(p),17,184,334,24,k.PALE,37,true,true)
	k.text(box,"Age %d   •   %s"%[g.sim.dynasty.age(s,p),g.sim.dynasty.role(s,person)],14,225,340,16,k.GOLD,27,false,true)
	k.rule(box,21,266,326)
	k.text(box,"Inherited traits",22,271,323,20,k.GOLD,41,true)
	for j in 2:
		var parent = p.parents[j]
		var b = k.button(box,"",17,318+j*60,334,56,g.family.open.bind(g,"Family tree",parent))
		k.likeness(b,s,parent,7,5,46)
		k.text(b,st.born[j],61,5,135,17,k.PALE,45,true)
		k.text(b,d.people[parent].name,200,5,121,16,k.GOLD,45).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		b.tooltip_text = g.rules.dynasty.traits[st.born[j]]
	k.rule(box,20,450,328)
	if graduates:
		var title = "Learned trait   •   "+(st.degree.trait if st.degree.trait else "None")
		k.text(box,title,20,460,327,19,k.GREEN,40,true)
		var count = st.decisions.size()
		k.text(box,"Family decisions   •   %d of 3"%count,20,509,327,17,k.MUTED)
		var root_id = p.get("branch",-1)
		if root_id>=0: k.button(box,"View branch",18,549,332,45,g.family.open.bind(g,"Branches",root_id),"plum","oak",17)
	else:
		var tutor = st.tutor
		k.text(box,"Tutor",20,460,324,20,k.GOLD,36,true)
		var button = k.button(box,"",16,500,336,83,screen.bind(g,"Tutors"),"plum")
		if tutor>=0:
			k.likeness(button,s,tutor,9,9,65)
			k.text(button,d.people[tutor].name,84,8,232,19,k.PALE,32,true)
			var count = st.years.get(tutor,0)
			k.text(button,"Change tutor   •   %d %s"%[count,"lesson" if count==1 else "lessons"],84,40,238,15,k.GOLD,31)
		else: k.text(button,"Choose a tutor",12,5,312,19,k.PALE,73,true,true)
	k.button(box,"View family tree",16,605,336,48,g.family.open.bind(g,"Family tree",person),"button","Clan",17)

func studies(g,box):
	var k = g.hud
	var p = g.sim.s.dynasty.people[person]
	var st = p.study
	var cfg = g.rules.education
	var plan = School.forecast(g.sim,person)
	var age = g.sim.dynasty.age(g.sim.s,p)
	k.text(box,"Course of study",20,12,270,23,k.GOLD,41,true)
	k.text(box,"+%d at age %d"%[plan.value,maxi(6,age+1)],289,12,229,17,k.GREEN,41,false,true)
	for j in 3:
		var key = School.FIELDS[j]
		var active = st.focus==key
		var value = st.points[key]
		var b = k.button(box,"",15+j*170,62,168,96,set_focus.bind(g,key),"gold" if active else "button")
		k.text(b,key,5,5,158,17,"302012" if active else k.PALE,34,true,true)
		k.text(b,"%d   •   %s"%[value,School.RANKS[School.rank(g.sim,value)]],5,37,158,15,"372410" if active else k.GOLD,30,false,true)
		k.bar(b,15,74,138,float(value)/cfg.school.levels.back(),k.GREEN if active else k.GOLD)
		b.tooltip_text = School.benefit(g.sim,key,1)+"\nRank thresholds   "+str(cfg.school.levels)
	var list = []
	for key in plan.parts: list.append("%s +%d"%[key,plan.parts[key]])
	k.text(box,"   ·   ".join(list),18,162,502,15,k.PALE,36,false,true)
	var name = g.Catalog.title(cfg.fields[st.focus].site)
	var tip = name+" in Reedbank gives practice." if plan.parts.has("Practice") else "Open a working "+name.to_lower()+" in Reedbank for +%d practice."%cfg.school.practice
	k.prose(box,tip,22,197,494,55,16,k.MUTED)
	var degree = School.result(g.sim,person)
	var taught = "A tutor can pass on a trait after %d lessons."%cfg.school.mentor_years
	if degree.years>=cfg.school.mentor_years:
		taught = "At 18, learn "+degree.trait+" from "+g.sim.s.dynasty.people[degree.mentor].name+"." if degree.trait else "The leading tutor shares both inherited traits."
	k.text(box,taught,22,252,493,16,k.GOLD,34)
	var pending = School.pending(g.sim,person)
	if pending:
		k.button(box,"Give advice   •   "+cfg.lessons[pending[0]].title,18,299,503,55,screen.bind(g,"Lesson"),"gold","feather",17)
	else:
		k.button(box,"Choose tutor",18,299,233,55,screen.bind(g,"Tutors"),"button","people",17)
		k.button(box,"Lesson journal",256,299,265,55,screen.bind(g,"Notes"),"plum","feather",17)

func tutors(g,box):
	var k = g.hud
	var s = g.sim.s
	var list = School.tutors(g.sim,person)
	var pages = maxi(1,ceili(list.size()/4.0))
	var page = posmod(tutor_page,pages)
	var focus = s.dynasty.people[person].study.focus
	k.text(box,"Tutor   •   "+focus,18,12,335,21,k.GOLD,41,true)
	k.button(box,"Back",398,12,122,41,screen.bind(g,"Studies"),"button","",17)
	for j in mini(4,list.size()-page*4):
		var id = list[j+page*4]
		var p = s.dynasty.people[id]
		var expert = School.affinity(p,g.rules.education.fields[focus])
		var b = k.button(box,"",16,60+j*62,506,60,set_tutor.bind(g,id),"plum" if expert else "button")
		k.likeness(b,s,id,8,5,50)
		k.text(b,p.name,68,4,236,18,k.PALE,27,true)
		k.text(b,"   •   ".join(p.traits),68,29,395,15,k.MUTED,24)
		k.text(b,"Expert   +%d"%g.rules.education.school.expert if expert else "Tutor",344,4,145,16,k.GREEN if expert else k.GOLD,27,false,true)
	k.button(box,"‹",17,315,62,40,cycle.bind(g,-1),"button","",22)
	k.text(box,"%d / %d   •   Choose a portrait"%[page+1,pages],87,315,365,16,k.MUTED,40,false,true)
	k.button(box,"›",459,315,62,40,cycle.bind(g,1),"button","",22)

func lesson(g,box):
	var k = g.hud
	var age = School.pending(g.sim,person)[0]
	var story = g.rules.education.lessons[age]
	var p = g.sim.s.dynasty.people[person]
	k.text(box,story.title,21,13,369,23,k.GOLD,42,true)
	k.button(box,"Later",398,15,120,41,screen.bind(g,"Studies"),"button","",17)
	k.prose(box,story.story.replace("{child}",p.name),24,69,492,103,18,k.PALE)
	k.text(box,"Age %d   •   Each choice gives +3 trust and +4 affection."%age,24,176,491,16,k.GOLD)
	for j in 2:
		var b = k.button(box,"",17,222+j*66,505,62,decision.bind(g,age,j),"plum" if j==0 else "button")
		k.text(b,story.labels[j],14,5,304,17,k.PALE,51,true)
		k.text(b,"+%d %s"%[g.rules.education.school.choice_points,story.fields[j]],315,5,178,16,k.GREEN,51).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

func notes(g,box):
	var k = g.hud
	var st = g.sim.s.dynasty.people[person].study
	k.text(box,"Lesson journal",22,14,322,23,k.GOLD,43,true)
	k.button(box,"Back",401,14,120,42,screen.bind(g,"Studies"))
	for j in 3:
		var age = School.Settings.AGES[j]
		var line = st.decisions.get(age,{})
		var y = 79+j*92
		k.rule(box,22,y-5,494)
		k.text(box,"Age %d   •   "%age+line.get("title",g.rules.education.lessons[age].title),24,y,492,19,k.PALE,38,true)
		var text = "%s   •   +%d %s"%[line.choice,line.points,line.field] if line else "No advice recorded."
		k.text(box,text,24,y+37,493,16,k.GOLD if line else k.MUTED,36)

func graduate(g,box):
	var k = g.hud
	var s = g.sim.s
	var p = s.dynasty.people[person]
	var degree = p.study.degree
	k.text(box,degree.field+"   •   "+School.RANKS[degree.rank],19,15,501,24,k.GOLD,42,true)
	var mentor = s.dynasty.people[degree.mentor].name if degree.mentor>=0 else "Independent"
	k.text(box,"%d points   •   %s   •   %d lessons"%[p.study.points[degree.field],mentor,degree.years],21,64,495,17,k.PALE,32)
	k.rule(box,20,110,497)
	k.prose(box,School.benefit(g.sim,degree.field,degree.rank) if degree.rank else "No qualification earned.",22,123,490,60,18,k.GREEN)
	var text = "The ruler and one adviser contribute their best rank in each field. Changing advisers replaces the previous appointment."
	if person==s.dynasty.head: text = "The head of the house contributes this benefit directly."
	k.prose(box,text,22,190,490,88,17,k.MUTED)
	k.button(box,"Lesson journal",17,298,220,53,screen.bind(g,"Notes"),"button","feather",16)
	var btn = k.button(box,"Dismiss adviser" if person==s.kin.adviser else "Appoint adviser",240,298,280,53,appoint.bind(g),"gold","Clan",18)
	if person==s.dynasty.head or not degree.rank: gate(btn,"Only another qualified graduate can serve.")

