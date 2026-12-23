extends RefCounted

const BUILDINGS = ["Road","Bridge","House","Farm","Well","Market","Granary","Timber"]
const PEOPLE = ["sister","doctor","ward"]
var cost := {}
var balance := {}
var people := {}
var fields := {}
var motifs := {}
var upgrade := {}
var dynasty = preload("dynasty/catalog.gd").new()
var intrigue = preload("dynasty/intrigue_config.gd").new()
var life = preload("dynasty/life_config.gd").new()
var education = preload("dynasty/education_settings.gd").new()
var governors = preload("governance/settings.gd").new()
var provinces = preload("world/settings.gd").new()
var diplomacy = preload("world/diplomacy_settings.gd").new()
var settlement = preload("settlement/catalog.gd").new()
var households = preload("settlement/household_settings.gd").new()

func read(folder = "res://data/") -> String:
	for file in ["rules.txt","court.txt"]:
		var cfg = ConfigFile.new()
		if cfg.load(folder + file) != OK:
			return "Cannot read " + folder + file
		if file == "rules.txt":
			for section in ["cost","balance"]:
				var keys = BUILDINGS if section == "cost" else "coins food crossing freight households toll term trade tax".split(" ")
				for key in keys:
					var v = cfg.get_value(section,key,null)
					if typeof(v) != TYPE_INT or v < 1 or v > 10000:
						return "rules.txt  [%s] %s needs an integer from 1 to 10000" % [section,key]
					get(section)[key] = v
		else:
			for id in PEOPLE:
				people[id] = {}
				for key in ["name","role","wish"]:
					var v = cfg.get_value(id,key,null)
					if typeof(v) != TYPE_STRING or v.strip_edges().is_empty():
						return "court.txt  [%s] %s needs quoted text" % [id,key]
					people[id][key] = v
	var arms = ConfigFile.new()
	if arms.load(folder+"heraldry.txt") != OK or not arms.has_section("fields"):
		return "Cannot read heraldry.txt [fields]"
	fields.clear()
	for key in arms.get_section_keys("fields"):
		var hex = arms.get_value("fields",key)
		if typeof(hex) != TYPE_STRING or hex.length() != 6 or not Color.html_is_valid(hex):
			return "heraldry.txt requires six hex digits in quotes for "+key
		fields[key] = hex
	if fields.is_empty(): return "Give heraldry.txt at least one field colour."
	for key in ["stag","eagle","oak"]:
		var title = arms.get_value("motifs",key,null)
		if typeof(title) != TYPE_STRING or title.strip_edges().is_empty():
			return "heraldry.txt needs a name for "+key
		motifs[key] = title
	var dev = ConfigFile.new()
	if dev.load(folder+"development.txt") != OK:
		return "Cannot read development.txt"
	for section in ["upgrade","gain","district"]:
		var values = {}
		var keys = ["Harvest","Freight","Rent"] if section=="district" else BUILDINGS.slice(1)
		for key in keys:
			var amount = dev.get_value(section,key,null)
			if typeof(amount)!=TYPE_INT or amount<1 or amount>10000:
				return "development.txt  [%s] %s needs an integer from 1 to 10000" % [section,key]
			values[key] = amount
		if section=="upgrade": upgrade = values
		else: balance[section] = values
	var error = dynasty.read(folder)
	if error: return error
	error = intrigue.read(folder)
	if error: return error
	error = life.read(folder,dynasty.TRAITS)
	if error: return error
	error = education.read(folder,dynasty.TRAITS)
	if error: return error
	error = governors.read(folder,PEOPLE,dynasty.TRAITS)
	if error: return error
	error = provinces.read(folder,self)
	if error: return error
	error = diplomacy.read(folder)
	if error: return error
	error = households.read(folder)
	if error: return error
	return settlement.read(folder)
