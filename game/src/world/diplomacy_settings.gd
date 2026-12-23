extends RefCounted

const LIMITS = {
	"alliances":{"standing":[1,100],"duration":[1,80],"feast_cost":[1,1000],
		"feast_support":[1,50],"council_support":[1,60],"trade_discount":[1,5]},
	"vassals":{"standing":[1,100],"per_coin":[1,40],"max_tribute":[1,10],"grant":[1,500],
		"grant_loyalty":[1,100],"grant_wait":[1,40],"inheritance_loss":[0,100],"warning":[1,40],"grace":[1,16]},
	"claims":{"interval":[2,100],"duration":[1,40],"fee":[1,1000],"threshold":[1,100],
		"ally_support":[1,50],"aid_cost":[1,1000],"aid_support":[1,60],"cooldown":[1,40],"rival_term":[1,100]}
}

var alliances = {}
var vassals = {}
var claims = {}

func read(folder):
	var file = ConfigFile.new()
	if file.load(folder+"diplomacy.txt")!=OK: return "Cannot read diplomacy.txt"
	for section in LIMITS:
		var data = get(section)
		for key in LIMITS[section]:
			var bounds = LIMITS[section][key]
			var n = file.get_value(section,key,null)
			if not n is int or n<bounds[0] or n>bounds[1]:
				return "diplomacy.txt  [%s] %s needs an integer from %d to %d"%[section,key,bounds[0],bounds[1]]
			data[key] = n
	return ""

