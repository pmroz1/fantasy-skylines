extends "frontier.gd"

func begin():
	game.start("Mira","Vale","Surveyor")
	t = game.s.towns[0]
	t.freight.via_store = false

func wait_seasons(n):
	for i in n:
		game.advance()
		game.move_goods(75)

func campaign():
	begin()
	build(9,5,"House")
	build(11,5,"House")
	game.lay_street(0,[Vector2(7,4),Vector2(10,4.14),Vector2(13,3.85),Vector2(15,4)])
	for j in 6: build(7+j,3,["Farm","Timber","Quarry","Warehouse","Mill","Bakery"][j])
	build(10,5,"Market")
	build(10,6,"Well")
	var timber = t.wood
	wait_seasons(1)
	check(t.wood>timber and t.freight.received.has("bread"),"first harvest and carts from blank town")
	title(9,5,"Townspeople")
	build(11,6,"Watch")
	build(13,3,"Workshop")
	wait_seasons(4)
	check(t.tools==12,"delivered tools")
	build(14,3,"Farm")
	build(15,3,"Farm")
	build(8,5,"House")
	build(12,5,"House")
	wait_seasons(3)
	for p in [Vector2i(11,3),Vector2i(12,3),Vector2i(10,6)]:
		for i in 2: game.upgrade(0,p)
	build(9,6,"Chapel")
	wait_seasons(1)
	build(8,6,"School")
	wait_seasons(4)
	for p in [Vector2i(7,5),Vector2i(13,5),Vector2i(8,7),Vector2i(9,7),Vector2i(10,7)]: build(p.x,p.y,"House")
	wait_seasons(4)
	for p in [Vector2i(11,5),Vector2i(8,5),Vector2i(12,5),Vector2i(10,7)]: title(p.x,p.y,"Townspeople")
	title(11,5,"Knights")
	title(8,5,"Clergy")
	build(12,6,"Garrison")
	build(9,8,"Cathedral")
	wait_seasons(4)
	title(12,5,"Nobility")
	title(10,7,"Nobility")
	build(11,7,"Hall")
	wait_seasons(2)
	title(10,7,"Monarchs")
	build(12,7,"Palace")
	wait_seasons(3)
	var r = game.report(0)
	for id in Sim.Catalog.GROUPS: check(r.groups[id]>0,id+" present")
	check(game.s.has("kept") and r.fed==r.residents and r.working.has(Vector2i(12,7)),"freight palace pledge")
	var no_reserves = game.forecast(0,func(copy): copy.stock=0)
	check(no_reserves.fed==r.need and r.fed==r.spent.get(Vector2i(10,5),0),"bread alone feeds the city")
	print("Freight city ",r.groups,"  meals ",r.fed,"/",r.need,"   shipments ",t.freight.counter,"  delivered ",t.freight.received)

func _initialize():
	check(rules.read()=="","configuration")
	campaign()
	print("Freight growth failures: ",failed)
	quit(failed)
