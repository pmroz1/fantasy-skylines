extends RefCounted

const PRIORITIES = ["Personal","Food","Services","Trade","Growth"]
const LIMITS = {"ceiling":[0,10000],"reserve":[0,10000],"target_homes":[1,30],
	"road_limit":[0,12],"mandate_bonus":[0,100],"request_bonus":[0,100]}

var defaults = {}
var weights = {}

func read(folder,roles,traits):
	var file = ConfigFile.new()
	if file.load(folder+"governors.txt")!=OK: return "Cannot read governors.txt"
	for key in LIMITS:
		var n = file.get_value("defaults",key,null)
		var bounds = LIMITS[key]
		if not n is int or n<bounds[0] or n>bounds[1]:
			return "governors.txt needs %s between %d and %d"%[key,bounds[0],bounds[1]]
		defaults[key] = n
	defaults.priority = file.get_value("defaults","priority","")
	if defaults.priority not in PRIORITIES: return "governors.txt needs a valid priority."
	for key in roles+traits:
		var row = file.get_value("offices" if key in roles else "traits",key,null)
		if not row is Array or row.size()!=4: return "governors.txt needs four weights for "+key
		weights[key] = {}
		for j in 4:
			if not row[j] is int or row[j]<0 or row[j]>100:
				return "governors.txt needs weights between 0 and 100 for "+key
			weights[key][PRIORITIES[j+1]] = row[j]
	return ""

func preference(role,traits,category):
	var total = weights[role][category]
	for key in traits: total += weights[key][category]
	return total

func speciality(role,traits):
	var best = "Food"
	for key in PRIORITIES.slice(2):
		if preference(role,traits,key)>preference(role,traits,best): best = key
	return best

