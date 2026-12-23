extends SceneTree

var game
var failed = 0

func _initialize():
	run.call_deferred()

func check(ok,what):
	if not ok:
		printerr("FAIL  ",what)
		failed += 1

func capture(id):
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png("res://../"+id+".png")==OK,id)

# Exercise the GUI through viewport coordinates, including button hit testing,
# page changes, and the camera to grid projection.
func click(pos):
	var move = InputEventMouseMotion.new()
	move.position = pos
	root.push_input(move,true)
	for pressed in [true,false]:
		var e = InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
		e.position = pos
		root.push_input(e,true)
	await process_frame

func run():
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await capture("Founder")
	await click(Vector2(1336,381))
	await click(Vector2(1336,440))
	await click(Vector2(1124,682))
	await click(Vector2(1124,754))
	if game.sim.s.is_empty():
		printerr("Founder creation failed")
		quit(1)
		return
	check(game.sim.s.arms.motif=="eagle" and game.sim.s.arms.field=="872938","heraldry")
	await capture("Build")
	await click(game.board.camera.unproject_position(Vector3(2,.52,-1)))
	check(game.selection==Vector2i(8,3),"inspect a house")
	await click(Vector2(175,107))
	check(game.page=="Clan" and game.person==1,"sister portrait")
	await capture("Clan")
	await click(Vector2(89,289))
	check(game.page=="World","regional map")
	await capture("World")
	await click(Vector2(527,445))
	check(game.sim.s.trade and game.sim.report(0).fed==80,"import")
	await click(Vector2(527,445))
	await click(Vector2(265,772))
	check(game.page=="Build" and game.town==0,"visit")
	await click(Vector2(433,824))
	check(game.tool=="Bridge","toolbar bridge")
	await click(game.board.camera.unproject_position(Vector3(0,0,-1)))
	check(game.sim.s.towns[0].cells.get(Vector2i(6,3))=="Bridge","build bridge")
	await click(Vector2(328,820))
	for x in [-1,1]:
		await click(game.board.camera.unproject_position(Vector3(x,0,-1)))
	check(game.sim.report(0).fed==80,"connect bridge")
	for i in 3:
		await click(Vector2(1390,43))
		check(game.board.environment_key==i+1,"seasonal scenery")
	await capture("Winter")
	check(game.sim.s.has("kept"),"kept pledge")
	await click(Vector2(277,105))
	check(game.page=="Clan" and game.person==3,"ward portrait")
	await click(Vector2(846,828))
	check(game.sim.s.adopted,"adoption")
	await click(Vector2(1390,43))
	await click(Vector2(846,828))
	check(game.sim.s.retired and game.sim.s.arms.motif=="eagle","dynasty succession")
	await click(Vector2(1214,377))
	check(game.page=="Build" and game.town==1,"visit Highpine from council")
	check(game.board.last_arms==game.sim.s.arms,"banners follow house")
	print("UI interaction failures: ",failed)
	quit(failed)
