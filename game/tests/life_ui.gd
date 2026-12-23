extends "preview.gd"

func run():
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	for i in 4: await process_frame
	await click(Vector2(1124,754))
	var s = game.sim.s
	var d = s.dynasty
	await click(Vector2(78,232))
	await click(Vector2(1182,174))
	check(game.family.tab=="Life","house life tab")
	await click(Vector2(1250,811))
	check(s.season==2 and s.politics.petition,"advance year stops at petition")
	await click(Vector2(1250,811))
	check(s.season==2,"no unattended decisions")
	await click(Vector2(82,350))
	await click(Vector2(1195,704))
	check(not s.politics.petition,"answer petition")
	await click(Vector2(78,232))
	for i in 10: await click(Vector2(1384,42))
	check(s.season==12 and d.people[1].spouse>=0,"autonomous match")
	check(game.sim.dynasty.children(d,1).size()==1,"autonomous birth")
	await capture("HouseLife")
	await click(Vector2(814,744))
	check(game.family.tab=="Family tree" and game.family.focus==1,"view parent from birth record")
	await capture("Branch")
	await click(Vector2(1198,175))
	await click(Vector2(525,844))
	check(game.family.event_page==1,"older records")
	await click(Vector2(222,842))
	await click(Vector2(347,390))
	check(game.family.event_index==1,"select older event")
	# Run the actual marriage, births and seasons up to the founder's natural death.
	game.sim.dynasty.accords.propose(game.sim,4,{"seat":0,"steps":2,"share":false})
	for i in 4: game.sim.advance()
	game.sim.dynasty.welcome(game.sim,"Linn")
	var successor = d.people.size()-1
	game.sim.dynasty.nominate(game.sim,successor)
	for i in 4: game.sim.advance()
	game.sim.dynasty.welcome(game.sim,"Mara")
	var other = d.people.size()-1
	while s.season+1<d.people[0].last_day: game.sim.advance()
	game.refresh()
	await click(Vector2(1384,42))
	check(d.head==successor and s.life.claim.get("id")==other,"disputed succession opens automatically")
	await capture("Inheritance")
	var funds = s.towns[0].coins
	await click(Vector2(1214,644))
	check(not s.life.claim and s.towns[0].coins==funds-game.rules.life.succession.settlement,"settle estate")
	game.family.open(game,"Family tree",0)
	await capture("Memorial")
	game.family.open(game,"Relationships",0)
	await click(Vector2(1390,43))
	check(game.family.tab=="Relationships","memorial view")
	# Keep UI open when a delegate, courtier or member of a seated council dies.
	await click(Vector2(935,176))
	var delegate = d.slots[4]
	d.people[delegate].last_day = s.season+1
	await click(Vector2(1390,43))
	check(game.family.candidate==d.slots[4] and d.slots[4]!=delegate,"new marriage delegate")
	await click(Vector2(177,104))
	var guild = d.slots[1]
	d.people[guild].last_day = s.season+1
	await click(Vector2(1390,43))
	check(game.person==d.head and d.slots[1]!=guild,"replaced officer")
	await click(Vector2(176,106))
	check(game.person==d.slots[1],"new officer in court")
	await click(Vector2(75,348))
	await click(Vector2(255,176))
	await click(Vector2(466,615))
	check(game.intrigue.delegate==d.slots[5],"delegate selector after turnover")
	print("House life UI failures: ",failed)
	quit(failed)

