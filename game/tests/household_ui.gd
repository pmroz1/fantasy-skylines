extends "preview.gd"

func run():
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	for i in 4: await process_frame
	await click(Vector2(478,836))
	var s = game.sim.s
	if not s or game.page!="Clan":
		printerr("The family scenario did not open")
		quit(1)
		return
	var d = s.dynasty
	var id = d.heir
	check(game.family.tab=="Education" and game.family.academy.person==id,"start with heir selected")
	check(s.season==28 and game.sim.school.pending(game.sim,id)==[6],"first birthday lesson")
	check(d.people[d.head].spouse==4 and game.sim.dynasty.children(d,d.head).size()==2,"founder's household")
	check(s.kin.branches.has(1) and s.towns[0].freight.counter>0,"branch and deliveries")
	await capture("RaiseAnHeir")
	await click(Vector2(779,837))
	await click(Vector2(768,827))
	check(6 in d.people[id].study.decisions,"resolve the first dilemma")
	await click(Vector2(71,569))
	await click(Vector2(1228,766))
	check(game.family.focus==1,"meet Ren")
	await click(Vector2(1231,549))
	check(game.sim.politics.rival(game.sim,1),"public rebuke")
	await click(Vector2(89,568))
	check(game.sim.branches.votes(game.sim)<0,"feud opposes motion")
	await capture("FamilyFeud")
	await click(Vector2(708,836))
	check(not game.sim.politics.rival(game.sim,1) and game.sim.branches.votes(game.sim)>0,"make peace at branch panel")
	await click(Vector2(331,490))
	check(game.family.tab=="Family tree" and game.family.focus in game.sim.dynasty.children(d,1),"follow a relative")
	await click(Vector2(79,180))
	check(game.town==0 and game.page=="Build","play scenario city")
	print("Household UI failures: ",failed)
	quit(failed)

