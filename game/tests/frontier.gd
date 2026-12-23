extends SceneTree

const Config = preload("../src/config.gd")
const Sim = preload("../src/campaign.gd")
var rules = Config.new()
var game = Sim.new(rules)
var t
var failed = 0

func check(ok,msg):
	if not ok:
		failed += 1
		printerr("FAIL  ",msg)

func begin():
	game.start("Mira","Vale","Surveyor")
	# Pre-freight save fixture. Old towns can still finish their original
	# campaign without a mandatory rebuild. See freight_growth.gd for new runs.
	game.s.towns[0] = game.economy.create()
	t = game.s.towns[0]

func build(x,y,id):
	var p = Vector2i(x,y)
	var msg = game.build(0,p,id)
	check(t.cells.get(p)==id,"%s at %s   %s"%[id,p,msg])

func wait_seasons(n):
	for i in n: game.advance()

func title(x,y,id):
	var p = Vector2i(x,y)
	var msg = game.promote(0,p,id)
	check(t.homes.has(p) and t.homes[p].group==id,id+"   "+msg)

func shortages():
	begin()
	var blank = t.duplicate(true)
	game.build(0,Vector2i(1,4),"Farm")
	game.lay_street(0,[Vector2(1,1),Vector2(1,2)])
	check(t==blank and t.cells.is_empty() and t.streets.is_empty(),"no infrastructure without people")
	build(3,4,"House")
	check(game.report(0).workers==6,"first household")
	build(2,3,"Timber")
	build(2,4,"Farm")
	build(2,5,"Quarry")
	build(3,3,"Market")
	var r = game.report(0)
	check(r.idle.get(Vector2i(3,3))=="Short 1 workers","insufficient staff")
	game.pause_site(0,Vector2i(2,5))
	check(game.report(0).working.has(Vector2i(3,3)) and game.report(0).stone==0,"reassign workers")
	build(4,4,"House")
	var before = t.duplicate(true)
	game.promote(0,Vector2i(4,4),"Townspeople")
	check(t==before,"no promotion without water")
	build(4,3,"Well")
	game.pause_site(0,Vector2i(2,4))
	wait_seasons(6)
	r = game.report(0)
	check(t.stock==0 and r.fed==0 and r.income==0,"shortage reduces tax and blocks growth")
	var offer = game.relief(0)
	var reserve = t.stock
	check(offer.contains("delivered") and reserve==6,"recovery")
	game.relief(0)
	check(t.stock==reserve,"aid limited to once per season")
	game.pause_site(0,Vector2i(2,4))
	wait_seasons(2)
	check(t.homes[Vector2i(4,4)].count==8,"supplied families grow")
	build(2,9,"Timber")
	check(not game.report(0).working.has(Vector2i(2,9)),"out of walking range")
	game.lay_street(0,[Vector2(3,5),Vector2(3,9)])
	check(game.report(0).working.has(Vector2i(2,9)),"road connects distant job")
	game.remove_street(0,0)
	check(not game.report(0).working.has(Vector2i(2,9)),"broken route")

func terrain():
	begin()
	build(-2,-1,"House")
	build(-2,0,"Timber")
	build(-1,-1,"Quarry")
	build(-2,-2,"Farm")
	check(game.report(0).stone==5,"ordinary quarry output")
	game.build(0,Vector2i(-1,-1),"Remove")
	build(-1,0,"Quarry")
	check(game.report(0).residents==6,"expanded terrain")
	begin()
	build(4,4,"House")
	build(5,4,"Farm")
	check(game.report(0).harvest==22,"fertile bank")
	build(8,4,"Timber")
	check(game.report(0).wood==0,"river separates jobs")
	build(5,3,"Road")
	build(7,3,"Road")
	build(4,3,"Road")
	build(8,3,"Road")
	build(6,3,"Bridge")
	check(game.report(0).wood==7,"jobs across a linked bridge")

func campaign():
	begin()
	build(9,4,"House")
	build(8,4,"Timber")
	build(8,5,"Farm")
	build(8,3,"Quarry")
	wait_seasons(1)
	check(t.wood==25 and t.stock==48 and t.stone==17,"production and consumption")
	build(9,3,"Well")
	build(10,3,"Market")
	build(10,4,"House")
	check(game.check(0,Vector2i(10,5),"Watch")!="","watch locked")
	title(9,4,"Townspeople")
	check(game.report(0).missing.get("Watch")==1,"new civic need")
	build(10,5,"Watch")
	build(9,5,"Workshop")
	wait_seasons(3)
	check(t.tools==9,"workshops process timber")
	build(11,5,"Farm")
	build(11,4,"House")
	build(11,3,"House")
	wait_seasons(5)
	title(10,4,"Townspeople")
	var blocked = game.promote(0,Vector2i(10,4),"Knights")
	check(blocked.contains("Martial"),"school required")
	build(10,2,"School")
	build(8,2,"Chapel")
	wait_seasons(4)
	build(7,4,"Farm")
	build(9,6,"House")
	build(10,6,"House")
	build(11,6,"House")
	build(7,3,"House")
	build(7,5,"House")
	for p in [Vector2i(9,3),Vector2i(8,5),Vector2i(11,5),Vector2i(7,4)]:
		for j in 2: game.upgrade(0,p)
	wait_seasons(5)
	title(10,4,"Knights")
	title(11,4,"Townspeople")
	title(11,4,"Clergy")
	build(9,2,"Garrison")
	build(11,2,"Cathedral")
	title(11,3,"Townspeople")
	title(11,3,"Nobility")
	wait_seasons(4)
	build(12,4,"Hall")
	title(9,6,"Townspeople")
	title(9,6,"Nobility")
	title(9,6,"Monarchs")
	build(12,5,"Palace")
	wait_seasons(2)
	var r = game.report(0)
	for id in Sim.Catalog.GROUPS: check(r.groups[id]>0,id+" present")
	check(game.s.has("kept") and r.fed==r.residents and r.working.has(Vector2i(12,5)),"palace pledge")
	check(t.coins>=0 and t.wood>=0 and t.stone>=0 and t.tools>=0,"solvent")
	print("Year ",1+floori(game.s.season/4.0),"  population ",r.groups,"  meals ",r.fed,"/",r.need,"  free workers ",r.free)
	var path = "user://frontier-%d.save"%Time.get_ticks_usec()
	if game.save_game(path)=="Campaign saved.":
		var other = Sim.new(rules)
		check(other.restore(path)=="" and game.s==other.s,"settlement roundtrip")
		game.advance()
		other.advance()
		check(other.s==game.s,"same next season after restore")
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	else: check(false,"temporary save")

func _initialize():
	check(rules.read()=="","configuration")
	shortages()
	terrain()
	campaign()
	print("Frontier failures: ",failed)
	if DisplayServer.get_name()=="headless": quit(failed)
	else: portrait.call_deferred()

func portrait():
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.sim.s = game.s.duplicate(true)
	main.estate = "Monarchs"
	main.districts_visible = false
	main.board.wide = true
	main.board.focus = Vector3(3.2,0,-.55)
	main.board.orbit(.15,-7)
	main.change_page("Build")
	for i in 5: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../RoyalCapital.png")
	quit(failed)
