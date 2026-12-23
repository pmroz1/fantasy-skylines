extends RefCounted

# This optional scenario uses ordinary pacts, production, births and
# education ticks so its history remains playable after saving.
static func prepare(sim):
	var s = sim.s
	var d = s.dynasty
	var partner = d.slots[4]
	var cfg = sim.rules.dynasty.houses.ivy
	sim.dynasty.change(sim,partner,75,80,"Our families grew up together by the river.")
	sim.dynasty.accords.propose(sim,partner,{"seat":cfg.seat,"steps":0,"share":false})
	if d.people[0].spouse!=partner: return "Check the marriage terms in dynasty.txt."
	sim.freight_village()
	while s.season<28:
		sim.move_goods(45.0)
		sim.advance()
		if d.head!=0: return "The founder must survive the first seven years."
		if s.season in [4,8]:
			if sim.dynasty.child_reason(s): return "Check the family's lifespans in life.txt."
			sim.dynasty.welcome(sim,"Jun" if s.season==4 else "Linn")
			if s.season==4: sim.dynasty.nominate(sim,d.people.size()-1)
	return ""

