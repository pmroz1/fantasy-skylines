extends RefCounted

const FIELDS = ["Stewardship","Diplomacy","Leadership"]
const AGES = [6,12,16]
const KEYS = {
	"school":["base","aptitude","tutor","expert","practice","mentor_years","choice_points"],
	"branches":["patronage_cost","patronage_support","ally_threshold","feud_threshold","ally_votes","feud_votes"]
}
var school = {}
var branches = {}
var fields = {}
var lessons = {}

func read(folder,traits):
	var file = ConfigFile.new()
	if file.load(folder+"education.txt")!=OK: return "Cannot read education.txt"
	for section in KEYS:
		for key in KEYS[section]:
			var n = file.get_value(section,key,null)
			if not n is int or n<1 or n>100: return "education.txt  [%s] %s needs 1 to 100"%[section,key]
			get(section)[key] = n
	if school.mentor_years>13: return "education.txt needs at most 13 mentor years"
	if branches.ally_threshold<=branches.feud_threshold: return "education.txt needs a higher ally threshold"
	var levels = file.get_value("school","levels",null)
	var previous = 0
	if not levels is Array or levels.size()!=3: return "education.txt requires three rank thresholds"
	for n in levels:
		if not n is int or n<=previous or n>1000: return "education.txt needs increasing rank thresholds from 1 to 1000"
		previous = n
	school.levels = levels
	for key in FIELDS:
		var pair = file.get_value(key,"traits",null)
		var site = file.get_value(key,"site",null)
		var reward = file.get_value(key,"per_rank",null)
		var error = "education.txt  ["+key+"] needs "
		if not pair is Array or pair.size()!=2 or pair[0]==pair[1] or pair[0] not in traits or pair[1] not in traits:
			return error+"two different traits"
		if site not in preload("../settlement/catalog.gd").TIPS or site in ["Inspect","Remove","Road"]:
			return error+"a working building"
		if not reward is int or reward<1 or reward>50: return error+"a rank bonus from 1 to 50"
		fields[key] = {"traits":pair,"site":site,"per_rank":reward}
	for age in AGES:
		var section = "age_"+str(age)
		var data = {}
		var error = "education.txt needs a valid "+section+" lesson"
		for key in ["title","story","labels","fields"]:
			data[key] = file.get_value(section,key,null)
		if not valid(data.title) or not valid(data.story): return error
		if not data.labels is Array or not data.fields is Array or data.labels.size()!=2 or data.fields.size()!=2: return error
		for i in 2:
			if not valid(data.labels[i]) or data.fields[i] not in FIELDS: return error
		lessons[age] = data
	return ""

static func valid(value):
	return value is String and not value.strip_edges().is_empty()

