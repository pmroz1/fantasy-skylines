extends SceneTree

# Optional silent capture. Render at a fixed frame rate with --write-movie.
# These keys only move the camera and select buildings. The regular simulation
# determines all goods, routes, production, cart positions, and deliveries.
const SHOTS = [
	[0.0,-.8,18.6,Vector2i(1,3)],
	[3.0,-2.95,9.3,Vector2i(4,3)],
	[5.0,-2.95,9.3,Vector2i(4,3)],
	[9.0,0.0,9.3,Vector2i(7,3)],
	[12.0,0.0,9.3,Vector2i(7,3)],
	[16.0,1.9,10.6,Vector2i(9,5)],
	[19.0,1.9,10.6,Vector2i(9,5)],
	[23.0,-.85,10.5,Vector2i(4,3)],
	[25.0,-.85,10.5,Vector2i(4,3)],
	[29.0,-3.15,10.7,Vector2i(2,5)],
	[32.0,-3.15,10.7,Vector2i(2,5)],
	[35.0,-.55,17.6,Vector2i(2,5)]]

func _initialize():
	record.call_deferred()

func record():
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.sim.start("Mira","Vale","Surveyor")
	main.sim.freight_village()
	main.estate = "Freight"
	main.districts_visible = false
	main.change_page("Build")
	main.set_process(false)
	var board = main.board
	var cursor = 0
	for frame in 36*30:
		var second = frame/30.0
		if cursor+2<SHOTS.size() and second>=SHOTS[cursor+1][0]: cursor += 1
		var a = SHOTS[cursor]
		var b = SHOTS[cursor+1]
		var u = smoothstep(a[0],b[0],second)
		var site = a[3] if u<.48 else b[3]
		if main.selection!=site:
			main.selection = site
			main.refresh()
		board.focus = Vector3(lerpf(a[1],b[1],u),0,-.77)
		board.orbit(0,lerpf(a[2],b[2],u)-board.zoom)
		main._process(1.0/30.0)
		await process_frame
	quit()
