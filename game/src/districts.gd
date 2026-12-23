extends RefCounted

# A district is a group of working sites. A water shortage can make a home
# inactive, but district perks never change the eligibility of their own sites.
const NAMES = ["Westfields","Riverfront","East Ward"]
const KEYS = ["Harvest","Freight","Rent"]
const SYMBOLS = ["grain","Bridge","House"]
const COLOURS = ["e4be6c","7bc6dc","df96a9"]
const MEMBERS = [["Farm","Timber","Granary"],["Bridge","Market"],["House","Well"]]
const UNITS = {"House":"households","Well":"tile radius","Bridge":"freight","Farm":"grain","Granary":"storage","Market":"sales income","Timber":"timber income"}

static func group(kind):
	for i in MEMBERS.size():
		if kind in MEMBERS[i]: return i
	return -1

static func calculate(t,operating,b):
	var districts = []
	for i in NAMES.size():
		var d = {"level":0,"total":0,"working":0,"steps":0,"bonus":0}
		for p in t.cells:
			if t.cells[p] not in MEMBERS[i]: continue
			d.total += 1
			if operating.has(p):
				d.working += 1
				d.steps += t.levels.get(p,1)-1
		if d.working>0: d.level = 1
		if d.working>=2 and d.steps>=1: d.level = 2
		if d.working>=3 and d.steps>=3: d.level = 3
		d.bonus = maxi(d.level-1,0)*b.district[KEYS[i]]
		districts.append(d)
	return districts

static func reward(i,amount):
	match i:
		0: return "+%d grain with a farm"%amount
		1: return "+%d freight with a bridge"%amount
		_: return "+%d coins if all are fed"%amount

static func goal(level):
	match level:
		0: return "Activate a site to found this district."
		1: return "Next level needs 2 working sites and 1 upgrade."
		2: return "Next level needs 3 working sites and 3 upgrades."
		_: return "Maximum district level reached."
