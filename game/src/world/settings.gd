extends RefCounted

const GOODS = {"wood":"Timber","stone":"Stone","tools":"Tools","stock":"Food"}
const LIMITS = {"capacity":[1,40],"counter_seasons":[1,12],"charter_deliveries":[1,30],
	"charter_standing":[1,100],"charter_price":[1,5000]}
var towns = {}
var caravans = {}

func read(folder,rules):
	var file = ConfigFile.new()
	if file.load(folder+"provinces.txt")!=OK: return "Cannot read provinces.txt"
	for key in LIMITS:
		var n = file.get_value("caravans",key,null)
		var bounds = LIMITS[key]
		if not n is int or n<bounds[0] or n>bounds[1]:
			return "provinces.txt needs %s between %d and %d"%[key,bounds[0],bounds[1]]
		caravans[key] = n
	var names = ["Reedbank","Highpine"]
	for house in rules.dynasty.HOUSES:
		var spec = {"house":house}
		var err = "provinces.txt  ["+house+"] needs a valid "
		for key in ["city","exports","imports","priority","role"]:
			var v = file.get_value(house,key,null)
			if not v is String or v.strip_edges().is_empty(): return err+key
			spec[key] = v
		if spec.city in names: return err+"unique city name"
		if spec.exports not in GOODS or spec.imports not in GOODS or spec.imports==spec.exports: return err+"pair of goods"
		if spec.priority not in rules.governors.PRIORITIES or spec.role not in rules.PEOPLE: return err+"role and priority"
		for key in ["ask","bid","travel","interval"]:
			var v = file.get_value(house,key,null)
			if not v is int or v<1 or v>10: return err+key+" from 1 to 10"
			spec[key] = v
		towns[names.size()] = spec
		names.append(spec.city)
	return ""

