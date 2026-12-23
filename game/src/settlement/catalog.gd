extends RefCounted

const GROUPS = ["Peasants","Townspeople","Knights","Clergy","Nobility","Monarchs"]
const FREIGHT = ["Farm","Warehouse","Mill","Bakery","Market","Granary"]
const REWARDS = {
	"Peasants":["Timber","Farm","Quarry","Well","Market","Granary","Bridge","Warehouse","Mill","Bakery"],
	"Townspeople":["Workshop","Watch","School","Chapel"],
	"Knights":["Garrison"], "Clergy":["Cathedral"], "Nobility":["Hall"], "Monarchs":["Palace"]}
const NEXT = {"Peasants":["Townspeople"],"Townspeople":["Knights","Clergy","Nobility"],"Nobility":["Monarchs"]}
const NEEDS = {
	"Peasants":["Well","Market"],
	"Townspeople":["Well","Market","Watch"],
	"Knights":["Well","Market","Watch","School"],
	"Clergy":["Well","Market","Watch","Chapel"],
	"Nobility":["Well","Market","Watch","Garrison"],
	"Monarchs":["Well","Market","Watch","Garrison","Cathedral","Hall"]}
const NAMES = {"Timber":"Woodcutter","Watch":"Watch post","School":"Martial school","Hall":"Great hall","Clergy":"High clergy","Monarchs":"Monarchs","Workshop":"Workshop"}
const TIPS = {
	"House":"Peasants move in immediately. Inspect their home to promote them.",
	"Road":"Drag to connect distant jobs to homes. A short walk needs no road. Click for a single link.",
	"Bridge":"Link roads on both banks. A working bridge lets residents reach jobs across the river.",
	"Inspect":"Select a house to see its needs or a workplace to manage staffing. Open Society for all six groups.",
	"Remove":"Remove a site or an entire drawn road. Dismantling a site recovers half its building materials.",
	"Timber":"Cut timber for new homes and public buildings.",
	"Farm":"Grow grain. Every resident eats one unit each season.",
	"Mill":"Mill carted grain into flour. Connect to a farm or warehouse by road.",
	"Bakery":"Bake flour into loaves. Carts deliver bread to a market or warehouse.",
	"Warehouse":"Stores grain, flour and bread. Unloads timber, stone and tools for construction.",
	"Quarry":"Gather stone for wells and public works.",
	"Well":"Supplies water to homes on the same bank. Needs no workers.",
	"Market":"Local stalls let nearby families buy food and enter town life.",
	"Granary":"Stores surplus grain for lean seasons.",
	"Workshop":"Turn 2 timber into tools each season for advanced sites and promotions.",
	"Watch":"Provides local law enforcement for townspeople and higher estates.",
	"School":"A martial school trains townspeople for knighthood.",
	"Chapel":"Supports worship and lets townspeople join the high clergy.",
	"Garrison":"Extends law enforcement. Nearby townspeople can join the nobility.",
	"Cathedral":"Provides worship, seasonal income and the church’s support for a monarch.",
	"Hall":"Seat of the nobility. Hosts the royal court and earns seasonal income.",
	"Palace":"A royal seat for the realm. Earns seasonal income and fulfils the founding pledge."}
const OUTPUTS = {"Timber":"timber","Farm":"grain","Mill":"flour","Bakery":"bread","Quarry":"stone","Workshop":"tools","Granary":"storage","Hall":"coins","Cathedral":"coins","Palace":"coins","Market":"coins"}
const COST_KEYS = ["coins","wood","stone","tools"]
const SITE_COLUMNS = ["coins","wood","stone","tools","jobs","output","radius"]
const CLASS_COLUMNS = ["threshold","base","growth","tax","coins","tools"]

var supplies = {}
var sites = {}
var groups = {}
var land = {}
var haul = {}
var start = {}

static func deposit(p):
	if p.x==6: return ""
	if absi(p.x-6)==1: return "Farm"
	match posmod(7*p.x+3*p.y,11):
		0: return "Timber"
		5: return "Quarry"
	return ""

static func title(id):
	return NAMES.get(id,id)

static func tip(t,id):
	if t.has("freight"):
		match id:
			"Farm": return "Grows grain each season. Freight carts bring it to a mill or storage."
			"Market": return "Accepts bread by road. Feeds nearby households on this bank."
			"Workshop": return "Receives timber by cart. Deliver its tools to a warehouse for construction."
			"Granary": return "Holds grain for mills. Carts need a connected road."
	return TIPS[id]

static func unlocked_by(kind):
	for group in GROUPS:
		if kind in REWARDS[group]: return group
	return ""

static func line(items):
	var words = []
	for kind in items: words.append(title(kind))
	return ", ".join(words)

static func cost_text(spec):
	var words = []
	for key in COST_KEYS:
		if spec.get(key,0)>0:
			words.append("%d %s"%[spec[key],"timber" if key=="wood" else key])
	return "Free" if words.is_empty() else " · ".join(words)

func load_rows(file,section,keys,columns,out):
	for key in keys:
		var row = file.get_value(section,key,null)
		if not row is Array or row.size()!=columns.size():
			return "settlement.txt [%s] %s needs %d values"%[section,key,columns.size()]
		var data = {}
		for j in row.size():
			if typeof(row[j])!=TYPE_INT or row[j]<0 or row[j]>10000:
				return "settlement.txt [%s] %s requires integers from 0 to 10000"%[section,key]
			data[columns[j]] = row[j]
		out[key] = data
	return ""

func read(folder):
	var file = ConfigFile.new()
	if file.load(folder+"settlement.txt")!=OK: return "Cannot read settlement.txt"
	for key in ["coins","wood","stone","tools","grain","storage"]:
		var value = file.get_value("start",key,null)
		if typeof(value)!=TYPE_INT or value<0 or value>10000: return "Invalid starting "+key+" in settlement.txt"
		supplies[key] = value
	var keys = ["House"]
	for kind in ["Farm","Timber","Quarry"]:
		var gain = file.get_value("land",kind,null)
		if typeof(gain)!=TYPE_INT or gain<0 or gain>10000: return "Invalid land bonus for "+kind
		land[kind] = gain
	for group in GROUPS: keys.append_array(REWARDS[group])
	var err = load_rows(file,"sites",keys,SITE_COLUMNS,sites)
	if err: return err
	err = load_rows(file,"estates",GROUPS,CLASS_COLUMNS,groups)
	if err: return err
	for group in groups:
		if groups[group].base<1: return "settlement.txt needs positive residents for "+group
	for key in COST_KEYS:
		if supplies[key]<sites.House[key]: return "settlement.txt must fund the first house."
	if file.load(folder+"freight.txt")!=OK: return "Cannot read freight.txt"
	for section in ["haul","start"]:
		var keys_needed = ["capacity","speed","dispatch_ticks","process_ticks","site_limit","warehouse_limit","batch","bread_per_flour","timber_per_batch"] if section=="haul" else ["provisions","wood","stone","coins"]
		for key in keys_needed:
			var value = file.get_value(section,key,null)
			if typeof(value)!=TYPE_INT or value<1 or value>10000: return "Invalid "+key+" in freight.txt"
			get(section)[key] = value
	if haul.site_limit<maxi(haul.bread_per_flour,haul.timber_per_batch):
		return "freight.txt site_limit cannot hold a recipe."
	return ""
