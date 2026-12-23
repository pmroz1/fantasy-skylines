extends "preview.gd"

func run():
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	for i in 4: await process_frame
	await click(Vector2(179,832))
	if game.sim.s.is_empty():
		printerr("Missing freight scenario")
		quit(1)
		return
	var t = game.sim.s.towns[0]
	game.set_process(false)
	game._process(2.15)
	check(game.board.haulers.carts.size()==t.freight.trips.size() and t.freight.trips.size()>0,"cart models")
	await capture("Haulage")
	var id = t.freight.trips[0].id
	var tag = game.board.haulers.carts[id].tag
	await click(tag.get_rect().get_center())
	check(game.tracked==id,"select cargo")
	game._process(.05)
	check(game.hint.text.contains("lots left"),"moving cargo readout")
	game._process(6.7)
	game.selection = Vector2i(7,3)
	game.refresh()
	game._process(0)
	await capture("Mill")
	game._process(7.5)
	game.selection = Vector2i(9,5)
	game.refresh()
	game._process(0)
	await capture("Bread")
	await click(Vector2(1027,111))
	check(not game.auto_seasons,"manual seasons")
	await click(Vector2(825,112))
	check(not t.freight.via_store,"direct routes")
	await click(Vector2(940,109))
	await click(Vector2(940,109))
	var snapshot = t.freight.duplicate(true)
	game._process(2)
	check(t.freight.speed==0 and snapshot==t.freight,"freight paused")
	await click(Vector2(940,109))
	await click(Vector2(1027,111))
	game._process(45.1)
	check(game.sim.s.season==2,"automatic harvest")
	print("Freight UI failures: ",failed)
	quit(failed)
