extends RefCounted

# A pupil's ID, parents and first two traits never change. The optional
# third trait and the qualification are determined once at graduation.
const Settings = preload("education_settings.gd")
const FIELDS = Settings.FIELDS
const RANKS = ["Unranked","Apprentice","Scholar","Master"]

static func ensure(sim):
	var s = sim.s
	if s.has("kin"): return
	s.kin = {"branches":{},"adviser":-1,"notice":-1}
	for id in s.dynasty.people.size():
		var p = s.dynasty.people[id]
		if p.house==s.clan and p.get("npc_family",false): sim.branches.found(sim,id,false)
		enrol(sim,id)
	sim.branches.refresh(sim)

static func affinity(p,spec):
	for key in spec.traits:
		if key in p.traits: return true
	return false

static func enrol(sim,id):
	var s = sim.s
	var d = s.dynasty
	var p = d.people[id]
	var age = sim.dynasty.age(s,p)
	if p.has("study") or p.has("died") or p.house!=s.clan or age>=18 or p.parents.size()!=2: return
	var cfg = sim.rules.education
	var focus = FIELDS[0]
	for key in FIELDS:
		if p.traits[0] in cfg.fields[key].traits:
			focus = key
			break
	var tutor = -1
	for parent in p.parents:
		if sim.dynasty.alive(d,parent) and sim.dynasty.age(s,d.people[parent])>=18:
			tutor = parent
			break
	var points = {}
	for field in FIELDS: points[field] = 0
	# Existing minors keep their traits and get only the base points for elapsed school years.
	points[focus] = maxi(0,age-5)*cfg.school.base
	p.study = {"focus":focus,"tutor":tutor,"years":{},"points":points,"decisions":{},
		"born":p.traits.slice(0,2),"last_age":age,"degree":{}}

static func pupils(sim,graduates=false):
	var d = sim.s.dynasty
	var ids = []
	for i in d.people.size():
		var p = d.people[i]
		if not p.has("study") or p.has("died"): continue
		var adult = not p.study.degree.is_empty()
		if graduates==adult: ids.append(i)
	return ids

static func eligible(sim,id):
	var d = sim.s.dynasty
	if not sim.dynasty.alive(d,id): return false
	var p = d.people[id]
	return p.has("study") and not p.study.degree and sim.dynasty.age(sim.s,p)<18

static func tutors(sim,id):
	var s = sim.s
	var d = s.dynasty
	var people = []
	for n in d.people.size():
		var p = d.people[n]
		if not sim.dynasty.alive(d,n) or sim.dynasty.age(s,p)<18: continue
		if n in d.people[id].parents or n in sim.dynasty.council(d) or p.house==s.clan or n==d.people[d.head].spouse:
			people.append(n)
	return people

static func assign(sim,id,tutor):
	if not eligible(sim,id) or tutor not in tutors(sim,id): return "Choose a living adult tutor."
	var d = sim.s.dynasty
	var child = d.people[id]
	if child.study.tutor==tutor: return "Already teaching this child."
	child.study.tutor = tutor
	var text = "%s began tutoring %s."%[d.people[tutor].name,child.name]
	sim.life.record(sim,"Tutorship",text,[id,tutor])
	return text

static func focus(sim,id,field):
	if not eligible(sim,id) or field not in FIELDS: return "Select a pupil and a field of study."
	var p = sim.s.dynasty.people[id]
	p.study.focus = field
	return "%s will study %s. Prior scores are kept."%[p.name,field.to_lower()]

static func pending(sim,id):
	if not eligible(sim,id): return []
	var p = sim.s.dynasty.people[id]
	var ages = []
	for age in Settings.AGES:
		if age<=sim.dynasty.age(sim.s,p) and age not in p.study.decisions: ages.append(age)
	return ages

static func decide(sim,id,age,option):
	if age not in pending(sim,id) or not option is int or option not in [0,1]:
		return "That lesson is unavailable."
	var p = sim.s.dynasty.people[id]
	var cfg = sim.rules.education
	var story = cfg.lessons[age]
	var key = story.fields[option]
	var points = cfg.school.choice_points
	p.study.decisions[age] = {"title":story.title,"choice":story.labels[option],"field":key,"points":points}
	p.study.points[key] += points
	var text = "%s   •   %s   •   +%d %s"%[p.name,story.labels[option],points,key]
	sim.dynasty.change(sim,id,3,4,"At age %d, you advised me to %s."%[age,story.labels[option].to_lower()])
	sim.life.record(sim,"Lesson",text,[id,sim.s.dynasty.head])
	return text

static func facility(sim,site):
	var t = sim.s.towns[0]
	if site not in t.cells.values(): return false
	for lot in sim.report(0).working:
		if t.cells[lot]==site: return true
	return false

static func forecast(sim,id):
	var d = sim.s.dynasty
	var p = d.people[id]
	var cfg = sim.rules.education
	var spec = cfg.fields[p.study.focus]
	var weights = cfg.school
	var parts = {"Study":weights.base}
	if affinity(p,spec): parts.Aptitude = weights.aptitude
	if sim.dynasty.alive(d,p.study.tutor):
		parts.Tutor = weights.tutor
		if affinity(d.people[p.study.tutor],spec): parts.Expertise = weights.expert
	if facility(sim,spec.site): parts.Practice = weights.practice
	var total = 0
	for n in parts.values(): total += n
	return {"value":total,"parts":parts}

static func rank(sim,points):
	var level = 0
	for threshold in sim.rules.education.school.levels:
		if points>=threshold: level += 1
	return level

static func result(sim,id):
	var d = sim.s.dynasty
	var study = d.people[id].study
	if study.degree: return study.degree
	var field = study.focus
	for key in FIELDS:
		if study.points[key]>study.points[field]: field = key
	var years = 0
	var mentor = -1
	for n in study.years:
		if study.years[n]>years:
			years = study.years[n]
			mentor = n
	var trait_name = ""
	if years>=sim.rules.education.school.mentor_years:
		for key in d.people[mentor].traits:
			if key not in study.born:
				trait_name = key
				break
	return {"field":field,"rank":rank(sim,study.points[field]),"trait":trait_name,"mentor":mentor,"years":years}

static func graduate(sim,id):
	var s = sim.s
	var p = s.dynasty.people[id]
	var degree = result(sim,id)
	p.study.degree = degree
	if degree.trait: p.traits.append(degree.trait)
	var text = "%s came of age. %s   •   %s."%[p.name,degree.field,RANKS[degree.rank]]
	var ids = [id]
	if degree.mentor>=0:
		ids.append(degree.mentor)
		if degree.trait: text += " Learned "+degree.trait+" from "+s.dynasty.people[degree.mentor].name+"."
	sim.life.record(sim,"Adulthood",text,ids)
	s.kin.notice = s.season

static func advance(sim):
	var s = sim.s
	var d = s.dynasty
	for id in pupils(sim):
		var p = d.people[id]
		var study = p.study
		if study.tutor>=0 and not sim.dynasty.alive(d,study.tutor):
			sim.life.record(sim,"Tutorship",p.name+" needs a new tutor.",[id,study.tutor])
			study.tutor = -1
			s.kin.notice = s.season
		var age = sim.dynasty.age(s,p)
		if age<6 or age<=study.last_age: continue
		study.last_age = age
		if study.tutor>=0:
			study.years[study.tutor] = study.years.get(study.tutor,0)+1
		study.points[study.focus] += forecast(sim,id).value
		if age>=18:
			graduate(sim,id)
		elif age in Settings.AGES:
			sim.life.record(sim,"Childhood","%s, age %d, asks your advice. Open Education."%[p.name,age],[id])
			s.kin.notice = s.season
	if not sim.dynasty.alive(d,s.kin.adviser): s.kin.adviser = -1

static func appoint(sim,id):
	var s = sim.s
	var d = s.dynasty
	if id not in pupils(sim,true) or id==d.head: return "Select another living graduate."
	var old = s.kin.adviser
	if old==id:
		s.kin.adviser = -1
		return sim.branches.adviser_changed(sim,old,-1)
	if not d.people[id].study.degree.rank: return "At least apprentice rank is required."
	s.kin.adviser = id
	return sim.branches.adviser_changed(sim,old,id)

# One qualified adviser can complement the ruler. Equal fields use the best rank.
static func bonus(sim,field):
	var s = sim.s
	var best = 0
	for id in [s.dynasty.head,s.kin.adviser]:
		if not sim.dynasty.alive(s.dynasty,id): continue
		var degree = s.dynasty.people[id].get("study",{}).get("degree",{})
		if degree.get("field")==field: best = maxi(best,degree.rank)
	return best*sim.rules.education.fields[field].per_rank

static func benefit(sim,field,level):
	var points = level*sim.rules.education.fields[field].per_rank
	match field:
		"Stewardship": return "+%d coins per season in Reedbank with a working market."%points
		"Diplomacy": return "+%d support in marriage talks and council votes."%points
		_: return "+%d support when pressing territorial claims."%points

