extends SceneTree

const Config = preload("../src/config.gd")
const Sim = preload("../src/campaign.gd")
var failures = 0

func check(result,scenario):
	if not result:
		printerr("FAIL ",scenario)
		failures += 1

func _initialize():
	var config = Config.new()
	check(config.read()=="","read config")
	var game = Sim.new(config)
	var arms = {"field":"872938","motif":"eagle"}
	game.start("Mira","Vale","Surveyor",arms,true)
	check(game.report(0).fed == 60 and game.report(0).need == 80,"baseline")
	game.act("trade",0)
	check(game.report(0).fed==80 and game.report(1).fed==40,"trade")
	game.act("trade",0)
	game.act("sponsor",0)
	game.build(0,Vector2i(6,3),"Bridge")
	check(game.report(0).fed==60,"unconnected bridge")
	for x in [5,7]: game.build(0,Vector2i(x,3),"Road")
	check(game.report(0).fed==80,"second bridge")
	game.advance()
	check(game.s.has("kept"),"pledge")
	var path = "user://test-%d.save"%Time.get_ticks_usec()
	game.save_game(path)
	var other = Sim.new(config)
	check(other.restore(path)=="" and other.s==game.s,"round trip")
	check(other.s.arms==arms,"custom arms")
	var legacy = Sim.new(config)
	legacy.start("Linn","Dale","Merchant",{},true)
	legacy.s.erase("arms")
	legacy.save_game(path)
	check(legacy.restore(path)=="" and legacy.s.arms==legacy.default_arms() and legacy.s.founder=="Linn","pre-heraldry campaign")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	for i in 7: other.advance()
	check(other.s.towns[0].charters.is_empty(),"expiry")
	game.act("scheme",0)
	game.act("adopt",0)
	for i in 4: game.advance()
	game.act("retire",0)
	check(game.s.retired and game.s.towns[0].charters.is_empty(),"handover and scheme")
	check(game.s.arms==arms,"inherit arms")
	game.start("Mira","Vale","Merchant",{},true)
	game.build(0,Vector2i(2,5),"Remove")
	check(game.report(0).fed==80,"freight relief")
	game.build(0,Vector2i(9,1),"Remove")
	game.act("doctor",0)
	game.advance()
	check(game.report(0).inactive==0,"governor well")
	print("Simulation failures: ",failures)
	quit(failures)

