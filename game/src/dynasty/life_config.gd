extends RefCounted

var years = {}
var succession = {}
var given = []
var houses = []
var visitors = []

func read(folder,traits):
	var file = ConfigFile.new()
	if file.load(folder+"life.txt")!=OK: return "Cannot read life.txt"
	for key in ["minimum_lifespan","maximum_lifespan","warning","last_match","last_child","match_interval","child_interval"]:
		var n = file.get_value("years",key,null)
		if not n is int or n<1 or n>120: return "life.txt needs an integer from 1 to 120 for "+key
		years[key] = n
	if years.minimum_lifespan<55 or years.maximum_lifespan<years.minimum_lifespan:
		return "life.txt needs lifespans of at least 55 and an ordered range."
	if years.last_match<18 or years.last_child<years.last_match or years.warning>=years.minimum_lifespan:
		return "life.txt needs valid ages for matches, children and warnings."
	for key in ["claim_seasons","settlement"]:
		var n = file.get_value("succession",key,null)
		if not n is int or n<1 or n>999: return "life.txt needs a positive value up to 999 for "+key
		succession[key] = n
	for key in ["given","houses"]:
		var names = file.get_value("names",key,null)
		if not names is Array or names.is_empty(): return "life.txt needs names for "+key
		for n in names:
			if not n is String or n.strip_edges().is_empty(): return "life.txt needs quoted names."
		set(key,names)
	visitors = file.get_value("visitors","traits",[])
	if not visitors is Array or visitors.size()!=4: return "life.txt needs four visiting courtiers."
	for row in visitors:
		if not row is Array or row.size()!=2 or row[0]==row[1] or row[0] not in traits or row[1] not in traits:
			return "life.txt needs two different known traits per visitor."
	return ""

