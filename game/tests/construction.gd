extends "preview.gd"

func pointer(pos,down):
	var e = InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = pos
	root.push_input(e,true)

func project(point):
	return game.board.camera.unproject_position(game.Streets.world(point,0))

func drag(points,preview=false):
	pointer(project(points[0]),true)
	for point in points:
		var e = InputEventMouseMotion.new()
		e.button_mask = MOUSE_BUTTON_MASK_LEFT
		e.position = project(point)
		root.push_input(e,true)
		await process_frame
	if preview: await capture("RoadPlan")
	pointer(project(points[-1]),false)
	await process_frame

func run():
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	for i in 4: await process_frame
	await click(Vector2(1124,682))
	await click(Vector2(1124,754))
	var t = game.sim.s.towns[0]
	var count = t.streets.size()
	await click(Vector2(321,820))
	await drag([Vector2(3,6),Vector2(3.64,6.57),Vector2(4.55,6.37),Vector2(5.12,5.91)],true)
	check(t.streets.size()==count+1,"drag to build")
	await drag([Vector2(5,2),Vector2(8,2)])
	check(t.streets.size()==count+1,"river collision")
	await click(Vector2(202,820))
	await click(game.board.camera.unproject_position(Vector3(0,.1,0)))
	check(game.selection==Vector2i(6,4),"bridge selection")
	await click(Vector2(1295,718))
	check(t.levels.get(Vector2i(6,4))==2 and game.sim.report(0).fed==80,"upgrade bridge")
	await click(game.board.camera.unproject_position(Vector3(2,.52,-1)))
	await click(Vector2(1295,718))
	check(t.levels.get(Vector2i(8,3))==2,"upgrade home")
	await capture("Upgrades")
	await click(game.badges[1].get_global_rect().get_center())
	check(game.district==1,"district panel")
	await capture("Districts")
	await click(Vector2(1227,821))
	var index = t.streets.size()-1
	var line = t.streets[index]
	await click(project(line[line.size()/2]))
	check(t.streets.size()==count,"remove a curve")
	# Grow an end-state example through normal seasonal income and paid orders.
	# Skip redrawing the same buildings on each of the intervening turns.
	var sim = game.sim
	for season in 64: sim.advance()
	sim.lay_street(0,[Vector2(3,6),Vector2(3.64,6.57),Vector2(4.55,6.37),Vector2(5.12,5.91)])
	sim.build(0,Vector2i(6,3),"Bridge")
	for x in [5,7]: sim.build(0,Vector2i(x,3),"Road")
	sim.build(0,Vector2i(6,6),"Bridge")
	if sim.report(0).bridges<3:
		sim.lay_street(0,[Vector2(6.79,6),Vector2(7.35,6.24)])
	check(sim.report(0).bridges==3,"southern crossing between curved lanes")
	sim.build(0,Vector2i(5,7),"Farm")
	sim.build(0,Vector2i(3,1),"Granary")
	for p in [Vector2i(8,2),Vector2i(10,6),Vector2i(12,4)]: sim.build(0,p,"House")
	for kind in ["Well","Bridge","Market","House","Farm","Granary","Timber"]:
		for p in t.cells:
			if t.cells[p]==kind:
				for n in range(t.levels.get(p,1),3): sim.upgrade(0,p)
	for d in sim.report(0).districts: check(d.level==3,"district growth")
	check(t.coins>=0 and sim.report(0).fed==sim.report(0).need,"sustainable expansion")
	game.choose("Inspect")
	await capture("Developed")
	print("Construction UI failures: ",failed)
	quit(failed)
