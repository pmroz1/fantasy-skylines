extends RefCounted

const Catalog = preload("catalog.gd")
const RATES = ["Light","Standard","Heavy"]
const LIMITS = {
	"families":{"savings":[0,999],"wage":[1,50],"shortage_cost":[0,50]},
	"taxes":{"Light":[0,99],"Standard":[100,100],"Heavy":[101,300]},
	"development":{"secure_seasons":[1,40],"renovation":[1,500],"reserve":[0,500],
		"distress_seasons":[1,40],"mobility_seasons":[1,40],"relief":[1,500]},
	"neighbourhoods":{"radius":[1,8],"garden_cost":[1,5000],"garden_timber":[0,500],
		"garden_saving":[1,10],"quarter_income":[0,100],"borough_income":[0,100]}
}
var families = {}
var taxes = {}
var development = {}
var neighbourhoods = {}
var budgets = {}

func read(folder):
	var file = ConfigFile.new()
	if file.load(folder+"households.txt")!=OK: return "Cannot read households.txt"
	for section in LIMITS:
		for key in LIMITS[section]:
			var n = file.get_value(section,key,null)
			var bounds = LIMITS[section][key]
			if not n is int or n<bounds[0] or n>bounds[1]:
				return "households.txt  [%s] %s needs an integer from %d to %d"%[section,key,bounds[0],bounds[1]]
			get(section)[key] = n
	for key in ["given","surnames"]:
		var names = file.get_value("families",key,null)
		if not names is Array or names.is_empty() or (key=="given" and names.size()!=12):
			return "households.txt needs 12 given names and a list of surnames."
		for name in names:
			if not name is String or name.strip_edges().is_empty(): return "households.txt needs valid names."
		families[key] = names
	for group in Catalog.GROUPS:
		var pair = file.get_value("budgets",group,null)
		var issue = "households.txt needs earnings and expenses for "+group
		if not pair is Array or pair.size()!=2: return issue
		for n in pair:
			if not n is int or n<0 or n>1000: return issue
		budgets[group] = {"income":pair[0],"cost":pair[1]}
	return ""

