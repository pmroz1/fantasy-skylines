extends RefCounted

const TRAITS = ["Patient","Ambitious","Generous","Diplomatic","Frugal","Charming"]
const HOUSES = ["ivy","tide","ember","dusk"]
const GOALS = {"Patron":"Build a market in Reedbank","Matchmaker":"Sign a marriage pact","Legacy":"Name an heir"}
var requests = {}
var traits = {}
var terms = {}
var houses = {}

func read(folder):
	var file = ConfigFile.new()
	if file.load(folder+"dynasty.txt") != OK: return "Cannot read dynasty.txt"
	for key in ["sister","doctor","ward"]+HOUSES:
		var site = file.get_value("projects",key,null)
		if site not in preload("../settlement/catalog.gd").TIPS or site in ["Remove","Inspect","Road"]:
			return "dynasty.txt needs a building ID for "+key
		requests[key] = site
	for key in TRAITS:
		var info = file.get_value("traits",key,null)
		if not info is String or info.strip_edges().is_empty(): return "dynasty.txt needs a description for "+key
		traits[key] = info
	for key in ["gift","settlement_step","max_steps","counter_range","counter_seasons","ambition_reward"]:
		var n = file.get_value("terms",key,null)
		if not n is int or n<1 or n>100: return "dynasty.txt needs a value from 1 to 100 for "+key
		terms[key] = n
	for key in HOUSES:
		var p = {}
		var error = "dynasty.txt  ["+key+"] needs valid "
		for field in ["name","house","pronouns","wish","motif","field","charter"]:
			var v = file.get_value(key,field,null)
			if not v is String or v.strip_edges().is_empty(): return error+field
			p[field] = v
		if p.motif not in ["oak","eagle","stag"] or p.field.length()!=6 or not Color.html_is_valid(p.field): return error+"heraldry"
		for field in ["age","target","income","seat"]:
			var v = file.get_value(key,field,null)
			if not v is int or v<0 or v>100: return error+field
			p[field] = v
		if p.age<18 or p.seat>1 or p.income<3 or p.target<1: return error+"age, seat, income and target"
		var pair = file.get_value(key,"traits",null)
		if not pair is Array or pair.size()!=2 or pair[0]==pair[1] or pair[0] not in TRAITS or pair[1] not in TRAITS:
			return error+"traits"
		p.traits = pair
		houses[key] = p
	return ""
