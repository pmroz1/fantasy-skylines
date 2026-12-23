extends RefCounted

# Border segments are shared by both neighbours. Hit testing uses the
# very same polygons as the colour wash on the painted map.
const STOPS = [Vector2(304,553),Vector2(811,363),Vector2(319,245),
	Vector2(559,746),Vector2(782,170),Vector2(853,614)]
const EDGES = [
	[Vector2(0,411),Vector2(146,365),Vector2(254,396),Vector2(364,330),Vector2(463,332)],
	[Vector2(463,332),Vector2(497,272),Vector2(482,250),Vector2(532,212)],
	[Vector2(532,212),Vector2(520,161),Vector2(565,93),Vector2(551,0)],
	[Vector2(532,212),Vector2(618,214),Vector2(696,275),Vector2(862,251),Vector2(959,287),Vector2(1440,260)],
	[Vector2(463,332),Vector2(526,357),Vector2(571,431),Vector2(625,465),Vector2(607,516)],
	[Vector2(607,516),Vector2(693,475),Vector2(773,509),Vector2(920,465),Vector2(988,485),Vector2(1440,453)],
	[Vector2(607,516),Vector2(586,582),Vector2(519,615),Vector2(506,674)],
	[Vector2(506,674),Vector2(392,729),Vector2(380,832),Vector2(314,900)],
	[Vector2(506,674),Vector2(612,653),Vector2(678,747),Vector2(736,765),Vector2(760,840),Vector2(830,900)]
]
const REGIONS = [
	[1,5,7,8,Vector2(0,900)],[-5,2,4,-6],[1,2,3,Vector2(0,0)],
	[-8,9],[-3,4,Vector2(1440,0)],[-7,6,Vector2(1440,900),-9]
]
const BENDS = [Vector2.ZERO,Vector2(534,445),Vector2(238,386),Vector2(480,615),Vector2(562,284),Vector2(610,546)]
var polygons = []
var borders = []
var motion_season = -1
var motion_start = 0

func _init():
	var rng = RandomNumberGenerator.new()
	rng.seed = 7561
	for edge in EDGES:
		var points = []
		for j in range(1,edge.size()):
			var a = edge[j-1]
			var b = edge[j]
			var n = ceili(a.distance_to(b)/9.0)
			for step in n:
				var p = a.lerp(b,float(step)/n)
				if step>0: p += a.direction_to(b).orthogonal()*rng.randf_range(-6,6)
				points.append(p)
		points.append(edge.back())
		borders.append(points)
	for region in REGIONS:
		var points = []
		for ref in region:
			if ref is Vector2:
				points.append(ref)
				continue
			var edge = borders[absi(ref)-1].duplicate()
			if ref<0: edge.reverse()
			if points and points.back()==edge[0]: edge.pop_front()
			points.append_array(edge)
		polygons.append(PackedVector2Array(points))

func map_input(event,g):
	if not event is InputEventMouseButton or not event.pressed or event.button_index!=MOUSE_BUTTON_LEFT: return
	for i in polygons.size():
		if Geometry2D.is_point_in_polygon(event.position,polygons[i]):
			g.atlas.select(g,i)
			return

func paint(c,g,selected):
	for i in polygons.size():
		var ink = Color(g.sim.realm.arms(g.sim,i).field)
		ink.a = .21 if i!=selected else .32
		c.draw_colored_polygon(polygons[i],ink)
	for edge in borders:
		c.draw_polyline(edge,Color("2a1c21bc"),3.7,true)
		c.draw_polyline(edge,Color("ffe5a7a5"),1.15,true)
	var line = Array(polygons[selected])
	line.append(line[0])
	c.draw_polyline(line,Color("68370b8c"),7,true)
	c.draw_polyline(line,Color("ffde89"),2.4,true)
	for i in range(1,STOPS.size()):
		var active = g.sim.s.trade if i==1 else not g.sim.s.realm.lands[i].contract.is_empty()
		if i!=1 and not active and not g.sim.realm.Trade.shipments(g.sim.s,i): continue
		var path = [STOPS[0],BENDS[i],STOPS[i]]
		c.draw_polyline(path,Color("382018b6"),6,true)
		for j in 2:
			c.draw_dashed_line(path[j],path[j+1],Color("ffdf8a" if active else "e5b98b"),2.7,9)

static func position_on_road(i,f):
	var a = STOPS[0].lerp(BENDS[i],minf(1,2*f))
	return a.lerp(STOPS[i],maxf(0,2*f-1))

func caravan(g,trip):
	var k = g.hud
	var i = trip.land
	var marker = k.button(g.ui,"",0,0,42,42,g.atlas.select.bind(g,i,"Trade"),"gold","Cart")
	var badge = k.deco(marker,26,23,26,26)
	badge.draw.connect(func():
		badge.draw_circle(Vector2(13,13),13,Color("221d24"),true,-1,true)
		badge.draw_circle(Vector2(13,13),12,k.EDGE,false,1.3,true))
	k.icon(badge,g.atlas.ICONS[trip.good],5,5,16)
	var duration = trip.due-trip.depart
	var age = g.sim.s.season-trip.depart
	var eta = "%d seasons left"%(duration-age) if age<duration else "Waiting for storage"
	marker.tooltip_text = "%s → %s    •    %d %s    •    %s"%[g.NAMES[trip.from],g.NAMES[trip.to],trip.amount,
		g.rules.provinces.GOODS[trip.good].to_lower(),eta]
	# Each season animates one leg of a saved journey. The marker then
	# holds its position until the player advances the simulation.
	var start = [0,0,.215,.38,.14,.24][i]
	var end = [0,0,.75,.73,.68,.69][i]
	var move = func(f):
		var progress = lerpf(start,end,clampf(f if trip.from==0 else 1-f,0,1))
		marker.position = position_on_road(i,progress)-Vector2(21,21)
	var elapsed = clampf((Time.get_ticks_msec()-motion_start)/4000.0,0,1)
	var progress = (age+elapsed*.86)/duration
	move.call(progress)
	if age<duration and elapsed<1:
		marker.create_tween().tween_method(move,progress,(age+.86)/duration,4.0*(1.0-elapsed))

func draw(g,selected):
	var k = g.hud
	if motion_season!=g.sim.s.season:
		motion_season = g.sim.s.season
		motion_start = Time.get_ticks_msec()
	var bg = k.background(g.ui,"atlas")
	var chart = k.place(bg,Control.new(),0,0,1440,900)
	chart.gui_input.connect(map_input.bind(g))
	chart.draw.connect(paint.bind(chart,g,selected))
	for i in STOPS.size():
		var p = STOPS[i]
		var active = i==selected
		var owned = g.sim.controls(i)
		var pin = k.button(g.ui,"",p.x-111,p.y-36,222,72,g.atlas.select.bind(g,i),"gold" if active else "button")
		k.arms(pin,g.sim.realm.arms(g.sim,i),1,1,71)
		k.text(pin,g.NAMES[i],76,5,138,21,"281a16" if active else k.PALE,34,true)
		var owner = g.sim.realm.owner(g.sim,i)
		k.text(pin,"House "+owner,76,34,138,16,"5f391d" if active else k.GOLD,30)
		pin.tooltip_text = "Your province" if owned else "Select to visit or negotiate with House "+owner
		if i>=2:
			var land = g.sim.s.realm.lands[i]
			var h = g.sim.s.diplomacy.houses[i]
			var hearing = g.sim.s.diplomacy.hearing
			var disputed = hearing and i==hearing.target
			if disputed or h.oath or h.alliance:
				var label = "Claim" if disputed else g.sim.foreign.status(g.sim,i)
				var treaty = k.button(g.ui,label,p.x-105,p.y-61,135,32,g.diplomacy.open.bind(g,i,"Claims" if disputed else "Treaties"),"plum","",15)
				treaty.tooltip_text = "View diplomacy"
			if land.contract or land.counter:
				var badge = k.button(g.ui,"",p.x+84,p.y-54,40,40,g.atlas.select.bind(g,i,"Trade"),"plum","Cart" if land.contract else "feather")
				badge.tooltip_text = "Active route" if land.contract else "Counteroffer waiting"
	for trip in g.sim.s.realm.loads: caravan(g,trip)

