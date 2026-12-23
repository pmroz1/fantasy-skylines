extends RefCounted

const KEYS = ["sister","doctor","ward","ivy","tide","ember","dusk"]
const LIMITS = {
	"voting_seasons":[2,12],"support":[1,100],"report_cost":[0,999],"report_bonus":[1,100],
	"bribe_cost":[1,999],"bribe_exposure":[1,100],"secret_exposure":[1,100],
	"inquiry":[1,100],"trust_loss":[1,100],"grant":[1,999],"fair_income":[1,100],
	"fair_seasons":[1,50],"buyback":[1,999],"petition_wait":[1,20],
	"petition_term":[2,20],"settlement":[1,999]
}

var council = {}
var profiles = {}

func read(folder):
	var file = ConfigFile.new()
	if file.load(folder+"intrigue.txt")!=OK: return "Cannot read intrigue.txt"
	for key in LIMITS:
		var v = file.get_value("council",key,null)
		var bounds = LIMITS[key]
		if not v is int or v<bounds[0] or v>bounds[1]:
			return "intrigue.txt needs %s between %d and %d"%[key,bounds[0],bounds[1]]
		council[key] = v
	for i in KEYS.size():
		var key = KEYS[i]
		var profile = {}
		var fields = ["secret","clue"]
		if i<3:
			fields.append("voice")
			profile.seat = file.get_value(key,"seat",null)
			if not profile.seat is int or profile.seat not in [0,1]:
				return "intrigue.txt needs seat 0 or 1 for "+key
		for field in fields:
			var value = file.get_value(key,field,null)
			if not value is String or value.strip_edges().is_empty():
				return "intrigue.txt needs quoted text for %s / %s"%[key,field]
			profile[field] = value
		profiles[i+1] = profile
	return ""

